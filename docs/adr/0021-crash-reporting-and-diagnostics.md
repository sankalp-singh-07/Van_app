# 21. Crash reporting and diagnostics

Date: 2026-08-09

## Status

Accepted.

## Context

P27 requires crash and non-fatal reporting, with breadcrumbs and **no PII or
location in error payloads**, plus an in-app diagnostics screen and a one-tap
support bundle.

Two things are being decided and they are usually conflated:

1. **Where reports go** — a hosted backend, of which the realistic choices are
   Sentry and Firebase Crashlytics.
2. **What is in them** — which is entirely ours, and is the part that can leak.

Conflating them is how apps end up with a stack trace containing a latitude in
a third party's log store. Every SDK on the market will accept that payload
without comment.

The privacy constraint here is not generic. `log_entries.lat/lon` is a record of
where somebody parked and slept, nightly, with timestamps. ADR 0004 encrypts the
whole database because of it, and P12 forbids a position reaching any network
call — `tool/check_no_position_egress.dart` is a CI gate over exactly that. A
crash reporter is a network call.

## Decision

**Sentry**, when a backend is wired. Over Crashlytics because:

- it is not tied to Firebase, which this project otherwise has no use for
  (ADR 0019 puts the backend on Cloudflare Workers);
- `beforeSend` is a first-class hook that can drop or rewrite every event,
  which is where our scrubber belongs;
- its Dart/Flutter SDK reports non-fatals as a normal case rather than as an
  afterthought, and most of what we want to see here is non-fatal.

**The scrubber is ours, and it runs first.** `lib/diagnostics/reporter.dart`
owns:

- a bounded breadcrumb ring, scrubbed **on the way in** — the support bundle
  reads the same list, so a breadcrumb with a coordinate in it is a leak the
  moment it is stored, not the moment it is sent;
- `scrub()`, which redacts coordinates, coordinate-named fields, email
  addresses, bearer tokens and home-directory paths;
- `install()`, which takes both `FlutterError.onError` and
  `PlatformDispatcher.instance.onError`;
- a `CrashSink` seam. `send` is the only way out.

**The SDK is not added yet.** The default sink is in-memory: reports are
scrubbed, kept for the diagnostics screen and the support bundle, and go
nowhere.

That is deliberate rather than unfinished. `sentry_flutter` currently resolves
to 8.x under this project's constraints — two majors behind — and there is no
DSN, no project, and no data-processing agreement. Shipping the SDK before those
exist would mean either a build that posts diagnostics from developers' phones,
or a buffer of reports that can never be sent. The integration is one function:

```dart
Reporter.instance = Reporter(sink: SentrySink());   // beforeSend: scrub
```

`test/chaos_test.dart` holds the line that matters in the meantime — it asserts
that no coordinate, email, token or username survives into a report, a
breadcrumb, or a support bundle.

## Consequences

- Errors are visible on-device today, through **Build → Diagnostics**, with the
  breadcrumb trail that produced them.
- The support bundle is plain text and lists counts and versions only. The user
  can read it before they send it, which is the only way to make "share your
  diagnostics" an informed choice.
- **Offline is not reported.** `reportAndClassify` drops `FailureKind.offline`
  on the floor. An app built to work without a network must not treat the
  absence of one as an incident, or the reports that mean something are buried
  under the product working as designed.
- The 99.5 % crash-free acceptance criterion cannot be measured until the sink
  is wired. That is a release blocker for beta, not for merge, and it is
  tracked as such.
- If Sentry is ever swapped, the blast radius is one class.
