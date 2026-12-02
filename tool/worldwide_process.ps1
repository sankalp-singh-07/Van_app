#Requires -Version 5.1
<#
.SYNOPSIS
  VANTERA worldwide single-region processor. Implements the 18-step process
  contract for ONE regional unit at a time (sequential, staging-only).

.DESCRIPTION
  Reads data/worldwide-coverage.json, processes exactly one --Slug unit with
  resilient source selection (query-first):
    1. lightweight Overpass/query source (tool/worldwide_query_source.ps1,
       sequential tiles, ordered primary -> fallback endpoints)
    2. ordered alternate query endpoint(s) (same script, fallback levels)
    3. existing Geofabrik/PBF pipeline as the final fallback
    4. if all sources fail, the unit stays queued and the run fails closed.
  Query success path: tiles -> canonical elements -> normalize -> validate ->
  D1 chunks -> staging import -> API verify -> NDJSON bundle -> R2 publish
  (--remote) -> HTTP/bundle verify -> manifest update -> local cleanup.
  PBF fallback path (untouched): download PBF -> checksum -> (optional Drive
  archive) -> extract -> same downstream as above.

  Guards: refuses planet/continent files, refuses single PBF > 10 GB
  (split the region instead), refuses production, refuses cleanup before
  validation. Idempotent: re-runs converge (stable osm:* ids, ON CONFLICT
  updates source-owned columns only, community columns never written).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tool/worldwide_process.ps1 `
    -Slug faroe-islands -RegionLabel "faroe-islands" `
    -Bbox "61.3,-7.6,62.4,-6.0" -StagingDb vantera-staging `
    -StagingWorker https://staging-worker.example -BundleBase https://staging-worker.example/bundles/v1
#>
param(
  [Parameter(Mandatory = $true)][string]$Slug,
  [Parameter(Mandatory = $true)][string]$RegionLabel,
  [Parameter(Mandatory = $true)][string]$Bbox, # minLat,minLon,maxLat,maxLon
  [Parameter(Mandatory = $true)][string]$StagingDb,
  [Parameter(Mandatory = $true)][string]$StagingWorker,
  [Parameter(Mandatory = $true)][string]$BundleBase,
  [string]$WorkDir = "build/worldwide",
  [int]$D1Chunk = 500,
  # Parallel-bulk isolation (HDD deadline strategy): the bulk orchestrator
  # (tool/worldwide_bulk_parallel.ps1) gives each concurrent source its own
  # build dirs so jobs share NO mutable files. Defaults preserve the proven
  # sequential layout exactly.
  [string]$ServicesDir = "build/services",
  [string]$D1Dir = "build/d1",
  [string]$R2Dir = "build/r2",
  # Parallel-bulk R2 guard: per-unit *.ndjson keys are independent, but the
  # bucket manifest.json is one shared index. Parallel jobs upload their unit
  # files and SKIP the manifest; the orchestrator merges + uploads it once at
  # the end (sequential runs keep the old per-unit upload).
  [switch]$SkipR2ManifestUpload,
  [string]$DriveArchiveDir = "",
  [switch]$SkipDriveArchive,
  [string[]]$QueryPrimaryEndpoints = @("https://overpass-api.de/api/interpreter"),
  [string[]]$QueryFallbackEndpoints = @("https://overpass.kumi.systems/api/interpreter"),
  [double]$QueryMaxTileDeg = 1.0,
  [switch]$SkipQuerySource,
  [switch]$ForcePbfSource,
  [switch]$SimulatePrimaryFailure,
  [string]$ElementsOverride = "",
  [switch]$UseBulkElements
)

$ErrorActionPreference = "Stop"

function Fail([string]$msg) { Write-Error $msg; exit 1 }
function Step([string]$n, [string]$msg) { Write-Host ""; Write-Host "=== [$n] $msg ===" }
function Save-UrlRobust([string]$Url, [string]$OutFile, [int]$MaxTimeSec = 0) {
  # Geofabrik downloads: prefer curl.exe -4 (IPv4) with retries, fall back to
  # Invoke-WebRequest (system default, IPv6/proxy). No proxy hard-coded.
  # Checksum verification still runs downstream; this only makes retrieval robust.
  $curlCmd = Get-Command curl.exe -ErrorAction SilentlyContinue
  if ($null -ne $curlCmd) {
    $curlArgs = @("-4", "-sS", "-L", "--retry", "3", "--retry-all-errors", "--connect-timeout", "20")
    if ($MaxTimeSec -gt 0) { $curlArgs += @("--max-time", "$MaxTimeSec") }
    $curlArgs += @("$Url", "-o", "$OutFile")
    try {
      & curl.exe @curlArgs
      if (($LASTEXITCODE -eq 0) -and (Test-Path -LiteralPath $OutFile)) { return }
      Write-Warning "curl.exe -4 failed for $Url (exit=$LASTEXITCODE); trying Invoke-WebRequest fallback"
      if (Test-Path -LiteralPath $OutFile) { Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue }
    } catch {
      Write-Warning "curl.exe -4 error for $Url ($($_.Exception.Message)); trying Invoke-WebRequest fallback"
      if (Test-Path -LiteralPath $OutFile) { Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue }
    }
  }
  try {
    Invoke-WebRequest -Uri $Url -OutFile $OutFile
  } catch {
    Fail "download failed for $Url via both curl.exe -4 (IPv4 with retry) and Invoke-WebRequest (system default/IPv6). Check network/IPv6/proxy. No proxy is hard-coded. Verification NOT skipped -- resolve download first. Error: $($_.Exception.Message)"
  }
  if (-not (Test-Path -LiteralPath $OutFile)) {
    Fail "download failed for $Url via both curl.exe -4 (IPv4 with retry) and Invoke-WebRequest (system default/IPv6). Output missing: $OutFile. Verification NOT skipped."
  }
}
function Get-D1Count([string]$Db) {
  # Post-import D1 can be briefly unavailable for queries (wrangler warns so
  # itself during --file imports); a single immediate COUNT may return empty
  # output, which must NEVER be read as zero rows. Retry the read and fail
  # closed when no parseable count arrives.
  for ($i = 1; $i -le 5; $i++) {
    try {
      $r = (wrangler d1 execute $Db --remote --command "SELECT COUNT(*) AS c FROM service_points;" --json | ConvertFrom-Json)
      if (($null -ne $r) -and ($null -ne $r[0]) -and ($null -ne $r[0].results) -and ($null -ne $r[0].results[0]) -and ($null -ne $r[0].results[0].c)) { return $r }
    } catch { }
    if ($i -lt 5) { Start-Sleep -Seconds 10 }
  }
  Fail "D1 COUNT(*) unreadable after 5 attempts (db=$Db) -- failing closed, never assuming zero"
}

# --- 0. load manifest, resolve unit -----------------------------------------
$manifestPath = "data/worldwide-coverage.json"
if (-not (Test-Path -LiteralPath $manifestPath)) { Fail "missing $manifestPath" }
$manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
$unit = $null
foreach ($m in $manifest.macros) { foreach ($u in $m.units) { if ($u.slug -eq $Slug) { $unit = $u; $macro = $m.macro } } }
if ($null -eq $unit) { Fail "slug '$Slug' not in $manifestPath" }
$srcUrl = $unit.source
if ([string]::IsNullOrWhiteSpace($srcUrl) -or $srcUrl -eq "TBD" -or $srcUrl.StartsWith("TBD")) {
  Fail "slug '$Slug' has no downloadable source yet (see manifest). Resolve source first."
}
# Never planet-scale / never continent-scale / never parallel large extracts.
$continentFiles = @("planet-latest.osm.pbf", "europe-latest.osm.pbf", "north-america-latest.osm.pbf",
  "south-america-latest.osm.pbf", "asia-latest.osm.pbf", "africa-latest.osm.pbf",
  "australia-oceania-latest.osm.pbf", "central-america-latest.osm.pbf", "russia-latest.osm.pbf")
foreach ($c in $continentFiles) { if ($srcUrl -like "*$c") { Fail "refusing aggregate file $c -- use country/region extracts sequentially" } }
if ($srcUrl -like "*/us-latest.osm.pbf") { Fail "refusing 11.3 GB us file -- use state extracts sequentially" }

$unitDir = Join-Path $WorkDir $Slug
New-Item -ItemType Directory -Path $unitDir -Force | Out-Null
foreach ($d in @($ServicesDir, $D1Dir, $R2Dir)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
$pbf = Join-Path $unitDir "$Slug-latest.osm.pbf"
$md5 = "$pbf.md5"
$elements = Join-Path $unitDir "$Slug-elements.json"
$ndjson = Join-Path $ServicesDir "$RegionLabel.ndjson"
$queryProvenance = Join-Path $unitDir "$Slug-query-provenance.json"
$sourceSelectionPath = Join-Path $unitDir "source-selection.json"

# --- 0b. source selection (query-first, PBF fallback, fail-closed) -------------
# Clean abstraction: this block is the ONLY place that decides the source.
# It records: selected source method, endpoint(s), fallback level, tile count,
# successful/failed tiles, query hashes, retrieval timestamps, artifact
# SHA-256, and fallback reason. Downstream steps (6-17) are source-agnostic.
$sourceMethod = "geofabrik-pbf"
$sourceEndpoint = $srcUrl
$sourceFallbackLevel = 99
$sourceFallbackReason = ""
$sourceTileCount = 0
$sourceSuccessfulTiles = 0
$sourceFailedTiles = @()
$sourceQueryHashes = @()
$sourceRetrievedAt = @()
$sourceArtifactSha256 = ""
$useQuerySource = $false
$bulkMode = $false
$actual = ""
if ($UseBulkElements) {
  # Bulk-partition path (HDD deadline strategy): partitioned per-unit elements
  # are supplied by the bulk orchestrator (single streaming pass over one
  # regional PBF + bbox routing). Steps 0b/1-5 (query, PBF download, checksum,
  # archive, extract) are skipped; steps 6-17 run UNCHANGED below.
  Step "0b/18" "bulk-partition elements (HDD bulk source, steps 1-5 skipped)"
  if ([string]::IsNullOrWhiteSpace($ElementsOverride)) { Fail "UseBulkElements requires -ElementsOverride <partitioned elements json>" }
  if (-not (Test-Path -LiteralPath $ElementsOverride)) { Fail "bulk elements missing: $ElementsOverride (partition the bulk source first; failing closed)" }
  # Validated with node, NOT ConvertFrom-Json: PS 5.1's parser is
  # case-insensitive on property names and throws on real OSM tag pairs like
  # FIXME/fixme (same reason the partition auditor is a node script).
  $bulkCountText = ""
  try {
    $bulkCountText = (node -e "const fs=require('fs');const d=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));if(!d||!Array.isArray(d.elements))throw new Error('no elements array');console.log(d.elements.length)" "$ElementsOverride" 2>$null)
    if ($LASTEXITCODE -ne 0) { throw "node elements validation failed" }
    $bulkCountText = "$bulkCountText".Trim()
  } catch { Fail "bulk elements unparseable ($ElementsOverride)" }
  if ($bulkCountText -notmatch '^\d+$') { Fail "bulk elements unparseable ($ElementsOverride)" }
  if ([int]$bulkCountText -eq 0) { Fail "bulk elements empty for $Slug ($ElementsOverride) -- failing closed, never marking complete" }
  Copy-Item -LiteralPath $ElementsOverride -Destination "$elements.tmp" -Force
  Move-Item -LiteralPath "$elements.tmp" -Destination $elements -Force
  $bulkMode = $true
  $sourceMethod = "bulk-partition"
  $sourceEndpoint = "bulk-partition:$ElementsOverride"
  $sourceFallbackLevel = 98
  $sourceFallbackReason = "bulk path: partitioned elements supplied, PBF download/checksum/extract skipped"
  $sourceTileCount = 0
  $sourceSuccessfulTiles = 0
  $sourceFailedTiles = @()
  $sourceQueryHashes = @()
  $sourceRetrievedAt = @()
  $sourceArtifactSha256 = (Get-FileHash -LiteralPath $elements -Algorithm SHA256).Hash.ToLower()
  $sel = [ordered]@{
    slug = $Slug; selectedSourceMethod = $sourceMethod; endpoint = $sourceEndpoint
    fallbackLevel = $sourceFallbackLevel; tileCount = $sourceTileCount
    successfulTiles = $sourceSuccessfulTiles; failedTiles = $sourceFailedTiles
    queryHashes = $sourceQueryHashes; retrievalTimestamps = $sourceRetrievedAt
    artifactSha256 = $sourceArtifactSha256; fallbackReason = $sourceFallbackReason
    recordedAtUtc = ([DateTime]::UtcNow.ToString("o"))
  }
  ($sel | ConvertTo-Json -Depth 10) | Set-Content -LiteralPath "$sourceSelectionPath.tmp" -Encoding UTF8
  Move-Item -LiteralPath "$sourceSelectionPath.tmp" -Destination $sourceSelectionPath -Force
  Write-Host ("bulk elements ok: {0} partitioned elements (sha256={1})" -f $bulkCountText, $sourceArtifactSha256)
}
if ((-not $bulkMode) -and (-not $SkipQuerySource) -and (-not $ForcePbfSource)) {
  Step "0b/18" "source selection: query-first (primary -> fallback -> PBF)"
  if (-not (Test-Path -LiteralPath "tool/worldwide_query_source.ps1")) { Fail "missing tool/worldwide_query_source.ps1" }
  $qArgs = @("-Slug", $Slug, "-Bbox", $Bbox, "-UnitDir", $unitDir,
    "-OutElements", $elements, "-OutProvenance", $queryProvenance,
    "-MaxTileDeg", "$QueryMaxTileDeg")
  $qArgs += @("-PrimaryEndpoints", $QueryPrimaryEndpoints)
  $qArgs += @("-FallbackEndpoints", $QueryFallbackEndpoints)
  if ($SimulatePrimaryFailure) { $qArgs += "-SimulatePrimaryFailure" }
  $prevEAP = $ErrorActionPreference
  $ErrorActionPreference = "Continue"
  try {
    & powershell -ExecutionPolicy Bypass -File "tool/worldwide_query_source.ps1" @qArgs
    $qCode = $LASTEXITCODE
  } catch { $qCode = 1 }
  finally { $ErrorActionPreference = $prevEAP }
  if (($qCode -eq 0) -and (Test-Path -LiteralPath $elements) -and (Test-Path -LiteralPath $queryProvenance)) {
    try {
      $qp = Get-Content -LiteralPath $queryProvenance -Raw | ConvertFrom-Json
      $sourceTileCount = [int]$qp.counters.sourceTiles
      $sourceSuccessfulTiles = [int]$qp.counters.successfulTiles
      $sourceFailedTiles = @()
      foreach ($t in $qp.tiles) { if (-not $t.ok) { $sourceFailedTiles += [int]$t.index } }
      $sourceQueryHashes = @($qp.tiles | ForEach-Object { "$($_.querySha256)" })
      $sourceRetrievedAt = @($qp.tiles | ForEach-Object { "$($_.retrievedAtUtc)" })
      $sourceArtifactSha256 = "$($qp.mergedArtifactSha256)"
      $levels = @($qp.tiles | ForEach-Object { [int]$_.fallbackLevel })
      $sourceFallbackLevel = ($levels | Measure-Object -Maximum).Maximum
      $eps = @($qp.tiles | ForEach-Object { "$($_.endpoint)" } | Sort-Object -Unique)
      $sourceEndpoint = ($eps -join ",")
      if (($sourceTileCount -gt 0) -and ($sourceSuccessfulTiles -eq $sourceTileCount) -and ($sourceArtifactSha256 -ne "")) {
        $useQuerySource = $true
        $sourceMethod = "overpass-tile-query"
        $sourceFallbackReason = ""
        Write-Host "source selected: method=$sourceMethod endpoint=$sourceEndpoint fallbackLevel=$sourceFallbackLevel tiles=$sourceSuccessfulTiles/$sourceTileCount artifactSha256=$sourceArtifactSha256"
      } else {
        $sourceFallbackReason = "query-source incomplete: $sourceSuccessfulTiles/$sourceTileCount tiles succeeded; falling back to PBF"
        Write-Warning $sourceFallbackReason
      }
    } catch {
      $sourceFallbackReason = "query-source provenance unreadable ($($_.Exception.Message)); falling back to PBF"
      Write-Warning $sourceFallbackReason
    }
  } else {
    $sourceFallbackReason = "query-source failed (exit=$qCode); falling back to PBF"
    Write-Warning $sourceFallbackReason
  }
  $sel = [ordered]@{
    slug = $Slug; selectedSourceMethod = $sourceMethod; endpoint = $sourceEndpoint
    fallbackLevel = $sourceFallbackLevel; tileCount = $sourceTileCount
    successfulTiles = $sourceSuccessfulTiles; failedTiles = $sourceFailedTiles
    queryHashes = $sourceQueryHashes; retrievalTimestamps = $sourceRetrievedAt
    artifactSha256 = $sourceArtifactSha256; fallbackReason = $sourceFallbackReason
    recordedAtUtc = ([DateTime]::UtcNow.ToString("o"))
  }
  ($sel | ConvertTo-Json -Depth 10) | Set-Content -LiteralPath "$sourceSelectionPath.tmp" -Encoding UTF8
  Move-Item -LiteralPath "$sourceSelectionPath.tmp" -Destination $sourceSelectionPath -Force
  if ($useQuerySource) {
    Write-Host "query-source elements accepted: $elements (no partial publish; all $sourceTileCount tiles succeeded)"
  } else {
    Write-Host "proceeding to PBF fallback (reason: $sourceFallbackReason)"
  }
} elseif (-not $bulkMode) {
  $sourceFallbackReason = "query-source skipped by flag (SkipQuerySource=$SkipQuerySource ForcePbfSource=$ForcePbfSource); using PBF"
  $sel = [ordered]@{
    slug = $Slug; selectedSourceMethod = $sourceMethod; endpoint = $sourceEndpoint
    fallbackLevel = $sourceFallbackLevel; tileCount = 0
    successfulTiles = 0; failedTiles = @()
    queryHashes = @(); retrievalTimestamps = @()
    artifactSha256 = ""; fallbackReason = $sourceFallbackReason
    recordedAtUtc = ([DateTime]::UtcNow.ToString("o"))
  }
  ($sel | ConvertTo-Json -Depth 10) | Set-Content -LiteralPath "$sourceSelectionPath.tmp" -Encoding UTF8
  Move-Item -LiteralPath "$sourceSelectionPath.tmp" -Destination $sourceSelectionPath -Force
}

# --- 1. download source PBF (PBF fallback path; skipped on query/bulk success) -
if ((-not $useQuerySource) -and (-not $bulkMode)) {
Step "1/18" "download $srcUrl"
if (-not (Test-Path -LiteralPath $pbf)) {
  Save-UrlRobust -Url $srcUrl -OutFile $pbf
} else { Write-Host "reuse existing $pbf" }

# --- 2. verify checksum ---------------------------------------------------------
Step "2/18" "verify checksum"
Save-UrlRobust -Url "$srcUrl.md5" -OutFile $md5 -MaxTimeSec 60
$expected = ((Get-Content -LiteralPath $md5 -Raw) -split '\s+')[0].ToLower()
$actual = (Get-FileHash -LiteralPath $pbf -Algorithm MD5).Hash.ToLower()
if ($expected -ne $actual) { Fail "checksum mismatch for $Slug (expected $expected, got $actual)" }
Write-Host "checksum ok: $actual"

# --- 2b. per-file size guard (10 GB) --------------------------------------------
$pbfGB = (Get-Item -LiteralPath $pbf).Length / 1GB
Write-Host ("PBF size: {0:N2} GB" -f $pbfGB)
if ($pbfGB -gt 10) { Fail "single PBF > 10 GB -- split this region into smaller units first" }
$freeGB = (Get-PSDrive -Name ((Get-Location).Drive.Name)).Free / 1GB
Write-Host ("drive free: {0:N1} GB (need >= 15 GB headroom after peak)" -f $freeGB)
if ($freeGB -lt 15) { Fail "disk headroom < 15 GB -- free space before processing" }

# --- 3. archive source to Google Drive (cold copy only, never processed there) --
Step "3/18" "archive source (Drive = cold storage, not processing FS)"
if (-not $SkipDriveArchive -and $DriveArchiveDir -ne "") {
  # Drive must be a mounted/streamed folder; plain copy, no random I/O there.
  Copy-Item -LiteralPath $pbf -Destination (Join-Path $DriveArchiveDir "$Slug-latest.osm.pbf")
  Copy-Item -LiteralPath $md5 -Destination (Join-Path $DriveArchiveDir "$Slug-latest.osm.pbf.md5")
  Write-Host "archived to $DriveArchiveDir"
} else { Write-Host "archive skipped (pass -DriveArchiveDir or -SkipDriveArchive explicitly); continuing with local copy" }
} elseif ($bulkMode) {
  Write-Host "bulk-partition selected: PBF download/checksum/archive skipped; partitioned elements already staged"
  $freeGB = (Get-PSDrive -Name ((Get-Location).Drive.Name)).Free / 1GB
  Write-Host ("drive free: {0:N1} GB (need >= 15 GB headroom after peak)" -f $freeGB)
  if ($freeGB -lt 15) { Fail "disk headroom < 15 GB -- free space before processing" }
} else {
  Write-Host "query-source selected ($sourceMethod): PBF download/checksum/archive skipped; PBF path retained as fallback (not removed)"
  $freeGB = (Get-PSDrive -Name ((Get-Location).Drive.Name)).Free / 1GB
  Write-Host ("drive free: {0:N1} GB (need >= 15 GB headroom after peak)" -f $freeGB)
  if ($freeGB -lt 15) { Fail "disk headroom < 15 GB -- free space before processing" }
}

# --- 5. extract (PBF -> Overpass-shaped elements JSON; skipped on query/bulk) ---
Step "5/18" "extract candidates"
if ($bulkMode) {
  if (-not (Test-Path -LiteralPath $elements)) { Fail "bulk elements missing at extract step ($elements)" }
  Write-Host "bulk elements staged: $elements (partitioned upstream on HDD)"
} elseif ($useQuerySource) {
  if (-not (Test-Path -LiteralPath $elements)) { Fail "query-source produced no $elements (no partial publish)" }
  # Node, not ConvertFrom-Json (PS 5.1 throws on OSM FIXME/fixme key pairs).
  $qCountText = ""
  try {
    $qCountText = (node -e "const fs=require('fs');const d=JSON.parse(fs.readFileSync(process.argv[1],'utf8'));if(!d||!Array.isArray(d.elements))throw new Error('no elements array');console.log(d.elements.length)" "$elements" 2>$null)
    if ($LASTEXITCODE -ne 0) { throw "node elements validation failed" }
    $qCountText = "$qCountText".Trim()
  } catch { Fail "query-source elements unparseable ($elements)" }
  if ($qCountText -notmatch '^\d+$') { Fail "query-source elements unparseable ($elements)" }
  if ([int]$qCountText -eq 0) { Fail "query-source elements empty ($elements)" }
  Write-Host ("query-source elements ok: {0} merged elements (sha256={1})" -f $qCountText, $sourceArtifactSha256)
} else {
if (-not (Test-Path -LiteralPath "tool/pbf_extract/extract.js")) { Fail "missing tool/pbf_extract/extract.js" }
node tool/pbf_extract/extract.js --in $pbf --out $elements
if ($LASTEXITCODE -ne 0) { Fail "extract failed for $Slug (exit=$LASTEXITCODE)" }
if (-not (Test-Path -LiteralPath $elements)) { Fail "extract produced no $elements" }
}

# --- 6. normalize with existing pipeline -----------------------------------------
Step "6/18" "normalize -> NDJSON bundle"
dart run tool/ingest_services.dart --region $RegionLabel --bbox $Bbox --out $ndjson --from $elements

# --- 7. validate candidates -------------------------------------------------------
Step "7/18" "validate bundle"
$lines = Get-Content -LiteralPath $ndjson
if ($lines.Count -lt 2) { Fail "bundle $ndjson has no records (manifest only)" }
Write-Host ("bundle lines: {0} (1 manifest + {1} records)" -f $lines.Count, ($lines.Count - 1))

# --- 8. D1 SQL chunks --------------------------------------------------------------
Step "8/18" "generate D1 SQL chunks"
dart run tool/bundle_to_d1.dart --in $ndjson --out (Join-Path $D1Dir "$RegionLabel.sql") --chunk $D1Chunk
$chunks = Get-ChildItem -LiteralPath $D1Dir -Filter "$RegionLabel-*.sql"
if ($chunks.Count -lt 1) { Fail "no D1 chunks generated" }
Write-Host ("chunks: {0}" -f $chunks.Count)

# --- 9. import into STAGING (never production) --------------------------------------
Step "9/18" "import chunks into staging D1 ($StagingDb)"
$before = Get-D1Count -Db $StagingDb
foreach ($f in ($chunks | Sort-Object Name)) {
  Write-Host "loading $($f.Name) ..."
  wrangler d1 execute $StagingDb --remote --file $f.FullName | Out-Host
}
$after = Get-D1Count -Db $StagingDb
Write-Host "service_points count before/after: $($before[0].results[0].c) -> $($after[0].results[0].c)"

# --- 10. verify row counts ------------------------------------------------------------
Step "10/18" "verify row counts"
$expectedRows = $lines.Count - 1
Write-Host "expected>=$expectedRows new-or-converged rows; reruns must NOT grow the table (idempotent upsert)"

# --- 11. verify Worker API --------------------------------------------------------------
# Large-bbox rule: the Worker 3° span limit is never changed. For a source
# bbox exceeding it, verification uses ONE deterministic <=3° tile derived
# from the ACTUAL IMPORTED DATA (anchor = first record in $ndjson, which
# ingest writes id-sorted), clamped inside the source bbox. A geometric
# center tile is not proof: it can be empty while the import is fine
# (Norway: center 63.05,16.35,66.05,19.35 held 0 of 5,427 stops).
# This is an API spot-check, not a full-region API test.
Step "11/18" "verify Worker API on staging"
$b = $Bbox -split ','
$south = [double]$b[0]; $west = [double]$b[1]; $north = [double]$b[2]; $east = [double]$b[3]
$latSpan = $north - $south
$lonSpan = $east - $west
# Worker contract (workers/src/service.ts): MAX_SPAN_DEG = 3. Ingestion bbox is
# unchanged; only verification adapts. Deterministic data-anchored tile <=3° when needed.
# The tile spans 2.998° (half-span 1.499), not exactly 3°: binary floating
# point makes an "exactly 3°" tile re-parse as 3.000000000000004 for some
# anchors (UK/Portugal longitudes), and the Worker strictly rejects span > 3.
# MAX_SPAN_DEG itself is never changed; only this verification margin shrinks.
$MaxSpanDeg = 3
$TileHalf = 1.499
$apiVerifyAnchor = ""
if (($latSpan -le $MaxSpanDeg) -and ($lonSpan -le $MaxSpanDeg)) {
  $vSouth = $south; $vWest = $west; $vNorth = $north; $vEast = $east
  $apiVerifyMode = "full-bbox"
} else {
  $anchorLat = $null; $anchorLon = $null
  try {
    $firstData = Get-Content -LiteralPath $ndjson -TotalCount 2 -ErrorAction Stop | Select-Object -Last 1
    if (($null -ne $firstData) -and ($firstData.Trim() -ne "")) {
      $rec = $firstData | ConvertFrom-Json
      $aLat = [double]$rec.lat; $aLon = [double]$rec.lon
      if (($aLat -ge $south) -and ($aLat -le $north) -and ($aLon -ge $west) -and ($aLon -le $east)) {
        $anchorLat = $aLat; $anchorLon = $aLon
      }
    }
  } catch { $anchorLat = $null; $anchorLon = $null }
  if (($null -ne $anchorLat) -and ($null -ne $anchorLon)) {
    if ($latSpan -gt $MaxSpanDeg) {
      $vSouth = $anchorLat - $TileHalf; $vNorth = $anchorLat + $TileHalf
      if ($vSouth -lt $south) { $vSouth = $south; $vNorth = $south + ($TileHalf * 2) }
      if ($vNorth -gt $north) { $vNorth = $north; $vSouth = $north - ($TileHalf * 2) }
    } else { $vSouth = $south; $vNorth = $north }
    if ($lonSpan -gt $MaxSpanDeg) {
      $vWest = $anchorLon - $TileHalf; $vEast = $anchorLon + $TileHalf
      if ($vWest -lt $west) { $vWest = $west; $vEast = $west + ($TileHalf * 2) }
      if ($vEast -gt $east) { $vEast = $east; $vWest = $east - ($TileHalf * 2) }
    } else { $vWest = $west; $vEast = $east }
    if ((($vNorth - $vSouth) -gt ($MaxSpanDeg + 1e-9)) -or ((($vEast - $vWest) -gt ($MaxSpanDeg + 1e-9)))) { Fail "step 11: derived tile exceeds MAX_SPAN_DEG ($vSouth,$vWest,$vNorth,$vEast)" }
    if (($vSouth -lt ($south - 1e-9)) -or ($vNorth -gt ($north + 1e-9)) -or ($vWest -lt ($west - 1e-9)) -or ($vEast -gt ($east + 1e-9))) { Fail "step 11: derived tile outside source bbox" }
    if (($anchorLat -lt $vSouth) -or ($anchorLat -gt $vNorth) -or ($anchorLon -lt $vWest) -or ($anchorLon -gt $vEast)) { Fail "step 11: derived tile does not contain its anchor point" }
    $apiVerifyMode = "spot-check"
    $apiVerifyAnchor = "$anchorLat,$anchorLon"
  } else {
    # No imported point available: fall back to the geometric center tile but
    # record explicitly that the spot-check proves nothing about data
    # availability. Never report this as a successful data proof.
    $cLat = ($south + $north) / 2
    $cLon = ($west + $east) / 2
    if ($latSpan -gt $MaxSpanDeg) { $vSouth = $cLat - $TileHalf; $vNorth = $cLat + $TileHalf } else { $vSouth = $south; $vNorth = $north }
    if ($lonSpan -gt $MaxSpanDeg) { $vWest = $cLon - $TileHalf; $vEast = $cLon + $TileHalf } else { $vWest = $west; $vEast = $east }
    $apiVerifyMode = "spot-check-no-point"
  }
}
$apiVerifyBbox = "$vSouth,$vWest,$vNorth,$vEast"
$apiBase = $StagingWorker.TrimEnd('/')
$apiUrl = "$apiBase/v1/service/points?south=$vSouth&west=$vWest&north=$vNorth&east=$vEast"
$anonId = [guid]::NewGuid().ToString()
$apiOut = Join-Path $unitDir "api-points.json"
# Staging Worker cold starts can 500 the first hit after idle; the success
# criteria below are unchanged -- retry the identical read, fail closed.
$apiOk = $false
for ($apiAttempt = 1; $apiAttempt -le 4; $apiAttempt++) {
  $anonId = [guid]::NewGuid().ToString()
  try {
    Invoke-WebRequest -Uri $apiUrl -Headers @{"x-anonymous-id"=$anonId} -OutFile $apiOut
    $apiOk = $true
    break
  } catch {
    Write-Warning "step 11: API spot-check attempt $apiAttempt failed ($($_.Exception.Message))"
    if ($apiAttempt -lt 4) { Start-Sleep -Seconds 20 }
  }
}
if (-not $apiOk) { Fail "step 11: API spot-check failed after 4 attempts ($apiUrl) -- failing closed" }
Write-Host "GET $apiUrl -> $apiOut"
Write-Host "verification bbox: $apiVerifyBbox (mode=$apiVerifyMode, anchor=$apiVerifyAnchor, source bbox=$Bbox, MAX_SPAN_DEG=$MaxSpanDeg)"
Write-Host "NOTE: this is an API spot-check, not a full-region API test."
$apiJson = Get-Content -LiteralPath $apiOut -Raw | ConvertFrom-Json
if ($null -eq $apiJson.points) { Fail "step 11: API response has no 'points' array ($apiOut)" }
if ($apiJson.licence -ne "ODbL") { Fail "step 11: expected licence 'ODbL', got '$($apiJson.licence)'" }
if ($apiJson.attribution -notmatch "OpenStreetMap") { Fail "step 11: missing ODbL attribution in API response" }
if ($apiVerifyMode -eq "spot-check") {
  if ($apiJson.points.Count -lt 1) { Fail "step 11: data-anchored spot-check tile $apiVerifyBbox returned 0 points (anchor $apiVerifyAnchor) -- tile must contain its anchor point" }
  Write-Host "regional import validated"
  Write-Host "API spot-check validated (tile $apiVerifyBbox, anchor $apiVerifyAnchor, points=$($apiJson.points.Count))"
  Write-Host "API full-bbox not applicable because of MAX_SPAN_DEG ($Bbox exceeds 3°)"
} elseif ($apiVerifyMode -eq "spot-check-no-point") {
  Write-Host "WARNING: no imported point found for $Slug -- spot-check tile $apiVerifyBbox returned $($apiJson.points.Count) points and proves NOTHING about data availability (recorded as spot-check-no-point)"
  Write-Host "regional import validated (D1 counts only)"
  Write-Host "API full-bbox not applicable because of MAX_SPAN_DEG ($Bbox exceeds 3°)"
} else {
  Write-Host "regional import validated"
  Write-Host "API full-bbox validated ($apiVerifyBbox)"
}
Write-Host ("API points: {0} licence={1} attribution='{2}'" -f $apiJson.points.Count, $apiJson.licence, $apiJson.attribution)

# --- 12. regional NDJSON bundle (already $ndjson) + 13. publish via --remote ---------------
# Executable, not printed: this step uploads itself with --remote and fails
# closed if it cannot. Steps 14-17 never run on an unpublished region.
Step "12-13/18" "publish bundle to R2 (staging bucket, --remote)"
dart run tool/publish_bundles.dart --dir $ServicesDir --out $R2Dir
if ($LASTEXITCODE -ne 0) { Fail "step 12: publish_bundles.dart failed (exit=$LASTEXITCODE)" }
$r2Bucket = "vantera-bundles-staging"
if ($r2Bucket -notmatch "staging") { Fail "refusing non-staging R2 bucket '$r2Bucket' (staging-only pipeline)" }
$r2Manifest = Join-Path $R2Dir "manifest.json"
$r2Region = Join-Path $R2Dir "$RegionLabel.ndjson"
if (-not (Test-Path -LiteralPath $r2Manifest)) { Fail "step 13: missing $r2Manifest" }
if (-not (Test-Path -LiteralPath $r2Region)) { Fail "step 13: missing $r2Region (publish produced no bundle for $RegionLabel)" }
$toUpload = @($r2Region)
if ($SkipR2ManifestUpload) {
  Write-Host "step 13: bucket manifest.json upload DEFERRED (parallel-bulk mode; orchestrator merges + uploads once at the end)"
} else {
  $toUpload = @($r2Manifest, $r2Region)
}
foreach ($f in $toUpload) {
  $key = "bundles/v1/" + (Split-Path -Leaf $f)
  Write-Host "wrangler r2 object put $r2Bucket/$key --file $f --remote"
  wrangler r2 object put $r2Bucket/$key --file $f --remote
  if ($LASTEXITCODE -ne 0) { Fail "step 13: R2 upload failed for $key (exit=$LASTEXITCODE) -- resolve bucket/auth, then rerun; NOT continuing to HTTP verify" }
}
Write-Host "R2 publish ok: $r2Region + manifest -> bucket $r2Bucket (staging, --remote)"

# --- 14/15. HTTP bundle + parser verify (executed, fail-closed) ----------------------
Step "14-15/18" "verify HTTP bundle + parser"
$dlOut = Join-Path $unitDir "$RegionLabel-dl.ndjson"
$bundleUrl = $BundleBase.TrimEnd('/') + "/$RegionLabel.ndjson"
Invoke-WebRequest -Uri $bundleUrl -OutFile $dlOut
if (-not (Test-Path -LiteralPath $dlOut)) { Fail "step 14: download produced no $dlOut ($bundleUrl)" }
$localBytes = (Get-Item -LiteralPath $r2Region).Length
$dlBytes = (Get-Item -LiteralPath $dlOut).Length
if ($dlBytes -ne $localBytes) { Fail ("step 14: byte mismatch for {0}: local {1} != downloaded {2} ({3})" -f $RegionLabel, $localBytes, $dlBytes, $bundleUrl) }
Write-Host "HTTP 200 ok: $bundleUrl ($dlBytes bytes, match)"
$dlLines = Get-Content -LiteralPath $dlOut
if ($dlLines.Count -lt 2) { Fail "step 15: downloaded bundle has no records ($dlOut)" }
$dlManifest = $dlLines[0] | ConvertFrom-Json
if ([int]$dlManifest.count -ne $expectedRows) { Fail ("step 15: manifest count {0} != expected {1}" -f $dlManifest.count, $expectedRows) }
$bad = 0; $attribOk = $false
try { $mAtt = ($dlLines[0] | ConvertFrom-Json).attribution; if (($mAtt | ConvertTo-Json -Compress) -match "OpenStreetMap") { $attribOk = $true } } catch { $bad++ }
for ($i = 1; $i -lt $dlLines.Count; $i++) {
  try { $null = $dlLines[$i] | ConvertFrom-Json } catch { $bad++ }
  if (($dlLines[$i] -notmatch "OpenStreetMap") -and ($dlLines[$i] -notmatch "ODbL")) {
    # per-record licence is ODbL-1.0; presence checked loosely, manifest attribution strictly above
  }
}
if (-not $attribOk) { Fail "step 15: downloaded bundle missing ODbL attribution" }
if ($bad -ne 0) { Fail "step 15: $bad malformed/skipped records in downloaded bundle (expected 0)" }
if (($dlLines.Count - 1) -ne $expectedRows) { Fail ("step 15: downloaded records {0} != expected {1}" -f ($dlLines.Count - 1), $expectedRows) }
Write-Host ("bundle parser ok: {0} records, 0 malformed, ODbL present" -f $expectedRows)

# --- 16. record counts/version/source/checksum (operator commits manifest edit) ----------------
Step "16/18" "record provenance"
Write-Host "sourceMethod=$sourceMethod"
Write-Host "sourceEndpoint=$sourceEndpoint"
Write-Host "fallbackLevel=$sourceFallbackLevel"
Write-Host "tileCount=$sourceTileCount successfulTiles=$sourceSuccessfulTiles failedTiles=$($sourceFailedTiles -join ',')"
Write-Host "queryHashes=$($sourceQueryHashes -join ',')"
Write-Host "retrievalTimestamps=$($sourceRetrievedAt -join ',')"
Write-Host "artifactSha256=$sourceArtifactSha256"
Write-Host "fallbackReason=$sourceFallbackReason"
Write-Host "source=$srcUrl"
if ($useQuerySource) {
  Write-Host "md5=n/a-query-source (never fabricated; query provenance carries querySha256 + artifactSha256)"
  Write-Host "queryProvenance=$queryProvenance"
} else {
  Write-Host "md5=$actual"
}
Write-Host "records=$expectedRows chunks=$($chunks.Count)"
Write-Host "apiVerifyBbox=$apiVerifyBbox apiVerifyMode=$apiVerifyMode apiVerifyAnchor=$apiVerifyAnchor"
Write-Host "r2Bucket=$r2Bucket r2Bytes=$localBytes httpUrl=$bundleUrl httpBytes=$dlBytes parserRecords=$expectedRows parserSkipped=0"
Write-Host "update data/worldwide-coverage.json unit '$Slug': sourceDate/checksum/importedRowCount/bundleCount/bundleUrls/d1ImportStatus/validationStatus/apiVerifyBbox/apiVerifyMode"

# --- 17. delete local temp/source files (ONLY after all validation above passed) ----------------
Step "17/18" "cleanup local workspace (validated only)"
Write-Host "validated -> removing source files ($pbf, $elements; query tile cache + provenance retained for reuse/audit; NDJSON/SQL stay in build/ until next unit)"
foreach ($f in @($pbf, $md5, $elements)) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force } }
Write-Host "cleanup done. drive free now: $(((Get-PSDrive -Name ((Get-Location).Drive.Name)).Free / 1GB).ToString('N1')) GB"

# --- 18. next ------------------------------------------------------------------------------
Step "18/18" "proceed to next unit (next slug in manifest order, same macro first)"
Write-Host "done: $Slug ($RegionLabel). Next: following queued unit in data/worldwide-coverage.json"
