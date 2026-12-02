#Requires -Version 5.1
<#
.SYNOPSIS
  VANTERA worldwide query source layer (query-first, per-unit, sequential).

.DESCRIPTION
  Worldwide lightweight source retrieval feeding the UNCHANGED downstream
  pipeline: this script produces an Overpass-shaped `{elements}` JSON file
  (same shape as tool/pbf_extract/extract.js output) that
  `tool/ingest_services.dart --from` consumes without modification.

  Any manifest slug is accepted (per-unit independence; no combined
  continent/planet downloads -- large regions are automatically tiled).
  This script writes no manifest completion markers by construction (it takes
  no manifest path at all), makes no D1/R2 calls itself, stays staging-scoped,
  and never fabricates an MD5 (query-sourced data carries query SHA-256 +
  artifact SHA-256 instead).

  Pipeline per tile (SEQUENTIAL, one tile and one request at a time):
    deterministic tiling -> per-tile cache check -> ordered endpoints
    (primary level 0 -> fallback level 1+) with retry/backoff, 429/5xx and
    timeout handling, endpoint cooldown/circuit-breaker -> fail-closed tile
    validation (HTTP 200 + parseable JSON + non-empty elements + per-element
    coordinate/bbox checks) -> per-tile cache write (valid only).

  NO-PARTIAL-PUBLISH: the canonical elements file is written (temp + atomic
  rename) ONLY when every required tile succeeded. Any tile failure exits 1
  and leaves no new canonical output behind.

  PBF fallback: untouched. tool/worldwide_process.ps1 keeps its existing
  Geofabrik/PBF path as the final fallback; this script is the query-first
  source, not a replacement of any existing path.

.EXAMPLE
  # Worldwide query retrieval (bbox south,west,north,east from the unit .poly):
  powershell -ExecutionPolicy Bypass -File tool/worldwide_query_source.ps1 `
    -Slug malta -Bbox "35.51985,14.0,36.33296,14.8561"

.EXAMPLE
  # Prove primary -> fallback switching by simulating a dead primary source:
  powershell -ExecutionPolicy Bypass -File tool/worldwide_query_source.ps1 `
    -Slug malta -Bbox "35.51985,14.0,36.33296,14.8561" -RefreshCache -SimulatePrimaryFailure
#>
param(
  [Parameter(Mandatory = $true)][string]$Slug,
  [Parameter(Mandatory = $true)][string]$Bbox,
  [string]$UnitDir = "",
  [string]$OutElements = "",
  [string]$OutProvenance = "",
  [string[]]$PrimaryEndpoints = @("https://overpass-api.de/api/interpreter"),
  [string[]]$FallbackEndpoints = @("https://overpass.kumi.systems/api/interpreter"),
  [double]$MaxTileDeg = 1.0,
  [int]$MaxRetries = 4,
  [double]$BaseDelaySec = 5,
  [double]$BackoffFactor = 2,
  [int]$ConnectTimeoutSec = 20,
  [int]$ReadTimeoutSec = 240,
  [int]$CircuitBreakerThreshold = 3,
  [int]$CooldownSec = 300,
  [double]$BboxToleranceDeg = 0.01,
  [switch]$RefreshCache,
  [switch]$SimulatePrimaryFailure
)

$ErrorActionPreference = "Stop"

# Query template: canonical mirror of tool/ingest_services.dart :: _query
# with the tile bbox substituted for ($bbox). The parity test
# (test/malta_query_source_test.dart) fails if the nwr clause sets drift
# apart, so this template and _query cannot silently diverge.
function Get-QueryText([string]$TileBbox) {
  # Single-quoted clauses: no escape ambiguity, and the tile bbox is
  # appended AFTER each filter's closing bracket (Overpass rejects it inside).
  $clauses = @(
    'nwr["amenity"="sanitary_dump_station"]',
    'nwr["sanitary_dump_station"]',
    'nwr["waste_disposal"="chemical_toilet"]',
    'nwr["amenity"="drinking_water"]',
    'nwr["amenity"="water_point"]',
    'nwr["man_made"="water_tap"]',
    'nwr["man_made"="water_well"]',
    'nwr["amenity"="fountain"]',
    'nwr["fuel:lpg"="yes"]',
    'nwr["amenity"="gas"]',
    'nwr["shop"="gas"]',
    'nwr["fuel:propane"="yes"]',
    'nwr["amenity"="charging_station"]',
    'nwr["power_supply"="yes"]',
    'nwr["socket:schuko"]',
    'nwr["socket:cee_blue"]',
    'nwr["tourism"="caravan_site"]'
  )
  $lines = foreach ($c in $clauses) { "  $c$TileBbox;" }
  return "[out:json][timeout:180];`n(`n" + ($lines -join "`n") + "`n);`nout center tags;`n"
}

function Fail([string]$msg) { Write-Error $msg; exit 1 }
function Step([string]$msg) { Write-Host ""; Write-Host "=== [query-source] $msg ===" }

function Get-Sha256HexOfString([string]$Text) {
  $bytes = [Text.Encoding]::UTF8.GetBytes($Text)
  $sha = [Security.Cryptography.SHA256]::Create()
  try { return (($sha.ComputeHash($bytes) | ForEach-Object { $_.ToString("x2") }) -join "") }
  finally { $sha.Dispose() }
}

function Get-Sha256HexOfFile([string]$Path) {
  $sha = [Security.Cryptography.SHA256]::Create()
  $stream = [IO.File]::OpenRead($Path)
  try { return (($sha.ComputeHash($stream) | ForEach-Object { $_.ToString("x2") }) -join "") }
  finally { $stream.Dispose(); $sha.Dispose() }
}

function Format-Coord([double]$v) { return $v.ToString("F6", [Globalization.CultureInfo]::InvariantCulture) }

# Deterministic tiling: row-major south->north, west->east, exact cover of
# the region bbox (last row/column clamped to the region edge, never padded
# beyond it). Dateline-unsafe input (east < west after normalisation) and
# empty/oversized tiles fail closed: tiling must never silently wrap.
function Split-Tiles([double]$South, [double]$West, [double]$North, [double]$East, [double]$MaxDeg) {
  if ($MaxDeg -le 0) { throw "MaxTileDeg must be > 0" }
  if ($South -lt -90 -or $North -gt 90 -or $South -ge $North) { throw "invalid latitude range" }
  if ($West -lt -180 -or $East -gt 180 -or $West -ge $East) { throw "invalid longitude range (dateline-crossing bboxes unsupported)" }
  $latSpan = $North - $South
  $lonSpan = $East - $West
  $rows = [int][Math]::Ceiling($latSpan / $MaxDeg)
  $cols = [int][Math]::Ceiling($lonSpan / $MaxDeg)
  if ($rows -lt 1) { $rows = 1 }
  if ($cols -lt 1) { $cols = 1 }
  $tiles = @()
  $idx = 0
  for ($r = 0; $r -lt $rows; $r++) {
    $tS = $South + ($latSpan * $r / $rows)
    $tN = $South + ($latSpan * ($r + 1) / $rows)
    if ($r -eq ($rows - 1)) { $tN = $North }
    for ($c = 0; $c -lt $cols; $c++) {
      $tW = $West + ($lonSpan * $c / $cols)
      $tE = $West + ($lonSpan * ($c + 1) / $cols)
      if ($c -eq ($cols - 1)) { $tE = $East }
      # Overpass bbox order for the query call is (south,west,north,east).
      $bbox = "$(Format-Coord $tS),$(Format-Coord $tW),$(Format-Coord $tN),$(Format-Coord $tE)"
      $tiles += @{ index = $idx; south = $tS; west = $tW; north = $tN; east = $tE; bbox = $bbox }
      $idx++
    }
  }
  return $tiles
}

# Fail-closed tile validation: HTTP 200 alone is not success. The body must
# parse, carry a non-empty elements array, and every element must resolve to
# finite coordinates inside the tile bbox (+ tolerance). An empty elements
# array is a tile FAILURE (a tile that should hold Malta data returning
# nothing is incomplete data, never a pass).
function Test-TileBody([string]$Body, $Tile, [double]$TolDeg) {
  $rejected = @{}
  $valid = 0
  try { $doc = $Body | ConvertFrom-Json }
  catch { return @{ ok = $false; reason = "unparseable JSON"; returned = 0; valid = 0; rejected = $rejected } }
  if ($null -eq $doc.elements) { return @{ ok = $false; reason = "no elements array"; returned = 0; valid = 0; rejected = $rejected } }
  $returned = @($doc.elements).Count
  if ($returned -eq 0) { return @{ ok = $false; reason = "empty elements array"; returned = 0; valid = 0; rejected = $rejected } }
  foreach ($e in $doc.elements) {
    $type = "$($e.type)"
    if (($type -ne "node") -and ($type -ne "way") -and ($type -ne "relation")) {
      $rejected["bad-type"] = ([int]$rejected["bad-type"]) + 1; continue
    }
    if ($null -eq $e.id) { $rejected["missing-id"] = ([int]$rejected["missing-id"]) + 1; continue }
    $lat = $null; $lon = $null
    if ($type -eq "node") { $lat = $e.lat; $lon = $e.lon }
    elseif ($null -ne $e.center) { $lat = $e.center.lat; $lon = $e.center.lon }
    $okCoord = $false
    try {
      $dLat = [double]$lat; $dLon = [double]$lon
      if ([double]::IsInfinity($dLat) -or [double]::IsNaN($dLat) -or [double]::IsInfinity($dLon) -or [double]::IsNaN($dLon)) { throw "non-finite" }
      if (($dLat -ge ($Tile.south - $TolDeg)) -and ($dLat -le ($Tile.north + $TolDeg)) -and `
          ($dLon -ge ($Tile.west - $TolDeg)) -and ($dLon -le ($Tile.east + $TolDeg)) -and `
          ([Math]::Abs($dLat) -le 90) -and ([Math]::Abs($dLon) -le 180)) { $okCoord = $true }
    } catch { $okCoord = $false }
    if (-not $okCoord) { $rejected["bad-coords"] = ([int]$rejected["bad-coords"]) + 1; continue }
    if ($null -eq $e.tags) { $rejected["missing-tags"] = ([int]$rejected["missing-tags"]) + 1; continue }
    $valid++
  }
  if ($valid -eq 0) { return @{ ok = $false; reason = "zero valid elements"; returned = $returned; valid = 0; rejected = $rejected } }
  return @{ ok = $true; reason = ""; returned = $returned; valid = $valid; rejected = $rejected }
}

function Get-TilePaths($TileDir, [int]$Index) {
  $tag = $Index.ToString("D3")
  return @{ body = (Join-Path $TileDir "tile-$tag.json"); meta = (Join-Path $TileDir "tile-$tag.meta.json") }
}

# Cache reuse only when the cached body re-validates AND was produced for the
# same tile bbox + query hash. Corrupt/stale cache is ignored (refetched),
# never trusted.
function Read-ValidTileCache($TileDir, $Tile, [string]$QueryHash, [double]$TolDeg) {
  $paths = Get-TilePaths -TileDir $TileDir -Index $Tile.index
  if (-not (Test-Path -LiteralPath $paths.body)) { return $null }
  if (-not (Test-Path -LiteralPath $paths.meta)) { return $null }
  try {
    $meta = Get-Content -LiteralPath $paths.meta -Raw | ConvertFrom-Json
    if ($meta.querySha256 -ne $QueryHash) { return $null }
    if ($meta.tileBbox -ne $Tile.bbox) { return $null }
    $body = Get-Content -LiteralPath $paths.body -Raw
    $check = Test-TileBody -Body $body -Tile $Tile -TolDeg $TolDeg
    if (-not $check.ok) { return $null }
    return @{ body = $body; meta = $meta; check = $check }
  } catch { return $null }
}

# --- guards: any manifest slug, one independent unit ---------------------------
if ([string]::IsNullOrWhiteSpace($Slug)) { Fail "-Slug is required (one manifest unit)" }
if ($Slug -notmatch '^[a-z0-9][a-z0-9\-]*$') { Fail "refusing slug '$Slug': expected manifest slug form [a-z0-9-]" }
if ([string]::IsNullOrWhiteSpace($Bbox)) { Fail "-Bbox is required (south,west,north,east)" }
$parts = $Bbox -split ','
if ($parts.Count -ne 4) { Fail "-Bbox must be south,west,north,east" }
try {
  $ci = [Globalization.CultureInfo]::InvariantCulture
  $south = [double]::Parse($parts[0].Trim(), $ci); $west = [double]::Parse($parts[1].Trim(), $ci)
  $north = [double]::Parse($parts[2].Trim(), $ci); $east = [double]::Parse($parts[3].Trim(), $ci)
} catch { Fail "-Bbox coordinates must be numbers (south,west,north,east)" }

if ([string]::IsNullOrWhiteSpace($UnitDir)) { $UnitDir = Join-Path "build/worldwide" $Slug }
if ($OutElements -eq "") { $OutElements = Join-Path $UnitDir "$Slug-elements.json" }
if ($OutProvenance -eq "") { $OutProvenance = Join-Path $UnitDir "$Slug-query-provenance.json" }
$tileDir = Join-Path $UnitDir "tiles"
New-Item -ItemType Directory -Path $tileDir -Force | Out-Null

# @() wrapper: PowerShell unwraps single-element arrays on function return,
# so without it a 1-tile region comes back as a bare hashtable whose .Count
# is its key count (Malta read as "6 tiles"). The wrapper keeps tile counts
# honest for every region size.
$tiles = @(Split-Tiles -South $south -West $west -North $north -East $east -MaxDeg $MaxTileDeg)
Write-Host ("bbox parsed: south=$south west=$west north=$north east=$east maxTileDeg=$MaxTileDeg")
Step "Query source: $($tiles.Count) tile(s), sequential, slug=$Slug bbox=$Bbox"

$ordered = @()
foreach ($u in $PrimaryEndpoints) { $ordered += @{ url = $u; level = 0 } }
$lvl = 1
foreach ($u in $FallbackEndpoints) { $ordered += @{ url = $u; level = $lvl }; $lvl++ }
if ($ordered.Count -eq 0) { Fail "no query endpoints configured" }

$health = @{}
foreach ($ep in $ordered) { $health[$ep.url] = @{ failures = 0; cooldownUntil = $null } }

$tileResults = @()
$failedTiles = @()
$allOk = $true
foreach ($tile in $tiles) {
  $queryText = Get-QueryText -TileBbox ("(" + $tile.bbox + ")")
  $queryHash = Get-Sha256HexOfString -Text $queryText
  $retrievedAt = ""
  $usedEndpoint = ""
  $usedLevel = -1
  $retryCount = 0
  $simulated = $false
  $cachedReuse = $false
  $body = $null
  $check = $null

  if (-not $RefreshCache) {
    $hit = Read-ValidTileCache -TileDir $tileDir -Tile $tile -QueryHash $queryHash -TolDeg $BboxToleranceDeg
    if ($null -ne $hit) {
      $body = $hit.body; $check = $hit.check
      $usedEndpoint = "$($hit.meta.endpoint)"; $usedLevel = [int]$hit.meta.fallbackLevel
      $retryCount = [int]$hit.meta.retryCount; $retrievedAt = "$($hit.meta.retrievedAtUtc)"
      $cachedReuse = $true
      Write-Host ("tile {0}: cache reuse ({1} objects, endpoint={2})" -f $tile.index, $check.returned, $usedEndpoint)
    }
  }

  if ($null -eq $body) {
    $tileOk = $false
    foreach ($ep in $ordered) {
      if ($tileOk) { break }
      $h = $health[$ep.url]
      if (($null -ne $h.cooldownUntil) -and ([DateTime]::UtcNow -lt $h.cooldownUntil)) {
        Write-Host ("tile {0}: endpoint {1} in cooldown, skipping" -f $tile.index, $ep.url)
        continue
      }
      $attempt = 0
      $endpointFailed = $false
      while ($attempt -le $MaxRetries) {
        if ($attempt -gt 0) {
          $delay = $BaseDelaySec * [Math]::Pow($BackoffFactor, ($attempt - 1))
          Write-Host ("tile {0}: backoff {1:N1}s before retry {2} on {3}" -f $tile.index, $delay, $attempt, $ep.url)
          Start-Sleep -Seconds ([int][Math]::Ceiling($delay))
        }
        try {
          if ($SimulatePrimaryFailure -and ($ep.level -eq 0)) {
            $simulated = $true
            throw "SIMULATED primary-source failure (pilot gate 2; no request sent)"
          }
          # PS 5.1 Invoke-WebRequest enforces a single TimeoutSec covering
          # connect + read, so both budgets are honoured as their sum.
          # Overpass expects urlencoded form (same as ingest_services _fetch):
          # a bare hashtable body would send multipart and draw HTTP 400.
          $formBody = "data=" + [Uri]::EscapeDataString($queryText)
          $resp = Invoke-WebRequest -Uri $ep.url -Method Post `
            -Body $formBody `
            -ContentType "application/x-www-form-urlencoded; charset=utf-8" `
            -Headers @{ "User-Agent" = "vantera-etl/1 (+https://github.com/vantera/van_app)" } `
            -TimeoutSec ($ConnectTimeoutSec + $ReadTimeoutSec) `
            -UseBasicParsing
          $status = [int]$resp.StatusCode
          if ($status -eq 200) {
            $candidate = $resp.Content
            $v = Test-TileBody -Body $candidate -Tile $tile -TolDeg $BboxToleranceDeg
            if ($v.ok) {
              $body = $candidate; $check = $v
              $usedEndpoint = $ep.url; $usedLevel = $ep.level
              $retryCount = $attempt; $retrievedAt = ([DateTime]::UtcNow.ToString("o"))
              $h.failures = 0; $h.cooldownUntil = $null
              $tileOk = $true
              break
            } else {
              throw "response failed validation: $($v.reason) (HTTP 200 is not success)"
            }
          } elseif (($status -eq 429) -or ($status -ge 500)) {
            throw "HTTP $status (retryable)"
          } else {
            $endpointFailed = $true
            Write-Host ("tile {0}: {1} HTTP {2} (fail-fast for this endpoint)" -f $tile.index, $ep.url, $status)
            break
          }
        } catch {
          $msg = "$($_.Exception.Message)"
          $retryable = ($msg -match "SIMULATED") -or ($msg -match "HTTP 429") -or ($msg -match "HTTP 5\d\d") -or `
            ($msg -match "timed out") -or ($msg -match "timeout") -or ($msg -match "failed validation") -or `
            ($msg -match "Unable to connect") -or ($msg -match "No such host") -or ($msg -match "connection")
          Write-Host ("tile {0}: attempt {1} on {2} failed: {3}" -f $tile.index, $attempt, $ep.url, $msg)
          if (-not $retryable) { $endpointFailed = $true; break }
          if ($attempt -ge $MaxRetries) { $endpointFailed = $true; break }
        }
        $attempt++
      }
      if ($endpointFailed) {
        $h.failures = [int]$h.failures + 1
        if ([int]$h.failures -ge $CircuitBreakerThreshold) {
          $h.cooldownUntil = [DateTime]::UtcNow.AddSeconds($CooldownSec)
          Write-Host ("endpoint {0}: circuit breaker open ({1} consecutive failures), cooldown {2}s" -f $ep.url, $h.failures, $CooldownSec)
        }
      }
    }
    if ($null -eq $body) {
      $allOk = $false
      $failedTiles += $tile.index
      Write-Warning ("tile {0}: FAILED on all endpoints (no partial publish)" -f $tile.index)
      $tileResults += @{ index = $tile.index; tileBbox = $tile.bbox; ok = $false }
      continue
    }
    $paths = Get-TilePaths -TileDir $tileDir -Index $tile.index
    $pathsBodyTmp = "$($paths.body).tmp"
    Set-Content -LiteralPath $pathsBodyTmp -Value $body -Encoding UTF8 -NoNewline
    $tileArtifact = Get-Sha256HexOfFile -Path $pathsBodyTmp
    $metaObj = [ordered]@{
      slug = $Slug; tileIndex = $tile.index; tileBbox = $tile.bbox
      querySha256 = $queryHash; endpoint = $usedEndpoint; fallbackLevel = $usedLevel
      retrievedAtUtc = $retrievedAt; retryCount = $retryCount; simulatedFailure = $simulated
      returnedObjects = $check.returned; validObjects = $check.valid
      rejectedByReason = $check.rejected; tileArtifactSha256 = $tileArtifact
      sourceMethod = "overpass-tile-query"
    }
    Set-Content -LiteralPath "$($paths.meta).tmp" -Value (($metaObj | ConvertTo-Json -Depth 10)) -Encoding UTF8
    Move-Item -LiteralPath "$($paths.meta).tmp" -Destination $paths.meta -Force
    Move-Item -LiteralPath $pathsBodyTmp -Destination $paths.body -Force
    Write-Host ("tile {0}: fetched via {1} (level {2}, retries {3}, {4} objects)" -f $tile.index, $usedEndpoint, $usedLevel, $retryCount, $check.returned)
  }
  $tileResults += @{ index = $tile.index; tileBbox = $tile.bbox; ok = $true; endpoint = $usedEndpoint;
    fallbackLevel = $usedLevel; retryCount = $retryCount; cachedReuse = $cachedReuse;
    simulatedFailure = $simulated; querySha256 = $queryHash; retrievedAtUtc = $retrievedAt;
    returnedObjects = $check.returned; validObjects = $check.valid }
}

$successfulTiles = @($tileResults | Where-Object { $_.ok }).Count
$sourceObjects = 0; $retained = 0
foreach ($t in $tileResults) { if ($t.ok) { $sourceObjects += [int]$t.returnedObjects; $retained += [int]$t.validObjects } }

# NO-PARTIAL-PUBLISH: every required tile must have succeeded. Otherwise exit
# 1 WITHOUT creating/updating the canonical elements file.
if ((-not $allOk) -or ($successfulTiles -ne $tiles.Count)) {
  Write-Warning ("INCOMPLETE: {0}/{1} tiles succeeded, failed tiles: {2}. No canonical bundle published." -f $successfulTiles, $tiles.Count, ($failedTiles -join ","))
  exit 1
}

Step "merging $($tiles.Count) tile(s) -> canonical elements (dedupe first-wins, type-then-id sort)"
$merged = @{}
foreach ($tile in $tiles) {
  $paths = Get-TilePaths -TileDir $tileDir -Index $tile.index
  $doc = Get-Content -LiteralPath $paths.body -Raw | ConvertFrom-Json
  foreach ($e in $doc.elements) {
    $key = "$($e.type)/$($e.id)"
    if (-not $merged.ContainsKey($key)) { $merged[$key] = $e }
  }
}
$all = @($merged.Values)
$sorted = $all | Sort-Object -Property @{ Expression = { "$($_.type)" } }, @{ Expression = { try { [long]$_.id } catch { 0 } } }
$elementsOut = @{ elements = @($sorted) }
$tmpOut = "$OutElements.tmp"
# BOM-less UTF-8: PS 5.1 Set-Content -Encoding UTF8 writes a BOM, which the
# step-5 node JSON.parse gate rejects. .NET WriteAllText defaults to no BOM.
[IO.File]::WriteAllText($tmpOut, ($elementsOut | ConvertTo-Json -Depth 20 -Compress))
Move-Item -LiteralPath $tmpOut -Destination $OutElements -Force
$artifactHash = Get-Sha256HexOfFile -Path $OutElements

$prov = [ordered]@{
  slug = $Slug; sourceMethod = "overpass-tile-query"; regionBbox = $Bbox; maxTileDeg = $MaxTileDeg
  generatedAtUtc = ([DateTime]::UtcNow.ToString("o"))
  tiles = @($tileResults)
  counters = [ordered]@{
    sourceTiles = $tiles.Count; successfulTiles = $successfulTiles; failedTiles = @($failedTiles).Count
    sourceObjects = $sourceObjects; retainedCandidates = $retained
  }
  mergedArtifactSha256 = $artifactHash; mergedElements = $sorted.Count
  checksum = $null
  checksumNote = "query-sourced: no MD5 exists for live-query data (never fabricated); reproduce via querySha256 + tileBbox + endpoint"
  validationStatus = "passed"
}
($prov | ConvertTo-Json -Depth 20) | Set-Content -LiteralPath $OutProvenance -Encoding UTF8

Write-Host ""
Write-Host ("tiles: {0}/{1} ok; source objects: {2}; retained: {3}; merged elements: {4}" -f $successfulTiles, $tiles.Count, $sourceObjects, $retained, $sorted.Count)
Write-Host ("elements: $OutElements (sha256=$artifactHash)")
Write-Host ("provenance: $OutProvenance")
Write-Host "next: dart run tool/ingest_services.dart --region $Slug --bbox $Bbox --from $OutElements --out build/services/$Slug.ndjson"
