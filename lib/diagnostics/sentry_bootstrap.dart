/// Sentry SDK wiring (ADR 0021): dependency initialisation plus the capture
/// backend for [SentrySink].
///
/// Two deliberate choices:
///
/// - The pure-Dart `sentry` package, not the `sentry_flutter` plugin: the
///   plugin's native Android code needs a Kotlin language version this
///   project's Gradle setup does not speak, and nothing here needs native
///   capture anyway. `Reporter` stays the single global handler; it forwards
///   already-scrubbed reports here (initialised with `Sentry.init`, whose
///   integrations install no handlers of their own).
/// - Reports arrive already scrubbed (`Reporter.report` scrubs before
///   constructing), and `beforeSend: scrubSentryEvent` is the second opinion
///   ADR 0021 asked for — the SDK path never sees a raw coordinate.
library;

import 'package:sentry/sentry.dart';

import '../flavor.dart';
import 'reporter.dart' hide Breadcrumb;
import 'sentry_sink.dart';

/// Initialise the Sentry SDK when this build may post, otherwise no-op.
///
/// Dev builds and DSN-less builds never initialise it: a developer's stack
/// traces are not telemetry. Safe to call more than once; a failure to
/// initialise must never break startup, so callers guard it and report
/// through the existing sink instead.
Future<void> initSentryIfConfigured(Flavor flavor) async {
  if (flavor == Flavor.dev || !hasSentry) return;
  await Sentry.init((o) {
    o.dsn = sentryDsn;
    o.beforeSend = (event, _) => scrubSentryEvent(event);
  });
}

/// The `beforeSend` second opinion: redact anything the scrub missed.
///
/// Returns the event with message, exception values and breadcrumb messages
/// passed through [scrub] — the same patterns that guard the diagnostics
/// route, so both exits hold the no-position-egress invariant.
SentryEvent? scrubSentryEvent(SentryEvent event) {
  var out = event;
  final message = event.message?.formatted;
  if (message != null) {
    out = out.copyWith(message: SentryMessage(scrub(message)));
  }
  final exceptions = event.exceptions;
  if (exceptions != null) {
    out = out.copyWith(
      exceptions: [
        for (final e in exceptions)
          e.copyWith(value: e.value == null ? null : scrub(e.value!)),
      ],
    );
  }
  final breadcrumbs = event.breadcrumbs;
  if (breadcrumbs != null) {
    out = out.copyWith(
      breadcrumbs: [
        for (final c in breadcrumbs)
          c.copyWith(message: c.message == null ? null : scrub(c.message!)),
      ],
    );
  }
  return out;
}

/// The capture backend wired into [SentrySink] by [crashSinkWithSentry].
///
/// One already-scrubbed [CrashReport] becomes one Sentry event. Breadcrumbs
/// ride along so a Sentry issue has the same story the diagnostics screen
/// shows — already scrubbed on the way into `Reporter`, and scrubbed again
/// by [scrubSentryEvent] on the way out.
Future<void> captureReport(CrashReport report) => Sentry.captureEvent(
  SentryEvent(
    logger: report.kind,
    message: SentryMessage(report.message),
    level: report.fatal ? SentryLevel.fatal : SentryLevel.error,
    exceptions: report.stack == null
        ? null
        : [SentryException(type: report.kind, value: report.message)],
    breadcrumbs: [
      for (final c in report.breadcrumbs)
        Breadcrumb(message: c.message, timestamp: c.at),
    ],
  ),
);

/// Forwards every report to each sink.
///
/// This is the "+ Sentry" in the environments table: the diagnostics route
/// (`crashSinkFor`) keeps receiving everything it does today, and a
/// DSN-configured non-dev build additionally posts through [SentrySink].
/// `reports` dedupes by identity so the diagnostics screen and the support
/// bundle read each report once even though it was fanned out to two buffers.
class FanOutCrashSink implements CrashSink {
  FanOutCrashSink(this.sinks);

  final List<CrashSink> sinks;

  @override
  List<CrashReport> get reports {
    final seen = <CrashReport>[];
    for (final sink in sinks) {
      for (final r in sink.reports) {
        if (!seen.any((e) => identical(e, r))) seen.add(r);
      }
    }
    return seen;
  }

  @override
  void send(CrashReport report) {
    for (final sink in sinks) {
      sink.send(report);
    }
  }
}

/// Where this build's reports go.
///
/// Dev and DSN-less builds keep today's behaviour exactly (whatever
/// [crashSinkFor] returns); staging and prod with a DSN additionally post
/// to Sentry via [captureReport]. The DSN itself travels only via
/// `--dart-define=VANTERA_SENTRY_DSN` — never in source.
CrashSink crashSinkWithSentry(
  Flavor flavor, {
  Future<Map<String, String>> Function()? identityHeaders,
}) {
  final primary = crashSinkFor(flavor, identityHeaders: identityHeaders);
  if (flavor == Flavor.dev || !hasSentry) return primary;
  return FanOutCrashSink([primary, SentrySink(capture: captureReport)]);
}
