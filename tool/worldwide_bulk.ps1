#Requires -Version 5.1
<#
.SYNOPSIS
  VANTERA worldwide BULK source runner (staging-only, HDD deadline strategy).

.DESCRIPTION
  Processes ONE large authoritative regional PBF staged on the dedicated HDD
  workspace (D:\vantera-bulk, TOSHIBA EXT) and routes candidates to multiple
  manifest units in a SINGLE streaming pass:

    bulk download (D:\) -> md5 verify -> resolve unit bboxes ->
    ONE partitioned extraction (tool/pbf_extract/worldwide_bulk_partition.js,
    keep() imported from extract.js, bounded memory) ->
    per-unit downstream via tool/worldwide_process.ps1 -UseBulkElements
    (steps 6-17 UNCHANGED: normalize -> D1 staging -> <=3deg API verify ->
    R2 --remote -> HTTP byte compare -> parser/count/ODbL -> provenance ->
    cleanup) -> atomic per-unit manifest updates.

  Per-unit independence: separate elements/NDJSON/SQL/R2 object/API
  check/provenance/cleanup/completion per slug. A failed unit is NEVER marked
  complete; global infra failure aborts the source. Completed units are
  skipped downstream (partition still audits them in the sum).

  Guards: staging-only, D:\ free >= 50 GB before download, projected-peak
  check, md5 fail-closed (bad file deleted). Old <=35 GB cap and
  continent-file ban do NOT apply here (HDD strategy, see
  docs/data/worldwide-bulk-plan.md). PBF-per-unit (worldwide_process.ps1)
  and Overpass (worldwide_query_source.ps1) remain as fallbacks untouched.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tool/worldwide_bulk.ps1 `
    -SourceName S3-central-america `
    -SourceUrl https://download.geofabrik.de/central-america-latest.osm.pbf `
    -Units belize,guatemala,el-salvador,honduras,nicaragua,costa-rica,panama,bahamas,cuba,jamaica,haiti-and-domrep `
    -StagingDb vantera-staging `
    -StagingWorker https://vantera-api-staging.faides-sankalp.workers.dev `
    -BundleBase https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1
#>
param(
  [Parameter(Mandatory = $true)][string]$SourceName,
  [Parameter(Mandatory = $true)][string]$SourceUrl,
  [Parameter(Mandatory = $true)][string[]]$Units,
  [Parameter(Mandatory = $true)][string]$StagingDb,
  [Parameter(Mandatory = $true)][string]$StagingWorker,
  [Parameter(Mandatory = $true)][string]$BundleBase,
  [string]$ManifestPath = "data/worldwide-coverage.json",
  [string]$BulkRoot = "D:\vantera-bulk",
  # Parallel-bulk isolation: per-source build dirs. Empty = derive from
  # BuildRoot. Defaults ("build", ...) reproduce the sequential layout exactly.
  [string]$BuildRoot = "build",
  [string]$WorkDir = "",
  [string]$ServicesDir = "",
  [string]$D1Dir = "",
  [string]$R2Dir = "",
  # Parallel-bulk R2 guard: skip the shared bucket manifest.json per unit (the
  # orchestrator merges + uploads it once). Sequential runs leave this off.
  [switch]$SkipR2ManifestUpload,
  # Parallel-bulk HDD gate: when set, the 2-pass PBF partition phase (the only
  # HDD/CPU-hot phase) waits for <PartitionTokensNeeded> of <PartitionTokensTotal>
  # file-atomic tokens in <PartitionTokenDir> first. Downloads happen BEFORE
  # (parallel, network-bound) and per-unit downstream AFTER (parallel, small
  # files); only partitions are throttled. 0 = disabled (sequential legacy).
  # Measured 2026-09-08: osm-read decodes ~1.3 MB/s single-thread (Sweden
  # 778 MB in 634 s, rss 284 MB), so partitions are CPU-bound; the pool exists
  # to cap concurrent cores/RAM, not because the HDD cannot take it.
  [string]$PartitionTokenDir = "",
  [int]$PartitionTokensNeeded = 0,
  [int]$PartitionTokensTotal = 3,
  # Contaminated-completion repair: slugs listed here run the full downstream
  # (steps 6-17 + atomic manifest overwrite) even when already complete.
  # Normal resume still skips complete units not on this list.
  [string[]]$ReprocessSlugs = @(),
  [int]$D1Chunk = 500,
  [switch]$KeepBulkSource
)

$ErrorActionPreference = "Stop"
$t0 = Get-Date
# `-Units a,b,c` via `powershell -File` arrives as one comma-joined string;
# accept both real arrays and joined strings.
$Units = @($Units | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })
$ReprocessSlugs = @($ReprocessSlugs | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })

function Fail([string]$msg) { Write-Error $msg; exit 1 }
function Step([string]$msg) { Write-Host ""; Write-Host "=== [bulk:$SourceName] $msg ===" }
function Is-Complete($u) {
  return ($u.d1ImportStatus -eq "staging-imported") -and ($u.validationStatus -eq "passed")
}
function Save-UrlRobustBulk([string]$Url, [string]$OutFile) {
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
function Resolve-BboxBulk($unit) {
  if (($null -ne $unit.bbox) -and ("$($unit.bbox)".Trim() -ne "")) {
    $src = "$($unit.bboxSource)"
    if ($src.Trim() -eq "") { $src = "manifest metadata" }
    return @{ bbox = "$($unit.bbox)"; bboxSource = $src; fromPoly = $false }
  }
  $srcUrl = "$($unit.source)"
  if ([string]::IsNullOrWhiteSpace($srcUrl) -or $srcUrl.StartsWith("TBD")) { return $null }
  if ($srcUrl -notmatch "-latest\.osm\.pbf$") { return $null }
  $polyUrl = $srcUrl -replace "-latest\.osm\.pbf$", ".poly"
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("poly-" + $unit.slug + "-" + [guid]::NewGuid().ToString("N") + ".poly")
  try {
    Save-UrlRobustBulk -Url $polyUrl -OutFile $tmp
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
function Parse-PolyRingsBulk([string]$Path) {
  # Geofabrik .poly: name line, then per-ring index line, "lon lat" vertices,
  # END per ring, final END. All rings inclusive (country polys have no
  # holes). Returns array of rings ([[lon,lat],...], >= 3 points each).
  $rings = @()
  $cur = $null
  $first = $true
  foreach ($line in (Get-Content -LiteralPath $Path)) {
    $t = $line.Trim()
    if ($t -eq "") { continue }
    if ($first) { $first = $false; continue }
    if ($t -eq "END") {
      if (($null -ne $cur) -and ($cur.Count -ge 3)) { $rings += ,@($cur) }
      $cur = $null
      continue
    }
    if ($t -match '^[+-]?\d+$') {
      if (($null -ne $cur) -and ($cur.Count -ge 3)) { $rings += ,@($cur) }
      $cur = @()
      continue
    }
    $parts = $t -split "\s+"
    if ($parts.Count -ge 2) {
      $lon = 0.0; $lat = 0.0
      if (([double]::TryParse($parts[0], [ref]$lon)) -and ([double]::TryParse($parts[1], [ref]$lat))) {
        if (([Math]::Abs($lat) -le 90) -and ([Math]::Abs($lon) -le 180)) {
          if ($null -eq $cur) { $cur = @() }
          $cur += ,@($lon, $lat)
        }
      }
    }
  }
  if (($null -ne $cur) -and ($cur.Count -ge 3)) { $rings += ,@($cur) }
  if ($rings.Count -eq 0) { return $null }
  # Comma-wrapped: a bare `return $rings` would UNROLL a single-ring result
  # into flat pairs for the caller (PowerShell enumerates collections).
  return ,$rings
}
function Resolve-RingsBulk($unit, [string]$bbox) {
  # Authoritative .poly rings first (exact extract boundary: antimeridian and
  # remote-territory safe). Fallback: the resolved-bbox rectangle as one ring.
  $srcUrl = "$($unit.source)"
  if ((-not [string]::IsNullOrWhiteSpace($srcUrl)) -and (-not $srcUrl.StartsWith("TBD")) -and ($srcUrl -match "-latest\.osm\.pbf$")) {
    $polyUrl = $srcUrl -replace "-latest\.osm\.pbf$", ".poly"
    $tmp = Join-Path ([IO.Path]::GetTempPath()) ("polyrings-" + $unit.slug + "-" + [guid]::NewGuid().ToString("N") + ".poly")
    try {
      Save-UrlRobustBulk -Url $polyUrl -OutFile $tmp
      $rings = Parse-PolyRingsBulk $tmp
      if ($null -ne $rings) { Write-Host "rings ok: $($unit.slug) ($($rings.Count) ring(s) from $polyUrl)"; return ,$rings }
      Write-Warning "rings unparseable for $($unit.slug) ($polyUrl); bbox-rectangle fallback"
    } catch { Write-Warning "rings unfetchable for $($unit.slug) ($polyUrl); bbox-rectangle fallback" }
    finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
  }
  $p = "$bbox".Split(',')
  $s = [double]$p[0]; $w = [double]$p[1]; $n = [double]$p[2]; $e = [double]$p[3]
  Write-Host "rings fallback: $($unit.slug) (bbox rectangle)"
  $rect = @(@($w, $s), @($e, $s), @($e, $n), @($w, $n))
  return ,@($rect)
}
function Update-ManifestAtomicBulk([string]$Path, [string]$Slug, [hashtable]$Fields) {
  # Cross-source file lock: concurrent bulk jobs serialize the
  # read-modify-write so no manifest update is lost. Lock = mkdir (atomic) +
  # holder PID; stale (>10 min) or dead-holder locks are broken. Updates stay
  # atomic (tmp + validate + rename) as before.
  $lockDir = Join-Path (Split-Path -Parent $Path) ".coverage-manifest.lock"
  if ([string]::IsNullOrWhiteSpace($lockDir)) { $lockDir = ".coverage-manifest.lock" }
  $deadline = (Get-Date).AddSeconds(600)
  while ($true) {
    try {
      New-Item -ItemType Directory -Path $lockDir -ErrorAction Stop | Out-Null
      Set-Content -LiteralPath (Join-Path $lockDir "pid") -Value "$PID" -Encoding Ascii -ErrorAction SilentlyContinue
      break
    } catch {
      if ((Get-Date) -ge $deadline) { throw "manifest lock timeout ($lockDir held > 600s)" }
      $holder = ""
      try { $holder = (Get-Content -LiteralPath (Join-Path $lockDir "pid") -ErrorAction Stop).Trim() } catch {}
      $ageMin = 9999.0
      try { $ageMin = ((Get-Date) - (Get-Item -LiteralPath $lockDir -ErrorAction Stop).LastWriteTime).TotalMinutes } catch {}
      $alive = $false
      if ($holder -match '^\d+$') { $alive = $null -ne (Get-Process -Id ([int]$holder) -ErrorAction SilentlyContinue) }
      if ((-not $alive) -or ($ageMin -gt 10)) {
        Remove-Item -Recurse -Force -LiteralPath $lockDir -ErrorAction SilentlyContinue
        continue
      }
      Start-Sleep -Milliseconds 500
    }
  }
  try {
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
  $null = Get-Content -LiteralPath $tmp -Raw | ConvertFrom-Json
  Move-Item -LiteralPath $tmp -Destination $Path -Force
  } finally {
    Remove-Item -Recurse -Force -LiteralPath $lockDir -ErrorAction SilentlyContinue
  }
}
function BulkDriveFreeGB([string]$BulkRootPath) {
  $root = [IO.Path]::GetPathRoot((Resolve-Path -LiteralPath $BulkRootPath).Path)
  $drv = $root.TrimEnd('\').TrimEnd(':')
  if ($drv -eq "") { $drv = (Get-Location).Drive.Name }
  return (Get-PSDrive -Name $drv).Free / 1GB
}
$partTokensHeld = @()
function Acquire-PartTokensBulk([string]$Dir, [int]$Need, [int]$Total) {
  if ($Need -le 0 -or [string]::IsNullOrWhiteSpace($Dir)) { return }
  New-Item -ItemType Directory -Path $Dir -Force | Out-Null
  $deadline = (Get-Date).AddHours(12)
  while ($script:partTokensHeld.Count -lt $Need) {
    for ($i = 1; $i -le $Total; $i++) {
      if ($script:partTokensHeld.Count -ge $Need) { break }
      $tok = Join-Path $Dir ("part-" + $i + ".tok")
      if ($script:partTokensHeld -contains $tok) { continue }
      try {
        New-Item -ItemType File -Path $tok -ErrorAction Stop | Out-Null
        Set-Content -LiteralPath $tok -Value "$PID" -Encoding Ascii -ErrorAction SilentlyContinue
        $script:partTokensHeld += $tok
      } catch {
        $holder = ""
        try { $holder = (Get-Content -LiteralPath $tok -ErrorAction Stop).Trim() } catch {}
        $alive = $false
        if ($holder -match '^\d+$') { $alive = $null -ne (Get-Process -Id ([int]$holder) -ErrorAction SilentlyContinue) }
        $ageH = 9999.0
        try { $ageH = ((Get-Date) - (Get-Item -LiteralPath $tok -ErrorAction Stop).LastWriteTime).TotalHours } catch {}
        if ((-not $alive) -or ($ageH -gt 12)) { Remove-Item -Force -LiteralPath $tok -ErrorAction SilentlyContinue }
      }
    }
    if ($script:partTokensHeld.Count -lt $Need) {
      if ((Get-Date) -ge $deadline) { throw "partition token wait timed out (12h)" }
      Start-Sleep -Seconds 10
    }
  }
}
function Release-PartTokensBulk() {
  foreach ($t in $script:partTokensHeld) { Remove-Item -Force -LiteralPath $t -ErrorAction SilentlyContinue }
  $script:partTokensHeld = @()
}

# --- guards (staging-only, never production) ---
if ($Units.Count -eq 0) { Fail "Units must be non-empty" }
if ($StagingDb -match "(?i)prod") { Fail "refusing production D1 database '$StagingDb' (staging-only pipeline)" }
if ($StagingWorker -match "(?i)prod\.|/prod|production") { Fail "refusing production worker '$StagingWorker' (staging-only pipeline)" }
if (-not (Test-Path -LiteralPath $ManifestPath)) { Fail "missing $ManifestPath" }
if (-not (Test-Path -LiteralPath "tool/worldwide_process.ps1")) { Fail "missing tool/worldwide_process.ps1" }
if (-not (Test-Path -LiteralPath "tool/pbf_extract/worldwide_bulk_partition.js")) { Fail "missing bulk partitioner tool/pbf_extract/worldwide_bulk_partition.js" }
New-Item -ItemType Directory -Path $BulkRoot -Force | Out-Null
if ([string]::IsNullOrWhiteSpace($WorkDir)) { $WorkDir = Join-Path $BuildRoot "worldwide" }
if ([string]::IsNullOrWhiteSpace($ServicesDir)) { $ServicesDir = Join-Path $BuildRoot "services" }
if ([string]::IsNullOrWhiteSpace($D1Dir)) { $D1Dir = Join-Path $BuildRoot "d1" }
if ([string]::IsNullOrWhiteSpace($R2Dir)) { $R2Dir = Join-Path $BuildRoot "r2" }
$srcDir = Join-Path $BulkRoot "sources"
$elDir = Join-Path $BulkRoot ("elements-" + $SourceName)
New-Item -ItemType Directory -Path $srcDir -Force | Out-Null
New-Item -ItemType Directory -Path $elDir -Force | Out-Null
New-Item -ItemType Directory -Path $WorkDir -Force | Out-Null
foreach ($d in @($ServicesDir, $D1Dir, $R2Dir)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
$freeGB = BulkDriveFreeGB $BulkRoot
Write-Host ("bulk workspace: {0} (free {1:N1} GB, need >= 50 GB)" -f $BulkRoot, $freeGB)
if ($freeGB -lt 50) { Fail "HDD headroom < 50 GB on bulk workspace -- free space before bulk download" }

# --- 1. download bulk source to HDD ---
Step "download $SourceUrl"
$srcFile = Join-Path $srcDir (($SourceUrl -split '/')[-1])
$srcMd5 = "$srcFile.md5"
if (-not (Test-Path -LiteralPath $srcFile)) {
  Save-UrlRobustBulk -Url $SourceUrl -OutFile $srcFile
} else { Write-Host "reuse existing $srcFile" }

# --- 2. verify checksum (fail closed, bad file deleted) ---
Step "verify checksum"
Save-UrlRobustBulk -Url "$SourceUrl.md5" -OutFile $srcMd5
$expected = ((Get-Content -LiteralPath $srcMd5 -Raw) -split '\s+')[0].ToLower()
$actual = (Get-FileHash -LiteralPath $srcFile -Algorithm MD5).Hash.ToLower()
if ($expected -ne $actual) {
  Remove-Item -LiteralPath $srcFile -Force -ErrorAction SilentlyContinue
  Fail "checksum mismatch for $SourceName (expected $expected, got $actual); bad file deleted"
}
Write-Host "checksum ok: $actual"
$srcGB = (Get-Item -LiteralPath $srcFile).Length / 1GB
Write-Host ("bulk PBF size: {0:N2} GB" -f $srcGB)
# Projected peak: staged source + ~2x transient (extract re-read is I/O, not
# disk; elements/NDJSON are small) + 10 GB margin. Never fill the HDD.
$freeGB = BulkDriveFreeGB $BulkRoot
$peakGB = $srcGB + 10
Write-Host ("bulk drive free: {0:N1} GB (projected peak {1:N1} GB)" -f $freeGB, $peakGB)
if ($freeGB -lt ($peakGB + 50)) { Fail "HDD headroom insufficient for projected peak -- free space" }

# --- 3. resolve unit polygons (authoritative .poly rings, bbox fallback) ----
# Bbox rectangles CANNOT route island archipelagos: antimeridian spans
# degenerate to full-longitude bands (kiribati/tuvalu -180..180) and
# multi-part .poly min/max covers ocean plus other units (australia lon 68,
# fiji all longitudes) — first-match then starves island units SILENTLY
# (audit sums still pass). Routing uses polygon rings instead: .poly rings
# when resolvable, the resolved-bbox rectangle otherwise. The manifest bbox
# backfill below is kept (API-verify tiles + records still use bboxes).
Step "resolve polygons for $($Units.Count) units"
$manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
$bboxList = @()
$bboxBySlug = @{}
$noSource = @()
foreach ($slug in $Units) {
  $unit = $null
  foreach ($m in $manifest.macros) { foreach ($u in $m.units) { if ($u.slug -eq $slug) { $unit = $u } } }
  if ($null -eq $unit) { Fail "slug '$slug' not in $ManifestPath" }
  if (Is-Complete $unit) {
    Write-Host "note: $slug already complete -- still partitioned for audit, skipped downstream"
  }
  if ([string]::IsNullOrWhiteSpace("$($unit.source)") -or "$($unit.source)".StartsWith("TBD")) {
    $noSource += $slug
    Write-Host "SKIP $slug : TBD source (recorded unavailable-no-source, not marked complete)"
    continue
  }
  $rb = Resolve-BboxBulk $unit
  if ($null -eq $rb) {
    $noSource += $slug
    Write-Host "SKIP $slug : bbox not in manifest and no authoritative .poly resolvable (not marked complete)"
    continue
  }
  $rings = Resolve-RingsBulk $unit $rb.bbox
  if ($null -eq $rings) {
    $noSource += $slug
    Write-Host "SKIP $slug : no polygon rings resolvable (not marked complete)"
    continue
  }
  $bboxList += [pscustomobject]@{ slug = $slug; bbox = $rb.bbox; rings = $rings }
  $bboxBySlug[$slug] = $rb
  if ($rb.fromPoly) {
    try { Update-ManifestAtomicBulk -Path $ManifestPath -Slug $slug -Fields @{ bbox = $rb.bbox; bboxSource = $rb.bboxSource } } catch { Fail $_ }
  }
}
if ($bboxList.Count -eq 0) { Fail "no routable units for $SourceName (all skipped)" }
# Smallest-area-first order: true overlaps (shared borders) resolve
# deterministically; audit_claim.js proves no starvation.
$routed = @($bboxList | ForEach-Object {
  $p = "$($_.bbox)".Split(',')
  $dLat = [double]$p[2] - [double]$p[0]
  $dLon = [double]$p[3] - [double]$p[1]
  if ($dLon -lt 0) { $dLon += 360 }
  [pscustomobject]@{ slug = $_.slug; bbox = $_.bbox; rings = $_.rings; area = ($dLat * $dLon); order = $bboxList.IndexOf($_) }
} | Sort-Object @{ Expression = "area" }, @{ Expression = "order" })
$polyFile = Join-Path $elDir "polygons.json"
@{ units = @($routed | ForEach-Object { [ordered]@{ slug = $_.slug; bbox = $_.bbox; rings = $_.rings } }) } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $polyFile -Encoding UTF8
Write-Host ("routing order (smallest bbox first): " + (($routed | ForEach-Object { "{0}({1:N0})" -f $_.slug, $_.area }) -join " "))

# --- 4. ONE streaming partitioned extraction (HDD/CPU-hot: token-gated) -----
if ($PartitionTokensNeeded -gt 0) {
  Step "waiting for $PartitionTokensNeeded partition token(s)"
  Acquire-PartTokensBulk -Dir $PartitionTokenDir -Need $PartitionTokensNeeded -Total $PartitionTokensTotal
  Write-Host "holding $($partTokensHeld.Count) partition token(s)"
}
try {
Step "partitioned extraction (single pass over bulk source)"
$overflowFile = Join-Path $elDir "overflow-elements.json"
node tool/pbf_extract/worldwide_bulk_partition.js --in $srcFile --polygons $polyFile --outDir $elDir --overflow $overflowFile
if ($LASTEXITCODE -ne 0) { Fail "bulk partition failed for $SourceName (exit=$LASTEXITCODE); no unit marked complete" }
$audit = Get-Content -LiteralPath (Join-Path $elDir "partition-audit.json") -Raw | ConvertFrom-Json
$sum = 0; foreach ($p in $audit.units.PSObject.Properties) { $sum += [int]$p.Value }
$sum += [int]$audit.overflow
if ($sum -ne [int]$audit.total) { Fail "partition audit sum mismatch (sum=$sum total=$($audit.total)); failing closed" }
Write-Host ("partition audit ok: total={0} overflow={1} (sum check passed)" -f $audit.total, $audit.overflow)
# Independent boundary proof (node, case-sensitive JSON): containment per
# unit polygon, uniqueness across buckets, overflow provably outside all.
node tool/pbf_extract/audit_partition.js --dir $elDir --polygons $polyFile --overflow $overflowFile
if ($LASTEXITCODE -ne 0) { Fail "partition boundary audit failed for $SourceName; no unit marked complete" }
# Claim proof: every element inside its own polygon; no earlier unit's
# polygon should have claimed it (no starvation).
node tool/pbf_extract/audit_claim.js --dir $elDir --polygons $polyFile
if ($LASTEXITCODE -ne 0) { Fail "partition claim audit failed for $SourceName (misrouted/starved units); no unit marked complete" }
$bulkPartitionSha = (Get-FileHash -LiteralPath (Join-Path $elDir "partition-audit.json") -Algorithm SHA256).Hash.ToLower()
} finally {
  Release-PartTokensBulk
  Write-Host "partition tokens released"
}

# --- 5. per-unit downstream (steps 6-17 unchanged, fail-closed per unit) ---
$ok = @(); $failed = @(); $skipped = @($noSource)
$rows = @{}; $apiStatus = @{}
$globalAbortPatterns = @("not recognized", "auth", "D1.*FAIL", "disk headroom", "missing tool",
  "missing bounded-memory", "production", "MAX_SPAN", "refusing non-staging")
foreach ($entry in $routed) {
  $slug = $entry.slug
  $bbox = $entry.bbox
  $unitNow = $null
  $mNow = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
  foreach ($m in $mNow.macros) { foreach ($u in $m.units) { if ($u.slug -eq $slug) { $unitNow = $u } } }
  if (Is-Complete $unitNow) {
    if ($ReprocessSlugs -contains $slug) { Write-Host "REPROCESS $slug : complete but listed in -ReprocessSlugs (downstream re-runs, manifest overwritten)" }
    else { Write-Host "SKIP $slug : already complete"; continue }
  }
  $partFile = Join-Path $elDir ($slug + "-elements.json")
  if (-not (Test-Path -LiteralPath $partFile)) { $failed += $slug; Write-Warning "FAIL $slug : no partitioned elements (not marked complete)"; continue }
  Step "unit $slug (bbox=$bbox)"
  $log = Join-Path $WorkDir ("bulk-" + $SourceName + "-" + $slug + ".log")
  $args = @("-Slug", $slug, "-RegionLabel", $slug, "-Bbox", $bbox,
    "-StagingDb", $StagingDb, "-StagingWorker", $StagingWorker,
    "-BundleBase", $BundleBase, "-WorkDir", $WorkDir,
    "-ServicesDir", $ServicesDir, "-D1Dir", $D1Dir, "-R2Dir", $R2Dir,
    "-D1Chunk", "$D1Chunk",
    "-SkipDriveArchive", "-UseBulkElements", "-ElementsOverride", $partFile)
  if ($SkipR2ManifestUpload) { $args += "-SkipR2ManifestUpload" }
  $code = 0
  try {
    $prevEAP = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    try {
      & powershell -ExecutionPolicy Bypass -File "tool/worldwide_process.ps1" @args 2>&1 | Tee-Object -FilePath $log
      $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $prevEAP }
  } catch { $code = 1; $_ | Out-File -Append -LiteralPath $log }
  $logText = ""
  try { $logText = Get-Content -LiteralPath $log -Raw } catch { $logText = "" }
  $isGlobal = $false
  foreach ($p in $globalAbortPatterns) {
    if ($logText -match $p -and $code -ne 0) {
      if ($logText -match "checksum mismatch|has no records|returned 0 points|byte mismatch|malformed") { continue }
      $isGlobal = $true; break
    }
  }
  if ($code -eq 0) {
    try {
      $nd = Join-Path $ServicesDir ($slug + ".ndjson")
      $recCount = ((Get-Content -LiteralPath $nd).Count - 1)
      $apiBbox = ""; $apiMode = ""; $anchor = ""
      if ($logText -match "verification bbox: (\S+) \(mode=([^,]+), anchor=([^,\)]*)") {
        $apiBbox = $Matches[1]; $apiMode = $Matches[2]; $anchor = $Matches[3]
      }
      $fields = @{
        sourceDate = (Get-Date -Format "yyyy-MM-dd"); checksum = $actual
        bulkSource = $SourceUrl; bulkPartitionSha = $bulkPartitionSha
        importedRowCount = $recCount; bundleCount = 1
        bundleUrls = @($BundleBase.TrimEnd("/") + "/" + $slug + ".ndjson")
        d1ImportStatus = "staging-imported"; validationStatus = "passed"
        apiVerifyBbox = $apiBbox; apiVerifyMode = $apiMode
      }
      if ($anchor.Trim() -ne "") { $fields["apiVerifyAnchor"] = $anchor }
      Update-ManifestAtomicBulk -Path $ManifestPath -Slug $slug -Fields $fields
      if (Test-Path -LiteralPath $partFile) { Remove-Item -LiteralPath $partFile -Force }
      $ok += $slug; $rows[$slug] = $recCount
      $apiStatus[$slug] = "$apiMode $apiBbox"
      Write-Host "OK $slug : $recCount rows, api=$apiMode, manifest updated atomically"
    } catch {
      $failed += $slug
      Write-Warning "FAIL $slug during provenance/manifest update ($($_.Exception.Message)); NOT marked complete"
    }
  } else {
    $failed += $slug
    Write-Warning "FAIL $slug (exit=$code, log=$log); NOT marked complete"
    if ($isGlobal) { Fail "aborting source ${SourceName}: global infrastructure/pipeline failure at unit $slug (see $log)" }
  }
}

# --- 6. source retention + summary ---
if (-not $KeepBulkSource) {
  $stillNeeded = $false
  try {
    $mEnd = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
    foreach ($m in $mEnd.macros) { foreach ($u in $m.units) {
      if (($Units -contains $u.slug) -and (-not (Is-Complete $u))) { $stillNeeded = $true }
    } }
  } catch { $stillNeeded = $true }
  if (-not $stillNeeded) {
    Write-Host "all routed units complete -- removing bulk source $srcFile"
    Remove-Item -LiteralPath $srcFile -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $srcMd5 -Force -ErrorAction SilentlyContinue
  } else { Write-Host "units remain -- keeping bulk source for rerun" }
} else { Write-Host "keeping bulk source per -KeepBulkSource" }

$elapsed = (Get-Date) - $t0
$manifest2 = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
$remaining = @()
foreach ($m in ($manifest2.macros | Sort-Object macro)) { foreach ($u in $m.units) {
  if (-not (Is-Complete $u)) { $remaining += $u.slug }
} }
Step "source $SourceName complete"
Write-Host "source: $SourceName ($SourceUrl, md5=$actual)"
Write-Host ("successful (" + $ok.Count + "): " + ($ok -join ", "))
Write-Host ("failed (" + $failed.Count + "): " + ($failed -join ", "))
Write-Host ("skipped (" + $skipped.Count + "): " + ($skipped -join ", "))
foreach ($s in $ok) { Write-Host ("  rows[{0}] = {1}" -f $s, $rows[$s]) }
foreach ($s in $ok) { Write-Host ("  api[{0}] = {1}" -f $s, $apiStatus[$s]) }
Write-Host ("overflow elements: {0} (see {1})" -f $audit.overflow, $overflowFile)
Write-Host ("elapsed: {0:N1} min" -f $elapsed.TotalMinutes)
Write-Host ("bulk drive free now: {0:N1} GB" -f (BulkDriveFreeGB $BulkRoot))
Write-Host ("remaining queued worldwide: " + $remaining.Count)
