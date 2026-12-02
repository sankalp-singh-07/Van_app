/// P29 · collection, gated by consent that genuinely gates.
///
/// "GDPR-compliant consent that genuinely gates collection" is the requirement,
/// and the word doing the work is *genuinely*. The common shape — collect into
/// a buffer, flush when consent arrives — is not consent, it is a delay. So
/// there is no buffer here. Without consent, [Analytics.track] returns before
/// it constructs an event, and `test/analytics_test.dart` counts network calls
/// to prove it.
///
/// Opt-**in**: [Consent.unknown] collects nothing. A user who has not answered
/// has not agreed.
library;

import 'package:flutter/foundation.dart';

import '../diagnostics/reporter.dart';
import 'events.dart';

enum Consent {
  /// Not asked yet, or asked and dismissed. Collects nothing.
  unknown,
  granted,
  denied,
}

/// One recorded event, after gating and scrubbing.
typedef AnalyticsEvent = ({Event event, Map<String, Object?> params});

/// Where events go. One implementation ships (`NoAnalyticsSink`); the network
/// one arrives with the backend endpoint.
abstract interface class AnalyticsSink {
  void send(AnalyticsEvent event);
}

/// Drops everything, and counts. The default.
class NoAnalyticsSink implements AnalyticsSink {
  int count = 0;

  @override
  void send(AnalyticsEvent event) => count++;
}

/// Keeps events in memory. Used by tests and by the diagnostics screen.
class InMemoryAnalyticsSink implements AnalyticsSink {
  final List<AnalyticsEvent> events = [];

  @override
  void send(AnalyticsEvent event) => events.add(event);
}

class Analytics {
  Analytics({AnalyticsSink? sink, this.consent = Consent.unknown})
    : sink = sink ?? NoAnalyticsSink();

  static Analytics instance = Analytics();

  final AnalyticsSink sink;

  /// Changing this takes effect on the next [track], with no flush of anything
  /// collected before it — because nothing was collected before it.
  Consent consent;

  bool get collecting => consent == Consent.granted;

  void track(Event event, {Map<String, Object?> params = const {}}) {
    // The gate, first, before anything is built. Everything below this line is
    // work that must not happen for a user who has not agreed to it.
    if (!collecting) return;

    assert(
      params.keys.every(event.params.contains),
      'unknown parameters for ${event.name}: '
      '${params.keys.where((k) => !event.params.contains(k))}. '
      'Add them to the enum in events.dart, with the question they answer.',
    );

    // Belt and braces over the schema. The enum is what stops a free-form
    // string being *declared*; this is what stops one being *sent* — a param
    // value interpolated from a filename or an email address would otherwise
    // walk straight out.
    final safe = {
      for (final entry in params.entries)
        entry.key: entry.value is String
            ? scrub(entry.value! as String)
            : entry.value,
    };

    sink.send((event: event, params: safe));
  }

  /// Record a funnel step that must be counted exactly once per install.
  ///
  /// The D4 aha and the first log are both "the first time X happened", and
  /// both are reached from code that runs on every rebuild. Without this they
  /// would be counted once per frame.
  final Set<Event> _once = {};

  void trackOnce(Event event, {Map<String, Object?> params = const {}}) {
    if (!_once.add(event)) return;
    track(event, params: params);
  }

  /// Forget the once-only marks. Test helper; also what a sign-out would call.
  @visibleForTesting
  void resetOnce() => _once.clear();
}
// x
