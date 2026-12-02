# 22. Analytics, experimentation, and privacy

Date: 2026-08-09

## Status

Accepted.

## Context

P29 asks for four things that are usually built in the wrong order: an event
schema, privacy by construction, feature flags and experiments, and funnel
instrumentation.

The wrong order is: instrument ad hoc, ship, discover the dashboard is wrong,
add consent when legal asks, and bolt on flags when something needs turning off
in a hurry. Every one of those steps is more expensive than doing it first, and
the third one — a dashboard that under-counts — is the one that does real
damage, because decisions get made on it before anybody notices.

This app also has an unusually sharp privacy constraint. `log_entries.lat/lon`
is a record of where somebody parked and slept, nightly. ADR 0004 encrypts the
whole database because of it; P12 forbids a position reaching any network call
and `tool/check_no_position_egress.dart` is a CI gate over exactly that. An
analytics SDK is a network call, and most of them collect a device identifier
and a coarse location by default.

## Decision

### The schema is a Dart enum, not strings

`lib/analytics/events.dart` is the only place an event can be declared. There is
no `track(String)` anywhere in the codebase. Each event carries:

- the **question** it answers, asserted non-trivially by
  `test/analytics_test.dart`. An event nobody can name a question for is an
  event nobody will read and will still be collected from every user forever;
- the **parameter names** it may carry, asserted in debug on every `track`.

The events are P29's funnel — cold open → reveal → paywall → trial → first log →
D4 aha → conversion — plus three operational events that distinguish "did not
convert" from "never got the chance".

### Values are bucketed, because a continuous value is an identifier

`autonomyBucket`, never `autonomyHours`. "73 hours on a Sprinter with 140
litres" is one van in the dataset; "2–4 days" is thousands. `bucketHours` and
`bucketDays` are the only numeric shapes that leave the device, and
`test/analytics_test.dart` holds a banned-field list against the schema.

Every string parameter goes through `scrub()` — the same redactor the crash
reporter uses (ADR 0021) — on the way out. The enum stops a free-form string
being *declared*; the scrubber stops one being *sent*.

### Consent is opt-in and there is no buffer

`Consent.unknown` collects nothing. A user who has not answered has not agreed.

More importantly: nothing is buffered. The common shape — collect now, flush
when consent arrives — is not consent, it is a delay, and it is what regulators
actually object to. `Analytics.track` returns before it constructs an event.
`test/analytics_test.dart` proves it two ways: an in-memory sink that stays
empty across a consent change, and a `HttpOverrides` counter asserting that a
denied session opens **zero** connections.

### ATT is not requested, and that is the correct handling

P29 says "ATT handled correctly on iOS". Correctly, here, means **not asking**.

App Tracking Transparency governs access to the IDFA and the linking of user
data to third-party data for advertising. This app collects no advertising
identifier, runs no ad SDK, and shares nothing with a data broker. Presenting
the ATT prompt without needing it trains users to deny it, is grounds for
review rejection, and would be asking permission for something we do not do.

There is therefore no `NSUserTrackingUsageDescription` in `Info.plist` and no
`app_tracking_transparency` dependency. If an attribution SDK is ever added,
that decision reopens this one — and it is the SDK that should be argued about,
not the prompt.

### Flags, experiments and kill switches are one mechanism

`lib/app/flags.dart`. Three uses, different defaults:

- **Kill switches default on.** Sensors, background location, sync,
  notifications and surfaces. A subsystem that must be switched *on* remotely
  is off for every user who cannot reach the network — which is this app's
  normal state, in a field, by design.
- **Remote config takes effect within one session.** `Flags` is read, never
  cached by callers, and `applyRemote` replaces the map in place. A malformed
  document changes nothing: half-applying a config is how a kill switch ends up
  in a state nobody chose. An unknown key is ignored rather than rejected,
  because old app versions live in the wild for years.
- **The experiment arm is derived from the install id**, with an FNV-1a hash
  written out rather than `String.hashCode` — which Dart does not guarantee
  across runs or versions. An assignment that moved when the user updated the
  app would silently ruin every experiment spanning a release. It needs no
  network, no storage and no coordination, and every screen that asks gets the
  same answer.
- **QA overrides are local and win over everything**, so a tester can reproduce
  a variant without an account.

`Flag.analytics` is off by default: collection is disabled until the consent
flow and the endpoint both exist.

### Instrumentation follows the model, not the taps

The two funnel steps that decide whether the product works are state changes,
not taps:

- **First log** is emitted from `LogRepo.add` — the one choke point every write
  goes through. Instrumenting the quick-log sheet would miss the deep link, the
  surface intent and the undo-then-redo path, and would count a tap whose write
  failed.
- **The D4 aha** — the day the model stops estimating this van and starts
  measuring it — is emitted by `funnelProvider`, listening to
  `learnedRatesProvider`. Nobody taps "my model became measured".

Impressions use `trackOnce`. The paywall rebuilds whenever the store answers,
and three impressions for one visit makes every conversion rate a third of its
real value.

## Consequences

- A privacy review can trace every collected field to a stated purpose, because
  the purpose is a field on the enum and a test fails without it.
- Nothing is collected today: `Flag.analytics` is off, the default sink drops
  everything, and there is no consent UI yet. The mechanism is what this ADR
  delivers; the consent screen and the ingest endpoint are the next two pieces,
  and neither can leak because neither can bypass `track`.
- The funnel cannot be joined to an individual user, by construction. Every
  event is bucketed and none carries an install id. That rules out cohort
  analysis at the individual level, which is a real cost and the intended one.
- Adding an analytics SDK that collects its own identifiers would bypass all of
  this. Any such dependency reopens this ADR.
