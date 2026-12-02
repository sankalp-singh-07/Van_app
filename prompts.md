# VANTERA — Design Prototype → Production App

A sequenced prompt program that takes this repo from a 1,700-line Flutter design
prototype to a shippable, offline-first, cross-platform product.

---

## 0. Where we are starting from

**What exists today**

| File | Lines | What it is |
|---|---|---|
| `lib/main.dart` | 25 | `MaterialApp`, dark theme, `home: OnboardingFlow()` |
| `lib/model.dart` | 149 | `VanState`, `Rig` catalogue, `Resource`, `computeAutonomy()`, formatters |
| `lib/ui.dart` | 254 | Design tokens (`C`), `sans`/`mono` text styles, `AccentButton`, `Panel`, `SegOption`, `SegRow`, `ArcGauge`, `TankSlider` |
| `lib/onboarding.dart` | 1,146 | **All ten screens in one `StatefulWidget`**, screens swapped via an enum, reveal choreography on one `AnimationController` |
| `test/*.dart` | 134 | Two smoke tests |

**What is real:** the arithmetic (`computeAutonomy`), the visual language, the
onboarding → reveal → paywall → home arc, the reveal animation timing.

**What is theatre:** every number after onboarding. No persistence, no account,
no backend, no purchases, no location, no map, no notifications, no weather, no
sensors. `logs` is an `int` counter. "Aire de Périgueux · 40 min" is a string
literal. `toast('That screen is next on the build list.')` is the handler for
several taps. Fonts stream from Google's CDN on first launch in an app that
sells itself as offline-first.

**Designed but not built** (from `VANTERA Screen Board.dc.html`):
`E2` Day-5 push · `E3` Day-5 sheet · `E4` Day-7 receipt · `E5` Soft lock ·
`F2` Resource detail · `F3` Quick log · `F4` 7-day forecast ·
`G1/G2/G3` Service map / list / detail · `H1` Widgets · `H3` Empty log ·
plus the **State Rules** block (offline / learning / error / loading) that
governs every data screen.

---

## 1. How to use this file

- Run the prompts **in order**. Each assumes every prior one landed.
- **Prepend the Standing Preamble (§2) to every prompt.** It is the contract.
- One prompt = one PR = one green CI run. Do not batch phases.
- A prompt is done when *every* acceptance criterion is objectively verifiable —
  a passing test, a measured number, a screenshot diff. "Looks right" is not
  an acceptance criterion.
- Where a prompt says *pick one and record the decision*, write the decision into
  `docs/adr/NNNN-*.md` before writing code.

**Phase dependency graph**

```
P1 ─ P2 ─ P3 ──┬── P4 ─ P5 ─ P6                (domain)
               ├── P7 ─ P8 ─ P9 ─ P10 ─ P11    (core screens)
               └── P21 ─ P22 ─┬─ P23 ─ P24     (identity, sync, money)
                              └─ P12 ─ P13 ─ P14  (sensors, forecast)
                                 P15 ─ P16 ─ P17  (service finder)
                                 P18 ─ P19 ─ P20  (platform surfaces)
P25 … P29 run continuously from P7 onward, gated at each phase boundary.
P30 … P34 are the ship sequence and run last.
```

---

## 2. Standing Preamble

> Paste this above every prompt below.

```
You are working on VANTERA, a Flutter app for van dwellers. The product has
exactly one job: answer "how many days until you have to move?" and be right.
Everything else — map, log, forecast, widgets — exists to make that number
truer or to act on it.

NON-NEGOTIABLE CONSTRAINTS
1. Offline-first is the product, not a feature. Every screen must render
   truthfully with zero connectivity, on a cold start, in a valley, at 3am.
   Writes queue and reconcile; reads serve cache at full visual strength.
   Never a red banner, never a blocking dialog, never a spinner where a
   cached number could sit. Degradation is stated in a quiet mono pill.
2. Never invent a number. If the model has no data, the UI says "estimated"
   and shows a dashed gauge. When it has data it says "measured". A number
   whose provenance can't be named is a bug.
3. Honesty in copy is a hard requirement, including in the paywall and trial
   screens. No dark patterns, no fake urgency, no hidden auto-renew. Terms
   above the fold. This is a differentiator, not a compliance checkbox.
4. One-handed, in a moving vehicle, in gloves, at night. Primary targets
   >= 56pt. Haptics on every state-changing action.
5. The design source of truth is `VANTERA Screen Board.dc.html` and
   `VANTERA Onboarding Flow.dc.html`. Match spacing, colour, motion timing
   and copy exactly unless you have a stated reason. Do not redesign.

ENGINEERING RULES
- Simplest thing that works. No abstraction with one implementation, no
  config for a value that never changes, no scaffolding "for later". Reach
  for the stdlib, then the platform, then an already-installed dependency,
  before adding anything new. Justify every new package in the PR body.
- Understand before you edit: trace the real flow end to end, grep every
  caller, fix root causes in the shared path — not the one path the ticket
  names.
- Never simplify away: input validation at trust boundaries, error handling
  that prevents data loss, security, accessibility, or anything explicitly
  requested here.
- A deliberate shortcut with a known ceiling gets a `// ponytail:` comment
  naming the ceiling and the upgrade path.
- Every non-trivial branch, loop, parser, money path or security path leaves
  one runnable check behind.
- `flutter analyze` clean, `dart format` applied, all tests green, before
  you report done.

DELIVERY FORMAT
Report: files changed, decisions made, what you deliberately did NOT build
and when it should be added, and the exact commands that prove it works.
```

---

# PHASE 0 — Foundations

*Goal: make the repo a place production code can live. No user-visible change.*

### P1 — Repo hygiene, CI, and release identity

**Objective.** Turn a `flutter create` scaffold into a governed repository.

**Deliverables**
- Initialise git (repo is currently untracked), conventional-commit config, `CODEOWNERS`, PR template that requires the "what I did not build" section.
- `analysis_options.yaml` tightened: `strict-casts`, `strict-raw-types`, `avoid_print`, `prefer_const_*`, `require_trailing_commas`, plus `custom_lint` if it earns its keep.
- GitHub Actions: `analyze` → `test` → `build ios+android (debug)` on every PR; matrix on the pinned Flutter version from `.fvmrc`/`fvm`.
- Rename bundle/application ids from `com.example.*` to real reverse-DNS ids. Set up three flavors: `dev`, `staging`, `prod`, each with its own id, display name, icon badge and Firebase/backend config.
- Replace `README.md` boilerplate with: what the product is, how to run each flavor, how to run tests, architecture map.
- `docs/adr/0001-record-architecture-decisions.md`.

**Acceptance**
- `flutter analyze` exits 0 with the strict ruleset.
- CI is green and blocks merge on failure.
- All three flavors install side-by-side on one device.
- Fresh clone → documented commands → running app, with no undocumented step.

**Non-goals.** No feature work. No dependency additions beyond lint/CI tooling.

---

### P2 — Architecture: feature-first modules, state management, routing

**Objective.** Break the 1,146-line `onboarding.dart` god-widget into a structure
that ten engineers can work in simultaneously.

**Deliverables**
- Package split:
  - `packages/vantera_domain` — pure Dart, zero Flutter imports. `VanState`, `Rig`, `Resource`, `Autonomy`, `computeAutonomy`, formatters. This package must be testable with `dart test` alone.
  - `packages/vantera_ui` — the design system extracted from `lib/ui.dart` (tokens, typography, `Panel`, `AccentButton`, `SegOption`, `SegRow`, `ArcGauge`, `TankSlider`) plus everything the design board uses that isn't extracted yet: the mono status pill, the mini gauge, the forecast strip, the bottom nav (`HOME LOG MAP BUILD`), the sheet chrome.
  - `lib/features/<onboarding|reveal|paywall|home|log|forecast|services|settings>/` each with `presentation/`, `application/`, `data/`, `domain/`.
- State management: **pick one and record the ADR.** Recommended: Riverpod 3 with code generation — it gives compile-time-safe DI, trivially testable providers, and `AsyncValue` maps cleanly onto the four State Rules (loading / error / offline / learning). Delete all `setState` from screen widgets; screens become `ConsumerWidget`.
- Routing: `go_router` with typed routes, deep links (`vantera://service/<id>`, `vantera://log`), and restoration ids. The onboarding arc keeps its no-back-button behaviour via route guards, not by having no navigator.
- Fix the **font dependency**: bundle Inter and JetBrains Mono `.ttf` weights as assets and drop `google_fonts` from the runtime path. An offline-first app must not fall back to a system typeface on a cold start on a mountain pass.

**Acceptance**
- No file over 400 lines. No widget class over 150 lines.
- `cd packages/vantera_domain && dart test` passes with no Flutter SDK involvement.
- Existing two tests still pass, rewritten against the new structure.
- Airplane mode + fresh install → correct typeface on first frame (verify with a golden test).
- Every screen is reachable by deep link and survives process death via route restoration.

**Non-goals.** No new screens, no new behaviour. This is a pure refactor and the
diff should read as one.

---

### P3 — Offline-first persistence and the sync outbox

**Objective.** The data layer everything else stands on. Local is the source of
truth; the server is a replica.

**Deliverables**
- Local database: **Drift (SQLite)**. Record the ADR — chosen over Isar/Hive for real SQL, migrations, and reactive queries. Schema:
  - `van_profile` — the onboarding answers, versioned.
  - `log_entries` — id (UUIDv7), type (fill_fresh / dump_grey / dump_black / fill_propane / shore_power / manual_level), resource, delta or absolute level, timestamp, position (nullable), source (manual / sensor / inferred), `synced_at`, `deleted_at`.
  - `service_points`, `service_reports` — cached + user-contributed.
  - `forecast_cache` — solar/weather by cell + day, with `fetched_at` and TTL.
  - `outbox` — pending mutations with attempt count, next-retry-at, and a terminal-failure reason.
- Repository layer with a single rule: **UI reads from the database, never from the network.** Network writes to the database; the database notifies the UI.
- Outbox worker: exponential backoff with jitter, idempotency keys, deterministic conflict resolution (last-writer-wins on scalar profile fields; log entries are append-only and never conflict; server-side dedupe on client UUID).
- Migration harness: every schema version has an up-migration and a test that opens a fixture DB of version N and asserts it lands at N+1 intact.
- Encryption at rest for the profile table (SQLCipher or platform keystore-wrapped key) — the profile encodes where someone sleeps.

**Acceptance**
- Kill the app mid-write → relaunch → no corruption, no lost entry, outbox intact.
- 90 days of synthetic logs (≈1,500 entries) → home screen cold start under 400 ms to first meaningful paint on a 2019-class Android device.
- Airplane mode → log 20 entries → reconnect → exactly 20 rows server-side, no duplicates, verified by replaying the same outbox twice.
- Migration test suite covers every released schema version.

**Non-goals.** No server yet — the sync target is a local fake in P3. Real
backend lands in P22.

---

# PHASE 1 — The number must be right

*This is the product. If the arithmetic is wrong, nothing else matters.*

### P4 — Harden the autonomy model

**Objective.** Take `computeAutonomy()` from a prototype formula to a defensible
engineering model.

**Context.** Current model: `freshUse = 11 * people + (dog ? 2 : 0)`,
`greyGen = 6 * people`, `dailyWh = 850 * people`, `solarWh = solar * 3.2`,
DoD `{lifepo4: 0.9, agm: 0.5, lead: 0.5}`, propane `0.3 kg/day`. Every constant
is a guess with no stated provenance and no uncertainty.

**Deliverables**
- Rewrite as an explicit, documented model in `vantera_domain`:
  - Every constant becomes a named, sourced parameter in one `ModelParameters` object with a citation comment and a plausible range.
  - Power: model the actual load stack — fridge duty cycle vs. ambient temperature, heater draw vs. outside temperature, inverter idle loss, parasitic draw, alternator/DC-DC charging, shore power. `solar * 3.2` becomes irradiance × array derate × MPPT efficiency × temperature coefficient, with 3.2 as the fallback when no forecast exists.
  - Water: separate showers, dishes, drinking, and dog from a single per-person figure — the design already promises "your real water use, measured".
  - Grey: handle `greyType == 'none'` honestly instead of `days = 99`, and model cassette vs. integrated black tank separately.
  - Propane: cooking and heating split, because heating is temperature-dependent and cooking is not.
- Return an uncertainty band, not just a point estimate. The hero number stays a point estimate; the forecast and the "estimated/measured" language derive from the band.
- Correct the binding-constraint logic for ties and for near-ties (two constraints within the uncertainty band means the UI must say so, not pick one arbitrarily).

**Acceptance**
- Property tests: monotonicity (more capacity never reduces autonomy; more people never increases it), unit invariance (L vs. gal produce identical days), no negative or infinite days, no division by zero for any reachable input combination.
- Golden fixtures: 25 real-world van configurations with hand-computed expected outputs, reviewed against published van-build data.
- Fuzz the full input space (all rigs × all chemistries × all crews × capacity ranges) and assert no crash, no NaN, no unreasonable output.
- Every constant has a source comment. Reviewer can trace any number on screen to a formula and a parameter.

**Non-goals.** No learning from logs yet — that is P5. This prompt makes the
prior correct.

---

### P5 — Learned consumption: the model that gets specific to you

**Objective.** Deliver the design's central retention promise — *"Your actual
water use is 9 L/day, not the 12 L we assumed. Your number just got 2 days
longer."* — and the "estimated → measured" transition, honestly.

**Deliverables**
- Estimator per resource: Bayesian update over the P4 prior using logged fills/dumps. Use a conjugate or simple state-space model (EWMA with a Kalman-style variance track is sufficient and auditable) — not an opaque ML model, because the app must be able to *show its work* (screen C7 does exactly that).
- Confidence: the design shows "model is 84% accurate", "91% accurate", "most users are within 8% after two weeks". Define precisely what that percentage measures (e.g. MAPE of predicted vs. actual consumption over the trailing window), compute it honestly, and never display it before there is enough data to compute it.
- Outlier handling: a guest week, a laundry day, a fill that was actually a partial fill. Robust estimation (Huber loss or median-based) so one anomaly does not poison the model.
- Seasonality and context: consumption in a January Alpine pass is not consumption in an August coast. Condition on ambient temperature where available.
- The transition rules: `estimated` (prior only, dashed gauge, "est." prefix) → `learning` (n logs, widening confidence displayed) → `measured` (converged). Define n and the convergence criterion; put both in the ADR.
- The "aha" event: detect when the learned rate materially changes the number, and emit a domain event that P18 turns into the D4 retention card.

**Acceptance**
- Backtest harness: replay 100 synthetic log histories (with known ground truth) and assert the estimator converges within the claimed error bound in the claimed time. **If it does not, change the marketing copy, not the test.**
- Adversarial cases: all-zero logs, one log, 500 logs in one day, logs out of chronological order, a log timestamped in the future, a tank capacity edited after 60 days of history.
- Every displayed accuracy percentage is reproducible from stored data by a test.

**Non-goals.** No server-side training, no cross-user modelling. On-device only —
it is faster, works offline, and keeps a privacy promise worth making.

---

### P6 — Units, locales, and edge-case truth

**Objective.** The unit toggle exists in `VanState` and multiplies by `0.264`.
Make it real.

**Deliverables**
- A `Measure` value type (volume, mass, energy, temperature, distance) that carries its unit. No raw `int litres` crossing a boundary. Formatting is the *only* place conversion happens.
- Full unit systems: metric, US customary (US gallons), imperial (UK gallons — different from US, and van-lifers in the UK will notice), kg vs. lb propane, °C vs. °F, km vs. mi.
- Rounding policy: never round twice, never show a converted number with more precision than the source has.
- The `fmtHours`, `daysText`, `comma`, `fmtDate` helpers move into a locale-aware formatter (`intl`), replacing the hand-rolled month list and the regex comma-grouper.
- The "Something else" rig path: a real manual-spec entry form with validated ranges, not a dead-end option.

**Acceptance**
- Round-trip property test: convert to any unit and back, and the displayed value never drifts.
- UK gallon ≠ US gallon is asserted by a test.
- Golden tests of the hero number and gauge labels in each unit system and in RTL layout.
- No hardcoded month name, number format, or date format survives a grep.

---

# PHASE 2 — Core screens, for real

### P7 — Onboarding, production-grade

**Objective.** Turn `_cold`/`_rig`/`_systems`/`_crew`/`_location` into a flow
that survives real users.

**Deliverables**
- Each screen becomes its own routed widget backed by a persisted onboarding controller. Kill the app at step 3, relaunch, resume at step 3 with answers intact.
- The rig picker (`search` field, 9 rigs) gets a real searchable catalogue: 60+ common European and North American base vehicles with wheelbase, roof height, kerb weight, GVWR, and — critically — sensible default tank/battery/solar configurations so the "Something else" path is rare.
- Input validation at every boundary: capacity ranges sanity-checked against the selected rig's payload, with a *warning* not a block ("400 L of fresh water is 400 kg — that's most of your payload"). This is a genuinely useful feature no competitor ships.
- Location primer: request `whenInUse` only, at the moment of value, with a "not now" path that leaves the app fully functional. Handle every permission state including permanently-denied and provisional/reduced accuracy on iOS 14+.
- Progress, back navigation *within* onboarding, and an editable summary before the reveal.
- Full accessibility pass on the flow: semantic labels, focus order, screen-reader announcements for step changes, dynamic type up to accessibility XXL without truncation.

**Acceptance**
- Process-death test at every step resumes correctly.
- Every permission state has a screenshot test and a manual QA script.
- Time-to-complete measured on a real device: the cold-open promises "60 seconds". Measure it; if it is 95 seconds, cut steps or change the copy.
- Dynamic type XXL golden tests for all five screens.

---

### P8 — The reveal, as a first-class experience

**Objective.** The 4,150 ms choreography is the emotional centre of the product.
Currently it is one `AnimationController` with hand-tuned offsets and it must
stay exactly that good while becoming robust.

**Deliverables**
- Preserve the exact timing curve from the prototype — regression-test it.
- Handle: reduce-motion (already partially handled — verify against the real OS setting on both platforms), app backgrounded mid-reveal, low-end device frame drops, skip-on-tap, and a reveal that is re-entered from the summary edit path.
- The reveal must not compute the number on the UI thread if computation exceeds one frame budget; measure first, isolate only if measurement demands it.
- Audio/haptic accent at the number landing, respecting silent mode and the OS haptic setting.

**Acceptance**
- Frame timing captured on a low-end Android device: zero dropped frames during the sequence, verified in CI with `flutter drive --profile` and a jank budget assertion.
- Reduce-motion → number appears immediately, no animation, no layout jump.
- Golden test of the final frame.

---

### P9 — Home dashboard, live

**Objective.** `F1` becomes the real product surface: every number sourced,
every tap real. Currently the "Nearest grey dump" panel is a string literal
wired to a toast.

**Deliverables**
- Hero number driven by the live model, recomputed on log, on sensor update, on forecast refresh, on clock tick — with a smooth count animation that never jitters (tabular figures are already in place).
- Four mini gauges → real resource state, dashed while estimated, solid while measured, tappable to `F2`.
- The forecast strip → real data from P13/P14.
- "Nearest grey dump" → real, from P15/P16, ranked by *detour cost* not distance, filtered to the currently binding resource.
- Bottom navigation (`HOME LOG MAP BUILD`) implemented, with state preservation per tab.
- The four State Rules implemented as reusable widgets and applied here first: offline pill, learning dashes, inline error card that states what *is* known ("Solar forecast unavailable. Using Tuesday's yield."), and instant loading from cache.
- Pull-to-refresh that refreshes what can be refreshed and says what could not.

**Acceptance**
- Airplane mode cold start → full dashboard, correct numbers, quiet offline pill, zero spinners, zero error dialogs.
- Every number on screen is traceable to a database row or a documented formula by a test.
- No tap anywhere on the screen produces a "not built yet" toast.
- 60 fps scroll on a 2019-class device with 1,500 log entries.

---

### P10 — Quick log (`F3`), log history (`H3`), and undo

**Objective.** The single most-repeated interaction in the app. It is used
one-handed, in a moving vehicle, often in the dark.

**Deliverables**
- The quick-log sheet: four primary actions (fill fresh, dump grey, top up propane, shore power) at ≥56pt, reachable in the thumb zone, with light haptic per entry, opening in under 150 ms from cold.
- Partial and precise entry: "filled to 100%" vs "added 20 L" vs "tank reads 60%". Sliders for level, steppers for volume, and a remembered default per user.
- Automatic capture where possible: timestamp, position (if permitted), and a "was this at Aire de Périgueux?" confirmation when a known service point is within range — this is the feature that makes the map self-improving.
- Undo: a 5-second undo affordance *and* full edit/delete from history, because a mis-tapped log corrupts the learned model.
- Log history screen with the designed empty state, grouped by day, filterable by resource, with the "works offline · syncs later" affordance and per-row sync state.
- Everything writes to the outbox and works fully offline.

**Acceptance**
- Log an entry in airplane mode, force-quit immediately → entry survives, syncs later, exactly once.
- Sheet open → entry committed in ≤2 taps for the common case.
- Undo restores the model to its exact pre-log state (assert on the recomputed autonomy value).
- Accessibility: fully operable by screen reader and by switch control.

---

### P11 — Resource detail (`F2`) and the constraint explainer (`C7`)

**Objective.** "We show our work. You'd check it anyway." — earn that line.

**Deliverables**
- Per-resource detail: the big derived figure, the 14-day measured chart (bar chart of daily consumption with the estimate line overlaid), capacity, measured rate, the delta vs. estimate ("−18% vs. est."), and the recent log list.
- The chart must be readable at a glance in sunlight and by a screen reader (a table alternative, not just an image label).
- The constraint explainer becomes a live screen, not a static one: all four resources with their computed days, capacities, and rates, plus a plain-language walkthrough of *why* this one binds.
- A "what if" affordance: adjust a capacity or a habit and see the number move. This is the highest-value feature in the product and no competitor has it — but ship the read-only version first if the interactive version threatens the phase.

**Acceptance**
- Chart golden tests across data densities: 0, 1, 3, 14, 90 days.
- Screen-reader walkthrough produces a coherent spoken summary of the chart.
- Every figure on `C7` matches the domain model exactly, asserted by test.

---

# PHASE 3 — Sensors and forecast

### P12 — Passive observation: make the phone the sensor

**Objective.** Increase the *rate and quality of observations* feeding the P5
estimator, using only what the phone already knows. The number becomes measured
faster, for every user, with no hardware and no extra typing.

**Context.** The previous version of this phase integrated Victron and Mopeka BLE
devices. That bought high precision for the minority of users who own that
hardware, at the cost of a procurement dependency, a multi-week background-BLE
battery fight, and an acceptance criterion that cannot be met from a laptop.

It also solved the wrong problem. P5's estimator converges on **observation
count**, not observation precision. A user who logs four times a week with a
slider beats a user who logs once a month with a shunt. So this phase buys
observations — and it builds the seam that makes the BLE work a drop-in adapter
later (`P12b`, deferred, trigger condition stated at the end).

---

**Deliverables**

**1. The observation pipeline — the one abstraction worth building.**

A single `Observation` value type in `vantera_domain`:

```
Observation {
  resource      // fresh | grey | black | power | propane
  kind          // absoluteLevel | delta | rateHint | contextual
  value         // Measure (P6)
  timestamp
  position?     // coarse; see privacy rules below
  confidence    // 0..1, source-derived
  source        // manual | inferred | sensor
  provenance    // human-readable, surfaced in C7 and F2
}
```

P5's estimator consumes **only** `Observation`. Manual logs (P10), inferences
(this phase), and future BLE readings (P12b) are three sources of the same type.
Precedence and confidence weighting live in the estimator, not in the caller.

Every observation carries provenance that the UI can name out loud. The
preamble's "never invent a number" rule is enforced here structurally: a value
with no traceable `provenance` cannot enter the model.

**2. Motion and dwell state.**

Classify each day as `driving` / `parked` / `shorePower` using significant
location change plus platform activity recognition. This is the highest-value
inference in the phase because it makes three currently-invisible terms visible:

- **Alternator / DC-DC charging.** A driving day recharges the bank. The P4
  model has an alternator term with nothing feeding it; this feeds it.
- **Autonomy measured in off-grid days, not calendar days.** "3 days" means
  three days *parked*. A user who drives every other day has a different
  number and currently gets the wrong one.
- **Consumption attribution.** Water and grey use differ substantially between
  a driving day and a parked day. Conditioning on this tightens both estimates.

Shore power detection: sustained stationary state plus a battery that is
charging without meaningful solar irradiance (from P13) is a strong signal. Emit
it as a low-confidence `contextual` observation, never as fact.

**3. Dwell-transition prompts.**

The moment someone arrives and settles, or leaves after several days, is when a
level reading is both accurate and cheap to ask for. Fire a single, dismissible,
one-tap prompt at those transitions — capped, quiet-hours-aware, and disabled
entirely by one switch.

This is the mechanism that raises log frequency, and log frequency is the single
biggest lever on model convergence. Treat the prompt's copy and timing with the
same care as the paywall.

**4. Service-point arrival inference.**

When position matches a cached service point (P16) and dwell is under ~30
minutes, offer a pre-filled log: *"Was that a grey dump at Aire de Périgueux?"*
One tap logs it with the correct type, timestamp and position.

This closes a loop the design already promises in P10 and simultaneously feeds
P17's freshness signal — a confirmed visit is an implicit confirmation that the
point exists and works.

**5. Ambient temperature as a model input.**

Derive ambient temperature from position plus the P13 forecast and feed it to
the two most consequential and most-wrong terms in P4: fridge duty cycle and
heater propane draw. This alone should measurably reduce winter error, which is
where the model currently embarrasses itself.

**6. Barometric altitude — only if it earns it.**

Most phones expose a pressure sensor. Use it to refine altitude for irradiance
only if the P13 backtest shows a measurable improvement. If it does not, delete
the code and record why in the ADR. No abstraction with one implementation.

**7. Privacy design, treated as a hard requirement.**

The van profile plus a position history is a "where this person sleeps" data
set. Non-negotiables:

- Significant-location-change and geofence APIs, never continuous GPS tracking.
- All inference on-device. **No position field may reach any network call**,
  including analytics and crash reports.
- Coarse storage by default: round to ~1 km for dwell and motion inference.
  Full precision is retained only transiently, for an active service-point
  match, and discarded after.
- `whenInUse` only. If a feature ever appears to need `always`, it does not
  ship without an ADR and a store privacy disclosure that names it.
- Location denied → every one of these features silently disables and the app
  is fully functional. The estimator falls back to manual observations. State
  it once, quietly, in the model provenance; never nag.

**8. Sensor-ready seams for P12b (build the seam, not the feature).**

- A documented, versioned `ObservationSource` interface that a BLE adapter will
  implement later without touching the estimator.
- A pure-Dart Victron Instant Readout parser in `vantera_domain` — AES-CTR
  decrypt plus per-device byte mapping, written from Victron's published
  protocol PDF, tested **only** against recorded advertisement hex / key /
  expected-value fixtures harvested from open-source implementations. Check and
  record the licence of anything you borrow from.
- **No BLE stack, no scanning, no pairing UI, no new dependency.** The parser is
  a pure function with tests. It costs a day and it removes the largest
  unknown from P12b.

---

**Acceptance**

- **Backtest, and it must actually pay.** Replay the P5 harness of 100 synthetic
  histories twice — with and without motion/temperature inference — and assert a
  measurable reduction in both estimator error and time-to-convergence. If the
  inference does not improve the number, ship the pipeline and delete the
  inference. Record the measured deltas in the PR body.
- **Battery.** 24-hour measurement on both platforms with dwell detection
  active, inside a stated mAh/day budget, on a real low-end device.
  Significant-change should be close to free — prove it rather than assuming it.
- **Dwell classification accuracy** against a labelled fixture set of real GPS
  traces covering: a driving day, a week parked, a ferry crossing, a city with
  poor GPS, and a tunnel.
- **Location denied** → full test suite passes unchanged. This is the same
  guarantee the old P12 made for zero paired devices, and it is asserted the
  same way.
- **Privacy audit.** A test asserts zero position fields in any outbound
  payload, including analytics and crash reports. A grep-based CI check backs it
  up.
- **Prompt discipline.** Frequency cap and quiet hours honoured, verified by
  test. Opt-out takes effect within one session.
- **Victron parser** decodes every recorded fixture correctly, with no BLE
  dependency in the package graph — asserted by `dart test` on
  `vantera_domain` alone.

---

**Non-goals**

No BLE runtime, no pairing, no background scanning, no hardware, no continuous
background location, no cross-user modelling, no server-side inference.

**P12b (BLE integration) is explicitly deferred.** Ship it when *both* trigger
conditions are met, not before:

1. Post-launch data shows a meaningful share of paying users own Victron or
   Mopeka equipment and request it, **and**
2. You have beta users with that hardware willing to run a hidden raw-dump
   developer mode and send captures — which gives broader device coverage than
   buying a shunt ever would.

Write both conditions into `docs/adr/NNNN-defer-ble-sensors.md` with a review
date, so the deferral is a decision with an owner rather than a thing that
quietly never happens.

### P13 — Weather and solar irradiance service

**Objective.** "Clear skies for four days. Your solar covers you — water is
still your limit." Make that real, and make it work offline.

**Deliverables**
- Provider selection (**pick one, record the ADR**): Open-Meteo is the recommended default — free, no key, returns direct/diffuse irradiance and GHI, and permits caching. Have a documented fallback provider.
- Convert irradiance → expected array yield: panel orientation and tilt (ask once in onboarding, default to flat-roof-mounted), shading factor, temperature derate, MPPT efficiency. Feed P4's power model.
- Aggressive predictive caching: the design promises "cached 5 days ahead" and "cached 200 km ahead". Prefetch along the route/last known position while connectivity exists. Cache by geographic cell with a TTL and a stated staleness in the UI.
- Graceful degradation ladder: live forecast → cached forecast (labelled with age) → seasonal climatology for the cell → the flat `solar * 3.2` prior. The UI states which rung it is on.
- Cold weather effects on the propane and power models (heater load), because that is where the model is most wrong and most consequential.

**Acceptance**
- Airplane mode for 5 days → forecast screen still renders, correctly labelled with data age, never blank, never wrong-without-saying-so.
- Backtest: predicted vs. actual solar yield over a month of recorded shunt data, with a documented error figure.
- Zero forecast API calls on a screen that has fresh cache. Assert with a network-call counter in tests.

---

### P14 — 7-day forecast screen (`F4`)

**Objective.** The design's most sophisticated screen: the binding constraint
*changes day by day*, and the app produces a plan.

**Deliverables**
- Day-by-day simulation forward from current state, with each day's binding constraint, resource levels, and weather context.
- The handover moment — "Wed: Power takes over — solar 40% after dump" — must fall out of the simulation, not be authored.
- The plan sentence ("dump grey Tuesday at the aire in Périgueux, fill fresh at the same stop") is generated from the simulation joined with the service-point data from P16. Template it; do not use an LLM for something that must be correct offline.
- Uncertainty widens with horizon and is shown, not hidden.
- Tapping a day drills into why.

**Acceptance**
- Simulation is deterministic and unit-tested against hand-computed scenarios, including the constraint-handover case.
- Renders fully offline from cached forecast + local model.
- No generated sentence can name a service point that is not in the local cache.

---

# PHASE 4 — Service finder

### P15 — Offline map (`G1`)

**Objective.** A map that works where there is no signal — which is exactly
where van dwellers are.

**Deliverables**
- Renderer: **MapLibre GL** with vector tiles and a custom dark style matching the design board. Record the ADR — chosen over Google Maps because offline tile caching is a licensing and technical requirement here, not a nice-to-have.
- Offline region download: user picks a region or a route corridor; tiles + service points + forecast cells download together with a visible size estimate and progress. Manage storage with an eviction policy and a clear "what's downloaded" screen.
- Custom markers per service type, clustering, and the pre-selected filter behaviour (open the map already filtered to the currently binding resource — the design does this and it is the right call).
- The bottom card, "Directions" handoff to the user's chosen navigation app, and route-corridor awareness ("on route" filter).
- Location: foreground tracking with a battery budget; no background location unless a specific feature justifies it, and if it does, justify it in the ADR and in the store privacy disclosure.

**Acceptance**
- Full airplane-mode session: pan, zoom, filter, select, get directions handoff — all functional over a downloaded region.
- Map interaction holds 60 fps with 2,000 visible markers.
- Storage accounting is accurate to within 5% of the pre-download estimate.

---

### P16 — Service point data (`G2`)

**Objective.** The data set is the second moat. Sorted by **detour cost, not
distance** — a detail the design gets right and every competitor gets wrong.

**Deliverables**
- Ingest and normalise open data: OpenStreetMap (`amenity=sanitary_dump_station`, `amenity=drinking_water`, aires), plus any licence-compatible community sources. Build a documented ETL with attribution, licence compliance, and a refresh cadence.
- Normalised schema: services offered (grey / black / potable water / LPG / shore power), cost, access hours, height barrier (critical — a 3.1 m barrier is a wasted 40-minute detour), fitting type, and confirmation recency.
- Detour cost ranking: real routing (OSRM/Valhalla, self-hosted or API) computing added time vs. staying on route, not haversine distance. Fall back to distance only when offline and say so.
- Filters, sort, and the "reported blocked 3 days ago" freshness signalling.
- Regional coverage plan: launch markets first, documented gaps, and an honest empty state where coverage is thin.

**Acceptance**
- Detour ranking beats distance ranking on a fixture set of 50 routes, measured in actual added minutes.
- Licence and attribution compliance reviewed and documented per source.
- Offline query over a downloaded region returns in <100 ms for 10,000 points.

---

### P17 — Service detail, community verification, and moderation (`G3`)

**Objective.** "Community-verified facts, no fluff." Community data is a trust
and safety surface the moment you ship it.

**Deliverables**
- Detail screen exactly as designed: photo, service chips, cost, access, water pressure, fitting, "last confirmed: 3 vans this week", community note with author's rig and recency, Directions, Confirm.
- One-tap **Confirm** (the highest-value, lowest-friction contribution) plus structured reports: closed, blocked, price changed, barrier height wrong.
- Photo upload with EXIF stripping, on-device downscaling, offline queueing, and explicit consent about what is being shared.
- Moderation: rate limiting, abuse reporting, automated image screening before any photo is shown to another user, an appeals path, and an admin queue. **Do not ship user-visible UGC without this** — it is a legal and safety requirement, not a phase-two nicety.
- Reputation weighting so a single bad actor cannot flip a service point's status.
- Conflict resolution when reports disagree, with the UI showing disagreement rather than resolving it silently.

**Acceptance**
- Adversarial test suite: spam flood, coordinated false reports, malicious image upload, PII in a note.
- No user-uploaded image reaches another user without passing automated screening.
- Confirm works offline and reconciles without duplication.
- Contribution flow is complete in ≤2 taps for the confirm case.

---

# PHASE 5 — The number lives outside the app

### P18 — Notifications, done honestly (`E2`, `E3`, D-day sequence)

**Objective.** The designed notification arc is genuinely useful, not growth
spam: "Two days left on your trial. Your model is 84% accurate now. Nothing
happens until the 15th."

**Deliverables**
- Two categories, separately controllable: **operational** (your grey tank fills tomorrow; a service point is 15 km ahead and you'll need it; solar drops Wednesday) and **lifecycle** (trial status). Users can disable either independently and neither is enabled without permission.
- Local notifications computed on-device from the model wherever possible — they must fire with no connectivity. Push (via the P22 backend) only for what genuinely needs a server.
- The D0–D6 sequence from the design board, including the D4 "the model adapts" card, driven by the real domain events emitted in P5 — never by a calendar timer pretending to be an insight.
- Permission choreography: ask after the first genuine value moment, never on launch. Provisional authorisation on iOS where appropriate.
- Frequency caps, quiet hours (a van dweller is asleep in the van), and a global "no notifications" that is actually honoured.

**Acceptance**
- Every notification is either derivable offline or explicitly marked server-dependent.
- No notification fires within quiet hours. No more than the capped count per week.
- Opt-out is respected within one app session, verified by test.
- Copy review: every string states what is true, offers a clear action, and never manufactures urgency.

---

### P19 — Home screen widgets and Live Activities (`H1`)

**Objective.** "The number lives outside the app." This is the retention feature
and the marketing screenshot.

**Deliverables**
- iOS: WidgetKit small + medium widgets (hero number, binding constraint, four mini gauges), Lock Screen widgets, and a **Live Activity / Dynamic Island** for an active low-resource state ("grey tank full in 6h").
- Android: Glance app widgets at matching sizes, plus a persistent notification option.
- Shared data via App Group / shared preferences, with a widget timeline that updates on model change and never shows a stale number without a timestamp.
- Widgets render correctly with no data, while estimated, while offline, and while locked (the `E5` soft-lock state).

**Acceptance**
- Widget updates within 60 s of a log entry.
- Widget renders correctly in every state × every size, verified by snapshot tests.
- Widget refresh stays inside the OS budget without being throttled — measured over 24 h.

---

### P20 — System integration surfaces

**Objective.** Reduce friction to zero for the repeated actions.

**Deliverables**
- iOS App Intents / Siri Shortcuts: "Hey Siri, log a grey dump", "What's my autonomy?" — with Spotlight donation and Shortcuts app support.
- Android: App Actions / quick settings tile / shortcuts.
- Apple Watch complication showing the number (small scope: read-only complication + quick log).
- CarPlay / Android Auto: **evaluate and decide.** A map of service points on the head unit is compelling; a full app is not. Ship the smallest useful thing or explicitly defer with a written rationale.
- Share sheet: share your setup / your number.

**Acceptance**
- Every intent is testable headlessly and works offline.
- No system surface can crash the host process.
- Each surface has a stated scope and an ADR if deferred.

---

# PHASE 6 — Identity, sync, and money

### P21 — Accounts, anonymous-first

**Objective.** The cold open promises "no account needed". Keep that promise
while still allowing sync and restore.

**Deliverables**
- Anonymous local identity from first launch. Everything works forever without an account.
- Optional upgrade to a real account: passkeys first, Sign in with Apple and Google as alternates, email magic link as fallback. No passwords.
- Account linking that merges the anonymous local data set into the account without loss or duplication — this is the classic data-loss bug, so it gets its own test suite.
- Multi-device: two phones in one van, one shared van profile, converging logs.
- Account deletion that actually deletes, within the statutory window, with an in-app export first (GDPR Art. 17 + Art. 20, and Apple's in-app deletion requirement).

**Acceptance**
- Use the app anonymously for 30 simulated days, create an account → zero data loss, zero duplicates, asserted row-by-row.
- Two-device convergence test with conflicting concurrent edits.
- Deletion test verifies removal across every store including backups policy documentation.

---

### P22 — Backend

**Objective.** The minimum server that supports sync, push, service data, and
receipt validation — and nothing more.

**Deliverables**
- **Pick one and record the ADR.** Recommended: Cloudflare Workers + D1 + R2 + Queues — edge-close to users across Europe, cheap at low volume, and it fits a sync-replica-plus-static-data workload without operating a fleet. Firebase is the credible alternative if you value the batteries-included auth/push/crash stack over cost and control.
- API surface: sync push/pull with cursors, service point read + report write, forecast proxy with caching, push registration, receipt validation. Versioned, with a documented deprecation policy — old app versions will exist in the wild for years.
- Server-side idempotency keyed on client UUIDs; the outbox from P3 replays safely.
- Observability: structured logs, error tracking, latency and error-rate SLOs, alerting.
- Rate limiting, authn/authz on every endpoint, and no endpoint that trusts a client-supplied user id.
- Infrastructure as code, staging environment, and a documented restore-from-backup drill that has actually been run.

**Acceptance**
- Load test to 10× projected launch traffic within latency SLO.
- Replay the same outbox 3× → identical server state.
- Backup restore drill executed and timed, with the result written down.
- Security review of every endpoint (authz, injection, rate limits, PII in logs).

---

### P23 — Subscriptions, trial lifecycle, and the paywall (`D1`–`D4`, `E1`–`E5`)

**Objective.** Monetisation that is genuinely honest — the design's stated
differentiator — and correct, because billing bugs are the ones users never
forgive.

**Deliverables**
- **RevenueCat** (record the ADR — chosen over hand-rolled StoreKit 2 + Play Billing because entitlement state across platforms, restore, and receipt validation are where hand-rolled implementations leak revenue and break for users).
- Products: annual ($59.99 in the design) and monthly, with correct localised pricing everywhere, and introductory offer eligibility handled properly — including the `D4` trial-ineligible variant that already exists in the design.
- The full trial lifecycle from the design board: `E1` confirmed → `E2` day-5 push → `E3` day-5 in-app status card → `E4` day-7 value receipt → `E5` soft lock.
- ~~**Soft lock, exactly as designed:** the number freezes and dims to 40%, the model and every log stay on the device, no wall, no wipe, one clear restart path. This is the single most important product decision in the file — do not let it degrade into a hard paywall.~~ **Reversed by ADR 0024.** The gate is hard: `none` is locked, there is no card-free free run, and everything outside the reveal and the pre-paywall screens is withheld. What survives is the half that was never about the lock — no wipe, nothing uploaded, and export/erasure and diagnostics deliberately outside the gate. Do not "restore" the soft lock from this line; read `docs/adr/0024-hard-paywall.md` first.
- Paywall A/B variants (`D1` personal, `D2` loss, `D3` social) behind the P29 experiment framework, with terms above the fold and live-updating price in all variants.
- Entitlement enforcement in one place, evaluated locally against cached entitlements so it works offline, with a documented grace period for billing retry and for expired cache.
- Restore purchases, family sharing, upgrade/downgrade proration, refund handling, and the subscription-management deep link.

**Acceptance**
- Sandbox test matrix: purchase, cancel, expire, refund, upgrade, downgrade, billing retry, restore on new device, restore after reinstall, family sharing — on both platforms.
- Offline with a valid cached entitlement → full access. Offline with an expired one → documented grace behaviour, never a lockout at a moment the user cannot fix it.
- Soft lock preserves 100% of user data — asserted by test.
- Legal review: auto-renew disclosure, terms placement, price display, and cancellation instructions meet App Store and Play policy *and* EU consumer law.

---

### P24 — Revenue integrity and analytics of money

**Deliverables**
- Server-side receipt validation and webhook handling (renewals, cancellations, refunds, grace period, billing retry) with reconciliation against RevenueCat.
- Anti-fraud: jailbreak/root-aware entitlement checks that degrade rather than accuse, and a documented tolerance policy.
- Revenue reporting: trial start → conversion → retention → churn cohorts, per paywall variant.

**Acceptance**
- Replay a full year of synthetic subscription webhooks → entitlement state correct at every point.
- Refund → entitlement revoked → soft lock, with data intact.

---

# PHASE 7 — The quality bar

*These run continuously from P7 onward and gate every phase boundary.*

### P25 — Accessibility, to WCAG 2.2 AA

**Deliverables**
- Full audit and remediation: semantic labels on every interactive element, logical focus order, screen-reader flows for every task (especially quick log and the map), dynamic type to accessibility sizes without truncation or overlap, contrast verified against the actual dark palette (`C.dim` on `C.bg` needs checking), touch targets ≥44pt everywhere and ≥56pt for primary actions, reduce-motion honoured throughout, and non-colour encoding for every resource (the four gauges must be distinguishable without colour vision).
- A documented screen-reader script for each core task, run manually each release.

**Acceptance**
- Automated a11y scan clean on every screen in CI.
- Every core task completable end-to-end with VoiceOver and with TalkBack, by someone who has not seen the screen.
- Contrast ratios documented per token pair.

---

### P26 — Performance and battery

**Deliverables**
- Budgets, set and enforced in CI: cold start to first meaningful paint, jank-free scroll on the home and log screens, memory ceiling, APK/IPA size ceiling, and **battery drain per day with background BLE + location active** — the metric that decides whether a van dweller keeps the app installed.
- Profile and fix: rebuild scope (the current god-widget rebuilds everything on every `setState`; verify the P2 refactor actually fixed this), image and tile memory, database query plans, isolate usage for the model where measurement justifies it.

**Acceptance**
- Every budget asserted in CI on a real low-end device, failing the build when exceeded.
- 24-hour battery measurement with sensors active, documented, inside budget.

---

### P27 — Resilience and error handling

**Deliverables**
- Error taxonomy mapped to the design's State Rules: what is known is always shown, degradation is always stated, and there is never a red banner or a blocking dialog.
- Crash and non-fatal reporting (Sentry or Crashlytics — ADR), with breadcrumbs and **no PII or location in error payloads**.
- Recovery paths: corrupted database, failed migration, clock skew (a device whose clock jumped will produce nonsense autonomy), storage full, permission revoked while running, OS-killed background work.
- An in-app diagnostics screen and a one-tap support bundle export.

**Acceptance**
- Chaos suite: inject each failure mode and assert the app remains usable and truthful.
- Crash-free sessions ≥99.5% in beta before launch.
- No error state anywhere blocks access to the last known good number.

---

### P28 — The test pyramid

**Deliverables**
- Unit: 100% of `vantera_domain`, no exceptions — it is pure and it is the product.
- Widget + golden: every screen, every state (loading / offline / learning / error / empty / locked), light and dark, three type sizes, LTR and RTL.
- Integration: the full arc (onboarding → reveal → paywall → home → log → forecast → map) on device, plus the offline scenarios.
- Contract tests against the backend API so a server change breaks CI, not users.
- Device farm run on the top 10 devices by projected user share before every release.

**Acceptance**
- CI runs the full suite in under 15 minutes.
- Golden diffs block merge.
- No test is `skip`ped without a linked issue.

---

### P29 — Analytics, experimentation, and privacy

**Deliverables**
- Event schema designed *first*, from the questions the team actually needs answered — not instrumented ad hoc. Typed events, one definition file, no free-form strings.
- Privacy by construction: no location precision beyond what a feature needs, no PII in events, on-device aggregation where possible, ATT handled correctly on iOS, GDPR-compliant consent that genuinely gates collection, and a functioning opt-out.
- Feature flags + a remote experiment framework for the paywall variants (P23) and future rollouts, with a local override for QA and a **kill switch for every risky subsystem** (sensors, background location, sync).
- Funnel instrumentation for the arc the design is built around: cold open → reveal → paywall → trial → first log → D4 aha → conversion.

**Acceptance**
- A privacy review can trace every collected field to a stated purpose.
- Consent denied → zero network analytics calls, asserted by a network counter test.
- Every flag can be flipped in production and takes effect within one session.

---

# PHASE 8 — Ship

### P30 — Localisation

**Deliverables**
- Externalise every string (currently all hardcoded). Launch languages: English, German, French, Spanish, Italian, Dutch — the European van market, matching the design's Périgueux framing.
- Pluralisation, gendered forms, date/number/currency formatting via `intl`, RTL layout support, and per-locale golden tests.
- Translated copy reviewed by a native speaker — especially the paywall and trial screens, where a mistranslated auto-renew disclosure is a compliance failure.

**Acceptance**
- No hardcoded user-facing string survives a lint check.
- Every screen renders without truncation in the longest locale (German) at the largest type size.

---

### P31 — Security, privacy, and store compliance

**Deliverables**
- Security review: at-rest encryption, transport pinning where it earns its cost, secrets out of the repo and out of the binary, dependency vulnerability scanning in CI, and a documented threat model. The van profile plus location history is a "where this person sleeps" data set — treat it accordingly.
- Privacy policy, terms, in-app data export and deletion, and the App Store Privacy Nutrition Label and Play Data Safety form filled in accurately against the actual event schema from P29.
- Store readiness: screenshots for every device class, preview video, description, keywords, age rating, export compliance, and a first-submission review-notes document including a demo account and sensor-free walkthrough.

**Acceptance**
- Third-party or checklist-driven security review completed with findings closed.
- Store listings pass a pre-submission compliance check against current guidelines.
- Data Safety declarations match a code audit, not a memory of what the app does.

---

### P32 — Release engineering

**Deliverables**
- Fastlane (or equivalent) for signed builds, metadata, and upload; secrets in CI, never on a laptop.
- Automated versioning and changelog from conventional commits.
- TestFlight + Play internal/closed/open track pipeline, staged rollout with automated halt on crash-rate or ANR regression.
- A rollback plan that does not depend on the stores, i.e. server-side kill switches and flags from P29.
- Minimum-supported-version enforcement with a graceful forced-update path.

**Acceptance**
- A tagged commit produces signed, uploaded builds on both stores with no manual step.
- Staged rollout halt has been triggered deliberately once, in staging, and worked.

---

### P33 — Support and operations

**Deliverables**
- In-app help centre (offline-capable), contact path with the diagnostics bundle from P27 attached, and a documented triage runbook.
- Status page, incident response runbook, and on-call rotation for the P22 backend.
- Post-launch dashboards: crash-free rate, sync failure rate, model accuracy distribution, trial conversion, activation (first log within 24 h).

**Acceptance**
- A simulated P1 incident is run end-to-end against the runbook before launch.

---

### P34 — Launch gate

**Objective.** One document, one meeting, one decision.

**Deliverables** — a checklist that must be entirely green:
- All P25–P29 gates passing in CI.
- 4-week closed beta with ≥100 real van dwellers; activation, retention and crash metrics inside target; model accuracy claims validated against real user data, and **any marketing claim the data does not support is changed before launch, not after**.
- Every "not built yet" toast removed; grep the codebase to prove it.
- Every `// ponytail:` and `// TODO` triaged: fixed, ticketed, or explicitly accepted with a named owner.
- Legal, privacy, and store compliance signed off.
- Rollback and incident procedures rehearsed.
- Day-1, week-1 and month-1 monitoring plans with named owners.

---

## 3. Notes on sequencing

- **P4 and P5 are the product.** If the schedule slips, cut a Phase 4–5 surface, never the model work. A beautiful app around a wrong number is worse than no app.
- **P17 gates P16's usefulness.** Do not ship community contributions before moderation exists; retrofitting trust and safety after an abuse incident is the most expensive order to do it in.
- ~~**P23's soft lock is the brand.** Every pressure to convert it into a hard paywall should be answered with the retention data from `E5`, not with a compromise.~~ **Reversed by ADR 0024** — the pressure was answered by taking the other bet, deliberately and in one commit. What is still the brand is the honesty: no invented urgency, no unbacked social proof, no promise the app does not keep, and a data export that stays outside the gate. `Event.gateTapped{feature}` is the instrument that grades the reversal.
- **P12 is optional to the user, not to the roadmap.** Sensors are what make the number measured rather than estimated for the users who care most — but the app must remain complete without them, and that constraint is tested, not assumed.
- Phases 3, 4 and 5 are mutually independent after P11 and can run as parallel workstreams once the domain and data layers are stable.
