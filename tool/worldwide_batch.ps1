#Requires -Version 5.1
<#
.SYNOPSIS
  VANTERA worldwide sequential batch runner (staging-only).

.DESCRIPTION
  Reads data/worldwide-coverage.json, selects the next -BatchSize queued
  units in manifest order (macro-major, unit-minor), and processes them
  ONE AT A TIME via tool/worldwide_process.ps1 (the proven Sweden/Norway
  18-step contract with query-first resilient source selection:
  lightweight Overpass/query source -> ordered alternate query
  endpoint(s) -> existing Geofabrik/PBF pipeline as final fallback;
  all sources failed = unit stays queued, fail closed. Downstream per unit:
  source/checksum (PBF MD5 retained; query uses SHA-256/query provenance,
  never fabricated) -> extract (bounded-memory
  tool/pbf_extract/extract.js, skipped on query success) -> normalize -> D1 staging import ->
  data-anchored <=3deg API verification -> wrangler r2 ... --remote upload
  -> HTTPS download -> byte comparison -> parser/count/ODbL validation ->
  provenance (selected source method/endpoint/fallback level/tiles/hashes/
  timestamps/artifact SHA-256/fallback reason) -> cleanup).

  Bbox: never manual, never invented. Uses unit.bbox when present, else the
  authoritative Geofabrik <unit>.poly (sibling of the source PBF URL),
  south/west/north/east = min/max of polygon vertices (Sweden precedent).
  Units with TBD/unresolvable sources are SKIPPED (not failed, not complete).

  Per-unit independence: separate PBF/elements/NDJSON/SQL/R2 object/API
  check/provenance/cleanup/completion. No combined PBFs or records.
  Manifest updates are atomic (temp + rename) and fail-closed: a failed
  unit is never marked complete. Global infra failure aborts the batch;
  per-unit failure records and continues. Drive = cold archive only.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tool/worldwide_batch.ps1 `
    -StagingDb vantera-staging `
    -StagingWorker https://vantera-api-staging.faides-sankalp.workers.dev `
    -BundleBase https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1
#>
param(
  [int]$BatchSize = 20,
  [Parameter(Mandatory = $true)][string]$StagingDb,
  [Parameter(Mandatory = $true)][string]$StagingWorker,
  [Parameter(Mandatory = $true)][string]$BundleBase,
  [string]$ManifestPath = "data/worldwide-coverage.json",
  [string]$WorkDir = "build/worldwide",
  [int]$D1Chunk = 500,
  [string]$DriveArchiveDir = "",
  [switch]$SkipDriveArchive = $true,
  [string[]]$QueryPrimaryEndpoints = @("https://overpass-api.de/api/interpreter"),
  [string[]]$QueryFallbackEndpoints = @("https://overpass.kumi.systems/api/interpreter"),
  [double]$QueryMaxTileDeg = 1.0,
  [switch]$SkipQuerySource,
  [switch]$ForcePbfSource
)

$ErrorActionPreference = "Stop"
$t0 = Get-Date

function Fail([string]$msg) { Write-Error $msg; exit 1 }
function Step([string]$msg) { Write-Host ""; Write-Host "=== [batch] $msg ===" }
function Is-Complete($u) {
  return ($u.d1ImportStatus -eq "staging-imported") -and ($u.validationStatus -eq "passed")
}
function Save-UrlRobustBatch([string]$Url, [string]$OutFile) {
  $curlCmd = Get-Command curl.exe -ErrorAction SilentlyContinue
  if ($null -ne $curlCmd) {
    try {
      & curl.exe -4 -sS -L --retry 3 --retry-all-errors --connect-timeout 20 "$Url" -o "$OutFile"
      if (($LASTEXITCODE -eq 0) -and (Test-Path -LiteralPath $OutFile)) { return }
      if (Test-Path -LiteralPath $OutFile) { Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue }
    } catch {
      if (Test-Path -LiteralPath $OutFile) { Remove-Item -LiteralPath $OutFile -Force -ErrorAction SilentlyContinue }
    }
  }
  Invoke-WebRequest -Uri $Url -OutFile $OutFile
}
function Resolve-Bbox($unit) {
  # 1. Manifest metadata wins (Sweden-style authoritative bbox).
  if (($null -ne $unit.bbox) -and ("$($unit.bbox)".Trim() -ne "")) {
    $src = "$($unit.bboxSource)"
    if ($src.Trim() -eq "") { $src = "manifest metadata" }
    return @{ bbox = "$($unit.bbox)"; bboxSource = $src; fromPoly = $false }
  }
  # 2. Authoritative source-boundary: Geofabrik <unit>.poly sibling of source.
  $srcUrl = "$($unit.source)"
  if ([string]::IsNullOrWhiteSpace($srcUrl) -or $srcUrl.StartsWith("TBD")) { return $null }
  if ($srcUrl -notmatch "-latest\.osm\.pbf$") { return $null }
  $polyUrl = $srcUrl -replace "-latest\.osm\.pbf$", ".poly"
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("poly-" + $unit.slug + "-" + [guid]::NewGuid().ToString("N") + ".poly")
  try {
    Save-UrlRobustBatch -Url $polyUrl -OutFile $tmp
  } catch { return $null }
  try {
    $minLat = [double]::PositiveInfinity; $maxLat = [double]::NegativeInfinity
    $minLon = [double]::PositiveInfinity; $maxLon = [double]::NegativeInfinity
    $n = 0
    foreach ($line in (Get-Content -LiteralPath $tmp)) {
      $t = $line.Trim()
      if ($t -eq "" -or $t.StartsWith("#") -or $t -match "^[A-Za-z]") { continue }
      $parts = $t -split "\s+"
      if ($parts.Count -lt 2) { continue }
      $lon = 0.0; $lat = 0.0
      # .poly vertex lines are "lon lat" (Geofabrik convention).
      if (-not [double]::TryParse($parts[0], [ref]$lon)) { continue }
      if (-not [double]::TryParse($parts[1], [ref]$lat)) { continue }
      if ([Math]::Abs($lat) -gt 90 -or [Math]::Abs($lon) -gt 180) { continue }
      if ($lat -lt $minLat) { $minLat = $lat }; if ($lat -gt $maxLat) { $maxLat = $lat }
      if ($lon -lt $minLon) { $minLon = $lon }; if ($lon -gt $maxLon) { $maxLon = $lon }
      $n++
    }
    if ($n -eq 0) { return $null }
    $bbox = "$minLat,$minLon,$maxLat,$maxLon"
    $bs = "official Geofabrik $($unit.slug).poly ($polyUrl), south/west/north/east = min/max of $n polygon vertices"
    return @{ bbox = $bbox; bboxSource = $bs; fromPoly = $true }
  } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
}
function Update-ManifestAtomic([string]$Path, [string]$Slug, [hashtable]$Fields) {
  $raw = Get-Content -LiteralPath $Path -Raw
  $json = $raw | ConvertFrom-Json
  $found = $false
  foreach ($m in $json.macros) { foreach ($u in $m.units) {
    if ($u.slug -eq $Slug) {
      foreach ($k in $Fields.Keys) {
        $u | Add-Member -NotePropertyName $k -NotePropertyValue $Fields[$k] -Force
      }
      $found = $true
    }
  } }
  if (-not $found) { throw "slug '$Slug' not in $Path" }
  $tmp = "${Path}.tmp.${PID}"
  $json | ConvertTo-Json -Depth 20 -Compress | Set-Content -LiteralPath $tmp -Encoding UTF8
  # Validate before swap so a partial batch cannot corrupt the manifest.
  $null = Get-Content -LiteralPath $tmp -Raw | ConvertFrom-Json
  Move-Item -LiteralPath $tmp -Destination $Path -Force
}

# --- guards (staging-only, never production) ---
if ($BatchSize -le 0) { Fail "BatchSize must be > 0" }
if ($StagingDb -match "(?i)prod") { Fail "refusing production D1 database '$StagingDb' (staging-only pipeline)" }
if ($StagingWorker -match "(?i)prod\.|/prod|production") { Fail "refusing production worker '$StagingWorker' (staging-only pipeline)" }
if (-not (Test-Path -LiteralPath $ManifestPath)) { Fail "missing $ManifestPath" }
if (-not (Test-Path -LiteralPath "tool/worldwide_process.ps1")) { Fail "missing tool/worldwide_process.ps1" }
if (-not (Test-Path -LiteralPath "tool/worldwide_query_source.ps1")) { Fail "missing tool/worldwide_query_source.ps1" }
if (-not (Test-Path -LiteralPath "tool/pbf_extract/extract.js")) { Fail "missing bounded-memory extractor tool/pbf_extract/extract.js" }
$drv = (Get-Location).Drive.Name
$freeGB = (Get-PSDrive -Name $drv).Free / 1GB
if ($freeGB -lt 15) { Fail "disk headroom < 15 GB -- free space before batch" }

$manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
$ordered = @()
foreach ($m in ($manifest.macros | Sort-Object macro)) { foreach ($u in $m.units) { $ordered += $u } }
$completedBefore = @($ordered | Where-Object { Is-Complete $_ }).Count
$batchNumber = [int]([Math]::Floor($completedBefore / $BatchSize)) + 1
$queued = @($ordered | Where-Object { -not (Is-Complete $_) })
$selected = @($queued | Select-Object -First $BatchSize)

Step "batch ${batchNumber}: $($selected.Count) units (BatchSize=$BatchSize, completedBefore=$completedBefore)"
$selected | ForEach-Object { Write-Host ("  queue: {0} <{1}>" -f $_.slug, $_.source) }

$ok = @(); $failed = @(); $skipped = @()
$rows = @{}; $apiStatus = @{}; $r2Status = @{}
$peakUsedGB = 0.0
function Disk-UsedGB() {
  try {
    $w = Get-Item -LiteralPath $WorkDir -ErrorAction SilentlyContinue
    if ($null -eq $w) { return 0.0 }
    $b = (Get-ChildItem -LiteralPath $WorkDir -Recurse -File -ErrorAction SilentlyContinue | Measure-Object Length -Sum).Sum
    if ($null -eq $b) { return 0.0 }
    return $b / 1GB
  } catch { return 0.0 }
}
$globalAbortPatterns = @("not recognized", "auth", "D1.*FAIL", "disk headroom", "missing tool",
  "missing bounded-memory", "production", "MAX_SPAN", "refusing non-staging")

foreach ($u in $selected) {
  $slug = $u.slug
  $srcUrl = "$($u.source)"
  if ([string]::IsNullOrWhiteSpace($srcUrl) -or $srcUrl.StartsWith("TBD") -or $srcUrl -notmatch "\.osm\.pbf$") {
    $skipped += $slug
    Write-Host "SKIP $slug : no downloadable PBF source (recorded unavailable-no-source, not marked complete)"
    continue
  }
  $rb = Resolve-Bbox $u
  if ($null -eq $rb) {
    $skipped += $slug
    Write-Host "SKIP $slug : bbox not in manifest and no authoritative .poly resolvable (no invented bbox; not marked complete)"
    continue
  }
  $bbox = $rb.bbox
  Step "unit $slug (bbox=$bbox)"
  $log = Join-Path $WorkDir ("batch-" + $batchNumber + "-" + $slug + ".log")
  New-Item -ItemType Directory -Path $WorkDir -Force | Out-Null
  $args = @("-Slug", $slug, "-RegionLabel", $slug, "-Bbox", $bbox,
    "-StagingDb", $StagingDb, "-StagingWorker", $StagingWorker,
    "-BundleBase", $BundleBase, "-WorkDir", $WorkDir, "-D1Chunk", "$D1Chunk",
    "-QueryMaxTileDeg", "$QueryMaxTileDeg",
    "-QueryPrimaryEndpoints", $QueryPrimaryEndpoints,
    "-QueryFallbackEndpoints", $QueryFallbackEndpoints)
  if ($SkipQuerySource) { $args += "-SkipQuerySource" }
  if ($ForcePbfSource) { $args += "-ForcePbfSource" }
  if ($DriveArchiveDir -ne "") { $args += @("-DriveArchiveDir", $DriveArchiveDir) }
  else { $args += "-SkipDriveArchive" }
  $code = 0
  try {
    # Native stderr (extractor summary, curl warnings) is audit trail, not
    # failure: scope Continue so PS 5.1 does not promote 2>&1 lines to a
    # terminating NativeCommandError under the script-wide Stop preference.
    # The unit verdict comes from the child exit code only.
    $prevEAP = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
      & powershell -ExecutionPolicy Bypass -File "tool/worldwide_process.ps1" @args 2>&1 | Tee-Object -FilePath $log
      $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $prevEAP }
  } catch { $code = 1; $_ | Out-File -Append -LiteralPath $log }
  $used = Disk-UsedGB
  if ($used -gt $peakUsedGB) { $peakUsedGB = $used }
  $logText = ""
  try { $logText = Get-Content -LiteralPath $log -Raw } catch { $logText = "" }
  $isGlobal = $false
  foreach ($p in $globalAbortPatterns) {
    if ($logText -match $p -and $code -ne 0) {
      # Per-unit checksum/extract/API-empty failures are NOT global; only
      # tool/auth/disk/prod guards abort the whole batch.
      if ($logText -match "checksum mismatch|has no records|returned 0 points|byte mismatch|malformed") { continue }
      $isGlobal = $true; break
    }
  }
  if ($code -eq 0) {
    try {
      $nd = Join-Path "build/services" ($slug + ".ndjson")
      $recCount = ((Get-Content -LiteralPath $nd).Count - 1)
      $apiBbox = ""; $apiMode = ""; $anchor = ""
      if ($logText -match "verification bbox: (\S+) \(mode=([^,]+), anchor=([^,\)]*)") {
        $apiBbox = $Matches[1]; $apiMode = $Matches[2]; $anchor = $Matches[3]
      }
      $selPath = Join-Path (Join-Path $WorkDir $slug) "source-selection.json"
      $selMethod = "geofabrik-pbf"; $selEndpoint = $srcUrl; $selLevel = 99; $selReason = ""
      $selArtifact = ""; $selTiles = 0; $selOk = 0
      try {
        if (Test-Path -LiteralPath $selPath) {
          $selJson = Get-Content -LiteralPath $selPath -Raw | ConvertFrom-Json
          $selMethod = "$($selJson.selectedSourceMethod)"
          $selEndpoint = "$($selJson.endpoint)"
          $selLevel = [int]$selJson.fallbackLevel
          $selReason = "$($selJson.fallbackReason)"
          $selArtifact = "$($selJson.artifactSha256)"
          $selTiles = [int]$selJson.tileCount
          $selOk = [int]$selJson.successfulTiles
        }
      } catch { Write-Warning "source-selection unreadable for $slug ($($_.Exception.Message)); recording PBF defaults" }
      $md = ""; $mdUrl = ($srcUrl + ".md5"); $mdTmp = Join-Path ([IO.Path]::GetTempPath()) ("md-" + $slug + ".md5")
      if ($selMethod -eq "overpass-tile-query") {
        # Query-sourced: never fabricate an MD5. Checksum stays null; the
        # SHA-256/query provenance lives in source-selection.json + the
        # per-unit query provenance file.
        $md = $null
      } else {
      try {
        Save-UrlRobustBatch -Url $mdUrl -OutFile $mdTmp
        $md = ((Get-Content -LiteralPath $mdTmp -Raw) -split "\s+")[0].ToLower()
      } finally { Remove-Item -LiteralPath $mdTmp -Force -ErrorAction SilentlyContinue }
      }
      $fields = @{
        sourceDate = (Get-Date -Format "yyyy-MM-dd"); checksum = $md
        sourceMethod = $selMethod; sourceEndpoint = $selEndpoint
        fallbackLevel = $selLevel; fallbackReason = $selReason
        importedRowCount = $recCount; bundleCount = 1
        bundleUrls = @($BundleBase.TrimEnd("/") + "/" + $slug + ".ndjson")
        d1ImportStatus = "staging-imported"; validationStatus = "passed"
        apiVerifyBbox = $apiBbox; apiVerifyMode = $apiMode
      }
      if ($selMethod -eq "overpass-tile-query") {
        $fields["queryArtifactSha256"] = $selArtifact
        $fields["queryTileCount"] = $selTiles
        $fields["querySuccessfulTiles"] = $selOk
      }
      if ($anchor.Trim() -ne "") { $fields["apiVerifyAnchor"] = $anchor }
      if ($rb.fromPoly) { $fields["bbox"] = $bbox; $fields["bboxSource"] = $rb.bboxSource }
      Update-ManifestAtomic -Path $ManifestPath -Slug $slug -Fields $fields
      # Post-validation cleanup bound: PBF + elements gone, NDJSON/SQL stay.
      $pbf = Join-Path (Join-Path $WorkDir $slug) ($slug + "-latest.osm.pbf")
      $el = Join-Path (Join-Path $WorkDir $slug) ($slug + "-elements.json")
      foreach ($f in @($pbf, $el)) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force } }
      $ok += $slug; $rows[$slug] = $recCount
      $apiStatus[$slug] = "$apiMode $apiBbox"
      $r2Status[$slug] = "R2 --remote + HTTP bytes + parser/count/ODbL passed"
      Write-Host "OK $slug : $recCount rows, source=$selMethod (level $selLevel), api=$apiMode, manifest updated atomically"
    } catch {
      $failed += $slug
      Write-Warning "FAIL $slug during provenance/manifest update ($($_.Exception.Message)); NOT marked complete"
    }
  } else {
    $failed += $slug
    # Fail-closed: manifest untouched for this unit (no completion fields).
    Write-Warning "FAIL $slug (exit=$code, log=$log); NOT marked complete"
    if ($isGlobal) { Fail "aborting batch ${batchNumber}: global infrastructure/pipeline failure at unit $slug (see $log)" }
  }
}

$elapsed = (Get-Date) - $t0
$manifest2 = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
$ordered2 = @()
foreach ($m in ($manifest2.macros | Sort-Object macro)) { foreach ($u in $m.units) { $ordered2 += $u } }
$remaining = @($ordered2 | Where-Object { -not (Is-Complete $_) })
$nextSlug = ""
if ($remaining.Count -gt 0) { $nextSlug = $remaining[0].slug }

Step "batch $batchNumber complete"
Write-Host "batch: $batchNumber"
Write-Host ("selected (" + $selected.Count + "): " + (($selected | ForEach-Object { $_.slug }) -join ", "))
Write-Host ("successful (" + $ok.Count + "): " + ($ok -join ", "))
Write-Host ("failed (" + $failed.Count + "): " + ($failed -join ", "))
Write-Host ("skipped (" + $skipped.Count + "): " + ($skipped -join ", "))
foreach ($s in $ok) { Write-Host ("  rows[${s}] = " + $rows[$s]) }
foreach ($s in $ok) { Write-Host ("  api[${s}] = " + $apiStatus[$s]) }
foreach ($s in $ok) { Write-Host ("  r2/http/parser/odbl[${s}] = " + $r2Status[$s]) }
Write-Host ("elapsed: {0:N1} min" -f $elapsed.TotalMinutes)
Write-Host ("peak workspace usage: {0:N2} GB (WorkDir=${WorkDir})" -f $peakUsedGB)
Write-Host ("remaining queued: " + $remaining.Count)
Write-Host ("next queued slug: " + $nextSlug)
