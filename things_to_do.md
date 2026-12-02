# Things to do — VANTERA to production, App Store and Play Store

Every step between where this repo is today and a released, deployed,
downloadable app. Written 2026-08-17 against the working tree on
`chore/p1-repo-hygiene`, not against the plan in `prompts.md`.

Stages are ordered by dependency, not by effort. Stage 2 has multi-day external
lead times and blocks Stages 5, 10 and 11 — start it on day one, in parallel
with Stage 1.

**Irreversible decisions are marked ⚠️.** Each one is a value that can never be
changed after the first store upload. They are collected in Appendix D; read
that appendix before doing anything in Stage 11.

---

## Stage 0 — Where the app actually is

Verified by running it today, not assumed:

| Check | Result |
| --- | --- |
| `flutter analyze --fatal-infos` | clean |
| `flutter test` (full suite) | **433 passed, 4 skipped**, exit 0 |
| `dart run tool/check_no_skips.dart` | clean — every skip has a reason |
| `dart run tool/check_sizes.dart` | **FAILS** — 22 violations |
| `dart run tool/check_release_config.dart` | **FAILS** — 1 problem |
| `dart run tool/check_coverage.dart` | **CANNOT RUN** — no `lcov.info` |
| `grep -rn "not built yet" lib/` | no hits — no placeholder toasts survive |

P1–P29 of `prompts.md` are built and tested: onboarding, the reveal, home,
quick log, resource detail, forecast, offline map, service finder with
moderation, notifications, iOS widgets + Watch + Live Activity, Glance widgets,
accounts, the Cloudflare backend, billing with webhook handling, analytics,
flags, diagnostics, a11y and the chaos suite.

What is missing is not features. It is: three red gates, an unshipped backend,
no store accounts, no crash sink, no privacy manifest, one language, and no
release pipeline.

---

## Stage 1 — Green the repo

All local, no external dependencies. Do this first because every later stage
assumes CI is green.

### 1.1 Commit the working tree
- [ ] 60 modified files and 8 untracked paths are uncommitted, including the
      whole iPad layout (`packages/vantera_ui/lib/src/side_nav.dart`,
      `card_flow.dart`, `readable.dart`), `test/ipad_test.dart`,
      `test/aso_shots_test.dart` and `test/goldens/matrix/`.
- [ ] Commit `screenshots/` deliberately — `BRIEF.md`, `raw/` and `raw_ipad/`
      are the ASO handoff and are wanted in the repo.
- [ ] Add `.playwright-mcp/` to `.gitignore`. It is scratch output.
- [ ] Open the PR. Tests pass; there is no reason for this to sit loose.

### 1.2 Delete the stray file
- [ ] `audit_tmp_rt.dart` — 77 lines at the repo root, tracked in git, imported
      by nothing. `git rm audit_tmp_rt.dart`.

### 1.3 ⚠️ Settle the application id, then fix its gate
`tool/check_release_config.dart:96` rejects `com.vantera.app` as "not valid
reverse-DNS". `lib/app/brand.dart:8` says the id is **settled** as
`com.vantera.app`. Both cannot be right, and the tool is the newer of the two
opinions being wrong — but this is the one value that can never change after
upload, so decide it consciously rather than by deleting a check.

- [ ] **Decide.** `com.vantera.app` reads as the `vantera` subdomain of the
      `com` TLD, which nobody can own. The conventional shape is
      `<tld>.<domain>.<product>` — e.g. `app.vantera.mobile` if you own
      `vantera.app`, or `io.adityasingh.vantera` on a domain you already hold.
      Apple and Google do not verify domain ownership, so `com.vantera.app`
      will be accepted by both stores; the cost of keeping it is aesthetic and
      permanent, not functional.
- [ ] **If keeping it:** delete the `_appId()` check in
      `tool/check_release_config.dart` and the paragraph in
      `android/app/build.gradle.kts:32-34` that calls it wrong.
- [ ] **If changing it:** it is a `-PappId=` property in Gradle (one line), but
      the rest is not. Touch all of:
      - `android/app/build.gradle.kts:37` (the default)
      - the Kotlin package declaration **and directory path** under
        `android/app/src/main/kotlin/…`
      - **15** `PRODUCT_BUNDLE_IDENTIFIER` entries in
        `ios/Runner.xcodeproj/project.pbxproj` (Runner, RunnerTests,
        VanteraWidget, watchkitapp, watchkitapp.complication — × dev/staging/prod)
      - **5** `APP_GROUP_ID` entries in the same file (`group.<id>` per flavor)
      - `lib/surface/surface_bridge.dart`
      - `lib/app/brand.dart` prose
      - `test/surface_contract_test.dart` holds the Dart and native halves
        together and will tell you what you missed. Run it.
- [ ] Re-run `dart run tool/check_release_config.dart` until it prints
      `release configuration: ok`.

### 1.4 Write the missing checklist doc
- [ ] `tool/check_release_config.dart:39` tells a failing build to see
      `docs/qa/release-checklist.md`. **That file does not exist.** Write it, or
      point the error at this document.

### 1.5 Fix the 22 size violations
`dart run tool/check_sizes.dart` — 9 files over 400 lines, 13 classes over 150.
This gate runs in the `analyze` CI job, so it blocks every merge.

- [ ] `lib/features/log/presentation/log_amount.dart` — 486
- [ ] `lib/features/paywall/presentation/paywall_screen.dart` — 455, and
      `_PaywallScreenState` 274
- [ ] `lib/features/log/presentation/log_history_screen.dart` — 449, `_LogRow` 186
- [ ] `lib/app/router.dart` — 444
- [ ] `lib/features/forecast/presentation/forecast_screen.dart` — 436,
      `_DayRowState` 152
- [ ] `lib/app/account_providers.dart` — 418
- [ ] `lib/features/reveal/presentation/tune_screen.dart` — 410, `_TuneScreenState` 188
- [ ] `lib/features/resource/presentation/resource_screen.dart` — 407
- [ ] `lib/features/onboarding/presentation/rig_screen.dart` — 403
- [ ] `lib/features/service/presentation/service_detail_screen.dart` — 403
- [ ] Classes only: `_RevealScreenState` 244, `_LocationScreenState` 219,
      `_MapTabState` 205, `_ReportSheetState` 164, `HomeTab` 168,
      `_ServiceMapViewState` 156, `NotificationGateway` 151,
      `Autonomy` (domain) 171

### 1.6 Get domain coverage to 100%
P28 admits no exceptions here — `vantera_domain` is pure and it is the product.

```bash
cd packages/vantera_domain
dart pub get
dart test --coverage=coverage
dart run coverage:format_coverage --lcov --in=coverage --out=lcov.info --report-on=lib
cd ../..
dart run tool/check_coverage.dart packages/vantera_domain/lcov.info
```
- [ ] Run it. Nobody currently knows the number.
- [ ] Close whatever gap it reports.

### 1.7 Triage the 14 `ponytail:` markers
P34 requires every one fixed, ticketed, or accepted with a named owner.
`grep -rn "ponytail:" lib packages`. The ones with product consequences:
- [ ] `lib/sync/outbox_worker.dart:52` — foreground-only sync. Decide whether
      launch needs background delivery (workmanager) or not.
- [ ] `lib/auth/http_auth_api.dart:14` — no Apple/Google sign-in plugins. Note
      that **Apple requires Sign in with Apple** if you offer any third-party
      social login; offering none is a valid answer.
- [ ] `packages/vantera_domain/lib/src/solar.dart:239` — one global clearness
      index. This feeds the number the product is sold on; confirm the accuracy
      claim in the store description survives it (see 12.4).
- [ ] The other 11 are accepted ceilings — write the owner and move on.

### 1.8 Documentation truth-up
- [ ] README still carries "**The name is a placeholder**" and rename
      instructions. The brand is settled. Cut the paragraph.
- [ ] README's Testing section says the `--dart-define=VANTERA_API_URL` "is not
      optional". **Verified today: the full suite passes without it** (CI at
      `.github/workflows/ci.yml:74` runs plain `flutter test` and is right).
      Correct the note.
- [ ] `lib/app/brand.dart:14` contains a find-and-replace accident: "changed
      with a fincom.vantera.appntil the first store upload". Should read
      "changed with a find-and-replace until".
- [ ] `pubspec.yaml:2` — description is still `"A new Flutter project."`.
- [ ] `test/convergence_test.dart` logs drift's "AppDb created multiple times"
      warning on every case, burying real output. Set
      `driftRuntimeOptions.dontWarnAboutMultipleDatabases = true` in the test
      helper.

---

## Stage 2 — Open the external accounts

**Start this on day one.** Nothing here is hard; several items have lead times
of days and every one of them blocks something later.

### 2.1 Apple Developer Program — blocks Stages 10, 11, 12
- [ ] Enrol at developer.apple.com. **$99/year.**
- [ ] Individual or organization: an organization needs a **D-U-N-S number**,
      which can take days to obtain if you do not have one. An individual
      enrolment publishes under your personal legal name — visible on the
      listing. Decide before you pay.
- [ ] Approval is typically 24–48 h, occasionally longer.
- [ ] Accept the **Paid Applications Agreement** in App Store Connect →
      Business. Until this is signed you cannot create subscription products at
      all, and it needs banking and tax forms (US W-8BEN/W-9 equivalent for
      your jurisdiction) with their own verification delay.

### 2.2 Google Play Developer — blocks Stages 10, 11, 12
- [ ] Register at play.google.com/console. **$25 one-time.**
- [ ] Identity verification is required and takes days: government ID, and for
      an organization a D-U-N-S number plus a verified website and phone.
- [ ] **Check the current closed-testing requirement.** Google requires new
      *personal* developer accounts to run a closed test with a minimum number
      of opted-in testers (12 at the time of writing) continuously for 14 days
      before production access is granted. This rule has changed twice; read
      the current policy in the console, because it can add **two weeks** to
      your timeline and it is invisible until you try to promote a release.
      This dovetails with the P34 beta (Stage 12) — plan them as one activity.
- [ ] Set up a **merchant account** (Play Console → Payments profile). Required
      before you can create subscriptions.

### 2.3 RevenueCat — blocks 5.3
- [ ] Create the project. Free below the revenue threshold.
- [ ] You will need it configured before either store's IAP can be tested,
      because `lib/app/account_providers.dart` reads `REVENUECAT_IOS_KEY` and
      `REVENUECAT_ANDROID_KEY` and falls back to `FakeBilling` without them.

### 2.4 Cloudflare — blocks Stage 3
- [ ] Account + `wrangler login`. Workers free tier covers launch traffic
      (projected 2 000 DAU ≈ 0.2 rps mean per `workers/README.md`); D1 free
      tier limits are the thing to watch, not requests.

### 2.5 Sentry — blocks 6.1
- [ ] ADR 0021 chose Sentry. Create the project, get the DSN.

### 2.6 Web hosting for the legal pages — blocks 7.3, 11.x
- [ ] `lib/app/brand.dart:37` defaults `appDomain` to `vantera-vs.vercel.app`.
      `/terms`, `/privacy` and `/support` must all resolve to real pages
      **before review** — both stores check, and both reject on a 404.
- [ ] Note the constraint recorded in `brand.dart:20-23`: `vercel.app` is a
      public-suffix domain, so `api.vantera-vs.vercel.app` cannot exist. The
      API URL is supplied separately and is not derived from `appDomain`.
- [ ] If you want a real domain, buy it now — DNS and TLS propagation is the
      kind of thing that is discovered at 11pm the night before submission.

### 2.7 ⚠️ Vector tile hosting — blocks 4.2
ADR 0013: this is the one part of P15 that cannot be free and self-hosted at
the same time, and it has a licence and a bill attached.
- [ ] Choose: MapTiler / Protomaps / self-hosted planet extract.
- [ ] Get the URL template that goes into `VANTERA_TILE_URL`
      (`https://…/{z}/{x}/{y}.pbf`).
- [ ] Confirm the licence permits offline caching — the whole point of P15 is
      that the map works with no connectivity, and several providers' terms
      forbid exactly that. **Check before you build on it.**

### 2.8 Bundle hosting — blocks 4.1
- [ ] Region bundles are static NDJSON. `workers/README.md` deliberately keeps
      them out of the Worker: "static files belong behind a CDN URL". R2 +
      a public bucket URL is the path of least resistance. That URL becomes
      `VANTERA_BUNDLE_URL`.

---

## Stage 3 — Deploy the backend

`workers/` is written, typechecked and tested against a real local D1. It has
never been deployed. `wrangler.jsonc` still carries `REPLACE_WITH_D1_ID`.

### 3.1 Create the databases
```bash
cd workers
npm ci
wrangler d1 create vantera
wrangler d1 create vantera-staging
```
- [ ] Paste the printed ids into `wrangler.jsonc:31` and `:58`, replacing
      `REPLACE_WITH_D1_ID` and `REPLACE_WITH_STAGING_D1_ID`.

### 3.2 Apply the schema
```bash
wrangler d1 execute vantera-staging --remote --file=schema.sql
wrangler d1 execute vantera --remote --file=schema.sql
```

### 3.3 Set the three secrets, per environment
Never in `wrangler.jsonc` — see its closing comment.
```bash
wrangler secret put REVENUECAT_WEBHOOK_SECRET --env staging
wrangler secret put REVENUECAT_API_KEY --env staging
wrangler secret put EMAIL_LINK_SIGNING_KEY --env staging
# then the same three with no --env for production
```
- [ ] `EMAIL_LINK_SIGNING_KEY` must be a high-entropy random value; it is the
      HMAC key for magic links, i.e. it is the account security boundary.

### 3.4 Deploy
```bash
wrangler types && npm run typecheck && npm test
wrangler deploy --env staging
wrangler deploy
```
- [ ] Verify `GET /health` on both.
- [ ] Record both base URLs. They become `VANTERA_API_URL` for the staging and
      prod builds respectively.

### 3.5 Run the two P22 acceptance items that have never been run
Both are documented in `workers/README.md` and both are explicitly marked
"Not yet run". P22 is not complete until they are.
- [ ] **Load test** against staging, never production: 20 rps sustained for
      10 minutes (10× projected peak), pass mark is the SLO table — push p95
      < 300 ms, pull p95 < 400 ms. Write the result to `docs/qa/load-test.md`.
- [ ] **Restore-from-backup drill**: the exact five steps in the README.
      Restore into a *new* database, never over the live one. Record the
      wall-clock time to a verified restore in `docs/qa/restore-drill.md`.

### 3.6 Alerting
- [ ] Configure the three alerts the README names: 5xx rate > 1 % over 5 min,
      p95 above target for 15 min, and **any webhook returning non-2xx** — the
      last one is silent revenue loss, not an outage, so nobody will report it.
- [ ] Route them somewhere that wakes a human (Stage 13.3).

---

## Stage 4 — Publish the content the app downloads

Both of these are `String.fromEnvironment` values that default to empty. The
app is honest about it — an empty tile URL renders the ranked list and says
why, an empty bundle URL says the region has no point source — so a build with
neither *works*, it just has no map and no service points.

### 4.1 Region bundles
```bash
dart run tool/ingest_services.dart --region <name> --bbox <s,w,n,e> --out build/services/<name>.ndjson
```
- [ ] Decide the launch regions. The design's framing is the European van
      market (Périgueux); the ETL is bbox-driven so this is a list of boxes.
- [ ] Run the ETL per region against live Overpass (CI only ever runs it
      against a saved fixture).
- [ ] Upload to the CDN from 2.8. The base URL is `VANTERA_BUNDLE_URL`.
- [ ] Verify the download screen and `docs/data/service-sources.md` agree on
      attribution — ODbL requires the credit to reach the user.

### 4.2 Tiles
- [ ] Put the provider URL in `VANTERA_TILE_URL`.
- [ ] Verify on device that the ODbL attribution renders (it is enforced in
      `lib/features/map/map_style.dart`, but verify it visually — a missing
      attribution is a licence breach, not a UI bug).

### 4.3 The website
- [ ] `/privacy` — must match the Data Safety and Nutrition Label answers
      exactly (Stage 7). Write it *after* 7.3 so it describes reality.
- [ ] `/terms` — must include the auto-renewing subscription terms both stores
      require: price, period, that it renews until cancelled, and how to cancel.
- [ ] `/support` — a contact route that a human reads. Both stores require a
      support URL and Apple rejects listings whose support page is a 404 or a
      generic marketing page.
- [ ] A **web-accessible account deletion route**. Google Play requires a way
      to request deletion from *outside* the app. The API has
      `DELETE /v1/account`; this is the web form that reaches it.

---

## Stage 5 — Wire real money

`docs/qa/subscription-matrix.md` is the checklist for this stage and states the
current position plainly: "There are no products in App Store Connect or Play
Console and no RevenueCat keys, so `billingProvider` still returns the fake
store."

### 5.1 App Store Connect
- [ ] ⚠️ One subscription **group**, two auto-renewing products (monthly +
      annual). Product ids are permanent.
- [ ] A **7-day free trial introductory offer** on both.
- [ ] Localised display name and description per product (required to submit).
- [ ] A review screenshot for the subscription — Apple requires one per IAP.

### 5.2 Play Console
- [ ] ⚠️ The same two base plans under one subscription, with a 7-day free
      trial offer. Ids are permanent.
- [ ] Base plan + offer configuration is a two-level structure in Play; the
      trial is an *offer* on the base plan, not a property of it.

### 5.3 RevenueCat
- [ ] One entitlement, `pro`, attached to both products on both platforms.
- [ ] Upload the App Store Connect API key and the Play service-account JSON so
      RevenueCat can validate receipts.
- [ ] Point the webhook at the deployed Worker:
      `https://<worker>/v1/billing/webhook`, with the `Authorization` value
      matching `REVENUECAT_WEBHOOK_SECRET` from 3.3. Do staging first.
- [ ] Copy the two public SDK keys into the release build's
      `--dart-define=REVENUECAT_IOS_KEY=` / `REVENUECAT_ANDROID_KEY=`.

### 5.4 Run the sandbox matrix — by hand, on both platforms
No CI runner can do this. `docs/qa/subscription-matrix.md` has the full grid.
- [ ] A sandbox Apple ID that has **not** used the trial, and a second that has.
- [ ] A Play licence-tester account, and a family group with a second account.
- [ ] Every row on both platforms, including row 14 (airplane mode with a valid
      cached entitlement → full access).
- [ ] Specifically verify: **refund → entitlement revoked → gate returns, data
      intact** (P24 acceptance). "Data intact" means log count, van profile and
      every resource level unchanged — check the BUILD tab and log history, not
      just the home screen.
- [ ] Replay out-of-order and duplicate webhooks — `workers/test/billing.test.ts`
      covers the logic, but confirm it against the real provider's payloads.

---

## Stage 6 — Turn on the things that are wired but dark

### 6.1 Crash reporting has no sink
`lib/diagnostics/reporter.dart` implements breadcrumbs and the scrubbing that
matters, then defaults to `NoCrashSink` — deliberately, so a build with no DSN
does not buffer reports it can never send. **Nothing is currently reported.**
There is no `sentry_flutter` in `pubspec.yaml`.

- [ ] Add the dependency and implement a `CrashSink` that posts to Sentry.
- [ ] Feed the DSN by `--dart-define`, and keep the no-DSN default at
      `NoCrashSink`.
- [ ] Everything must still route through `scrub`. `test/chaos_test.dart` and
      `tool/check_no_position_egress.dart` both hold that line — do not add a
      path around them.
- [ ] Add the DSN to the wired-defines map in
      `tool/check_release_config.dart:109` so a future refactor that stops
      reading it fails the build.
- [ ] Without this, P27's "crash-free sessions ≥99.5% in beta" is unmeasurable
      and Stage 12 cannot conclude.

### 6.2 Decide about push
The Worker exposes `POST /v1/push/register`, but **no Dart code calls it** and
there is no `firebase_messaging`, no `google-services.json`, no
`GoogleService-Info.plist` and no `aps-environment` entitlement. Notifications
today are entirely local, computed on-device.

- [ ] That is defensible — P18 explicitly wants local wherever possible. Pick
      one and write it down:
      - **Accept local-only**: delete `/v1/push/register`, or document it as
        reserved, and note the decision in ADR 0016.
      - **Implement push**: FCM + APNs config, the entitlement, a token
        registration call, and a new privacy-manifest entry.
- [ ] Leaving a live unauthenticated-ish endpoint that nothing calls is the one
      option that is wrong.

---

## Stage 7 — Store compliance artifacts

This is where first submissions die. None of it is hard; all of it is invisible
until rejection.

### 7.1 ⚠️ iOS privacy manifest — **missing, and this is a hard blocker**
- [ ] There is no `PrivacyInfo.xcprivacy` anywhere in `ios/`. Apple has
      required one since 2024 for apps using "required reason" APIs — which
      includes `UserDefaults`, file timestamps and disk space, all of which
      this app uses through Flutter and its plugins.
- [ ] Create it for the **Runner** target, declaring:
      `NSPrivacyTracking` = false (the app does not track — keep it that way),
      `NSPrivacyTrackingDomains` = empty,
      `NSPrivacyCollectedDataTypes` matching `lib/analytics/events.dart`,
      `NSPrivacyAccessedAPITypes` with a reason code per API.
- [ ] Check whether **VanteraWidget** and **VanteraWatch** need their own.
- [ ] Verify third-party SDKs (`purchases_flutter`, `geolocator`,
      `maplibre_gl`, `flutter_local_notifications`) ship their own manifests
      and signatures — Xcode's privacy report aggregates them, and a missing
      one from a dependency is still your rejection.

### 7.2 Export compliance
- [ ] `ios/Runner/Info.plist` has no `ITSAppUsesNonExemptEncryption`. Without
      it, **every single TestFlight upload** stops for a manual questionnaire.
- [ ] The app uses HTTPS and platform crypto only, which is the standard
      exemption — set it to `false` and stop being asked. Confirm against your
      own reading of the current rules; the key removes a prompt, it does not
      change the legal answer.

### 7.3 Apple App Privacy ("nutrition label")
Answer from a code audit, not from memory. Ground truth:
- Permissions declared: `NSLocationWhenInUseUsageDescription`,
  `NSCameraUsageDescription`, `NSPhotoLibraryUsageDescription`,
  `NSLocationTemporaryUsageDescriptionDictionary`. **No** always-on location.
- `NSSupportsLiveActivities` is declared.
- The app promises a position never leaves the phone, and
  `tool/check_no_position_egress.dart` + `test/passive_observation_test.dart`
  enforce it in CI.
- [ ] Declare location as **used but not collected** (used on-device, never
      transmitted) — this is unusual enough that reviewers question it; the
      review notes (11.1) should point at the enforcing test.
- [ ] Declare purchases/subscription state, which does reach RevenueCat.
- [ ] Declare the diagnostics payload if 6.1 ships — scrubbed, no PII, no
      location.
- [ ] Tracking: **No.**

### 7.4 Play Data Safety
Same evidence, different form. Also required on Play:
- [ ] Data Safety declarations, matching 7.3 exactly. Divergence between the
      two stores' answers is a common audit finding.
- [ ] **Location permission declaration** — Play requires a justification form
      and prominent in-app disclosure for location. You use coarse + fine,
      when-in-use only, never background. `docs/qa/location-permissions.md`
      already documents the choreography; that document is your answer.
- [ ] Ads: none. Financial features: none. News: no. COVID: no.
- [ ] **Data deletion**: both an in-app path and the external URL from 4.3.
- [ ] Target audience and content settings.
- [ ] App access: reviewers must reach everything. Since ADR 0024 the paywall
      is a **hard** wall, so a reviewer with no subscription sees the gate and
      nothing else. **Supply demo credentials or a reviewer bypass**, and say
      so in both stores' review notes. This single item rejects more hard-paywall
      apps than any other.

### 7.5 Age rating
- [ ] Apple's questionnaire and Play's IARC questionnaire. The app has
      user-generated content (community service-point reports), so answer the
      UGC questions honestly — and note that moderation exists
      (`packages/vantera_domain/lib/src/moderation.dart`, ADR 0015), because
      UGC without moderation raises the rating and can require a 17+ tier.

### 7.6 Account deletion in-app
- [ ] Both stores require an in-app deletion path for any app with accounts.
      `DELETE /v1/account` exists (GDPR Art. 17) — verify the UI reaches it and
      that `test/deletion_test.dart` covers the local half.

---

## Stage 8 — Localisation (P30)

Every string is already externalised — `lib/l10n/untranslated.json` is empty —
but `app_en.arb` is the only catalogue.

- [ ] Decide the launch set. The plan says English, German, French, Spanish,
      Italian, Dutch (the European van market).
- [ ] One `app_<code>.arb` per locale; `flutter gen-l10n` after each. CI at
      `ci.yml:61-62` asserts the generated Dart is committed and current.
- [ ] Plurals and gendered forms via ICU syntax, not string concatenation.
- [ ] Dates, numbers and currency through `intl`.
      `test/units_test.dart` already asserts no month name, thousands regex or
      date pattern is hand-rolled — keep that green.
- [ ] Per-locale golden tests, and an RTL pass (there is already an RTL case in
      `units_test.dart`).
- [ ] **German at the largest accessibility type size** on every screen — the
      longest-locale truncation pass P30 names specifically.
- [ ] ⚠️ **Native-speaker review of the paywall and trial copy.** A
      mistranslated auto-renew disclosure is a compliance failure in both
      stores, not a typo.
- [ ] Localise the store listings themselves (Stage 11) for the same locales,
      or ship English-only listings deliberately.

---

## Stage 9 — The quality gates that need real hardware

CI covers what a runner can. These are the documented manual passes; each has a
doc in `docs/qa/` that is already written and never run.

- [ ] **Device farm** — `docs/qa/device-farm.md`. Top 10 devices by projected
      share, before every release.
- [ ] **Battery, 24 h with sensors active** — `docs/qa/battery-measurement.md`.
      Budget is 4.0 %/day (`tool/budgets.dart:71`). This is the metric that
      decides whether a van dweller keeps the app installed.
- [ ] **Performance on a real low-end device** — `docs/qa/performance-budgets.md`.
      CI measures on an API 26 emulator; P26 wants hardware. Budgets: cold
      start 2500 ms, heap 220 MB, APK 45 MB, IPA 60 MB.
- [ ] **Screen readers** — `docs/qa/screen-reader-scripts.md`. Every core task
      end-to-end with VoiceOver *and* TalkBack, by someone who has not seen the
      screen. Quick log and the map are the hard ones.
- [ ] **Surfaces** — `docs/qa/surface-matrix.md`. Widgets, Watch complication,
      Live Activity, share sheet, deep links, in every state × every size.
      Widget must update within 60 s of a log entry.
- [ ] **iOS widget wiring** — `docs/qa/ios-widget-setup.md`. The Xcode target
      configuration is hand-edited in `project.pbxproj` and can only be
      verified on macOS; CI's `build-ios` job is the only check it currently
      gets, and it builds debug without codesigning.

---

## Stage 10 — Release engineering (P32)

None of this exists yet. CI builds debug artifacts and a prod release AAB for
the size gate, then stops.

### 10.1 ⚠️ Android signing key
- [ ] Generate the upload keystore:
      `keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload`
- [ ] Write `android/key.properties` (gitignored; the format is in the README).
- [ ] **Back the keystore up somewhere you will still have in five years.**
      Enrol in **Play App Signing** so Google holds the app signing key and the
      upload key can be reset if lost — without it, a lost keystore means you
      can never update the app again.
- [ ] Base64 the keystore into a GitHub secret for CI.

### 10.2 iOS signing
- [ ] App Store Connect **API key** (.p8) for CI — not a personal Apple ID.
- [ ] Distribution certificate + provisioning profiles for **every** target:
      Runner, VanteraWidget, VanteraWatch, the complication — × 3 flavors. That
      is a lot of profiles; `fastlane match` exists for exactly this.
- [ ] Register the App Group `group.<appId>` (and the per-flavor variants) in
      the developer portal, or the widget silently reads no data.

### 10.3 Versioning
- [ ] `pubspec.yaml:20` is `1.0.0+1`. Decide the scheme and automate the build
      number — both stores reject a duplicate, and hand-editing it is the most
      common release-day error.
- [ ] Automate the changelog from Conventional Commits (already enforced by the
      `commits` CI job).
- [ ] **Minimum supported version enforcement + graceful forced update.** P32
      requires it and it does not exist. The flag infrastructure in
      `lib/app/flags.dart` is the seam.

### 10.4 Fastlane
- [ ] `fastlane init` for both platforms. Lanes: `beta` (TestFlight + Play
      internal) and `release` (staged production).
- [ ] `deliver`/`supply` metadata directories so the listing copy in Stage 11
      lives in the repo and is reviewable, not typed into a web form.
- [ ] Secrets in CI, never on a laptop.

### 10.5 Release workflow
- [ ] A tag-triggered GitHub Actions workflow that builds signed artifacts for
      both platforms and uploads them, with **no manual step** (P32 acceptance).
- [ ] It must pass the full define set — see Appendix A. A release built
      without them installs, launches, renders correctly and does nothing.
- [ ] Staged rollout with automated halt on crash-rate or ANR regression.
- [ ] ⚠️ **Rehearse the halt once, deliberately, in staging.** P32 acceptance
      requires it to have been triggered and worked. A rollback procedure that
      has never been run is a hypothesis.
- [ ] Branch protection on `main` requiring `analyze`, `test`, `build-android`,
      `build-ios`, `workers` and `release-config`. The README notes this cannot
      be enforced from inside the repo — do it in Settings → Branches.

---

## Stage 11 — The listings

Do not start until Stage 7 is complete; every one of these forms asks a
compliance question you answered there.

### 11.1 App Store Connect
- [ ] ⚠️ Register the bundle id (from 1.3) in Certificates, Identifiers &
      Profiles, with App Groups, Push (if 6.2), and Live Activities capability.
- [ ] Create the app record. ⚠️ **The app name is claimed globally and
      exclusively** — if "VANTERA" is taken you find out here.
- [ ] **Name** (30 chars), **subtitle** (30), **promotional text** (170),
      **description** (4000), **keywords** (100 chars, comma-separated, no
      spaces — they are precious; do not repeat words from the name).
- [ ] **Screenshots**: 6.9" iPhone at **1320 × 2868**, portrait, up to 10,
      ship 5. `screenshots/BRIEF.md` is the design handoff and
      `screenshots/raw/*.png` are real rasterised screens (1179 × 2556) ready
      to compose against the lime `#E4FF54` canvas. Regenerate with:
      `flutter test test/aso_shots_test.dart --tags aso --run-skipped --update-goldens`
- [ ] **iPad screenshots** if you list for iPad — `screenshots/raw_ipad/` exists
      and the layout is real (SideNav + CardFlow). If you do not want to
      support iPad, deselect it deliberately; shipping an untested iPad build
      is worse than not listing.
- [ ] App icon 1024 × 1024, no alpha. Generated by `python tool/gen_icons.py` —
      never hand-edited.
- [ ] Support URL, marketing URL, privacy policy URL (from 4.3).
- [ ] Category, age rating, pricing and availability.
- [ ] Subscription group display name and localisations.
- [ ] ⚠️ **Review notes**: demo account credentials, how to reach the app past
      the hard paywall, and a **sensor-free walkthrough** — a reviewer in a
      building in Cupertino has no GPS fix, no movement and no sun. Say
      explicitly that the app is designed to work without them.
- [ ] Submit for review with the build from 10.5.

### 11.2 Google Play Console
- [ ] Create the app. ⚠️ The package name is fixed at first upload.
- [ ] **Store listing**: title (30), short description (80), full description
      (4000).
- [ ] **Graphics**: icon 512 × 512, **feature graphic 1024 × 500** (required,
      and the one asset the ASO brief does not currently cover — add it),
      phone screenshots (min 2, up to 8), 7" and 10" tablet screenshots if you
      list for tablets.
- [ ] Content rating questionnaire (IARC).
- [ ] Data safety form (7.4).
- [ ] Ads declaration, target audience, news, COVID, government-app, financial
      features declarations.
- [ ] App access instructions with demo credentials (7.4).
- [ ] Privacy policy URL, and the external deletion URL.
- [ ] Countries and pricing.
- [ ] ⚠️ Confirm the **target API level** meets Play's current minimum before
      you upload — `build.gradle.kts` inherits `flutter.targetSdkVersion`, so
      the Flutter version pin (3.44.8) decides it. Play raises this annually
      and rejects uploads below it.
- [ ] Upload the **AAB**, not an APK. CI already builds the right artifact and
      documents why (`ci.yml:151-156`).
- [ ] Work the release tracks in order: internal → closed (the 14-day
      requirement from 2.2) → open or production.

---

## Stage 12 — Beta (P34's hardest gate)

- [ ] **4-week closed beta with ≥100 real van dwellers.** Recruitment is a
      lead-time item measured in weeks, not a task — start looking for testers
      during Stage 2, not after Stage 11.
- [ ] TestFlight external group (needs its own Apple beta review) + Play closed
      track. The Play closed test doubles as the 2.2 production-access
      requirement.
- [ ] Metrics inside target: activation (first log within 24 h), retention,
      **crash-free ≥99.5%** (needs 6.1 shipped or it cannot be measured).
- [ ] ⚠️ **Validate the model accuracy claims against real user data.** P34 is
      explicit: any marketing claim the data does not support is changed
      **before** launch, not after. The paywall and store description both make
      accuracy claims; the D4 "your model is 84% accurate now" notification
      makes one per user. Check them.
- [ ] Grade the ADR 0024 hard-paywall reversal on `Event.gateTapped{feature}` —
      that instrument exists precisely to be read at this moment.

---

## Stage 13 — Launch gate and day one

### 13.1 The gate (P34)
One document, one meeting, one decision. Entirely green or you do not ship:
- [ ] All P25–P29 gates passing in CI.
- [ ] Beta metrics inside target (12).
- [ ] `grep -rn "not built yet" lib packages` returns nothing. *(Verified clean
      today — re-verify at the gate.)*
- [ ] Every `ponytail:` and `TODO` triaged with a named owner (1.7).
- [ ] Legal, privacy and store compliance signed off (Stage 7).
- [ ] Rollback and incident procedures rehearsed (10.5, 13.3).

### 13.2 Support and operations (P33)
- [ ] In-app help centre, offline-capable.
- [ ] Contact path that attaches the P27 diagnostics bundle — the export exists
      (`lib/features/diagnostics/`) and currently has nowhere to go.
- [ ] Triage runbook.
- [ ] Status page for the Worker.
- [ ] Incident response runbook, and a simulated P1 incident run end-to-end
      against it **before** launch.

### 13.3 Monitoring
- [ ] Dashboards: crash-free rate, sync failure rate, model accuracy
      distribution, trial conversion, activation.
- [ ] Day-1, week-1 and month-1 monitoring plans, each with a **named owner**.
- [ ] On-call rotation for the backend (even if the rotation is one person,
      write down who and how they are reached).

---

## Appendix A — Every `--dart-define` a release build needs

Wired and enforced by `tool/check_release_config.dart:109`. Missing ones do not
fail the build; they produce an app that runs and does nothing.

| Define | Read by | Absent means |
| --- | --- | --- |
| `VANTERA_API_URL` | `lib/sync/api_client.dart` | no sync, no restore; **asserts on a prod build** |
| `VANTERA_TILE_URL` | `lib/features/map/map_style.dart` | no map; ranked list instead |
| `VANTERA_BUNDLE_URL` | `lib/features/map/bundle_source.dart` | no service points |
| `REVENUECAT_IOS_KEY` | `lib/app/account_providers.dart` | fake store — subscriptions granted free |
| `REVENUECAT_ANDROID_KEY` | `lib/app/account_providers.dart` | same |
| `VANTERA_DOMAIN` | `lib/app/brand.dart` | defaults to `vantera-vs.vercel.app` |
| *(new)* Sentry DSN | Stage 6.1 | no crash reporting |

```bash
flutter build appbundle --release --flavor prod \
  --dart-define=VANTERA_API_URL=https://… \
  --dart-define=VANTERA_TILE_URL=https://…/{z}/{x}/{y}.pbf \
  --dart-define=VANTERA_BUNDLE_URL=https://…/regions \
  --dart-define=REVENUECAT_ANDROID_KEY=… \
  --dart-define=REVENUECAT_IOS_KEY=…
```

The GitHub Actions release job reads these from repository **variables** for
URLs and **secrets** for keys — `ci.yml:159-163` already shows the pattern.

## Appendix B — Secrets inventory

| Secret | Lives in | Set by |
| --- | --- | --- |
| `REVENUECAT_WEBHOOK_SECRET` | Cloudflare, per env | `wrangler secret put` |
| `REVENUECAT_API_KEY` | Cloudflare, per env | `wrangler secret put` |
| `EMAIL_LINK_SIGNING_KEY` | Cloudflare, per env | `wrangler secret put` |
| Upload keystore + passwords | `android/key.properties` (gitignored) + CI secret | 10.1 |
| App Store Connect API key (.p8) | CI secret | 10.2 |
| Play service-account JSON | CI secret + RevenueCat | 5.3, 10.5 |
| RevenueCat public SDK keys | build defines (public, but not in git) | 5.3 |
| Sentry DSN | build define | 6.1 |

## Appendix C — The commands that gate a merge today

```bash
dart format --set-exit-if-changed --output=none lib test packages/*/lib
flutter analyze --fatal-infos
flutter test
dart run tool/check_sizes.dart
dart run tool/check_no_position_egress.dart
dart run tool/check_no_skips.dart
dart run tool/check_release_config.dart
dart run tool/check_coverage.dart packages/vantera_domain/lcov.info
(cd workers && npx wrangler types && npm run typecheck && npm test)
```

## Appendix D — ⚠️ Decisions you cannot undo

Read this before Stage 11. Each is permanent from the first upload.

1. **Application id / bundle identifier** (1.3). The primary key of both
   listings. Changing it later means a new listing with zero installs and zero
   reviews.
2. **App Group id** (`group.<appId>`). Changing it orphans every widget's
   shared data.
3. **The app name.** Claimed globally and exclusively on the App Store.
4. **Subscription product ids** (5.1, 5.2). Cannot be reused or renamed;
   a mistake means a second product and a migration.
5. **The Android signing key** (10.1). Lose it without Play App Signing and you
   can never update the app.
6. **The developer account type** (2.1). Individual publishes under your legal
   name; switching to an organization later is a transfer, not an edit.

---

## Deliberately not doing

Recorded so they are decisions rather than oversights.

- **Background sync.** `lib/sync/outbox_worker.dart:52` is foreground-only.
  Add workmanager when background delivery matters — revisit if beta shows
  users losing writes.
- **Social sign-in.** `lib/auth/http_auth_api.dart:14`. Anonymous-first still
  holds. Note that adding Google sign-in later forces Sign in with Apple too.
- **CarPlay / Android Auto.** P20 permits an explicit defer with a written
  rationale — write the ADR rather than leaving it ambiguous.
- **Queues and R2 in the Worker.** `workers/README.md` explains both; R2
  becomes relevant only if 2.8 puts the bundles behind the Worker instead of a
  CDN.
