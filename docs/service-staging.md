# Service search: staging first pass

Worldwide service search goes live in staging before any planet-scale
ingestion. Production stays on the offline bundle path until staging is
proven end to end.

## State (2026-09-05: real OSM data, no longer fixtures only)

- Staging Worker: `https://vantera-api-staging.faides-sankalp.workers.dev`
- Route: `GET /v1/service/points?south=&west=&north=&east=` (identified:
  Bearer session **or** `x-anonymous-id: <uuid>` header — the route lives in
  `ROUTES`, so a bare curl 401s by design)
- Server constraints (workers/src/service.ts, preserved as-is):
  max bbox span 3°, max 500 points, `blocked_at IS NULL`, ODbL credit on
  every response
- Client: `ServiceApi` (online, via `ApiClient`) + `ServiceRepo.onlineInBox`
  (server first, local table on any network failure, oversized bbox rethrown)
- Staging D1 `service_points`: **2166 rows** — 6 fixture rows plus real OSM
  data: Bremen 254, District of Columbia 247, Tokyo metro 1659. Full
  pipeline in `docs/data/worldwide-service-pipeline.md`.
- Staging R2 `bundles/v1/`: the three regional `{slug}.ndjson` bundles (e.g. `georgia.ndjson`, `us-georgia.ndjson`) plus
  a 3-file `manifest.json`, uploaded 2026-09-05. NOTE: the staging Worker
  currently serves the pre-existing `ci` bundle content and 404s the new
  keys despite a fresh deploy binding `BUNDLES → vantera-bundles-staging`
  (verified bucket-side via `r2 object get`, verified live version, ruled
  out client/edge-cache artefacts with curl + unique query keys). Offline
  bundle download over HTTPS is therefore UNVERIFIED — see "Known infra
  issue" below. The D1/online path is fully verified.

## Seed (repeatable)

From `workers/`:

```sh
wrangler d1 execute vantera-staging --remote --file=../tool/seed_service_staging.sql
```

Idempotent (`INSERT OR REPLACE` on stable `osm:*` ids). Six rows:
Paris ×2, Berlin, New York, San Francisco, Tokyo.

## Verify (three bboxes)

`ANON` is any UUIDv7-shaped value, e.g. `0192a4b0-7c1d-7c1d-8c1d-9c1d9c1d9c1d`.

Europe (expect `osm:node/250001`, `osm:node/250002`):

```sh
curl -s -H "x-anonymous-id: $ANON" \
 "https://vantera-api-staging.faides-sankalp.workers.dev/v1/service/points?south=47.5&west=1.0&north=49.5&east=3.5"
```

North America (expect `osm:node/250004` only — SF is outside this box):

```sh
curl -s -H "x-anonymous-id: $ANON" \
 "https://vantera-api-staging.faides-sankalp.workers.dev/v1/service/points?south=39.5&west=-75.5&north=41.5&east=-73.0"
```

Asia (expect `osm:node/250006`):

```sh
curl -s -H "x-anonymous-id: $ANON" \
 "https://vantera-api-staging.faides-sankalp.workers.dev/v1/service/points?south=34.5&west=138.5&north=36.5&east=140.5"
```

Each response must carry `"licence":"ODbL"` and the OSM attribution.
Flutter-side: `dart test test/service_online_test.dart`, then drive
`ServiceRepo.onlineInBox` against staging with `VANTERA_API_URL` pointed at
the staging Worker and confirm the points render and cache (re-query offline
via `inBox`).

Quality/privacy gates (all must stay green, none weakened):

```sh
dart run tool/check_no_position_egress.dart
flutter test test/service_online_test.dart test/service_query_test.dart
```

## Planet load (pipeline implemented, full import NOT attempted)

Reproducible pipeline — same bundle in, two sinks out (R2 for the app,
D1 for online lookup), one normalisation (`decodeBundle` in
`packages/vantera_domain/lib/src/osm.dart`) shared by both:

1. Extract per region: `dart run tool/ingest_services.dart --region NAME
   --bbox a,b,c,d --out build/services/NAME.ndjson` (one Overpass request
   per run, mirrors tried in order). Regions are country/sub-region sized —
   never one planet query (Overpass `timeout: 180` would kill it).
  2. Project to D1 SQL: `dart run tool/bundle_to_d1.dart
     --in build/services/NAME.ndjson --out build/d1/NAME.sql` writes
     `NAME-1.sql … NAME-N.sql`, one file per `--chunk` rows (default 500;
     upsert on the stable `osm:*` id; OSM-owned columns only —
     `confirmations`, `last_confirmed_at`, `blocked_at` are never written,
     only preserved). No explicit `BEGIN`/`COMMIT` is emitted: `wrangler d1
     execute --remote --file` rejects transaction-control statements, and
     each chunk file already executes as one bounded D1 batch.
  3. Chunked load, one SQL file per region (~10k rows each, 500-row
     transactions): `wrangler d1 execute vantera-staging --remote
     --file=<chunk>`, then `SELECT COUNT(*)` after each — first load grows by
     exactly the chunk's rows, re-runs stay put.
  4. Confirm the 500-point cap still triggers on dense viewports (central
     Paris bbox) and that blocked reports stay excluded.
5. DECIDED (production): the server row intentionally has no `kind`
   column, and none is planned. The client derives the marker kind from
   `services` (first service, `water` fallback); filtering/ranking read
   `services` directly, so the marker choice never affects what is shown.
   API/storage schema is frozen on this point — do not re-propose a `kind`
   column as a "gap".
6. Only then repeat the same load against production D1, and only then point
   the release build at it.

Resumable/idempotent: stable ids make every step re-runnable (re-running a
bundle, a SQL file, or a single chunk converges); per-chunk transactions
bound the blast radius of a failed `d1 execute`; rows a refresh no longer
mentions are left alone (a retag is not a demolition).

Resources (measure on the first region, extrapolate — figures below are the
5-row CI fixture's per-row math, not a planet estimate): ~260 bytes/row
NDJSON (~2× as SQL with the upsert clause); ETL holds the region in memory
(Overpass JSON body dominates — 100s of MB for a France-sized region, any
4 GB laptop); no special CPU (geohash + string building). D1-side the chunk
size (500) is the only knob, and it already accounts for per-request limits.

Staging proof of the same shape (no giant bundle): `build/services/ci.ndjson`
→ `tool/bundle_to_d1.dart` → `build/d1/ci.sql` loads 5 rows, re-runs converge
to 5, and community columns survive a full refresh (verified on scratch
SQLite against `workers/schema.sql`).

## Real-data verification (2026-09-05, all live against staging)

D1 went 6 → 260 (Bremen) → 507 (DC) → 2166 (Tokyo, 4 chunk files), each
step followed by `SELECT COUNT(*)`.

| Check | Result |
|---|---|
| EU bbox `52.9,8.0,53.7,9.1` | 200, 254/254 points, ~60 KB, ODbL + attribution |
| NA bbox `38.79,-77.12,39.0,-76.9` | 200, 247/247 points, ~59 KB, ODbL + attribution |
| Asia bbox `35.5,139.6,35.8,140.0` (1659 stops inside) | 200, exactly 500 points, ~119 KB — 500-cap proven on real density |
| Oversize bbox (5° × 20°) | 400 `bbox too large` |
| Field contract (`_pointFromRow`) | all 247 NA rows carry id/name/lat/lon/services/is_free; 0 malformed |
| Idempotent rerun (Bremen chunk re-executed) | 2166 → 2166, no duplicates |
| Community preservation (blocked_at + 42 confirmations set, refresh rerun) | both survive; endpoint drops 254 → 253 while blocked; row restored after |
| First-hit latency | 22.9 s cold (EU), 550 ms (NA), 880 ms (Asia) — single samples, not p95 |

Flutter side: no Flutter SDK in this environment, so `ServiceRepo.onlineInBox`
was not driven from the app here. The wire contract it parses was verified
field-by-field above (keys/types match `_pointFromRow`; malformed rows are
skipped client-side by existing, untouched code covered by
`test/service_online_test.dart`). App-driven check remains: point
`VANTERA_API_URL` at staging, drive `onlineInBox`, confirm render + cache.

## Known infra issue (RESOLVED 2026-09-05: publish loop was missing `--remote`)

`bundles/v1/` served the pre-existing `ci` manifest and 404d the three new
regional bundles because the regional publish had been pasted without
`--remote`: wrangler wrote the new objects to local dev storage, so
`r2 object get` without `--remote` "verified" them locally while remote R2
still held only the old `ci` manifest. No Worker bug, no binding staleness,
no edge cache — a fresh `--remote` upload of the same staged files resolved
it, and `tool/publish_bundles.dart` now prints `--remote` in its loop so it
cannot recur.
