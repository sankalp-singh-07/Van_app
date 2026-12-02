/// The Sentry sink, ready to wire the day the project exists.
///
/// ADR 0021 chose Sentry and named this exact integration: one sink class,
/// `beforeSend: scrub` as the second opinion, and nothing posted before a
/// DSN, a project and a DPA exist. This file is that class, minus the SDK
/// import — deliberately:
///
/// - reports arrive **already scrubbed** (`Reporter.report` scrubs before
///   constructing), so the sink cannot leak what it never receives;
/// - `capture` is injected, so the no-position-egress invariant is testable
///   without a Sentry project and the SDK version resolves when the wiring
///   lands (pure-Dart `sentry` 8.14.2 — answering ADR 0021's stale "8.x"
///   note empirically);
/// - the wiring stays in `bootstrap` (`crashSinkWithSentry` in
///   `sentry_bootstrap.dart`, which fans out to the diagnostics route *and*
///   here, initialised by `initSentryIfConfigured`).
///
/// Until a DSN exists `sentrySinkFor` returns a non-posting in-memory sink on
/// dev builds and whenever the DSN is empty — a developer's stack traces are
/// not telemetry, and a build that posts diagnostics from a phone nobody
/// agreed to monitor is its own privacy incident.
library;

import 'dart:async';

import '../flavor.dart';
import 'reporter.dart';

/// Sentry project DSN, supplied at build time — never in source control.
///
/// ```sh
/// flutter build appbundle --flavor prod \
///   --dart-define=VANTERA_SENTRY_DSN=https://xxx@sentry.io/yyy
/// ```
const sentryDsn = String.fromEnvironment('VANTERA_SENTRY_DSN');

/// Whether this build may post to Sentry at all.
bool get hasSentry => sentryDsn.isNotEmpty;

/// Forwards scrubbed reports to Sentry, keeping a local copy.
///
/// The same proven shape as [PostingCrashSink]: every report is buffered for
/// the diagnostics screen and the support bundle first, and delivery failure
/// is silence — an app that surfaces the failure of its own crash reporter
/// has two problems on screen instead of one.
class SentrySink implements CrashSink {
  SentrySink({required this.capture, InMemoryCrashSink? local})
    : local = local ?? InMemoryCrashSink();

  /// Sends one already-scrubbed report. Wired to the SDK's capture call in
  /// `bootstrap`; injected here so tests assert without a project.
  final Future<void> Function(CrashReport report) capture;

  /// The same buffer the diagnostics screen and the support bundle read.
  final InMemoryCrashSink local;

  @override
  List<CrashReport> get reports => local.reports;

  @override
  void send(CrashReport report) {
    local.send(report);
    unawaited(
      capture(report).catchError((Object _) {
        // Still in `local`, which is what the support bundle carries.
      }),
    );
  }
}

/// Where this build's reports go.
///
/// Dev keeps everything local. Staging and prod post only with a DSN —
/// without one they buffer exactly like dev, rather than dropping reports
/// they can never send or, worse, sending them somewhere unintended.
CrashSink sentrySinkFor(
  Flavor flavor, {
  required Future<void> Function(CrashReport report) capture,
}) => sentrySinkForFlavor(flavor, hasDsn: hasSentry, capture: capture);

/// The same decision with the DSN as a parameter, so tests can prove the
/// production branch without a DSN in source (the DSN is a build-time
/// define; test builds never pass one, so `hasSentry` is always false
/// there — which is exactly the no-DSN case under test).
CrashSink sentrySinkForFlavor(
  Flavor flavor, {
  required bool hasDsn,
  required Future<void> Function(CrashReport report) capture,
}) {
  if (flavor == Flavor.dev || !hasDsn) return InMemoryCrashSink();
  return SentrySink(capture: capture);
}
