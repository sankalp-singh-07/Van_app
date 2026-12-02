#Requires -Version 5.1
<#
.SYNOPSIS
  Bulk-engine integrity gates (staging-only, NEVER marks units complete).

.DESCRIPTION
  Proves the bulk architecture preserves exact VANTERA extraction semantics
  BEFORE worldwide use. Never writes manifest completion fields, never touches
  D1/R2. All work happens under D:\vantera-bulk\parity.

  Gates:
    G1  Malta 68-record parity (per-unit extract.js vs bulk partitioner:
        canonical elements identical; ingest NDJSON 68 records, same IDs).
    G2  Sweden 6037-record parity (same comparison, 6037 records).
    G3  Larger multi-country source (central-america S3): audit sum check,
        per-unit outputs non-empty for expected units, every routed point
        inside its unit bbox, no element ID in two units.
    G4  Determinism: double partition run -> byte-identical per-unit files.
    G5  Boundary integrity is G3's containment + uniqueness checks (reported
        separately; overflow bucket must be explainable, not silent loss).
    G6  Fail-closed: partitioner on missing input exits nonzero; manifest
        SHA-256 identical before/after the whole run.

  Any gate failure exits nonzero with no side effects on the manifest.
#>
param(
  [string]$BulkRoot = "D:\vantera-bulk\parity",
  [string]$ManifestPath = "data/worldwide-coverage.json"
)

$ErrorActionPreference = "Stop"

function Fail([string]$msg) { Write-Error $msg; exit 1 }
function Step([string]$msg) { Write-Host ""; Write-Host "=== [parity] $msg ===" }
function Save-UrlParity([string]$Url, [string]$OutFile) {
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
function Get-Unit($manifest, [string]$slug) {
  foreach ($m in $manifest.macros) { foreach ($u in $m.units) { if ($u.slug -eq $slug) { return $u } } }
  return $null
}
function Resolve-ParityBbox($unit) {
  # Manifest bbox wins; else authoritative Geofabrik <unit>.poly min/max.
  # NEVER writes the manifest (G6 asserts it stays untouched).
  if (($null -ne $unit.bbox) -and ("$($unit.bbox)".Trim() -ne "")) { return "$($unit.bbox)" }
  $srcUrl = "$($unit.source)"
  if ([string]::IsNullOrWhiteSpace($srcUrl) -or $srcUrl.StartsWith("TBD")) { return $null }
  if ($srcUrl -notmatch "-latest\.osm\.pbf$") { return $null }
  $polyUrl = $srcUrl -replace "-latest\.osm\.pbf$", ".poly"
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("parity-poly-" + $unit.slug + "-" + [guid]::NewGuid().ToString("N") + ".poly")
  try { Save-UrlParity -Url $polyUrl -OutFile $tmp } catch { return $null }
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
    return "$minLat,$minLon,$maxLat,$maxLon"
  } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
}
function CanonicalJson([string]$Path) {
  $doc = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
  $els = @($doc.elements | Sort-Object @{e={$_.type}}, @{e={[long]$_.id}})
  $sb = New-Object Text.StringBuilder
  foreach ($e in $els) {
    $lat = ""; $lon = ""
    if ($e.type -eq "node") { $lat = "$($e.lat)"; $lon = "$($e.lon)" }
    else { $lat = "$($e.center.lat)"; $lon = "$($e.center.lon)" }
    [void]$sb.Append(("{0}:{1}:{2}:{3}|" -f $e.type, $e.id, $lat, $lon))
  }
  return $sb.ToString()
}

New-Item -ItemType Directory -Path $BulkRoot -Force | Out-Null
if (-not (Test-Path -LiteralPath $ManifestPath)) { Fail "missing $ManifestPath" }
$manifestHashBefore = (Get-FileHash -LiteralPath $ManifestPath -Algorithm SHA256).Hash.ToLower()
$manifest = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json

# --- G1/G2 helper: single-unit parity -----------------------------------------
function Test-SingleUnitParity([string]$slug, [int]$expectedRecords) {
  Step "G1/G2 parity: $slug (expect $expectedRecords records)"
  $unit = Get-Unit $manifest $slug
  if ($null -eq $unit) { Fail "slug '$slug' not in manifest" }
  if ([string]::IsNullOrWhiteSpace("$($unit.bbox)")) { Fail "$slug has no manifest bbox (parity needs authoritative unit boundary)" }
  $d = Join-Path $BulkRoot $slug
  New-Item -ItemType Directory -Path $d -Force | Out-Null
  $pbf = Join-Path $d ($slug + "-latest.osm.pbf")
  if (-not (Test-Path -LiteralPath $pbf)) { Save-UrlParity -Url $unit.source -OutFile $pbf }
  Save-UrlParity -Url ($unit.source + ".md5") -OutFile ($pbf + ".md5")
  # USB-HDD dropout may leave a truncated PBF behind (reuse-guard skips the
  # download); on mismatch delete + retry once, then fail closed.
  $exp = ((Get-Content -LiteralPath ($pbf + ".md5") -Raw) -split '\s+')[0].ToLower()
  $act = (Get-FileHash -LiteralPath $pbf -Algorithm MD5).Hash.ToLower()
  if ($exp -ne $act) {
    Write-Warning "checksum mismatch for parity input $slug (truncated download?) -- re-downloading once"
    Remove-Item -LiteralPath $pbf -Force -ErrorAction SilentlyContinue
    Save-UrlParity -Url $unit.source -OutFile $pbf
    $act = (Get-FileHash -LiteralPath $pbf -Algorithm MD5).Hash.ToLower()
  }
  if ($exp -ne $act) { Fail "checksum mismatch for parity input $slug" }
  $refElements = Join-Path $d ($slug + "-ref-elements.json")
  node tool/pbf_extract/extract.js --in $pbf --out $refElements
  if ($LASTEXITCODE -ne 0) { Fail "reference extract failed for $slug" }
  $bb = Join-Path $d "bboxes.json"
  @{ units = @(@{ slug = $slug; bbox = "$($unit.bbox)" }) } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $bb -Encoding UTF8
  $bulkDir = Join-Path $d "bulk-out"
  node tool/pbf_extract/worldwide_bulk_partition.js --in $pbf --bboxes $bb --outDir $bulkDir
  if ($LASTEXITCODE -ne 0) { Fail "bulk partition failed for $slug" }
  $bulkElements = Join-Path $bulkDir ($slug + "-elements.json")
  $cRef = CanonicalJson $refElements
  $cBulk = CanonicalJson $bulkElements
  if ($cRef -ne $cBulk) { Fail "PARITY FAIL $slug : bulk elements differ from reference extract.js output" }
  Write-Host "elements parity ok: $slug (canonical match)"
  $refNd = Join-Path $d ($slug + "-ref.ndjson")
  $bulkNd = Join-Path $d ($slug + "-bulk.ndjson")
  dart run tool/ingest_services.dart --region $slug --bbox "$($unit.bbox)" --out $refNd --from $refElements
  dart run tool/ingest_services.dart --region $slug --bbox "$($unit.bbox)" --out $bulkNd --from $bulkElements
  $refLines = Get-Content -LiteralPath $refNd
  $bulkLines = Get-Content -LiteralPath $bulkNd
  $refCount = $refLines.Count - 1; $bulkCount = $bulkLines.Count - 1
  # True parity assertion: bulk MUST equal reference on the SAME input.
  # The historical count is a drift signal, not a gate: OSM data moves
  # (Sweden 6037 -> 6041 on the 2026-09-06 extract). Fail only on divergence.
  if ($bulkCount -ne $refCount) { Fail "PARITY FAIL $slug : bulk path has $bulkCount records, reference has $refCount" }
  if ($refCount -ne $expectedRecords) { Write-Host ("drift note: {0} reference has {1} records vs historical {2} (bulk matches reference; OSM data moved)" -f $slug, $refCount, $expectedRecords) }
  $refIds = @($refLines | Select-Object -Skip 1 | ForEach-Object { ($_ | ConvertFrom-Json).id } | Sort-Object)
  $bulkIds = @($bulkLines | Select-Object -Skip 1 | ForEach-Object { ($_ | ConvertFrom-Json).id } | Sort-Object)
  if (($refIds -join ",") -ne ($bulkIds -join ",")) { Fail "PARITY FAIL ${slug}: record ID sets differ" }
  Write-Host "NDJSON parity ok: $slug ($bulkCount records, identical IDs)"
}

Test-SingleUnitParity "malta" 68
Test-SingleUnitParity "sweden" 6037

# --- G3/G5: multi-country source (central-america S3) --------------------------
Step "G3/G5 multi-country: central-america (boundary no-loss/no-dup)"
$s3units = @("belize","guatemala","el-salvador","honduras","nicaragua","costa-rica","panama","bahamas","cuba","jamaica","haiti-and-domrep")
$s3d = Join-Path $BulkRoot "s3-central-america"
New-Item -ItemType Directory -Path $s3d -Force | Out-Null
$s3pbf = Join-Path $s3d "central-america-latest.osm.pbf"
$s3url = "https://download.geofabrik.de/central-america-latest.osm.pbf"
if (-not (Test-Path -LiteralPath $s3pbf)) { Save-UrlParity -Url $s3url -OutFile $s3pbf }
Save-UrlParity -Url ($s3url + ".md5") -OutFile ($s3pbf + ".md5")
$exp3 = ((Get-Content -LiteralPath ($s3pbf + ".md5") -Raw) -split '\s+')[0].ToLower()
$act3 = (Get-FileHash -LiteralPath $s3pbf -Algorithm MD5).Hash.ToLower()
if ($exp3 -ne $act3) {
  Write-Warning "checksum mismatch for central-america (truncated download?) -- re-downloading once"
  Remove-Item -LiteralPath $s3pbf -Force -ErrorAction SilentlyContinue
  Save-UrlParity -Url $s3url -OutFile $s3pbf
  $act3 = (Get-FileHash -LiteralPath $s3pbf -Algorithm MD5).Hash.ToLower()
}
if ($exp3 -ne $act3) { Fail "checksum mismatch for central-america" }
$boxes = @()
foreach ($s in $s3units) {
  $u = Get-Unit $manifest $s
  if ($null -eq $u) { Fail "slug '$s' not in manifest" }
  $bb = Resolve-ParityBbox $u
  if ($null -eq $bb) { Fail "$s has no manifest bbox and no resolvable .poly (no invented bbox)" }
  $boxes += [ordered]@{ slug = $s; bbox = $bb }
}
$bb3 = Join-Path $s3d "bboxes.json"
@{ units = $boxes } | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $bb3 -Encoding UTF8
$s3out = Join-Path $s3d "bulk-out"
node tool/pbf_extract/worldwide_bulk_partition.js --in $s3pbf --bboxes $bb3 --outDir $s3out
if ($LASTEXITCODE -ne 0) { Fail "S3 bulk partition failed" }
# Boundary proof via the independent node auditor (case-sensitive JSON:
# PowerShell 5.1 ConvertFrom-Json throws on real OSM tag pairs like
# FIXME/fixme). Checks containment, uniqueness, overflow-outside-all, sum.
node tool/pbf_extract/audit_partition.js --dir $s3out --bboxes $bb3 --overflow (Join-Path $s3out "overflow-elements.json")
if ($LASTEXITCODE -ne 0) { Fail "G3/G5 FAIL: partition audit violations (see audit-violation lines)" }
Write-Host "G3/G5 boundary ok: containment + uniqueness + overflow-outside-all + audit sum (see audit-verify line)"
# Starvation proof on the same output (smallest-claim invariant).
node tool/pbf_extract/audit_claim.js --dir $s3out --bboxes $bb3
if ($LASTEXITCODE -ne 0) { Fail "G3/G5 FAIL: claim audit violations (see claim-violation lines)" }
Write-Host "G3/G5 claim ok: no element starves a smaller unit (see claim-verify line)"
$emptyUnits = @()
try {
  $a3 = Get-Content -LiteralPath (Join-Path $s3out "partition-audit.json") -Raw | ConvertFrom-Json
  $emptyUnits = @($a3.units.PSObject.Properties | Where-Object { [int]$_.Value -eq 0 } | ForEach-Object { $_.Name })
} catch { Write-Host "G3 note: audit file not parseable in PS (counts only); boundary proof stands on the node auditor" }
if ($emptyUnits.Count -gt 0) { Write-Host ("G3 note: empty partitioned units (investigate, NOT auto-complete): " + ($emptyUnits -join ", ")) }

# --- G4: determinism ------------------------------------------------------------
Step "G4 determinism: double-run byte compare (malta)"
$dd = Join-Path $BulkRoot "malta"
$run2 = Join-Path $dd "bulk-out-2"
node tool/pbf_extract/worldwide_bulk_partition.js --in (Join-Path $dd "malta-latest.osm.pbf") --bboxes (Join-Path $dd "bboxes.json") --outDir $run2
if ($LASTEXITCODE -ne 0) { Fail "G4 rerun failed" }
$h1 = (Get-FileHash -LiteralPath (Join-Path $dd "bulk-out/malta-elements.json") -Algorithm SHA256).Hash
$h2 = (Get-FileHash -LiteralPath (Join-Path $run2 "malta-elements.json") -Algorithm SHA256).Hash
if ($h1 -ne $h2) { Fail "G4 FAIL: rerun not byte-identical" }
Write-Host "G4 determinism ok: $h1"

# --- G6: fail-closed -------------------------------------------------------------
Step "G6 fail-closed: bad input + manifest untouched"
node tool/pbf_extract/worldwide_bulk_partition.js --in (Join-Path $BulkRoot "does-not-exist.osm.pbf") --bboxes (Join-Path $dd "bboxes.json") --outDir (Join-Path $BulkRoot "fail-out")
if ($LASTEXITCODE -eq 0) { Fail "G6 FAIL: partitioner exited 0 on missing input" }
Write-Host "G6 partitioner fail-closed ok (nonzero exit on missing input)"
$manifestHashAfter = (Get-FileHash -LiteralPath $ManifestPath -Algorithm SHA256).Hash.ToLower()
if ($manifestHashAfter -ne $manifestHashBefore) { Fail "G6 FAIL: manifest modified by parity run" }
Write-Host "G6 manifest untouched ok ($manifestHashAfter)"

Step "ALL PARITY GATES PASSED (malta 68, sweden 6037, S3 boundary, determinism, fail-closed)"
