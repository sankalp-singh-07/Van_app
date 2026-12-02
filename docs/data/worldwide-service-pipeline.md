# VANTERA worldwide service pipeline (staging-first, sequential, ≤35 GB workspace)

> Status: Faroe Islands (31 stops) and Iceland (688 stops) verified in staging
> (OSM → D1 → authenticated Worker → R2 → HTTPS → decodeBundle).
> Machine source of truth: `data/worldwide-coverage.json` (schema v2).
> This doc is the human contract.

## 1. Non-goals / hard limits

- NO planet PBF locally (70 GB class). NO continent aggregate files
  (`europe-latest`, `north-america-latest`, …). NO `us-latest.osm.pbf`
  (11.3 GB single) — US state extracts only, sequential.
- Peak ACTIVE local workspace ≤ 35 GB; ≥ 15 GB headroom at all times.
  Drive C: currently 55.7 GB free — fits with margin (peak model ≈ 14 GB).
- Google Drive (5 TB) = cold archive of source PBFs only. NEVER the
  random-I/O processing filesystem. Users NEVER download planet-scale sources.
- Production app gets worldwide ONLINE coverage via Worker API + R2 bundles.
  Regional offline bundles stay optional/lazy-loaded. No app rebuild per region
  (data-driven: Worker reads D1, app reads bundles/manifest by bbox/region).

## 2. Existing pipeline stages (reused unchanged)

| Stage | Tool | Input → Output |
|---|---|---|
| Extract | `tool/pbf_extract/extract.js --in X.pbf --out X-elements.json` | PBF → Overpass-shaped `{elements}` JSON (VANTERA tag filter) |
| Normalize | `dart run tool/ingest_services.dart --region R --bbox a,b,c,d --out build/services/R.ndjson --from X-elements.json` | elements → NDJSON bundle (manifest line + `ServiceRecord` lines, deterministic id-sorted) |
| D1 project | `dart run tool/bundle_to_d1.dart --in build/services/R.ndjson --out build/d1/R.sql --chunk 500` | NDJSON → chunked `R-1.sql…` idempotent upserts |
| Stage import | `wrangler d1 execute <staging> --remote --file build/d1/R-N.sql` (per chunk, row-count checked) | SQL → staging `service_points` |
| Publish | `dart run tool/publish_bundles.dart --dir build/services --out build/r2` then printed `wrangler r2 object put $BUCKET/bundles/v1/$(basename $f) --file $f --remote` | NDJSON → R2 `bundles/v1/` (+ additive `manifest.json`) |

Idempotency (already in code, relied on — not re-implemented):
`bundle_to_d1._upsert` uses `ON CONFLICT(id) DO UPDATE` over source-owned
columns only (`name,lat,lon,cell,services,is_free,height_barrier_cm,
source,licence,updated_at`). Community columns (`confirmations,
last_confirmed_at, blocked_at`, reports) are never written by refreshes —
re-imports converge, reruns after interruption are safe.

## 3. The 18-step per-unit contract (enforced by `tool/worldwide_process.ps1`)

1. Download source PBF (one unit only). 2. Verify `.md5` checksum (fail closed).
   3. Optional cold archive to Drive. 4. Work from LOCAL copy. 5. Extract.
   6. Normalize. 7. Validate candidates (manifest count == records, ids
   `osm:(node|way|relation)/N`, lat/lon range, name+services present, no dupes —
   enforced inside `bundle_to_d1`). 8. Generate D1 chunks. 9. Import to STAGING
   (never production). 10. Row-count verify. 11. Worker API verify (bbox query;
   full bbox when both spans <= 3°, else a deterministic <= 3° center tile —
   see “Step 11 large-bbox rule” below).
   12. Regional NDJSON bundle. 13. R2 publish with `--remote` (staging bucket).
   14. HTTP bundle download verify. 15. Bundle parser verify. 16. Record
   provenance in manifest (source URL/date, checksum, rows, bundles/URLs,
   D1 + validation status, apiVerifyBbox/apiVerifyMode). 17. Delete local PBF/elements/md5 ONLY after 1–16
   pass. 18. Next unit.

### Step 11 large-bbox rule (Worker `MAX_SPAN_DEG = 3`, unchanged)

- The Worker limit is never changed and never weakened; the ingestion bbox
  is never changed for verification purposes.
- Bbox format is `south,west,north,east` (`minLat,minLon,maxLat,maxLon`).
- When both spans are <= 3°, Step 11 queries the full regional bbox and
  records `apiVerifyMode = "full-bbox"`.
- When either span exceeds 3°, Step 11 derives ONE deterministic verification
  tile inside the source bbox, centered on `((south+north)/2, (west+east)/2)`:
  each oversized axis is clamped to 3° (`center ± 1.5°`), each fitting axis
  keeps its full extent. The tile is therefore always <= 3° per axis and
  always inside the source bbox.
- The tile query uses a valid `x-anonymous-id`, must return 200 with a
  `points` array, `licence == "ODbL"`, and OpenStreetMap attribution.
- Provenance records the tile: `apiVerifyBbox = "vSouth,vWest,vNorth,vEast"`
  plus `apiVerifyMode = "spot-check"`.
- Honest marking, printed by the script: `regional import validated`,
  `API spot-check validated`, `API full-bbox not applicable because of
  MAX_SPAN_DEG`. A tile check is never reported as a full-region API test.
- Regression cover (`test/worldwide_process_step11_test.dart`): small bbox,
  latitude > 3°, longitude > 3°, both > 3°.

## 4. The 10 macro processes (fixed partition)

1. Northern + Western Europe (~19 GB sources) — 21 units.
2. Southern + Eastern Europe (~14.5 GB) — 22 units incl. Russia (top-level file).
3. North America (~17.3 GB) — Canada + US **states sequential** + Greenland/Bermuda/St-Pierre.
4. Central America + Caribbean + Mexico (~1.4 GB) — 17 units.
5. South America (~3.8 GB) — 13 units.
6. Africa (~7.4 GB) — 12 unit-groups (remaining countries enumerated at runtime).
7. Middle East + Central Asia (~2.5 GB) — 19 units incl. Turkey/Georgia/Cyprus via Europe tree.
8. South Asia (~2.64 GB) — 7 units.
9. East + Southeast Asia (~8 GB) — 15 units.
10. Oceania + remaining territories (~1.5 GB) — 24 units; Antarctica excluded (no targets).

World total ≈ 78 GB sources (Drive archive), all sizes from the live Geofabrik
index 2026-09-01/04 unless marked `tbd-runtime` (small files confirmed at
execution). Largest allowed single download: **France 4.7 GB** (US full file
forbidden). Peak local ≈ 14 GB (3× max single). Full per-unit table + edge-case
mapping (islands, combined extracts, cross-tree pointers) lives in the manifest
and the coverage report.

## 5. Refresh / rollback

Refresh = re-run the same unit: download latest PBF, same 18 steps; upsert
converges, community state preserved. Rollback = re-import previous archived
PBF from Drive + previous bundle republish (both archived by checksum).
Production switch happens once, after ALL staging regions prove out
(pipeline, manifest, API, bundles, attribution, refresh/rollback) — §6.

## 6. Staging → production gate (all required)

Pipeline proven on pilot + large-file units · manifest counts correct ·
staging API bbox queries correct · R2 bundles download + parse ·
ODbL attribution present in API + bundles · refresh converges without
duplicates · community fields preserved · rollback rehearsed.

## 7. First pilot (proves the whole contract for < 50 MB)

- Unit: `faroe-islands` (macro 1). Source:
  `https://download.geofabrik.de/europe/faroe-islands-latest.osm.pbf` (7.4 MB) +
  `.md5`. Workspace: < 50 MB. Bbox: `-7.6,61.3,-6.0,62.4`.
- Exact commands: see `docs/data/worldwide-coverage.md` § “Exact first region”.
- Calibrate then extrapolate: record wall time + rows + bundle bytes → per-GB
  rates → schedule macros 1–10. Do NOT start macro 1 bulk until pilot validates.

## 8. Extractor memory model (bounded; Norway fix 2026-09-06)

Old problem: `tool/pbf_extract/extract.js` kept one `Map` entry per node in
the extract (`nodes.set(n.id, [n.lat, n.lon])` for EVERY node) to resolve
way centers in a single streaming pass. Bremen (~1.6 M nodes) and small
regions fit; Norway (~209 M nodes, 12 M ways, 1.28 GB PBF) exceeds the V8
`Map` maximum size and dies at Step 5 with
`RangeError: Map maximum size exceeded`. Raising the heap cannot fix a
hard collection-size limit, so heap was deliberately NOT raised.

New architecture (same file, same CLI `--in/--out`, same output contract):
two streaming passes, no whole-region node table in RAM.

- Pass 1: candidate nodes emitted immediately (own lat/lon, no lookup);
  candidate ways deferred as `{id, tags, refs}`; node ids referenced by
  candidate ways collected into a `needed` set.
- Pass 2: coordinates retained ONLY for ids in `needed` (`coords` map).
- Way centers = mean of resolved refs (unchanged formula). `waysNoCenter`
  now counts only truly unresolvable ways (pass 2 is order-independent, so
  forward refs resolve instead of missing). Relations still skipped+counted.
- Output written to `<out>.tmp` then atomically renamed: a failed run never
  leaves a half-written elements file; the temp exists only on the way to
  success. `keep()`, OSM ids, lat/lon, sort order, stderr stats line, and
  the `{elements}` shape for `ingest_services.dart --from` are unchanged.

Why disk is traded for RAM: RAM is the hard ceiling (V8 Map limit kills the
process); local disk has tens of GB headroom. The second pass costs wall
time (~2x PBF reads), not memory.

Expected requirements per regional unit (measured Norway 2026-09-06,
1.28 GB PBF, 209 M nodes / 12.2 M ways):
RAM peak RSS ~= 300 MB (self-report `rssMB=298.8`, OS poll peak ~= 307 MB;
`neededRefs=12681 cachedCoords=12681 candidateWays=824`). Rule of thumb:
peak RAM scales with candidate-recipe matches (thousands of refs), NOT with
region node count — budget 1 GB RAM per unit, flat.
Disk: PBF (<= 10 GB guard) + elements JSON (~1.4x candidate count bytes;
Norway 1.78 MB) + transient `<out>.tmp` (== final size, renamed on success).
No bulk temp store; active workspace objective unchanged: peak <= 35 GB per
unit, >= 15 GB headroom, single PBF <= 10 GB (all still enforced by
`tool/worldwide_process.ps1`, untouched — extractor CLI is unchanged so no
script change was needed).

Regression: `tool/pbf_extract/extract.test.js` (`node --test`) asserts no
unconditional per-node Map insert, exactly two streaming passes, the
`needed.has` guard, the output contract, and a 500k-node bounded-retention
stress. Bremen re-extract is byte-identical (SHA256 match, 389 emitted).

## 9. Lightweight-source-first redesign (reliability over PBF elimination)

Reliability and data integrity outrank eliminating PBF downloads. VANTERA
must behave exactly as today after the source-layer change: `service_points`
schema, Worker API, R2 bundle format/URLs, offline bundle behavior, map
behavior, and all user-facing functionality unchanged. Design goal:

LIGHTWEIGHT SOURCE FIRST → AUTOMATIC TILING → MULTI-SOURCE FALLBACK →
PBF FALLBACK → VALIDATE → PUBLISH (fail-closed).

Downstream of source retrieval (extract shape → normalize → D1 → API →
R2 → verify → provenance → cleanup, §§2–3) is reused unchanged.

### 9.1 Worldwide coverage

- Every queued manifest unit has a deterministic processing path; no
  country/region depends on manual intervention after a single source failure.
- Large regions tile automatically (bbox split, each tile ≤ query limits).
- Dateline/polar/edge bboxes handled safely (normalize, clamp, never wrap
  silently). One successful query never marks a country complete.

### 9.2 Multi-source fallbacks (abstraction, not one hard-coded server)

Ordered, sequential fallback: primary query source → alternate query
source → additional approved query source → Geofabrik/regional extract
where appropriate. No aggressive or parallel endpoint rotation to evade
rate limits. Each source gets explicit health/error handling plus
cooldown/circuit-breaker. Every attempt records provenance: source
method, endpoint, query/tile, timestamp, query SHA-256, retry count,
fallback level, returned object counts. Fallback never silent/ambiguous.

### 9.3 No partial data (critical)

A region with 20 tiles and 19 successes is NOT complete: no canonical
bundle upload, no manifest `staging-imported/passed`, failed tiles
retained/retried, publish only after all required tiles succeed and
validation passes. HTTP 200 with incomplete/empty body is not success.

### 9.4 Data integrity (fail closed before D1/R2)

Validate: valid JSON; valid OSM element structure; valid coordinates;
coordinates inside expected source bbox (documented tolerance); expected
object types/tags; deterministic duplicate-ID removal; no duplicate
service-point records after normalization; stable sort; deterministic
normalization; no malformed/impossible-coordinate records; no category
explosion; no suspicious count drop vs prior snapshot when one exists.

### 9.5 Completeness protection

Per region record: source tiles, successful/failed tiles, source
objects, retained candidates, normalized points, deduplicated count,
rejected count by reason, final published count. `staging-imported/
passed` requires all tiles succeeded + all gates passed.

### 9.6 Reproducibility (no fake MD5 for queries)

Store: endpoint, query text/canonical form, SHA-256/query hash, tile
bboxes, retrieval timestamps, source version/date if available, fallback
source used, generated artifact hash — enough to reproduce/audit a bundle.

### 9.7 PBF retained as exceptional fallback

PBF/extract capability stays for: query source unavailable, query limits
too restrictive, regions where live-query completeness cannot be
guaranteed, reconciliation/verification. Goal is eliminating routine
multi-GB workstation downloads, not the reliable fallback.

### 9.8 Caching

Cache every successful source tile locally; retries re-download only
failed tiles. Never cache partial/corrupt responses as success.

### 9.9 Rate limit / server health (no fixed-quota assumption)

Sequential requests initially; configurable delay; exponential backoff;
429/5xx handling; connect + read timeouts; circuit breaker; endpoint
cooldown; max retries; clear diagnostics. No concurrent rotation to
evade limits.

### 9.10 Reconciliation / cross-source verification

Pilot compares query-produced points against an independent source:
category coverage, approximate counts, coordinate distributions,
duplicate behavior, representative known POIs. Worldwide operation keeps
a periodic sampled-region cross-check mechanism.

### 9.11 Regression protection (app-facing contracts frozen)

Unchanged: `service_points` schema, Worker API contract,
`MAX_SPAN_DEG=3`, API auth semantics, R2 URL structure, bundle format,
MapLibre behavior, offline bundle behavior, app ID, production config.
Regression tests must prove the app-facing pipeline consumes
query-derived data identically to PBF-derived data.

### 9.12 Malta pilot gate (before worldwide migration)

Malta must prove, not just return data: complete tile retrieval,
fallback behavior, retry behavior, no partial publish, deterministic
normalization, D1 correctness, R2 correctness, HTTP byte equality,
parser/count/ODbL validation, provenance, cleanup, app-facing
compatibility, independent-source comparison where possible —
including a deliberate simulated primary-source failure proving
fallback without dataset corruption. Only then does the batch runner
prefer the lightweight source for the worldwide queue.
