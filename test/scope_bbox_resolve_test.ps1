#Requires -Version 5.1
# Focused regression test for the 2026-09-17 georgia.ndjson collision fix.
# Extracts the REAL Resolve-SubunitBbox / Test-SubunitBundleKeyFree /
# Get-ScopeUnit functions from each scope coordinator and asserts:
#   1. a foreign same-slug unit bbox is never inherited across scopes
#   2. a scope's own prior subunit bbox is still reused (resume)
#   3. an already-claimed bundle key fails closed with the claimant named
#   4. a free key (or own same-slug resume) passes
# No network: the .poly fallback is never reached (non-.pbf probe URLs).
# Usage: powershell -ExecutionPolicy Bypass -File test/scope_bbox_resolve_test.ps1
$ErrorActionPreference = 'Stop'
$failures = 0
function Assert([string]$name, [bool]$cond, [string]$detail) {
  if ($cond) { Write-Host "PASS $name" }
  else { $script:failures++; Write-Warning "FAIL $name ($detail)" }
}
function Load-CoordFunctions([string]$Path) {
  $text = Get-Content -LiteralPath $Path -Raw
  $out = @()
  foreach ($fname in @('Get-ScopeUnit', 'Resolve-SubunitBbox', 'Test-SubunitBundleKeyFree')) {
    $m = [regex]::Match($text, "(?ms)^function $fname\(.*?^\}")
    if (-not $m.Success) { throw "function $fname not found in $Path" }
    $out += $m.Groups[0].Value
  }
  return $out
}
function New-FixtureManifest() {
  # Foreign country-Georgia WITH a Caucasus bbox; US scope with no georgia
  # subunit yet; one free slug ('nevada' has no bbox anywhere).
  $json = @'
{"macros": [
  {"macro": 7, "units": [
    {"slug": "georgia", "bbox": "41.05117,39.88093,43.5899,46.73959",
     "bboxSource": "official Geofabrik georgia.poly (https://download.geofabrik.de/europe/georgia.poly), south/west/north/east = min/max of 549 polygon vertices",
     "bundleUrls": ["https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1/georgia.ndjson"]}
  ]},
  {"macro": 3, "units": [
    {"slug": "us-STATES-SEQUENTIAL", "completedSubunits": {}}
  ]}
]}
'@
  return ($json | ConvertFrom-Json)
}
foreach ($coord in @('tool/worldwide_scope_us_parallel.ps1', 'tool/worldwide_scope_parallel.ps1')) {
  $scopeSlug = 'us-STATES-SEQUENTIAL'
  if ($coord -match 'scope_parallel\.ps1$') { $scopeSlug = 'africa-REMAINING-SEQUENTIAL' }
  foreach ($src in (Load-CoordFunctions -Path $coord)) { Invoke-Expression $src }
  $mf = New-FixtureManifest
  if ($scopeSlug -eq 'africa-REMAINING-SEQUENTIAL') {
    # Rename the placeholder slug so the fixture matches this coordinator.
    $mf.macros[1].units[0].slug = 'africa-REMAINING-SEQUENTIAL'
  }
  $probePbf = 'https://example.invalid/x-latest.osm.txt'
  # 1. cross-tree bbox must NOT be inherited (falls through to poly -> $null here, no network).
  $r1 = Resolve-SubunitBbox -Slug 'georgia' -PbfUrl $probePbf -manifest $mf -ScopeSlug $scopeSlug
  Assert "$coord cross-tree bbox refused" ($null -eq $r1) "expected null, got $($r1 | ConvertTo-Json -Compress)"
  # 2. own prior scope record IS reused.
  $mf.macros[1].units[0].completedSubunits | Add-Member -NotePropertyName 'georgia' -NotePropertyValue ([PSCustomObject]@{ bbox = '1,2,3,4'; bboxSource = 'prior scope record' }) -Force
  $r2 = Resolve-SubunitBbox -Slug 'georgia' -PbfUrl $probePbf -manifest $mf -ScopeSlug $scopeSlug
  Assert "$coord scope-local reuse" (($null -ne $r2) -and ($r2.bbox -eq '1,2,3,4')) "got $($r2 | ConvertTo-Json -Compress)"
  # 3. claimed bundle key names the claimant.
  $mf2 = New-FixtureManifest
  if ($scopeSlug -eq 'africa-REMAINING-SEQUENTIAL') { $mf2.macros[1].units[0].slug = 'africa-REMAINING-SEQUENTIAL' }
  $c1 = Test-SubunitBundleKeyFree -Slug 'georgia' -BundleBase 'https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1' -manifest $mf2 -ScopeSlug $scopeSlug
  Assert "$coord key conflict named" ($c1 -eq 'georgia') "got '$c1'"
  # 4. free key passes; own same-slug resume passes.
  $c2 = Test-SubunitBundleKeyFree -Slug 'nevada' -BundleBase 'https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1' -manifest $mf2 -ScopeSlug $scopeSlug
  Assert "$coord free key passes" ($null -eq $c2) "got '$c2'"
  $mf2.macros[1].units[0].completedSubunits | Add-Member -NotePropertyName 'nevada' -NotePropertyValue ([PSCustomObject]@{ bundleUrls = @('https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1/nevada.ndjson') }) -Force
  $c3 = Test-SubunitBundleKeyFree -Slug 'nevada' -BundleBase 'https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1' -manifest $mf2 -ScopeSlug $scopeSlug
  Assert "$coord own-resume passes" ($null -eq $c3) "got '$c3'"
}
if ($failures -gt 0) { Write-Error "$failures focused test(s) failed"; exit 1 }
Write-Host 'scope bbox/key guard tests: all passed'
exit 0
