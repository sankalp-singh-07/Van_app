# Environments — DEV / STAGING / PRODUCTION

The one authoritative mapping of flavor → backend → build defines → GitHub
config. If a value disagrees with this document, this document wins and the
other place gets fixed.

## Flavors

| | DEV | STAGING | PRODUCTION |
| --- | --- | --- | --- |
| Entry | `main_dev.dart` | `main_staging.dart` | `main_prod.dart` |
| Android id | `com.vantera.app.dev` | `com.vantera.app.staging` | `com.vantera.app` (NEVER changes — store primary key) |
| iOS bundle | same suffix scheme | same | `com.vantera.app` (+ `.VanteraWidget` extension) |
| Backend | none (in-process `FakeSyncApi`) | `vantera-api-staging` worker + `vantera-staging` D1 | `vantera-api` worker + `vantera` D1 |
| Tiles | none (ranked list) | OpenFreeMap URL below | OpenFreeMap URL below |
| Bundles | none | `vantera-bundles-staging` R2 | `vantera-bundles` R2 |
| Crash sink | `InMemoryCrashSink` (local only) | posts to `/v1/diagnostics` | posts to `/v1/diagnostics` (+ Sentry when §5 lands) |
| Store | fake (always succeeds) | RevenueCat sandbox keys | RevenueCat live keys |

## Build defines (`--dart-define`, all of them)

| Define | Read by | DEV | STAGING / PROD |
| --- | --- | --- | --- |
| `VANTERA_API_URL` | `lib/sync/api_client.dart` | empty (fake backend) | worker URL per env |
| `VANTERA_TILE_URL` | `lib/features/map/map_style.dart` | empty (ranked list) | versioned OpenFreeMap template below (§4) |
| `VANTERA_BUNDLE_URL` | `lib/features/map/bundle_source.dart` | empty (no point source) | staging: `https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1` (Worker-served private R2; prod URL is PROD-GATED) |
| `REVENUECAT_IOS_KEY` | `lib/app/account_providers.dart` | empty (fake store) | `appl_…` per env (sandbox vs live) |
| `REVENUECAT_ANDROID_KEY` | same | empty | `goog_…` per env |
| `VANTERA_SENTRY_DSN` | `lib/diagnostics/sentry_sink.dart` | empty (never posts) | Sentry project DSN (§5); empty until the project exists |

`tool/check_release_config.dart` asserts every one of these is still *wired*
(it cannot read values). Adding a define means adding it there too.

## GitHub Variables vs Secrets

- **Variables** (`vars.*`, non-sensitive, visible in logs): `VANTERA_API_URL`,
  `VANTERA_TILE_URL`, `VANTERA_BUNDLE_URL`, `REGISTER_REPO`. CI's prod release
  step already passes the three URLs from `vars`.
- **Secrets** (never in logs): RevenueCat server key / webhook secret are
  **Worker** secrets (`wrangler secret put`, not GitHub at all). The
  `REVENUECAT_*_KEY` *public* SDK keys are safe as Variables — but note the
  gap: CI's prod release step currently passes **no** `REVENUECAT_*` defines,
  so a CI-built prod AAB has an unwired store (§6, human action).

## Worldwide service lookup — client changes required (no more, no fewer)

Server side is done and tested: `GET /v1/service/points?south=&west=&north=&east=`
(`workers/src/service.ts`, bbox span ≤ 3°, max 500 rows, edge-cached,
`{points, licence, attribution}`).

1. **NEW `lib/sync/service_api.dart`** (this phase): `HttpServiceApi`
   over the existing `ApiClient.send` — bbox query, `authenticated: true`
   (bearer *or* anonymous id; the route is identified, not authed), wire
   shape parsed into tolerant records, bad rows skipped-and-counted like
   `decodeBundle`. Pinned by `test/service_api_test.dart`.
2. **Future ingestion contract** (NOT this phase): server `service_points`
    rows must store `services` in the client's `encodeServices` (`,a,b,`)
    encoding with stable `osm:type/id` ids. The absent `kind` column is
    intentional (production decision): the client derives the marker kind
    from `services` (first service, `water` fallback) and filters/ranks on
    `services` — any other encoding silently mis-kinds every stop.
3. **Future merge policy** (NOT this phase): online results are a display
   overlay or an upsert that skips community columns (mirror
   `ServiceBundleRepo._upsert`). `ServiceRepo` stays offline-first; nothing
   in the offline path changes shape.
4. **Future wiring** (NOT this phase): one provider (`serviceApiProvider`
   from `apiClientProvider`) + UI reads offline-first, augments with online
   when a backend is configured.
5. **Gate note**: the bbox params are `south/west/north/east` — no `lat/lon`
   keys, so `tool/check_no_position_egress.dart` does not fire. If those
   names ever change, the gate firing is intended, not noise: a viewport
   sent to our own Worker is first-party (same precedent as the forecast
   proxy, ADR 0012), and anything else needs its own ADR.

## Map tiles — OpenFreeMap, no code change (verified 2026-09-05)

- The app contract (`lib/features/map/map_style.dart`) takes a **tile
  template URL**, builds the style JSON in Dart, requests no glyphs/sprites
  (ADR 0013). Consumers: `MapLibreMap(styleString: darkStyleJson())` and the
  offline packer (inline JSON — absolute-URL templates resolve identically).
- The value is the **versioned** template from the TileJSON at
  `https://tiles.openfreemap.org/planet` (which also confirms `maxzoom: 14`
  and the exact source-layers the style uses — `water`, `landcover`,
  `transportation`, `boundary`):
  `--dart-define=VANTERA_TILE_URL=https://tiles.openfreemap.org/planet/20260830_080001_pt/{z}/{x}/{y}.pbf`
  (no SDK, no key, free tier).
- **Trap documented 2026-09-05:** the *unversioned*
  `https://tiles.openfreemap.org/planet/{z}/{x}/{y}.pbf` answers **200 with
  zero-byte `empty tile` bodies** — a status-only check passes while the map
  renders nothing. Verify by **content size**, not status: a z14 tile over
  Paris/NYC/Tokyo must be tens of KB or more (measured 1100/60/147 KB).
  The version prefix (`20260830_080001_pt`) is a planet-build id and changes
  per rebuild — refresh it from the TileJSON's `tiles` entry when tiles go
  empty or stale, and update the GitHub Variable (no code change).
- Human confirmations before prod: fair-use limits for the expected traffic
  (free tier, no SLA — OpenFreeMap runs on donations), and that offline-pack
  redistribution of cached tiles complies with the tile licence shown in
  `tileAttribution`. No paid provider is chosen.

## Sentry plan — smallest production-safe integration (ADR 0021, landed)

- `sentry` (pure Dart) **8.14.2** resolved under current constraints
  (answers ADR 0021's stale "8.x" note empirically — deliberately *not*
  `sentry_flutter`, whose native Android code needs a Kotlin language
  version this project's Gradle setup does not speak). No DSN in source,
  ever.
- `lib/diagnostics/sentry_bootstrap.dart` (this phase):
  `initSentryIfConfigured(flavor)` initialises the SDK with `Sentry.init`
  (not the Flutter entrypoint — which would replace `Reporter.install()`'s
  global handlers) plus `beforeSend: scrubSentryEvent` as the second
  opinion; `captureReport` forwards one scrubbed `CrashReport` as one Sentry
  event; `FanOutCrashSink` keeps the diagnostics route receiving everything
  while a DSN-configured non-dev build additionally posts to Sentry.
  `bootstrap` uses `crashSinkWithSentry` and guards init so a crash
  reporter can never crash startup.
- Dev and DSN-less builds initialise nothing and post nothing — a
  developer build can never phone home.
- `test/chaos_test.dart` + `check_no_position_egress` hold the
  no-position-egress invariant unchanged; `test/sentry_sink_test.dart` pins
  buffer-before-send, the dev/empty-DSN fallback, production posting with a
  DSN (`sentrySinkForFlavor` seam — test builds never carry a real DSN),
  fan-out, and `beforeSend` redaction.

## Human actions required (nothing else in Phase 2 needs a human)

1. `wrangler d1 execute vantera-staging --remote --file schema.sql` — or say
   go and it runs from `workers/` (safe, staging only).
2. `wrangler deploy --env staging` (creates the worker; needs Cloudflare login).
3. `wrangler secret put … --env staging` × 3 (values: RevenueCat webhook
   secret + server key, generated HMAC key).
4. R2 buckets `vantera-bundles-staging` (+ prod later) exist and stay
   **private** (Worker read-through, `workers/src/bundles.ts` — done
   2026-09-05 for staging); fill in the two `VANTERA_BUNDLE_URL` Variables
   (staging value in the table above, prod is gated).
5. Fill in GitHub Variables: `VANTERA_API_URL` (staging + prod worker URLs),
   `VANTERA_TILE_URL`, `VANTERA_BUNDLE_URL`; decide `REVENUECAT_*_KEY` as
   Variables (public keys) and add them to CI's prod `DEFINES` — currently missing.
6. Sentry: create project → DSN → Variable/prod define; sign DPA.
7. Confirm OpenFreeMap fair-use + tile licence for offline packs (§4).
8. Production schema/​deploy + signing keys + store listings are explicitly
   NOT Phase 2 — parked until staging is verified.

## PARKED — universal APK size: release-policy decision, not an engineering task

- Universal prod APK: **101.7 MB** vs the **45 MB** gate (`tool/budgets.dart`
  `apkCeilingMb`, enforced by `tool/check_budgets.dart size` in CI).
- ABI-split APKs **pass** (arm64 **38.2 MB**); prod **AAB builds successfully
  (83.4 MB)** — and Play ships splits from the AAB, so the artifact users
  actually download is already under the spirit of the budget.
- The gate measures the universal APK deliberately
  (`docs/qa/release-checklist.md` Gate 13 note). Do **not** weaken or delete
  `check_budgets.dart`, do **not** change ABIs solely to make the gate green.
- Unblocking is a product/release decision (raise the ceiling with a dated
  reason, or bless splits/AAB as the measured artifact) — tracked here, not
  worked around in code.
