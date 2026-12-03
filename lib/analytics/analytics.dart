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

import 'package:shared_preferences/shared_preferences.dart';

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
    : sink = sink ?? NoAnalyticsSink() {
    _ensureOnceLoaded();
  }

  static Analytics instance = Analytics();

  final AnalyticsSink sink;

  /// Changing this takes effect on the next [track], with no flush of anything
  /// collected before it — because nothing was collected before it.
  Consent consent;

  /// When consent was granted, for funnel-denominator normalization. Null
  /// until granted; reset on sign-out/delete/wipe via [resetOnce].
  DateTime? consentGrantedAt;

  /// Funnel-denominator count-only (consent-exempt, no network, no PII).
  /// Incremented for coldOpen even without consent so the funnel has a
  /// denominator; never sent, only read by diagnostics.
  int denominatorCount = 0;

  /// Provides the install id for variant-gated suppression. Set by Flags to
  /// avoid an Analytics↔Flags import cycle. Null/empty suppresses events
  /// carrying a `variant` param until the id exists.
  static String Function()? installIdProvider;

  bool get collecting => consent == Consent.granted;

  void setConsent(Consent c) {
    consent = c;
    if (c == Consent.granted) consentGrantedAt ??= DateTime.now().toUtc();
    if (c != Consent.granted) consentGrantedAt = null;
  }

  Object? _scrubValue(Object? v) {
    if (v is String) return scrub(v);
    if (v is Map) {
      return {for (final e in v.entries) e.key: _scrubValue(e.value)};
    }
    if (v is Iterable && v is! String) {
      return [for (final e in v) _scrubValue(e)];
    }
    return v;
  }

  void track(Event event, {Map<String, Object?> params = const {}}) {
    // Funnel denominator, count-only and consent-exempt: no params, no
    // network, just a local counter so conversion has a denominator.
    if (event.name == 'coldOpen' && !collecting) {
      denominatorCount++;
      return;
    }
    // The gate, first, before anything is built. Everything below this line is
    // work that must not happen for a user who has not agreed to it.
    if (!collecting) return;

    // Suppress variant-gated events until installId is non-empty: a variant
    // of 0 before assignment is control-bias, not measurement.
    if (params.containsKey('variant')) {
      final id = installIdProvider?.call() ?? '';
      if (id.isEmpty) return;
    }

    assert(
      params.keys.every(event.params.contains),
      'unknown parameters for ${event.name}: '
      '${params.keys.where((k) => !event.params.contains(k))}. '
      'Add them to the enum in events.dart, with the question they answer.',
    );

    // Release-safe allowlist: drop unknown params and report (asserts vanish
    // in release, so without this an undeclared param would walk out).
    final unknown = params.keys
        .where((k) => !event.params.contains(k))
        .toList();
    if (unknown.isNotEmpty) {
      Reporter.instance.report(
        StateError('unknown params for ${event.name}: $unknown'),
      );
    }

    // Belt and braces over the schema. The enum is what stops a free-form
    // string being *declared*; this is what stops one being *sent* — a param
    // value interpolated from a filename or an email address would otherwise
    // walk straight out. Recursive: nested maps/lists are scrubbed too.
    final safe = <String, Object?>{
      for (final entry in params.entries)
        if (event.params.contains(entry.key))
          entry.key: _scrubValue(entry.value),
    };

    sink.send((event: event, params: safe));
  }

  /// Record a funnel step that must be counted exactly once per install.
  ///
  /// The D4 aha and the first log are both "the first time X happened", and
  /// both are reached from code that runs on every rebuild. Without this they
  /// would be counted once per frame.
  /// Persisted to SharedPreferences so a relaunch does not re-count.
  final Set<String> _once = {};
  static const _onceKey = 'analytics_once';
  bool _onceLoaded = false;

  /// One shared load, so two `trackOnce` calls racing a restart wait on the
  /// same read. The flag flips only once the read has finished — setting it
  /// first left a window where the set looked loaded but was still empty.
  Future<void>? _onceLoad;

  Future<void> _ensureOnceLoaded() {
    return _onceLoad ??= _loadOnce();
  }

  /// Awaited by startup before anything can track: closes the restart window
  /// where a `trackOnce` fired before the stored marks finished loading and
  /// re-sent last session's funnel step.
  Future<void> get onceReady => _ensureOnceLoaded();

  Future<void> _loadOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final stored = prefs.getStringList(_onceKey);
      if (stored != null) _once.addAll(stored);
    } on Object catch (e, s) {
      Reporter.instance.report(e, stack: s);
    } finally {
      _onceLoaded = true;
    }
  }

  Future<void> _persistOnce() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_onceKey, _once.toList());
    } on Object catch (e, s) {
      Reporter.instance.report(e, stack: s);
    }
  }

  /// [key] subdivides the marker for events whose "once" is per *kind* rather
  /// than per event. [Event.degraded] is the case that needs it: an install
  /// that loses the forecast and also has no tile source has seen two distinct
  /// degradations, and collapsing them to one would answer the question the
  /// event exists for — *which* one — with silence. Everything else passes no
  /// key and stays once per install.
  void trackOnce(
    Event event, {
    Map<String, Object?> params = const {},
    String? key,
  }) {
    // The marker is consumed only by a send. Marking first and letting `track`
    // drop it burned the first-session funnel step for every user who had not
    // yet consented — the step that must survive until they do.
    if (!collecting) {
      // Denominator still counts locally (see track) without burning a mark.
      if (event.name == 'coldOpen') track(event, params: params);
      return;
    }
    if (params.containsKey('variant')) {
      final id = installIdProvider?.call() ?? '';
      if (id.isEmpty) return;
    }
    final k = key == null ? event.name : '${event.name}:$key';
    // Synchronous, so repeats in the same session dedupe even while the stored
    // marks are still loading.
    if (!_once.add(k)) return;
    if (!_onceLoaded) {
      // The load merges first: persisting now would write the new mark without
      // the stored ones and clobber them.
      _ensureOnceLoaded().then((_) => _persistOnce());
    } else {
      _persistOnce();
    }
    track(event, params: params);
  }

  /// Forget the once-only marks. Called on sign-out, account delete and data
  /// wipe, so a new owner does not inherit the previous funnel.
  Future<void> resetOnce() async {
    _once.clear();
    denominatorCount = 0;
    consentGrantedAt = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_onceKey);
    } on Object catch (e, s) {
      Reporter.instance.report(e, stack: s);
    }
  }
}
