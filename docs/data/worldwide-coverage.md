# VANTERA worldwide coverage report (human-readable; generated 2026-09-06)

> Machine truth: `data/worldwide-coverage.json` (schema v2, 2 covered, 152 queued).
> Contract: `docs/data/worldwide-service-pipeline.md`.
> Sizes: live Geofabrik index observed 2026-09-01/04 (`observed-…`) or
> `tbd-runtime` (small files, confirmed at execution). “Covered” means
> imported + validated OSM-derived data (Faroe Islands 31 stops, Iceland
> 688 stops — both OSM → D1 → authenticated Worker → R2 → HTTPS →
> decodeBundle verified in staging).

## Coverage today

- Covered: **2** (faroe-islands, iceland). Staging-verified; see manifest
  `sourceDate/checksum/importedRowCount/bundleCount/bundleUrls/
  d1ImportStatus/validationStatus` plus `apiVerifyBbox/apiVerifyMode`.
- Queued: all remaining macros. Unavailable/no source: 6 (south-georgia,
  western-sahara-separate-file, yemen, oman-standalone, vatican-city,
  san-marino — all with a documented fallback inside a neighboring extract
  except Yemen/South-Georgia which need an OSMF/other source).
- Intentionally excluded: Antarctica (extract exists, no vanlife targets).

## The 10 macro processes

| # | Macro | Units | Sources | Largest single | Peak local |
|---|---|---|---|---|---|
| 1 | Northern + Western Europe | 21 | ~19 GB | France 4.7 GB | ~14 GB |
| 2 | Southern + Eastern Europe | 22 | ~14.5 GB | Russia 3.9 GB | ~12 GB |
| 3 | North America | 5 groups | ~17.3 GB | Canada 6.0 GB (USA split into states, ≤ ~3.8 GB group) | ~18 GB worst single (Canada); USA groups ≤ ~11 GB |
| 4 | Central America + Caribbean (+Mexico) | 17 | ~1.4 GB | Mexico 614 MB | ~4 GB |
| 5 | South America | 13 | ~3.8 GB | Brazil 1.9 GB | ~6 GB |
| 6 | Africa | 12 groups | ~7.4 GB | Tanzania 672 MB | ~3 GB |
| 7 | Middle East + Central Asia | 19 | ~2.5 GB | Turkey 614 MB | ~3 GB |
| 8 | South Asia | 7 | ~2.64 GB | India 1.6 GB | ~5 GB |
| 9 | East + Southeast Asia | 15 | ~8 GB | Japan 2.3 GB | ~7 GB |
| 10 | Oceania + remaining territories | 24 | ~1.5 GB | Australia 916 MB | ~3 GB |

Totals: **~78 GB sources** (Drive archive), **max allowed single 4.7 GB**
(France; US-full 11.3 GB forbidden), **peak local ≤ ~18 GB** (Canada unit;
typical units ≤ 14 GB) — inside the 35 GB guard with ≥ 15 GB headroom on the
current 55.7 GB-free drive. D1 rows / R2 bytes / wall-time: TBD after pilot
(pilot calibrates rows-per-GB, bytes-per-row, min-per-GB; then extrapolate).

## Edge cases (explicit)

- Small islands / island states: first pilot IS one (Faroe 7.4 MB); Oceania
  macro lists 20+ micro-extracts individually (Cook 0.9 MB … Clipperton 41 KB).
- Overseas territories: Guadeloupe/Martinique/Guyane/Reunion/Mayotte via France
  tree; Bermuda/Falklands via UK tree; Puerto Rico/USVI via US tree;
  American Oceania combined — each pinned to exactly one macro (no double count).
- No-convenient-extract: Western Sahara (inside Morocco), Vatican/San Marino
  (inside Italy), Oman (inside GCC), South Georgia + Yemen (no file → recorded
  `unavailable-no-source`, need OSMF/other source, never silently claimed).
- Boundary-crossing: France file = metropolitan only (note in manifest);
  Turkey/Georgia/Cyprus processed in macro 7 by policy; Mexico in macro 4 by
  policy; Russia top-level file processed in macro 2 by policy.
- Combined extracts (double-count traps): Haiti+DomRep, Senegal+Gambia,
  Malaysia+Singapore+Brunei, Israel+Palestine, GCC, Indonesia+Timor — each
  imported ONCE in its macro. US “special” overlapping regions are FORBIDDEN;
  states only.

## Exact first region (pilot — run this, nothing else, first)

- Unit `faroe-islands`, macro 1. Source + checksum:
  `https://download.geofabrik.de/europe/faroe-islands-latest.osm.pbf` (7.4 MB),
  same URL + `.md5`. Bbox `61.3,-7.6,62.4,-6.0` (south,west,north,east). Expected local < 50 MB.
- Why this one: smallest full-country European extract exercising the entire
  18-step contract (download→checksum→extract→normalize→D1→staging→API→R2→
  verify→cleanup) AND an island edge case; failure blast radius ~zero.

```powershell
# 0. preflight: repo root, free space, staging names
Test-Path -LiteralPath "data/worldwide-coverage.json"
Get-PSDrive C | Format-Table Name, @{n='FreeGB';e={[math]::Round($_.Free/1GB,1)}}
node --version; dart --version; wrangler --version

# 1-18. full contract for the pilot unit (staging only; --remote; guarded)
powershell -ExecutionPolicy Bypass -File tool/worldwide_process.ps1 `
  -Slug "faroe-islands" -RegionLabel "faroe-islands" `
  -Bbox "-7.6,61.3,-6.0,62.4" -StagingDb "vantera-staging" `
  -StagingWorker "https://<staging-worker-host>" `
  -BundleBase "https://<staging-worker-host>/bundles/v1" `
  -SkipDriveArchive

# validation commands (inside the script AND re-runnable standalone)
# D1 count moved exactly by the chunk rows on first load, static on rerun:
wrangler d1 execute vantera-staging --remote --command "SELECT COUNT(*) AS c FROM service_points;" --json
# staging API sample (versioned route + identity; bbox must return rows with ODbL licence block):
# small regions use the full bbox; regions wider than 3° use the deterministic
# <=3° center tile recorded as apiVerifyBbox (see pipeline doc “Step 11 large-bbox rule”):
# Invoke-WebRequest -Uri "https://<staging-worker-host>/v1/service/points?south=61.3&west=-7.6&north=62.4&east=-6.0" -Headers @{"x-anonymous-id"="<uuid>"} -OutFile build/worldwide/faroe-islands/api-points.json
# bundle round-trip after R2 upload:
Invoke-WebRequest -Uri "https://<staging-worker-host>/bundles/v1/faroe-islands.ndjson" -OutFile build/worldwide/faroe-islands/faroe-islands-dl.ndjson
dart run tool/bundle_to_d1.dart --in build/worldwide/faroe-islands/faroe-islands-dl.ndjson --out build/worldwide/faroe-islands/verify.sql --chunk 500

# cleanup (automatic in script step 17 after validation; manual fallback only):
Remove-Item -LiteralPath "build/worldwide/faroe-islands/faroe-islands-latest.osm.pbf" -Force
Remove-Item -LiteralPath "build/worldwide/faroe-islands/faroe-islands-elements.json" -Force
```

## Not-yet-covered (everything until validated)

All macros 1–10 except the pilot result once recorded. Order after pilot:
finish macro 1 west→east small→large (validates splits on Germany/France/UK),
then 4 + 10 (fast wins, island-heavy), 5, 6, 7, 8, 2, 9, 3 (USA states last —
largest operational lift). Production switch only after the §6 gate in the
pipeline doc.
