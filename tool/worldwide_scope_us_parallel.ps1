#Requires -Version 5.1
<#
.SYNOPSIS
  us-STATES-SEQUENTIAL scope-parallel coordinator (staging-only).

.DESCRIPTION
  Completes 51 US state/territory files with a bounded pool of isolated workers (4 max workers, auto-reduce to 2 on pressure via RAM/disk gates).
  Never us-latest.osm.pbf aggregate (per-state files only).
  This is an execution wrapper only: the pipeline contract lives entirely in
  tool/worldwide_process.ps1 + tool/worldwide_query_source.ps1 (unchanged).

  Architecture (coordinator + bounded worker pool):
    - Workers run worldwide_process.ps1 -Slug us-STATES-SEQUENTIAL
      -RegionLabel <subunit> with fully isolated dirs (-WorkDir/-ServicesDir/
      -D1Dir/-R2Dir under build/scope-workers-us/<subunit>/) plus -SkipR2ManifestUpload.
      Workers NEVER write data/worldwide-coverage.json.
    - The ONLY manifest read in the pipeline is step 0 ($unit.source). The
      coordinator serialises worker STARTUP through a source gate: it sets
      scope.source=<subunit PBF>, launches the worker, and releases the gate
      only after the worker's [0b/18] marker proves the read happened (or the
      worker died -> fail closed). Steady-state phases run fully parallel.
    - The coordinator is the SOLE manifest writer (tmp -> validate -> rename).
      On verified success it writes ONLY completedSubunits.<slug> (+ mirrors);
      on failure it writes nothing for that slug (fail closed, artifacts kept).
    - Shared staging D1 (idempotent upserts) and per-unit R2 keys are safe to
      share; the bucket manifest.json merge is deferred to a final serial step.

  Resume: build/scope-workers-us/queue-state.json (coordinator-only writes).
  Rerunning resumes: done/skipped stay, stale running -> queued, failed stays
  failed for operator review. At most 2 launches per slug, and only an
  R2-transient-PUT signature is auto-relaunched once; all else fails closed.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tool/worldwide_scope_us_parallel.ps1 `
    -StagingDb vantera-staging `
    -StagingWorker https://vantera-api-staging.faides-sankalp.workers.dev `
    -BundleBase https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1
#>
param(
  [string[]]$Queue = @("california","texas","florida","alabama","alaska","arizona","arkansas","colorado","connecticut","delaware","district-of-columbia","georgia","hawaii","idaho","illinois","indiana","iowa","kansas","kentucky","louisiana","maine","maryland","massachusetts","michigan","minnesota","mississippi","missouri","montana","nebraska","nevada","new-hampshire","new-jersey","new-mexico","new-york","north-carolina","north-dakota","ohio","oklahoma","oregon","pennsylvania","rhode-island","south-carolina","south-dakota","tennessee","utah","vermont","virginia","washington","west-virginia","wisconsin","wyoming"),
  [int]$MaxParallel = 4,
  [Parameter(Mandatory = $true)][string]$StagingDb,
  [Parameter(Mandatory = $true)][string]$StagingWorker,
  [Parameter(Mandatory = $true)][string]$BundleBase,
  [string]$ManifestPath = "data/worldwide-coverage.json",
  [string]$ScopeSlug = "us-STATES-SEQUENTIAL",
  [string]$JobsRoot = "build/scope-workers-us",
  [int]$D1Chunk = 500,
  [string[]]$QueryPrimaryEndpoints = @("https://overpass-api.de/api/interpreter"),
  [string[]]$QueryFallbackEndpoints = @("https://overpass.kumi.systems/api/interpreter"),
  [double]$QueryMaxTileDeg = 1.0,
  [int]$MaxLaunchesPerSlug = 2,
  [double]$MinFreeRamGBToLaunch = 1.5,
  [double]$MinDiskFreeGB = 15,
  [int]$GateTimeoutMin = 20,
  [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$t0 = Get-Date
$Queue = @($Queue | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })

# Subunit PBF map: verified listing 2026-09-15 https://download.geofabrik.de/north-america/us.html 53 files,
# excluding puerto-rico/us-virgin-islands (already complete, untouched).
# Never us-latest.osm.pbf aggregate (refused by the pipeline anyway), never puerto-rico, never us-virgin-islands.
$SubunitPbf = [ordered]@{
  "california" = "https://download.geofabrik.de/north-america/us/california-latest.osm.pbf"
  "texas" = "https://download.geofabrik.de/north-america/us/texas-latest.osm.pbf"
  "florida" = "https://download.geofabrik.de/north-america/us/florida-latest.osm.pbf"
  "alabama" = "https://download.geofabrik.de/north-america/us/alabama-latest.osm.pbf"
  "alaska" = "https://download.geofabrik.de/north-america/us/alaska-latest.osm.pbf"
  "arizona" = "https://download.geofabrik.de/north-america/us/arizona-latest.osm.pbf"
  "arkansas" = "https://download.geofabrik.de/north-america/us/arkansas-latest.osm.pbf"
  "colorado" = "https://download.geofabrik.de/north-america/us/colorado-latest.osm.pbf"
  "connecticut" = "https://download.geofabrik.de/north-america/us/connecticut-latest.osm.pbf"
  "delaware" = "https://download.geofabrik.de/north-america/us/delaware-latest.osm.pbf"
  "district-of-columbia" = "https://download.geofabrik.de/north-america/us/district-of-columbia-latest.osm.pbf"
  "georgia" = "https://download.geofabrik.de/north-america/us/georgia-latest.osm.pbf"
  "hawaii" = "https://download.geofabrik.de/north-america/us/hawaii-latest.osm.pbf"
  "idaho" = "https://download.geofabrik.de/north-america/us/idaho-latest.osm.pbf"
  "illinois" = "https://download.geofabrik.de/north-america/us/illinois-latest.osm.pbf"
  "indiana" = "https://download.geofabrik.de/north-america/us/indiana-latest.osm.pbf"
  "iowa" = "https://download.geofabrik.de/north-america/us/iowa-latest.osm.pbf"
  "kansas" = "https://download.geofabrik.de/north-america/us/kansas-latest.osm.pbf"
  "kentucky" = "https://download.geofabrik.de/north-america/us/kentucky-latest.osm.pbf"
  "louisiana" = "https://download.geofabrik.de/north-america/us/louisiana-latest.osm.pbf"
  "maine" = "https://download.geofabrik.de/north-america/us/maine-latest.osm.pbf"
  "maryland" = "https://download.geofabrik.de/north-america/us/maryland-latest.osm.pbf"
  "massachusetts" = "https://download.geofabrik.de/north-america/us/massachusetts-latest.osm.pbf"
  "michigan" = "https://download.geofabrik.de/north-america/us/michigan-latest.osm.pbf"
  "minnesota" = "https://download.geofabrik.de/north-america/us/minnesota-latest.osm.pbf"
  "mississippi" = "https://download.geofabrik.de/north-america/us/mississippi-latest.osm.pbf"
  "missouri" = "https://download.geofabrik.de/north-america/us/missouri-latest.osm.pbf"
  "montana" = "https://download.geofabrik.de/north-america/us/montana-latest.osm.pbf"
  "nebraska" = "https://download.geofabrik.de/north-america/us/nebraska-latest.osm.pbf"
  "nevada" = "https://download.geofabrik.de/north-america/us/nevada-latest.osm.pbf"
  "new-hampshire" = "https://download.geofabrik.de/north-america/us/new-hampshire-latest.osm.pbf"
  "new-jersey" = "https://download.geofabrik.de/north-america/us/new-jersey-latest.osm.pbf"
  "new-mexico" = "https://download.geofabrik.de/north-america/us/new-mexico-latest.osm.pbf"
  "new-york" = "https://download.geofabrik.de/north-america/us/new-york-latest.osm.pbf"
  "north-carolina" = "https://download.geofabrik.de/north-america/us/north-carolina-latest.osm.pbf"
  "north-dakota" = "https://download.geofabrik.de/north-america/us/north-dakota-latest.osm.pbf"
  "ohio" = "https://download.geofabrik.de/north-america/us/ohio-latest.osm.pbf"
  "oklahoma" = "https://download.geofabrik.de/north-america/us/oklahoma-latest.osm.pbf"
  "oregon" = "https://download.geofabrik.de/north-america/us/oregon-latest.osm.pbf"
  "pennsylvania" = "https://download.geofabrik.de/north-america/us/pennsylvania-latest.osm.pbf"
  "rhode-island" = "https://download.geofabrik.de/north-america/us/rhode-island-latest.osm.pbf"
  "south-carolina" = "https://download.geofabrik.de/north-america/us/south-carolina-latest.osm.pbf"
  "south-dakota" = "https://download.geofabrik.de/north-america/us/south-dakota-latest.osm.pbf"
  "tennessee" = "https://download.geofabrik.de/north-america/us/tennessee-latest.osm.pbf"
  "utah" = "https://download.geofabrik.de/north-america/us/utah-latest.osm.pbf"
  "vermont" = "https://download.geofabrik.de/north-america/us/vermont-latest.osm.pbf"
  "virginia" = "https://download.geofabrik.de/north-america/us/virginia-latest.osm.pbf"
  "washington" = "https://download.geofabrik.de/north-america/us/washington-latest.osm.pbf"
  "west-virginia" = "https://download.geofabrik.de/north-america/us/west-virginia-latest.osm.pbf"
  "wisconsin" = "https://download.geofabrik.de/north-america/us/wisconsin-latest.osm.pbf"
  "wyoming" = "https://download.geofabrik.de/north-america/us/wyoming-latest.osm.pbf"
}

function Fail([string]$msg) { Write-Error $msg; exit 1 }
function Step([string]$msg) { Write-Host ""; Write-Host "=== [scope-coord] $msg ===" }
function Is-CompleteRecord($r) {
  return ($null -ne $r) -and ($r.d1ImportStatus -eq "staging-imported") -and ($r.validationStatus -eq "passed")
}
function Read-ManifestFresh([string]$Path) {
  return (Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json)
}
function Get-ScopeUnit($manifest, [string]$Slug) {
  foreach ($m in $manifest.macros) { foreach ($u in $m.units) { if ($u.slug -eq $Slug) { return $u } } }
  return $null
}
function Canon-Hash($obj) {
  $canon = ($obj | ConvertTo-Json -Depth 20 -Compress)
  $bytes = [Text.Encoding]::UTF8.GetBytes($canon)
  $sha = [Security.Cryptography.SHA256]::Create()
  try { return (($sha.ComputeHash($bytes) | ForEach-Object { $_.ToString("x2") }) -join "") }
  finally { $sha.Dispose() }
}
function Update-ManifestScopeAtomic([string]$Path, [string]$ScopeSlug, [hashtable]$ScopeFields, [string]$SubunitSlug, $SubunitRecord) {
  # Fresh read -> single delta -> tmp -> validate -> rename. Coordinator only.
  $json = Read-ManifestFresh -Path $Path
  $scope = Get-ScopeUnit -manifest $json -Slug $ScopeSlug
  if ($null -eq $scope) { throw "scope '$ScopeSlug' not in $Path" }
  foreach ($k in $ScopeFields.Keys) {
    $scope | Add-Member -NotePropertyName $k -NotePropertyValue $ScopeFields[$k] -Force
  }
  if ($null -ne $SubunitRecord) {
    if ($null -eq $scope.completedSubunits) {
      $scope | Add-Member -NotePropertyName "completedSubunits" -NotePropertyValue ([PSCustomObject]@{}) -Force
    }
    $scope.completedSubunits | Add-Member -NotePropertyName $SubunitSlug -NotePropertyValue $SubunitRecord -Force
  }
  $tmp = "${Path}.tmp.${PID}"
  $json | ConvertTo-Json -Depth 20 -Compress | Set-Content -LiteralPath $tmp -Encoding UTF8
  $null = Get-Content -LiteralPath $tmp -Raw | ConvertFrom-Json
  Move-Item -LiteralPath $tmp -Destination $Path -Force
}
function Save-UrlRobustCoord([string]$Url, [string]$OutFile) {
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
function Resolve-SubunitBbox([string]$Slug, [string]$PbfUrl, $manifest, [string]$ScopeSlug) {
  # Scope-local reuse only: a subunit may reuse the bbox on its OWN prior
  # scope record (resume). A manifest-wide slug match is forbidden: same-name
  # units in other trees (country Georgia vs US state Georgia, 2026-09-17
  # georgia.ndjson collision) must never donate bboxes across scopes.
  # Otherwise the authoritative Geofabrik .poly sibling of the subunit PBF
  # decides (min/max of polygon vertices). Never invented.
  $scopeUnit = Get-ScopeUnit -manifest $manifest -Slug $ScopeSlug
  if (($null -ne $scopeUnit) -and ($null -ne $scopeUnit.completedSubunits)) {
    $prior = $scopeUnit.completedSubunits.PSObject.Properties[$Slug]
    if (($null -ne $prior) -and ($null -ne $prior.Value.bbox) -and ("$($prior.Value.bbox)".Trim() -ne "")) {
      $src = "$($prior.Value.bboxSource)"; if ($src.Trim() -eq "") { $src = "manifest metadata" }
      return @{ bbox = "$($prior.Value.bbox)"; bboxSource = $src }
    }
  }
  if ($PbfUrl -notmatch "\.osm\.pbf$") { return $null }
  $polyUrl = $PbfUrl -replace "\-latest\.osm\.pbf$", ".poly"
  # Reunion/Mayotte PBFs live under europe/france/ but their .poly is the same sibling.
  $tmp = Join-Path ([IO.Path]::GetTempPath()) ("scope-poly-" + $Slug + "-" + [guid]::NewGuid().ToString("N") + ".poly")
  try {
    Save-UrlRobustCoord -Url $polyUrl -OutFile $tmp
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
    return @{ bbox = "$minLat,$minLon,$maxLat,$maxLon";
      bboxSource = "official Geofabrik $Slug.poly ($polyUrl), south/west/north/east = min/max of $n polygon vertices" }
  } finally { Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue }
}
function Test-SubunitBundleKeyFree([string]$Slug, [string]$BundleBase, $manifest, [string]$ScopeSlug) {
  # Returns $null when "$Slug.ndjson" is claimed by nobody (or only by this
  # scope's own prior record for the same slug = resume); else the claimant
  # "unit" or "scope/subunit". Fails a launch closed BEFORE any R2 PUT, so a
  # same-name unit can never silently clobber another unit's bundle object
  # (country Georgia vs US state Georgia, 2026-09-17 georgia.ndjson collision).
  $want = $BundleBase.TrimEnd('/') + "/$Slug.ndjson"
  foreach ($m in $manifest.macros) { foreach ($u in $m.units) {
    foreach ($x in @($u.bundleUrls)) {
      if (("$x" -eq $want) -and ($u.slug -ne $ScopeSlug)) { return "$($u.slug)" }
    }
    if ($null -ne $u.completedSubunits) {
      foreach ($p in @($u.completedSubunits.PSObject.Properties)) {
        if (($u.slug -eq $ScopeSlug) -and ($p.Name -eq $Slug)) { continue }
        foreach ($x in @($p.Value.bundleUrls)) {
          if ("$x" -eq $want) { return "$($u.slug)/$($p.Name)" }
        }
      }
    }
  } }
  return $null
}
# A failed child must NEVER kill the coordinator (PS 5.1 rethrows child
function Collect-ScopeJob($j) {
  $exitText = ""; $state = ""
  try { $state = "$($j.State)" } catch { $state = "Unknown" }
  try {
    $prevEAP = $ErrorActionPreference
    $ErrorActionPreference = "SilentlyContinue"
    try {
      $out = Receive-Job -Job $j -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
      # Job emits progress lines plus the exit code; take the LAST bare
      # integer line so chatter can never be mistaken for the verdict.
      $exitText = ($out | ForEach-Object { "$_".Trim() } | Where-Object { $_ -match "^-?\d+$" } | Select-Object -Last 1)
    } finally { $ErrorActionPreference = $prevEAP }
  } catch { $exitText = "" }
  try { $state = "$((Get-Job -Id $j.Id -ErrorAction SilentlyContinue).State)" } catch {}
  if ([string]::IsNullOrWhiteSpace($exitText)) { $exitText = "NO-OUTPUT" }
  return @{ Exit = $exitText; State = $state }
}
function Free-RamGB() {
  try { return ([int](Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1MB) } catch { return 99.0 }
}
function Drive-FreeGB([string]$Path) {
  $full = (Resolve-Path -LiteralPath $Path).Path
  $root = [IO.Path]::GetPathRoot($full).TrimEnd('\').TrimEnd(':')
  if ($root -eq "") { $root = (Get-Location).Drive.Name }
  return ((Get-PSDrive -Name $root).Free / 1GB)
}
function Write-JsonAtomic([string]$Path, $obj) {
  $tmp = "${Path}.tmp.${PID}"
  ($obj | ConvertTo-Json -Depth 20) | Set-Content -LiteralPath $tmp -Encoding UTF8
  $null = Get-Content -LiteralPath $tmp -Raw | ConvertFrom-Json
  Move-Item -LiteralPath $tmp -Destination $Path -Force
}

# --- guards (staging-only, never production) ----------------------------------
if ($MaxParallel -lt 1) { Fail "MaxParallel must be >= 1" }
if ($StagingDb -match "(?i)prod") { Fail "refusing production D1 database '$StagingDb' (staging-only)" }
if ($StagingWorker -match "(?i)prod\.|/prod|production") { Fail "refusing production worker '$StagingWorker' (staging-only)" }
if (-not (Test-Path -LiteralPath $ManifestPath)) { Fail "missing $ManifestPath (run from repo root)" }
if (-not (Test-Path -LiteralPath "tool/worldwide_process.ps1")) { Fail "missing tool/worldwide_process.ps1 (run from repo root)" }
foreach ($q in $Queue) { if (-not $SubunitPbf.Contains($q)) { Fail "queue slug '$q' has no verified subunit PBF (edit SubunitPbf map first)" } }
if (@($Queue | Sort-Object -Unique).Count -ne $Queue.Count) { Fail "duplicate slug in Queue (never process the same slug twice concurrently)" }
New-Item -ItemType Directory -Path $JobsRoot -Force | Out-Null
$repoRoot = (Get-Location).Path
# Single-coordinator lock: a second coordinator must never write the manifest.
$lockPath = Join-Path $JobsRoot "coordinator.lock"
if (Test-Path -LiteralPath $lockPath) {
  try {
    $lk = Get-Content -LiteralPath $lockPath -Raw | ConvertFrom-Json
    $alive = Get-Process -Id ([int]$lk.pid) -ErrorAction SilentlyContinue
    if (($null -ne $alive)) { Fail "coordinator lock held by live PID $($lk.pid) (since $($lk.startedAtUtc)); refusing second writer" }
    Write-Warning "stale coordinator lock (PID $($lk.pid) dead); taking over"
  } catch { Write-Warning "unreadable coordinator lock; taking over" }
}
@{ pid = $PID; startedAtUtc = ([DateTime]::UtcNow.ToString("o")) } | ConvertTo-Json | Set-Content -LiteralPath $lockPath -Encoding UTF8
# Orphan workers from a dead coordinator would race the manifest gate: refuse.
$orphans = @()
try {
  foreach ($p in (Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { ($_.Name -eq "powershell.exe") -or ($_.Name -eq "pwsh.exe") })) {
    $cmd = "$($p.CommandLine)"
    if (($cmd -match "worldwide_process\.ps1") -and ($cmd -match [regex]::Escape($ScopeSlug)) -and ([int]$p.ProcessId -ne $PID)) {
      $orphans += [int]$p.ProcessId
    }
  }
} catch {}
if ($orphans.Count -gt 0) { Fail "orphan pipeline workers alive (PIDs $($orphans -join ',')); stop them before coordinating" }
if ((Drive-FreeGB -Path $JobsRoot) -lt $MinDiskFreeGB) { Fail "disk headroom < $MinDiskFreeGB GB -- free space first" }

# --- resume state (coordinator-only writes) ------------------------------------
$queueStatePath = Join-Path $JobsRoot "queue-state.json"
$statusPath = Join-Path $JobsRoot "coordinator-status.json"
$completionsPath = Join-Path $JobsRoot "completions.jsonl"
$qs = @{}
if (Test-Path -LiteralPath $queueStatePath) {
  $qs = @{}
  foreach ($p in ((Get-Content -LiteralPath $queueStatePath -Raw | ConvertFrom-Json).PSObject.Properties)) {
    $qs[$p.Name] = @{ state = "$($p.Value.state)"; attempts = [int]$p.Value.attempts }
  }
}
foreach ($q in $Queue) {
  if (-not $qs.ContainsKey($q)) { $qs[$q] = @{ state = "queued"; attempts = 0 } }
  elseif ($qs[$q].state -eq "running") { $qs[$q].state = "queued"; Write-Warning "stale running -> queued: $q" }
}
function Save-QueueState() {
  $o = @{}
  foreach ($k in $qs.Keys) { $o[$k] = @{ state = $qs[$k].state; attempts = $qs[$k].attempts } }
  Write-JsonAtomic -Path $queueStatePath -obj $o
}
Save-QueueState

# Expected-hash table for post-update validation: all currently complete
# scope records must remain intact after every atomic update.
$manifest0 = Read-ManifestFresh -Path $ManifestPath
$scope0 = Get-ScopeUnit -manifest $manifest0 -Slug $ScopeSlug
if ($null -eq $scope0) { Fail "scope '$ScopeSlug' not in $ManifestPath" }
$scopeIndexUrl = "$($scope0.scopeIndexUrl)"
$expectedScopeHashes = @{}
$cs0 = $scope0.completedSubunits
if ($null -ne $cs0) {
  foreach ($p in ($cs0.PSObject.Properties)) { $expectedScopeHashes[$p.Name] = (Canon-Hash $p.Value) }
}
$unitsTotal0 = 0; $unitsComplete0 = 0
foreach ($m in $manifest0.macros) { foreach ($u in $m.units) {
  $unitsTotal0++
  if (($u.d1ImportStatus -eq "staging-imported") -and ($u.validationStatus -eq "passed")) { $unitsComplete0++ }
} }
Write-Host ("scope {0}: {1} completed subunits, units total={2} complete={3}" -f $ScopeSlug, $expectedScopeHashes.Count, $unitsTotal0, $unitsComplete0)

if ($DryRun) {
  Write-Host "DRY RUN (no downloads, no D1/R2, manifest untouched):"
  foreach ($q in $Queue) {
    $st = $qs[$q].state
    $done = ""
    if ($expectedScopeHashes.ContainsKey($q)) { $done = "ALREADY-COMPLETE(skip)" }
    Write-Host ("  {0} [{1}] {2} -> {3}" -f $q, $st, $done, $SubunitPbf[$q])
  }
  Remove-Item -LiteralPath $lockPath -Force -ErrorAction SilentlyContinue
  exit 0
}

# --- worker job (isolated workspace; NEVER touches the manifest) ----------------
$jobScript = {
  param([string]$RepoRoot, [string]$JobRoot, [string]$ScopeSlug, [string]$Subunit, [string]$Bbox,
        [string]$StagingDb, [string]$StagingWorker, [string]$BundleBase, [int]$D1Chunk,
        [string[]]$PrimaryEndpoints, [string[]]$FallbackEndpoints, [double]$MaxTileDeg)
  $ErrorActionPreference = "Continue"
  Set-Location -LiteralPath $RepoRoot
  $workDir = Join-Path $JobRoot "build/worldwide"
  $servicesDir = Join-Path $JobRoot "build/services"
  $d1Dir = Join-Path $JobRoot "build/d1"
  $r2Dir = Join-Path $JobRoot "build/r2"
  foreach ($d in @($workDir, $servicesDir, $d1Dir, $r2Dir)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
  $log = Join-Path $JobRoot "job.log"
  $gateMarker = Join-Path $JobRoot ".gate-0b"
  Remove-Item -LiteralPath $gateMarker -Force -ErrorAction SilentlyContinue
  if (Test-Path -LiteralPath $log) { Remove-Item -LiteralPath $log -Force -ErrorAction SilentlyContinue }
  Write-Host "worker ${ScopeSlug}/${Subunit}: bbox=$Bbox"
  $args = @("-Slug", $ScopeSlug, "-RegionLabel", $Subunit, "-Bbox", $Bbox,
    "-StagingDb", $StagingDb, "-StagingWorker", $StagingWorker,
    "-BundleBase", $BundleBase, "-WorkDir", $workDir, "-D1Chunk", "$D1Chunk",
    "-ServicesDir", $servicesDir, "-D1Dir", $d1Dir, "-R2Dir", $r2Dir,
    "-SkipR2ManifestUpload", "-SkipDriveArchive",
    "-QueryMaxTileDeg", "$MaxTileDeg",
    "-QueryPrimaryEndpoints", $PrimaryEndpoints,
    "-QueryFallbackEndpoints", $FallbackEndpoints)
  & powershell -ExecutionPolicy Bypass -File "tool/worldwide_process.ps1" @args 2>&1 | ForEach-Object {
    $l = "$_"
    try { Add-Content -LiteralPath $log -Value $l -ErrorAction SilentlyContinue } catch {}
    if ($l -match "\[0b/18\]") {
      try { Set-Content -LiteralPath $gateMarker -Value "manifest-read-done" -ErrorAction SilentlyContinue } catch {}
    }
  }
  $code = $LASTEXITCODE
  if ($null -eq $code) { $code = 1 }
  Write-Host "worker $Subunit exit=$code"
  Write-Output $code
}

function Verify-WorkerResult([string]$Subunit, [string]$JobRoot, [string]$Bbox, [string]$PbfUrl, [string]$RunDate) {
  # Returns the completedSubunits record hashtable, or $null (+ reason).
  $unitDir = Join-Path (Join-Path $JobRoot "build/worldwide") $ScopeSlug
  $log = Join-Path $JobRoot "job.log"
  if (-not (Test-Path -LiteralPath $log)) { return @{ ok = $false; reason = "missing job.log" } }
  $logText = Get-Content -LiteralPath $log -Raw -ErrorAction SilentlyContinue
  if ([string]::IsNullOrWhiteSpace($logText)) { return @{ ok = $false; reason = "empty job.log" } }
  if ($logText -notmatch "done: us-STATES-SEQUENTIAL \($([regex]::Escape($Subunit))\)") {
    return @{ ok = $false; reason = "no step-18 done marker for $Subunit" }
  }
  $selPath = Join-Path $unitDir "source-selection.json"
  if (-not (Test-Path -LiteralPath $selPath)) { return @{ ok = $false; reason = "missing source-selection.json" } }
  try { $sel = Get-Content -LiteralPath $selPath -Raw | ConvertFrom-Json } catch {
    return @{ ok = $false; reason = "source-selection.json unparseable" } }
  $method = "$($sel.selectedSourceMethod)"
  if (($method -ne "geofabrik-pbf") -and ($method -ne "overpass-tile-query")) {
    return @{ ok = $false; reason = "unknown sourceMethod '$method'" } }
  $m = [regex]::Match($logText, "sourceMethod=(\S+)\r?\n")
  if (-not $m.Success -or ($m.Groups[1].Value -ne $method)) { return @{ ok = $false; reason = "log/source-selection method mismatch" } }
  $m = [regex]::Match($logText, "md5=([0-9a-f]{32}|n/a-query-source)")
  if (-not $m.Success) { return @{ ok = $false; reason = "no md5 provenance line" } }
  $md5 = $m.Groups[1].Value
  # Gate-mixup guard: a worker that read another subunit's scope.source would
  # still print its own -RegionLabel done marker. For the PBF path the manifest
  # source it actually used MUST equal this subunit's PBF (query path uses -Bbox, exempt).
  if ($method -eq "geofabrik-pbf") {
    $ms = [regex]::Match($logText, "(?m)^source=(\S+)\s*$")
    if (-not $ms.Success) { return @{ ok = $false; reason = "no source= provenance line" } }
    if ($ms.Groups[1].Value -ne $PbfUrl) { return @{ ok = $false; reason = "PBF source used != subunit PBF (gate mixup?)" } }
    if ("$($sel.endpoint)" -ne $PbfUrl) { return @{ ok = $false; reason = "source-selection endpoint != subunit PBF" } }
  }
  if (($method -eq "geofabrik-pbf") -and ($md5 -eq "n/a-query-source")) { return @{ ok = $false; reason = "PBF method without md5" } }
  if (($method -eq "overpass-tile-query") -and ($md5 -ne "n/a-query-source")) { return @{ ok = $false; reason = "query method with fabricated md5" } }
  if (($method -eq "overpass-tile-query") -and ([string]::IsNullOrWhiteSpace("$($sel.artifactSha256)"))) {
    return @{ ok = $false; reason = "query method without artifactSha256" } }
  $m = [regex]::Match($logText, "records=(\d+) chunks=(\d+)")
  if (-not $m.Success) { return @{ ok = $false; reason = "no records/chunks line" } }
  $records = [int]$m.Groups[1].Value
  if ($records -lt 1) { return @{ ok = $false; reason = "zero records" } }
  $m = [regex]::Match($logText, "apiVerifyBbox=(\S+) apiVerifyMode=(\S+) apiVerifyAnchor=(\S*)")
  if (-not $m.Success) { return @{ ok = $false; reason = "no apiVerify line" } }
  $apiBbox = $m.Groups[1].Value; $apiMode = $m.Groups[2].Value; $anchor = $m.Groups[3].Value
  if (($apiMode -ne "full-bbox") -and ($apiMode -ne "spot-check") -and ($apiMode -ne "spot-check-no-point")) {
    return @{ ok = $false; reason = "unknown apiVerifyMode '$apiMode'" } }
  # apiVerifyBbox must sit inside the subunit bbox; anchor inside the tile.
  try {
    $sb = $Bbox -split ','; $ab = $apiBbox -split ','
    $sS = [double]$sb[0]; $sW = [double]$sb[1]; $sN = [double]$sb[2]; $sE = [double]$sb[3]
    $aS = [double]$ab[0]; $aW = [double]$ab[1]; $aN = [double]$ab[2]; $aE = [double]$ab[3]
    if (($aS -lt ($sS - 1e-9)) -or ($aN -gt ($sN + 1e-9)) -or ($aW -lt ($sW - 1e-9)) -or ($aE -gt ($sE + 1e-9))) {
      return @{ ok = $false; reason = "apiVerifyBbox outside subunit bbox" } }
    if ($apiMode -eq "spot-check") {
      if ($anchor.Trim() -eq "") { return @{ ok = $false; reason = "spot-check without anchor" } }
      # NOTE: PowerShell variables are case-insensitive, so $an would clobber
      # $aN (verify-tile north). Use distinct names (ponytail: minimal fix).
      $anchorParts = $anchor -split ','
      $anchorLat = [double]$anchorParts[0]; $anchorLon = [double]$anchorParts[1]
      if (($anchorLat -lt $aS) -or ($anchorLat -gt $aN) -or ($anchorLon -lt $aW) -or ($anchorLon -gt $aE)) {
        return @{ ok = $false; reason = "anchor outside verify tile" } }
    }
    $spanOk = ((($sN - $sS) -le 3) -and (($sE - $sW) -le 3))
    if (($apiMode -eq "full-bbox") -and (-not $spanOk)) { return @{ ok = $false; reason = "full-bbox on >3deg bbox" } }
  } catch { return @{ ok = $false; reason = "apiVerify geometry unparseable" } }
  $m = [regex]::Match($logText, "r2Bucket=(vantera-bundles-staging) r2Bytes=(\d+) httpUrl=(\S+) httpBytes=(\d+) parserRecords=(\d+) parserSkipped=(\d+)")
  if (-not $m.Success) { return @{ ok = $false; reason = "no r2/http/parser line" } }
  $r2Bytes = [long]$m.Groups[2].Value; $httpUrl = $m.Groups[3].Value
  $httpBytes = [long]$m.Groups[4].Value; $parserRecords = [int]$m.Groups[5].Value; $parserSkipped = [int]$m.Groups[6].Value
  if ($r2Bytes -ne $httpBytes) { return @{ ok = $false; reason = "r2/http byte mismatch" } }
  if ($parserRecords -ne $records) { return @{ ok = $false; reason = "parser/records mismatch" } }
  if ($parserSkipped -ne 0) { return @{ ok = $false; reason = "parser skipped > 0" } }
  if ($httpUrl -ne ($BundleBase.TrimEnd('/') + "/$Subunit.ndjson")) { return @{ ok = $false; reason = "unexpected bundle URL '$httpUrl'" } }
  $ndLocal = Join-Path (Join-Path $JobRoot "build/services") "$Subunit.ndjson"
  $ndR2 = Join-Path (Join-Path $JobRoot "build/r2") "$Subunit.ndjson"
  $dl = Join-Path $unitDir "$Subunit-dl.ndjson"
  foreach ($f in @($ndLocal, $ndR2, $dl)) {
    if (-not (Test-Path -LiteralPath $f)) { return @{ ok = $false; reason = "missing artifact $f" } } }
  if ((Get-Item -LiteralPath $ndR2).Length -ne $r2Bytes) { return @{ ok = $false; reason = "r2 staging bytes != $r2Bytes" } }
  if ((Get-Item -LiteralPath $dl).Length -ne $r2Bytes) { return @{ ok = $false; reason = "downloaded bytes != $r2Bytes" } }
  $ndLines = Get-Content -LiteralPath $ndLocal
  if (($ndLines.Count - 1) -ne $records) { return @{ ok = $false; reason = "ndjson records != $records" } }
  try {
    $man0 = $ndLines[0] | ConvertFrom-Json
    if ([int]$man0.count -ne $records) { return @{ ok = $false; reason = "ndjson manifest count != $records" } }
    if ((($man0.attribution | ConvertTo-Json -Compress) -notmatch "OpenStreetMap")) { return @{ ok = $false; reason = "ndjson missing ODbL attribution" } }
  } catch { return @{ ok = $false; reason = "ndjson manifest unparseable" } }
  $apiOut = Join-Path $unitDir "api-points.json"
  if (-not (Test-Path -LiteralPath $apiOut)) { return @{ ok = $false; reason = "missing api-points.json" } }
  try {
    $apiJson = Get-Content -LiteralPath $apiOut -Raw | ConvertFrom-Json
    if ($null -eq $apiJson.points) { return @{ ok = $false; reason = "api points missing" } }
    if ($apiJson.licence -ne "ODbL") { return @{ ok = $false; reason = "api licence != ODbL" } }
    if ($apiJson.attribution -notmatch "OpenStreetMap") { return @{ ok = $false; reason = "api attribution missing" } }
    if (($apiMode -eq "spot-check") -and ($apiJson.points.Count -lt 1)) { return @{ ok = $false; reason = "spot-check with 0 points" } }
  } catch { return @{ ok = $false; reason = "api-points.json unparseable" } }
  $m = [regex]::Match($logText, "service_points count before/after: (\d+) -> (\d+)")
  if (-not $m.Success) { return @{ ok = $false; reason = "no D1 before/after line" } }
  $before = [long]$m.Groups[1].Value; $after = [long]$m.Groups[2].Value
  if ($after -lt $before) { return @{ ok = $false; reason = "D1 table shrank (before=$before after=$after)" } }
  # Shared staging D1: a sibling worker's concurrent import can inflate
  # after-before beyond this run's rows. Clamp (never negative) and warn;
  # exact new/converged split is only observable under a quiesced table.
  $newRows = $after - $before
  if ($newRows -gt $records) {
    Write-Warning ("Verify {0}: D1 newRows {1} > records {2} (sibling import interleaved); clamping" -f $Subunit, $newRows, $records)
    $newRows = $records
  }
  $converged = $records - $newRows
  $m = [regex]::Match($logText, "fallbackLevel=(\d+)")
  $level = 99
  if ($m.Success) { $level = [int]$m.Groups[1].Value }
  $m = [regex]::Match($logText, "fallbackReason=(.*)")
  $reason = ""
  if ($m.Success) { $reason = $m.Groups[1].Value.Trim() }
  $m = [regex]::Match($logText, "sourceEndpoint=(\S+)")
  $endpoint = $PbfUrl
  if ($m.Success -and ($m.Groups[1].Value.Trim() -ne "")) { $endpoint = $m.Groups[1].Value.Trim() }
  $rec = [ordered]@{
    apiVerifyAnchor = $anchor; apiVerifyBbox = $apiBbox; apiVerifyMode = $apiMode
    bbox = $Bbox; bboxSource = $script:BboxSourceForRecord
    bundleCount = 1; bundleUrls = @($BundleBase.TrimEnd('/') + "/$Subunit.ndjson")
    checksum = $md5; convergedRows = $converged; d1ImportStatus = "staging-imported"
    fallbackLevel = $level; fallbackReason = $reason; httpBytes = $httpBytes
    importedRowCount = $records; newRows = $newRows; parserMalformed = 0; parserRecords = $parserRecords
    r2Bytes = $r2Bytes; source = $PbfUrl; sourceDate = $RunDate; sourceEndpoint = $endpoint
    sourceMethod = $method; subunit = $Subunit; validationStatus = "passed"
  }
  if ($method -eq "overpass-tile-query") { $rec["artifactSha256"] = "$($sel.artifactSha256)" }
  return @{ ok = $true; record = $rec }
}

function Test-PostUpdate($NewSlug) {
  # Re-read + validate: new record present/passed, all prior intact,
  # no unit created/removed, global complete count only grew by scope records.
  $m = Read-ManifestFresh -Path $ManifestPath
  $scope = Get-ScopeUnit -manifest $m -Slug $ScopeSlug
  if ($null -eq $scope) { return "scope unit vanished after update" }
  $cs = $scope.completedSubunits
  if ($null -eq $cs) { return "completedSubunits missing after update" }
  foreach ($k in $expectedScopeHashes.Keys) {
    $prop = $cs.PSObject.Properties[$k]
    if ($null -eq $prop) { return "prior subunit '$k' lost after update" }
    if ((Canon-Hash $prop.Value) -ne $expectedScopeHashes[$k]) { return "prior subunit '$k' mutated after update" }
  }
  $np = $cs.PSObject.Properties[$NewSlug]
  if ($null -eq $np) { return "new subunit '$NewSlug' missing after update" }
  if (-not (Is-CompleteRecord $np.Value)) { return "new subunit '$NewSlug' not in passed state" }
  if ("$($scope.lastCompletedSubunit)" -ne $NewSlug) { return "lastCompletedSubunit not '$NewSlug' after update" }
  $allowedSources = @($scopeIndexUrl) + @($SubunitPbf.Values)
  if ($allowedSources -notcontains "$($scope.source)") { return "scope.source unexpected after update ('$($scope.source)')" }
  if ([string]::IsNullOrWhiteSpace("$($scope.subunitSource)")) { return "subunitSource empty after update" }
  if ([string]::IsNullOrWhiteSpace("$($scope.subunitBbox)")) { return "subunitBbox empty after update" }
  $tot = 0; $comp = 0
  foreach ($mm in $m.macros) { foreach ($u in $mm.units) {
    $tot++
    if (($u.d1ImportStatus -eq "staging-imported") -and ($u.validationStatus -eq "passed")) { $comp++ }
  } }
  if ($tot -ne $unitsTotal0) { return "unit count changed $unitsTotal0 -> $tot" }
  if ($comp -ne $unitsComplete0) { return "global complete count changed $unitsComplete0 -> $comp" }
  return $null
}

$script:BboxSourceForRecord = ""
$bboxCache = @{}
$running = @{}   # slug -> @{ job; jobRoot; bbox; pbfUrl }
$done = @(); $failed = @(); $skipped = @()

function Update-Status() {
  $st = [ordered]@{
    atUtc = ([DateTime]::UtcNow.ToString("o")); elapsedMin = [math]::Round(((Get-Date) - $t0).TotalMinutes, 1)
    freeRamGB = [math]::Round((Free-RamGB), 2)
    queued = @($Queue | Where-Object { $qs[$_].state -eq "queued" })
    running = @($running.Keys | Sort-Object)
    done = @($done); failed = @($failed); skipped = @($skipped)
  }
  try { Write-JsonAtomic -Path $statusPath -obj $st } catch {}
}

function Reap-Finished() {
  # Collect finished jobs; verify; atomic update; release slot. Returns $true if any reaped.
  $reaped = $false
  foreach ($slug in @($running.Keys)) {
    $e = $running[$slug]
    $j = $e.job
    try { $state = "$($j.State)" } catch { $state = "Unknown" }
    if ($state -eq "Running") { continue }
    $reaped = $true
    $r = Collect-ScopeJob $j
    try { Remove-Job -Job $j -Force -ErrorAction SilentlyContinue } catch {}
    $qs[$slug].state = "finished-collecting"
    $exitCode = -1
    if ("$($r.Exit)" -match "^-?\d+$") { $exitCode = [int]$r.Exit }
    Write-Host ("[scope-coord] worker {0} finished (state={1}, exit={2})" -f $slug, $r.State, $r.Exit)
    if ($exitCode -eq 0) {
      $v = Verify-WorkerResult -Subunit $slug -JobRoot $e.jobRoot -Bbox $e.bbox -PbfUrl $e.pbfUrl -RunDate (Get-Date -Format "yyyy-MM-dd")
      if ($v.ok) {
        $script:BboxSourceForRecord = $e.bboxSource
        # Re-verify with bboxSource pinned (Verify used script: var placeholder; rebuild deterministically)
        $rec = $v.record
        $rec["bboxSource"] = $e.bboxSource
        # Restore scope.source to the index ONLY when no other worker is
        # active: a gated worker that has not yet read the manifest must keep
        # seeing its own subunit PBF (workers read scope.source once at step 0).
        $scopeFields = @{ subunitSource = $e.pbfUrl; subunitBbox = $e.bbox;
          subunitBboxSource = $e.bboxSource; lastCompletedSubunit = $slug }
        if ($running.Count -le 1) { $scopeFields["source"] = $scopeIndexUrl }
        try {
          Update-ManifestScopeAtomic -Path $ManifestPath -ScopeSlug $ScopeSlug `
            -ScopeFields $scopeFields `
            -SubunitSlug $slug -SubunitRecord $rec
        } catch {
          $script:failed += $slug; $qs[$slug].state = "failed"
          Write-Warning "FAIL $slug during atomic manifest update ($($_.Exception.Message)); artifacts kept at $($e.jobRoot)"
          $running.Remove($slug); Save-QueueState; Update-Status
          continue
        }
        $err = Test-PostUpdate -NewSlug $slug
        if ($null -ne $err) {
          Fail ("POST-UPDATE VALIDATION FAILED after '{0}': {1}. Manifest may need restore from backup; coordinator halted." -f $slug, $err)
        }
        $expectedScopeHashes[$slug] = (Canon-Hash $rec)
        try { Add-Content -LiteralPath $completionsPath -Value (($rec | ConvertTo-Json -Depth 20 -Compress)) -ErrorAction SilentlyContinue } catch {}
        $script:done += $slug; $qs[$slug].state = "done"
        Write-Host ("OK {0}: {1} rows, source={2}, manifest updated atomically" -f $slug, $rec.importedRowCount, $rec.sourceMethod)
      } else {
        $script:failed += $slug; $qs[$slug].state = "failed"
        Write-Warning ("FAIL {0}: result verification failed ({1}); NOT marked complete; artifacts kept at {2}" -f $slug, $v.reason, $e.jobRoot)
      }
    } else {
      $logText = ""
      try { $logText = Get-Content -LiteralPath (Join-Path $e.jobRoot "job.log") -Raw -ErrorAction SilentlyContinue } catch {}
      $isR2Transient = ($logText -match "step 13: R2 upload failed")
      if ($isR2Transient -and ($qs[$slug].attempts -lt $MaxLaunchesPerSlug)) {
        $qs[$slug].state = "queued"
        Write-Warning ("RETRY-QUEUED {0}: R2 transient PUT signature (attempt {1}/{2}); validated artifacts reused from {3}" -f $slug, ($qs[$slug].attempts), $MaxLaunchesPerSlug, $e.jobRoot)
      } else {
        $script:failed += $slug; $qs[$slug].state = "failed"
        Write-Warning ("FAIL {0} (exit={1}); NOT marked complete; artifacts kept at {2}" -f $slug, $r.Exit, $e.jobRoot)
      }
    }
    $running.Remove($slug)
    Save-QueueState; Update-Status
  }
  return $reaped
}
function Test-Deadlines() {
  # Post-gate hang guard: a worker that never finishes (Overpass/D1/wrangler
  # hang) must not hold its slot forever. Fail closed, keep artifacts.
  foreach ($slug in @($running.Keys)) {
    $e = $running[$slug]
    if (((Get-Date) -gt $e.deadline)) {
      try { $st = "$($e.job.State)" } catch { $st = "Unknown" }
      if ($st -eq "Running") {
        try { Stop-Job -Job $e.job -ErrorAction SilentlyContinue } catch {}
        $r = Collect-ScopeJob $e.job
        try { Remove-Job -Job $e.job -Force -ErrorAction SilentlyContinue } catch {}
        $script:failed += $slug; $qs[$slug].state = "failed"; Save-QueueState
        Write-Warning ("FAIL {0}: worker deadline exceeded (4h); stopped; NOT marked complete; artifacts kept at {1}" -f $slug, $e.jobRoot)
      }
      $running.Remove($slug)
      Update-Status
    }
  }
}

Step ("starting: queue={0} MaxParallel={1}" -f ($Queue -join ","), $MaxParallel)
Update-Status
foreach ($slug in $Queue) {
  # Pre-skip anything already complete+validated (resume-safe, deterministic order kept at launch).
  $mf = Read-ManifestFresh -Path $ManifestPath
  $sc = Get-ScopeUnit -manifest $mf -Slug $ScopeSlug
  $prop = $null
  if ($null -ne $sc.completedSubunits) { $prop = $sc.completedSubunits.PSObject.Properties[$slug] }
  if (($null -ne $prop) -and (Is-CompleteRecord $prop.Value)) {
    $skipped += $slug; $qs[$slug].state = "skipped"; Save-QueueState
    Write-Host "SKIP $slug : already completed+validated"
  }
}
Update-Status

while ($true) {
  $null = Reap-Finished
  Test-Deadlines
  $pending = @($Queue | Where-Object { ($qs[$_].state -eq "queued") -and (-not $running.ContainsKey($_)) })
  while (($running.Count -lt $MaxParallel) -and ($pending.Count -gt 0)) {
    $slug = $pending[0]
    $pending = @($pending | Select-Object -Skip 1)
    # Fresh skip-check at launch (never process an already-complete slug).
    $mf = Read-ManifestFresh -Path $ManifestPath
    $sc = Get-ScopeUnit -manifest $mf -Slug $ScopeSlug
    $prop = $null
    if ($null -ne $sc.completedSubunits) { $prop = $sc.completedSubunits.PSObject.Properties[$slug] }
    if (($null -ne $prop) -and (Is-CompleteRecord $prop.Value)) {
      $skipped += $slug; $qs[$slug].state = "skipped"; Save-QueueState; Update-Status
      Write-Host "SKIP $slug : already completed+validated"
      continue
    }
    while ((Free-RamGB) -lt $MinFreeRamGBToLaunch) {
      Write-Warning ("low RAM ({0:N2} GB free); delaying launch of {1}" -f (Free-RamGB), $slug)
      Start-Sleep -Seconds 60
      $null = Reap-Finished
      Test-Deadlines
      Update-Status
    }
    while ((Drive-FreeGB -Path $JobsRoot) -lt $MinDiskFreeGB) {
      # Best-effort source restore before halting (next run also restores).
      try {
        Update-ManifestScopeAtomic -Path $ManifestPath -ScopeSlug $ScopeSlug `
          -ScopeFields @{ source = $scopeIndexUrl } -SubunitSlug $null -SubunitRecord $null
      } catch {}
      Fail ("disk headroom < $MinDiskFreeGB GB -- free space before continuing (fail closed)")
    }
    $pbfUrl = $SubunitPbf[$slug]
    if (-not $bboxCache.ContainsKey($slug)) {
      $rb = Resolve-SubunitBbox -Slug $slug -PbfUrl $pbfUrl -manifest $mf -ScopeSlug $ScopeSlug
      if ($null -eq $rb) { $failed += $slug; $qs[$slug].state = "failed"; Save-QueueState; Update-Status;
        Write-Warning "FAIL $slug : no authoritative bbox (manifest/.poly); NOT marked complete"; continue }
      $claimant = Test-SubunitBundleKeyFree -Slug $slug -BundleBase $BundleBase -manifest $mf -ScopeSlug $ScopeSlug
      if ($null -ne $claimant) { $failed += $slug; $qs[$slug].state = "failed"; Save-QueueState; Update-Status;
        Write-Warning "FAIL $slug : bundle key $slug.ndjson already claimed by $claimant; disambiguate before launch (NOT marked complete)"; continue }
      $bboxCache[$slug] = $rb
      $bp = Join-Path (Join-Path $JobsRoot $slug) "bbox-provenance.json"
      New-Item -ItemType Directory -Path (Join-Path $JobsRoot $slug) -Force | Out-Null
      Write-JsonAtomic -Path $bp -obj ([ordered]@{ slug = $slug; bbox = $rb.bbox; bboxSource = $rb.bboxSource; pbfUrl = $pbfUrl })
    }
    $rb = $bboxCache[$slug]
    # SOURCE GATE (serial): point scope.source at this subunit, launch, wait
    # for the worker's [0b/18] marker (manifest read done) or worker death.
    try {
      Update-ManifestScopeAtomic -Path $ManifestPath -ScopeSlug $ScopeSlug `
        -ScopeFields @{ source = $pbfUrl } -SubunitSlug $null -SubunitRecord $null
    } catch {
      Fail ("source-gate manifest update failed for '{0}': {1} (fail closed)" -f $slug, $_.Exception.Message)
    }
    $jobRoot = Join-Path $JobsRoot $slug
    New-Item -ItemType Directory -Path $jobRoot -Force | Out-Null
    # Gate marker must be deleted synchronously HERE: the worker's own delete
    # races Start-Job spawn, and a stale marker would false-release the source
    # gate before the worker's step-0 manifest read (cross-subunit source risk).
    Remove-Item -LiteralPath (Join-Path $jobRoot ".gate-0b") -Force -ErrorAction SilentlyContinue
    $qs[$slug].attempts = [int]$qs[$slug].attempts + 1
    $qs[$slug].state = "running"
    Save-QueueState
    $j = Start-Job -Name ("scope-" + $slug) -ScriptBlock $jobScript -ArgumentList @(
      $repoRoot, $jobRoot, $ScopeSlug, $slug, $rb.bbox,
      $StagingDb, $StagingWorker, $BundleBase, $D1Chunk,
      ,$QueryPrimaryEndpoints, ,$QueryFallbackEndpoints, $QueryMaxTileDeg)
    $running[$slug] = @{ job = $j; jobRoot = $jobRoot; bbox = $rb.bbox; bboxSource = $rb.bboxSource; pbfUrl = $pbfUrl; deadline = (Get-Date).AddHours(4) }
    Write-Host ("[scope-coord] launched {0} (attempt {1}, bbox={2}) -- waiting source gate" -f $slug, $qs[$slug].attempts, $rb.bbox)
    Update-Status
    $gateOk = $false
    $gateDeadline = (Get-Date).AddMinutes($GateTimeoutMin)
    $gateMarker = Join-Path $jobRoot ".gate-0b"
    while ((Get-Date) -lt $gateDeadline) {
      if (Test-Path -LiteralPath $gateMarker) { $gateOk = $true; break }
      try { $st = "$($j.State)" } catch { $st = "Unknown" }
      if ($st -ne "Running") { break }
      $null = Reap-Finished   # keep other workers' completions flowing while gated
      Test-Deadlines
      if (-not $running.ContainsKey($slug)) { break }  # reaped (finished fast or gate-broken)
      Start-Sleep -Seconds 5
    }
    if ((-not $gateOk) -and ($running.ContainsKey($slug))) {
      try { $st = "$($j.State)" } catch { $st = "Unknown" }
      if ($st -eq "Running") {
        # Gate timeout with a live worker: kill it fail-closed (its manifest
        # read timing is unknown, so the gate cannot advance safely).
        try { Stop-Job -Job $j -ErrorAction SilentlyContinue } catch {}
        $r = Collect-ScopeJob $j
        try { Remove-Job -Job $j -Force -ErrorAction SilentlyContinue } catch {}
        $running.Remove($slug)
        $failed += $slug; $qs[$slug].state = "failed"; Save-QueueState; Update-Status
        Write-Warning ("FAIL {0}: source-gate timeout (no [0b/18] in {1} min); worker stopped; NOT marked complete" -f $slug, $GateTimeoutMin)
      }
      # else: worker died pre-gate -> Reap-Finished will collect it next pass.
    } elseif ($gateOk) {
      Write-Host ("[scope-coord] source gate released for {0}" -f $slug)
    }
    $pending = @($Queue | Where-Object { ($qs[$_].state -eq "queued") -and (-not $running.ContainsKey($_)) })
  }
  $activeStates = @($Queue | Where-Object { ($qs[$_].state -eq "queued") -or ($qs[$_].state -eq "running") -or ($running.ContainsKey($_)) })
  if (($activeStates.Count -eq 0) -and ($running.Count -eq 0)) { break }
  Update-Status
  Start-Sleep -Seconds 15
}

$null = Reap-Finished
# Final ensure: scope.source back to the index. Completions while the pool was
# active intentionally leave the last-launched subunit PBF in place (gate safety).
$mfEnd = Read-ManifestFresh -Path $ManifestPath
$scEnd = Get-ScopeUnit -manifest $mfEnd -Slug $ScopeSlug
if ("$($scEnd.source)" -ne $scopeIndexUrl) {
  Update-ManifestScopeAtomic -Path $ManifestPath -ScopeSlug $ScopeSlug `
    -ScopeFields @{ source = $scopeIndexUrl } -SubunitSlug $null -SubunitRecord $null
  $mChk = Read-ManifestFresh -Path $ManifestPath
  $scChk = Get-ScopeUnit -manifest $mChk -Slug $ScopeSlug
  foreach ($k in $expectedScopeHashes.Keys) {
    $pp = $scChk.completedSubunits.PSObject.Properties[$k]
    if (($null -eq $pp) -or ((Canon-Hash $pp.Value) -ne $expectedScopeHashes[$k])) {
      Fail ("final source-restore validation failed at subunit '{0}'; coordinator halted" -f $k)
    }
  }
  Write-Host "final source-restore ok (scope.source=$scopeIndexUrl)"
}
$elapsed = (Get-Date) - $t0
Step "scope-parallel complete"
Write-Host ("queue: " + ($Queue -join ", "))
Write-Host ("successful (" + $done.Count + "): " + ($done -join ", "))
Write-Host ("failed (" + $failed.Count + "): " + ($failed -join ", "))
Write-Host ("skipped (" + $skipped.Count + "): " + ($skipped -join ", "))
Write-Host ("elapsed: {0:N1} min" -f $elapsed.TotalMinutes)
Write-Host ("disk free now: {0:N1} GB" -f (Drive-FreeGB -Path $JobsRoot))
try { Remove-Item -LiteralPath $lockPath -Force -ErrorAction SilentlyContinue } catch {}
if ($failed.Count -gt 0) {
  Write-Host ("FAILED TERRITORIES (fail closed, NOT marked complete): " + ($failed -join ", "))
  Write-Host "rerun this script to resume (done/skipped stay; failed need review first)"
  exit 1
}
