# Release checklist

Cutting a release = every automated gate green in order, then the manual
steps below. Nothing here is advisory: each item is a past silent failure
(a build that installed, launched, rendered — and did not work).

## A. Automated gates, in CI order

Run from the repo root. Stop at the first red gate.

| # | Gate | Command |
| --- | --- | --- |
| 1 | Format | `dart format --set-exit-if-changed --output=none lib test packages/vantera_domain/lib packages/vantera_domain/test packages/vantera_ui/lib` |
| 2 | Analyze | `flutter analyze --fatal-infos` |
| 3 | File/class sizes | `dart run tool/check_sizes.dart` |
| 4 | No position egress | `dart run tool/check_no_position_egress.dart` |
| 5 | Skips explained | `dart run tool/check_no_skips.dart` |
| 6 | Generated code current | `dart run build_runner build` → `dart run drift_dev schema dump lib/data/app_db.dart drift_schemas/` → `dart run drift_dev schema generate --data-classes --companions drift_schemas/ test/generated_migrations/` → `flutter gen-l10n` → `git diff --exit-code -- '*.g.dart' drift_schemas/ test/generated_migrations/ lib/l10n/` |
| 7 | App tests | `flutter test` |
| 8 | Contrast doc current | `git diff --exit-code -- docs/qa/contrast.md` |
| 9 | Domain coverage | `cd packages/vantera_domain && rm -rf coverage && dart test --coverage=coverage && dart run coverage:format_coverage --lcov --in=coverage --out=lcov.info --report-on=lib && cd ../.. && dart run tool/check_coverage.dart packages/vantera_domain/lcov.info` |
| 10 | Service ETL fixture | `dart run tool/ingest_services.dart --region ci --bbox 44,-1,46,1 --from test/fixtures/overpass_sample.json --out build/services/ci.ndjson` (must be non-empty) |
| 11 | Workers | `cd workers && npm ci && npx wrangler types && npm run typecheck && npm test` |
| 12 | Android flavors | `flutter build apk --debug --flavor dev` / `staging` / `prod` |
| 13 | Release artifacts + size | `flutter build appbundle --release --flavor prod` (+ `$DEFINES`) → `flutter build apk --release --flavor prod` (+ `$DEFINES`) → `dart run tool/check_budgets.dart size build/app/outputs/flutter-apk/app-prod-release.apk` |
| 14 | Release config | `dart run tool/check_release_config.dart` |

Gate 9 note: `coverage/` accumulates across runs and inflates the total —
always delete it first, or the floor check fails on phantom lines.

Gate 13 note: the ceiling (`tool/budgets.dart`) applies to the universal
(fat) APK. Per-ABI splits (`--split-per-abi`) are what ships via Play and
land well under it — use them to diagnose, never to measure.

Gate 13 parked decision: the universal prod APK is 101.7 MB vs the 45 MB
gate, while arm64 splits pass (38.2 MB) and the prod AAB builds (83.4 MB).
Do NOT weaken `tool/check_budgets.dart` and do NOT change ABIs to make the
gate green — unblocking is a release-policy decision tracked in
[environments.md](environments.md), not an engineering workaround.

Gates that only run in CI (no local equivalent): iOS flavor builds
(`build-ios`, macOS only), frame budgets + cold start (`reveal-jank`,
emulator + `tool/check_budgets.dart startup`), commit lint (PRs only).

## B. Pre-upload configuration

`tool/check_release_config.dart` asserts the wiring; these are the values
only a human can supply:

- **Defines** (CI `vars`, passed as `--dart-define`): `VANTERA_API_URL`,
  `VANTERA_TILE_URL`, `VANTERA_BUNDLE_URL`. A prod build without
  `VANTERA_API_URL` asserts — see `ApiClient.defaultBaseUrl`.
- **RevenueCat**: `REVENUECAT_IOS_KEY`, `REVENUECAT_ANDROID_KEY`, plus the
  webhook secret server-side (`workers/wrangler.jsonc`). Test with the
  store-matrix in [subscription-matrix.md](subscription-matrix.md).
- **Identity**: application id `com.vantera.app` (`.dev`/`.staging`
  suffixes), iOS `PRODUCT_BUNDLE_IDENTIFIER` per flavor (see
  `tool/ios_wire_targets.rb`), App Groups `group.com.vantera.app[.dev|.staging]`.
  Never changes after first upload — see `lib/app/brand.dart`.
- **Android signing**: `android/key.properties` (gitignored). A prod release
  without it fails the build instead of falling back to the debug key.
  dev/staging releases still use the debug key — fine for size checks, never
  for upload.
- **Legal URLs**: `/terms`, `/privacy`, `/support`, `/delete-account` must
  resolve on the app domain before review.
- **Locales**: adding an ARB means adding it to `expected` in
  `tool/check_release_config.dart`, or CI fails the way TestFlight would.

## C. Submission

1. Play: upload the prod AAB to the internal track first.
2. TestFlight: archive per flavor, verify the widget extension identifiers
   (`<app_id>.VanteraWidget`) — see [ios-widget-setup.md](ios-widget-setup.md).
3. Device farm: [device-farm.md](device-farm.md) top-10 run before promotion
   to production.
4. Battery: 24 h procedure in [battery-measurement.md](battery-measurement.md)
   is manual — record the number, do not skip it.

## D. Explicitly not this release

Backend deploy (Worker + D1 migrations applied remotely), R2 bucket creation
+ first upload, Sentry DSN/project/DPA, planet-scale ingest *execution*,
release workflow automation. The tooling for all of these is landed
(`tool/publish_bundles.dart`, `tool/bundle_to_d1.dart`, R2 bindings in
`workers/wrangler.jsonc`, Sentry SDK wiring) — what remains is human-gated
execution per [environments.md](environments.md), each its own diff-or-command
with its own verification, not a checkbox here.
