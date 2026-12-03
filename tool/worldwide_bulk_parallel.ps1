#Requires -Version 5.1
<#
.SYNOPSIS
  VANTERA worldwide BULK parallel orchestrator (staging-only, HDD deadline strategy).

.DESCRIPTION
  Runs up to -MaxParallel bulk sources CONCURRENTLY (default 3), each in an
  isolated D:\vantera-bulk\jobs\<SourceName> workspace via
  tool/worldwide_bulk.ps1 (all existing validation gates preserved: md5
  fail-closed, ONE partitioned extraction + audit sum + boundary audit,
  per-unit steps 6-17 unchanged, fail-closed per unit, atomic manifest
  updates, cleanup).

  Isolation (no shared mutable files between concurrent sources):
    - BulkRoot  = <job>\<SourceName>            (sources + elements-<name>)
    - BuildRoot = <job>\<SourceName>\build      (worldwide logs, services, d1, r2)
    - Completed units are skipped downstream (partition still audits them).
    - The ONLY shared mutable state is data/worldwide-coverage.json, guarded
      by a mkdir+PID lock inside Update-ManifestAtomicBulk (no lost updates),
      plus the staging D1 (idempotent upserts, no exact-count assert) and the
      R2 bucket (per-unit keys are independent; the shared manifest.json is
      NOT uploaded per unit in parallel mode -- merged + uploaded once here).

  HDD-aware scheduling: Geofabrik downloads (network-bound) run in parallel,
  but the 2-pass PBF partition phase (CPU-hot: measured ~1.3 MB/s
  single-thread, Sweden 778 MB in 634 s) is gated by a token pool
  (-MaxPartitionTokens, default 3) enforced INSIDE worldwide_bulk.ps1 around
  the partition step only. Sources >10 GB (S1/S2/S6) take 2 tokens so the two
  giants never partition simultaneously; small sources take 1. Downstream
  per-unit work (normalize/D1/R2/API, small files) is unbounded up to
  -MaxParallel.

  Failure isolation: a failed source is recorded and does NOT stop or corrupt
  concurrent sources. Rerunning the same -Batch resumes (completed units stay
  complete; partition is deterministic + atomic).

  Guards: staging-only (refuses prod D1/worker), D: free >= 50 GB + batch
  total + 10 GB margin before starting, md5 fail-closed per source.

.EXAMPLE
  # Batch 1: smallest sources first (proves the orchestrator at low risk)
  powershell -ExecutionPolicy Bypass -File tool/worldwide_bulk_parallel.ps1 `
    -Batch S3,S7,S4 -MaxParallel 3 `
    -StagingDb vantera-staging `
    -StagingWorker https://vantera-api-staging.faides-sankalp.workers.dev `
    -BundleBase https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1
#>
param(
  [string[]]$Batch = @("S3", "S7", "S4", "S5", "S8", "S6", "S2", "S1"),
  [int]$MaxParallel = 3,
  [int]$MaxPartitionTokens = 3,
  [Parameter(Mandatory = $true)][string]$StagingDb,
  [Parameter(Mandatory = $true)][string]$StagingWorker,
  [Parameter(Mandatory = $true)][string]$BundleBase,
  [string]$ManifestPath = "data/worldwide-coverage.json",
  [string]$JobsRoot = "D:\vantera-bulk\jobs",
  [int]$D1Chunk = 500,
  [switch]$KeepBulkSource,
  [switch]$DryRun,
  # Contaminated-completion repair: these slugs re-run downstream even when
  # already complete (passed through to worldwide_bulk.ps1 -ReprocessSlugs).
  [string[]]$Reprocess = @()
)

$ErrorActionPreference = "Stop"
$t0 = Get-Date
# `powershell -File ... -Batch S3,S7,S4` arrives as one comma-joined string;
# accept both real arrays and joined strings.
$Batch = @($Batch | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })
$Reprocess = @($Reprocess | ForEach-Object { "$_" -split ',' } | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" })

function Fail([string]$msg) { Write-Error $msg; exit 1 }
function Step([string]$msg) { Write-Host ""; Write-Host "=== [parallel] $msg ===" }

# --- source table: single source of truth for batch composition ---------------
# URLs + unit slugs mirror docs/data/worldwide-bulk-plan.md (authoritative
# Geofabrik extracts; sizes = live HEAD 2026-09-08). Completed units are
# still partitioned for audit but skipped downstream by worldwide_bulk.ps1.
$sources = @{
  S1 = @{ Name = "S1-europe"; Url = "https://download.geofabrik.de/europe-latest.osm.pbf";
          SizeGB = 34.95; Large = $true;
          Units = @("germany","greece","serbia","montenegro","kosovo","macedonia","bosnia-herzegovina","croatia","slovenia","slovakia","hungary","romania","moldova","ukraine","belarus","poland","czech-republic","turkey","georgia","cyprus") }
  S2 = @{ Name = "S2-north-america"; Url = "https://download.geofabrik.de/north-america-latest.osm.pbf";
          SizeGB = 19.34; Large = $true;
          Units = @("canada","greenland","mexico","puerto-rico","us-virgin-islands") }
  S3 = @{ Name = "S3-central-america"; Url = "https://download.geofabrik.de/central-america-latest.osm.pbf";
          SizeGB = 0.79; Large = $false;
          Units = @("belize","guatemala","el-salvador","honduras","nicaragua","costa-rica","panama","bahamas","cuba","jamaica","haiti-and-domrep") }
  S4 = @{ Name = "S4-south-america"; Url = "https://download.geofabrik.de/south-america-latest.osm.pbf";
          SizeGB = 4.12; Large = $false;
          Units = @("brazil","argentina","chile","colombia","peru","venezuela","ecuador","bolivia","paraguay","uruguay","guyana","suriname") }
  S5 = @{ Name = "S5-africa"; Url = "https://download.geofabrik.de/africa-latest.osm.pbf";
          SizeGB = 7.91; Large = $false;
          Units = @("south-africa","tanzania","algeria","angola","somalia","sudan","south-sudan","senegal-and-gambia","sierra-leone","seychelles","sao-tome-and-principe") }
  S6 = @{ Name = "S6-asia"; Url = "https://download.geofabrik.de/asia-latest.osm.pbf";
          SizeGB = 16.26; Large = $true;
          Units = @("armenia","azerbaijan","syria","lebanon","israel-and-palestine","jordan","iraq","iran","gcc-states","afghanistan","kazakhstan","uzbekistan","turkmenistan","kyrgyzstan","tajikistan","india","pakistan","bangladesh","nepal","bhutan","sri-lanka","maldives","china","japan","south-korea","north-korea","taiwan","mongolia","philippines","vietnam","laos","cambodia","thailand","myanmar","malaysia-singapore-brunei","indonesia","east-timor") }
  S7 = @{ Name = "S7-australia-oceania"; Url = "https://download.geofabrik.de/australia-oceania-latest.osm.pbf";
          SizeGB = 1.56; Large = $false;
          Units = @("australia","new-zealand","papua-new-guinea","new-caledonia","fiji","solomon-islands","vanuatu","samoa","tonga","polynesie-francaise","american-oceania","cook-islands","kiribati","marshall-islands","micronesia","nauru","niue","palau","pitcairn-islands","tokelau","tuvalu","wallis-et-futuna","ile-de-clipperton") }
  S8 = @{ Name = "S8-russia"; Url = "https://download.geofabrik.de/russia-latest.osm.pbf";
          SizeGB = 4.16; Large = $false;
          Units = @("russia") }
}

# --- guards (staging-only, never production) ----------------------------------
if ($MaxParallel -lt 1) { Fail "MaxParallel must be >= 1" }
if ($MaxPartitionTokens -lt 1) { Fail "MaxPartitionTokens must be >= 1" }
if ($StagingDb -match "(?i)prod") { Fail "refusing production D1 database '$StagingDb' (staging-only pipeline)" }
if ($StagingWorker -match "(?i)prod\.|/prod|production") { Fail "refusing production worker '$StagingWorker' (staging-only pipeline)" }
if (-not (Test-Path -LiteralPath $ManifestPath)) { Fail "missing $ManifestPath (run from repo root)" }
if (-not (Test-Path -LiteralPath "tool/worldwide_bulk.ps1")) { Fail "missing tool/worldwide_bulk.ps1 (run from repo root)" }
foreach ($b in $Batch) { if (-not $sources.ContainsKey($b)) { Fail "unknown batch key '$b' (want one of $($sources.Keys -join ','))" } }

$plan = @($Batch | ForEach-Object { $sources[$_] })
$batchGB = ($plan | ForEach-Object { $_.SizeGB } | Measure-Object -Sum).Sum
$batchUnits = ($plan | ForEach-Object { $_.Units.Count } | Measure-Object -Sum).Sum
New-Item -ItemType Directory -Path $JobsRoot -Force | Out-Null
$bulkDriveRoot = [IO.Path]::GetPathRoot((Resolve-Path -LiteralPath $JobsRoot).Path)
$drvName = $bulkDriveRoot.TrimEnd('\').TrimEnd(':')
if ($drvName -eq "") { $drvName = (Get-Location).Drive.Name }
$freeGB = (Get-PSDrive -Name $drvName).Free / 1GB
Write-Host ("batch: {0} ({1} units, {2:N1} GB PBFs, MaxParallel={3}, partitionTokens={4})" -f ($Batch -join "+"), $batchUnits, $batchGB, $MaxParallel, $MaxPartitionTokens)
Write-Host ("jobs root: {0} (drive {1}: free {2:N1} GB; need >= {3:N0} GB = 50 + batch + 10 margin)" -f $JobsRoot, $drvName, $freeGB, (50 + $batchGB + 10))
if ($freeGB -lt (50 + $batchGB + 10)) { Fail "HDD headroom insufficient for batch peak -- free space first" }

if ($DryRun) {
  foreach ($s in $plan) {
    $tok = if ($s.Large) { "partition-tokens=ALL(exclusive)" } else { "partition-tokens=1" }
    Write-Host ("  DRY {0} {1:N2}GB {2}u {3} workspace={4}" -f $s.Name, $s.SizeGB, $s.Units.Count, $tok, (Join-Path $JobsRoot $s.Name))
  }
  Write-Host "dry run ok (no downloads, no D1/R2, manifest untouched)"
  if ($Reprocess.Count -gt 0) { Write-Host ("reprocess: " + ($Reprocess -join ", ")) }
  exit 0
}

# --- per-source job (self-contained: runs in its own process) -----------------
# Thin wrapper: all gates live in worldwide_bulk.ps1 (md5, token-gated
# partition + audits, per-unit steps 6-17, locked manifest updates). Tokens
# gate ONLY the partition phase inside bulk; downloads (before) and per-unit
# downstream (after) run fully parallel up to -MaxParallel.
$jobScript = {
  param([string]$RepoRoot, [string]$JobRoot, [string]$TokenDir, [int]$TokensTotal,
        [string]$SourceName, [string]$SourceUrl, [string[]]$Units, [int]$NeedTokens,
        [string]$StagingDb, [string]$StagingWorker, [string]$BundleBase,
        [string]$ManifestPath, [int]$D1Chunk, [bool]$Keep, [string[]]$Reprocess)
  $ErrorActionPreference = "Continue"
  Set-Location -LiteralPath $RepoRoot
  $log = Join-Path $JobRoot "job.log"
  Start-Transcript -Path $log -Append | Out-Null
  $code = 1
  try {
    $args = @("-SourceName", $SourceName, "-SourceUrl", $SourceUrl, "-Units", ($Units -join ","),
      "-StagingDb", $StagingDb, "-StagingWorker", $StagingWorker,
      "-BundleBase", $BundleBase, "-ManifestPath", $ManifestPath,
      "-BulkRoot", $JobRoot, "-BuildRoot", (Join-Path $JobRoot "build"),
      "-D1Chunk", "$D1Chunk", "-SkipR2ManifestUpload",
      "-PartitionTokenDir", $TokenDir, "-PartitionTokensNeeded", "$NeedTokens",
      "-PartitionTokensTotal", "$TokensTotal")
    if ($Reprocess.Count -gt 0) { $args += @("-ReprocessSlugs", ($Reprocess -join ",")) }
    if ($Keep) { $args += "-KeepBulkSource" }
    & powershell -ExecutionPolicy Bypass -File "tool/worldwide_bulk.ps1" @args
    $code = $LASTEXITCODE
  } catch {
    Write-Host "[${SourceName}] JOB ERROR: $($_.Exception.Message)"
    $code = 1
  } finally {
    Write-Host "[${SourceName}] exit=$code"
    try { Stop-Transcript | Out-Null } catch {}
  }
  return $code
}

$repoRoot = (Get-Location).Path
$tokenDir = Join-Path $JobsRoot "_tokens"
New-Item -ItemType Directory -Path $tokenDir -Force | Out-Null
# A failed child must NEVER kill the orchestrator (PS 5.1 rethrows child
# Write-Error records out of Receive-Job, which is lethal under Stop): all
# collection goes through Collect-JobBulk with silenced streams + try/catch.
function Collect-JobBulk($j) {
  $exitText = ""
  $state = ""
  try { $state = "$($j.State)" } catch { $state = "Unknown" }
  try {
    $prevEAP = $ErrorActionPreference
    $ErrorActionPreference = "SilentlyContinue"
    try {
      $out = Receive-Job -Job $j -ErrorAction SilentlyContinue -WarningAction SilentlyContinue
      $exitText = ($out | ForEach-Object { "$_".Trim() } | Where-Object { $_ -ne "" } | Select-Object -Last 1)
    } finally { $ErrorActionPreference = $prevEAP }
  } catch { $exitText = "" }
  try { $state = "$((Get-Job -Id $j.Id -ErrorAction SilentlyContinue).State)" } catch {}
  if ([string]::IsNullOrWhiteSpace($exitText)) { $exitText = "NO-OUTPUT" }
  return @{ Exit = $exitText; State = $state }
}
# Stale tokens from a killed orchestrator are reclaimed by holder-PID liveness
# inside the job; drop only ancient (>12h) strays up front.
foreach ($stray in (Get-ChildItem -LiteralPath $tokenDir -Filter "*.tok" -ErrorAction SilentlyContinue)) {
  if (((Get-Date) - $stray.LastWriteTime).TotalHours -gt 12) { Remove-Item -Force -LiteralPath $stray.FullName -ErrorAction SilentlyContinue }
}

Step "launching $($plan.Count) sources (MaxParallel=$MaxParallel)"
$running = @()
$results = @{}
foreach ($s in $plan) {
  while (@($running | Where-Object { $_.State -eq "Running" }).Count -ge $MaxParallel) {
    $done = Wait-Job -Job $running -Any
    foreach ($j in $done) {
      $r = Collect-JobBulk $j
      $results[$j.Name] = $r
      Write-Host ("[parallel] job {0} finished (state={1}, exit={2})" -f $j.Name, $r.State, $r.Exit)
      Remove-Job -Job $j -Force -ErrorAction SilentlyContinue
    }
    $running = @($running | Where-Object { $_.State -eq "Running" })
  }
  $jobRoot = Join-Path $JobsRoot $s.Name
  New-Item -ItemType Directory -Path $jobRoot -Force | Out-Null
  # Large sources (>10 GB PBF) take 2 tokens so the two giants never
  # partition simultaneously; small sources take 1.
  $need = if ($s.Large) { 2 } else { 1 }
  if ($need -gt $MaxPartitionTokens) { $need = $MaxPartitionTokens }
  $j = Start-Job -Name $s.Name -ScriptBlock $jobScript -ArgumentList @(
    $repoRoot, $jobRoot, $tokenDir, $MaxPartitionTokens,
    $s.Name, $s.Url, $s.Units, $need,
    $StagingDb, $StagingWorker, $BundleBase,
    $ManifestPath, $D1Chunk, [bool]$KeepBulkSource, $Reprocess)
  $running += $j
  Write-Host ("[parallel] started {0} ({1:N2} GB, {2} units, tokens={3})" -f $s.Name, $s.SizeGB, $s.Units.Count, $need)
}
foreach ($j in $running) {
  $null = Wait-Job -Job $j
  $r = Collect-JobBulk $j
  $results[$j.Name] = $r
  Write-Host ("[parallel] job {0} finished (state={1}, exit={2})" -f $j.Name, $r.State, $r.Exit)
  Remove-Job -Job $j -Force -ErrorAction SilentlyContinue
}

# --- R2 manifest merge (single writer: no clobber) -----------------------------
Step "merging R2 bucket manifest (single upload)"
$failed = @($results.Keys | Where-Object { "$($results[$_].Exit)" -ne "0" })
$finalSvc = Join-Path $JobsRoot "_final\services"
$finalR2 = Join-Path $JobsRoot "_final\r2"
New-Item -ItemType Directory -Path $finalSvc -Force | Out-Null
New-Item -ItemType Directory -Path $finalR2 -Force | Out-Null
$copied = 0
foreach ($dir in @("build/services") + @($plan | ForEach-Object { Join-Path (Join-Path $JobsRoot $_.Name) "build\services" })) {
  if (-not (Test-Path -LiteralPath $dir)) { continue }
  foreach ($f in (Get-ChildItem -LiteralPath $dir -Filter "*.ndjson" -ErrorAction SilentlyContinue)) {
    Copy-Item -LiteralPath $f.FullName -Destination (Join-Path $finalSvc $f.Name) -Force
    $copied++
  }
}
if ($copied -gt 0) {
  dart run tool/publish_bundles.dart --dir $finalSvc --out $finalR2
  if ($LASTEXITCODE -ne 0) { Fail "final publish_bundles failed (exit=$LASTEXITCODE); unit bundles are already in R2, only the index is pending" }
  $man = Join-Path $finalR2 "manifest.json"
  Write-Host "wrangler r2 object put vantera-bundles-staging/bundles/v1/manifest.json --file $man --remote"
  wrangler r2 object put vantera-bundles-staging/bundles/v1/manifest.json --file $man --remote
  if ($LASTEXITCODE -ne 0) { Fail "final R2 manifest upload failed; unit bundles are already in R2, re-upload the index manually" }
  Write-Host "R2 manifest merged ok ($copied bundles indexed)"
} else {
  Write-Host "no bundles staged (all sources failed before publish); manifest left untouched"
}

# --- summary -------------------------------------------------------------------
$elapsed = (Get-Date) - $t0
function Is-CompleteNow($u) { return ($u.d1ImportStatus -eq "staging-imported") -and ($u.validationStatus -eq "passed") }
$manifest2 = Get-Content -LiteralPath $ManifestPath -Raw | ConvertFrom-Json
$remaining = @()
foreach ($m in ($manifest2.macros | Sort-Object macro)) { foreach ($u in $m.units) {
  if (-not (Is-CompleteNow $u)) { $remaining += $u.slug }
} }
Step "batch $($Batch -join '+') complete"
foreach ($k in $results.Keys) { Write-Host ("  job[{0}] state={1} exit={2} log={3}" -f $k, $results[$k].State, ($results[$k].Exit -join ","), (Join-Path (Join-Path $JobsRoot $k) "job.log")) }
Write-Host ("failed sources (" + $failed.Count + "): " + ($failed -join ", "))
Write-Host ("elapsed: {0:N1} min" -f $elapsed.TotalMinutes)
Write-Host ("bulk drive free now: {0:N1} GB" -f ((Get-PSDrive -Name $drvName).Free / 1GB))
Write-Host ("remaining queued worldwide: " + $remaining.Count)
if ($failed.Count -gt 0) {
  Write-Host ("rerun: -Batch " + ($failed -join ",") + " (completed units stay complete)")
  exit 1
}
