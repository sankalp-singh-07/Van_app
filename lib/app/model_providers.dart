/// What this van's own logs have taught the model.
///
/// Split from `providers.dart` because it is one subject with four steps —
/// rows become observations, observations become intervals, intervals become a
/// learned rate, and the rate feeds the chart — and because that chain is the
/// part of the provider graph most likely to be read on its own.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/tables.dart';
import 'clock.dart';
import 'data_providers.dart';
import 'forecast_providers.dart';
import 'providers.dart';

/// Which log rows teach which resource. Black-tank dumps are grey-water
/// evidence: on a van with an integrated tank they are the same constraint.
const _resourceKeys = {
  ResourceKind.fresh: 'water',
  ResourceKind.grey: 'grey',
  ResourceKind.black: 'grey',
  ResourceKind.propane: 'propane',
  ResourceKind.power: 'power',
};

/// What this van's own logs have taught the model.
///
/// Folded from the log on every change. That sounds expensive and is not: a
/// few hundred rows, one pass, and it only reruns when a log is written. The
/// alternative — persisting filter state — would need its own migration and
/// could drift out of step with a log that is the actual source of truth.
/// The usable consumption intervals for one `Resource.key`, folded out of the
/// log.
///
/// One definition, two consumers: the estimator learns from these intervals and
/// the F2 chart draws them. They were computed separately once, which is how a
/// chart ends up disagreeing with the number above it.
///
/// [logHistoryProvider] is a stream over the database. With no database — every
/// widget test, and onboarding before bootstrap — it resolves to an error, and
/// `.asData?.value` is null, which reads correctly as "no evidence yet".
final observationsProvider = Provider.family<List<Consumption>, String>((
  ref,
  key,
) {
  final priorRate = ref.watch(priorAutonomyProvider).byKey(key).ratePerDay;
  // **Watch the day, read the instant.**
  //
  // A plain `Provider` caches until a dependency changes, and the wall clock is
  // not a dependency — so this used to answer with whatever time it happened to
  // be first built at and the intervals it forms never advanced, on an app that
  // is left open for days.
  //
  // Watching `todayProvider` invalidates it once a day, which is the resolution
  // intervals are formed at; watching `nowProvider` would rebuild the estimator
  // and the whole dashboard every minute, restarting the hero number's count-up
  // each time. The *value* is still the true instant, because `observeFrom`
  // drops observations dated after `now` — handing it midnight would silently
  // discard everything logged so far today.
  ref.watch(todayProvider);
  final now = ref.read(nowProvider);

  final points = <Observation>[];
  for (final entry in _resourceKeys.entries.where((e) => e.value == key)) {
    final rows = ref.watch(logHistoryProvider(entry.key)).asData?.value;
    if (rows == null) continue;
    points.addAll([
      for (final r in rows)
        Observation(
          resource: key,
          kind: r.isAbsolute
              ? ObservationKind.absoluteLevel
              : ObservationKind.delta,
          value: canonicalMeasure(key, r.amount),
          at: r.occurredAt,
          origin: _originFor(r.source),
          provenance: switch (r.source) {
            LogSource.manual => 'you logged this',
            LogSource.inferred => 'inferred by the app',
            LogSource.sensor => 'read from a sensor',
          },
        ),
    ]);
  }
  if (points.isEmpty) return const [];

  // Black and grey rows are one constraint on an integrated tank, so they are
  // merged *before* intervals are formed — forming intervals per table and
  // concatenating would invent a zero-length interval at every crossover.
  return observeFrom(
    points,
    defaultPriorRatePerDay: priorRate,
    now: now,
    priorRateOn: ref.watch(priorRateOnProvider(key)),
  );
});

ObservationOrigin _originFor(LogSource s) => switch (s) {
  LogSource.manual => ObservationOrigin.manual,
  LogSource.inferred => ObservationOrigin.inferred,
  LogSource.sensor => ObservationOrigin.sensor,
};

/// **P12's payoff.** What the P4 model predicts for one specific day, given
/// what the phone worked out about it.
///
/// Returns null for a day nothing is known about, which is the majority of days
/// for most users and the *only* state before this phase — `observeFrom` then
/// uses the flat prior for that day, exactly as it always did. Nothing here can
/// make the number worse by being absent.
///
/// The backtest that justifies this lives in
/// `packages/vantera_domain/test/conditioning_test.dart`, and it is a gate: if
/// conditioning stops paying, this provider is what gets deleted.
final priorRateOnProvider = Provider.family<double? Function(DateTime), String>(
  (ref, key) {
    final motion =
        ref.watch(dayContextsProvider).asData?.value ??
        const <DateTime, DayContext>{};
    final weather = {
      for (final d
          in ref.watch(forecastProvider).asData?.value ?? const <DayForecast>[])
        utcDay(d.day): d,
    };
    if (motion.isEmpty && weather.isEmpty) return (_) => null;

    final van = ref.watch(vanStateProvider);
    final formats = ref.watch(formatsProvider);

    // One `computeAutonomy` per distinct day, not per interval-day: a long
    // history walks the same days repeatedly, and the model is the expensive
    // part. The provider is rebuilt whenever any input changes, so the cache
    // cannot go stale.
    final cache = <DateTime, double?>{};

    return (day) => cache.putIfAbsent(day, () {
      final m = motion[day];
      final w = weather[day];
      if (m == null && w == null) return null;
      return computeAutonomy(
        van,
        conditions: conditionsForDay(
          motion: m,
          ambientC: w?.ambientC,
          peakSunHours: w?.peakSunHours,
        ),
        formats: formats,
      ).byKey(key).ratePerDay;
    });
  },
);

/// The trailing 14 days of measured daily use, for the F2 chart.
final dailySeriesProvider = Provider.family<List<DailyUse>, String>((ref, key) {
  // Same pattern as `observationsProvider`: invalidated by the day, valued
  // by the instant. The 14-day window has to move at midnight, and it did
  // not while the app stayed open — which for this app is days at a time.
  ref.watch(todayProvider);
  return dailySeries(
    ref.watch(observationsProvider(key)),
    now: ref.read(nowProvider),
  );
});

final learnedRatesProvider = Provider<LearnedRates>((ref) {
  final estimates = <String, ResourceEstimate>{};
  for (final key in _resourceKeys.values.toSet()) {
    final observations = ref.watch(observationsProvider(key));
    if (observations.isEmpty) continue;
    estimates[key] = ResourceEstimate.prior(
      priorSigmaFor(key),
    ).updateAll(observations);
  }
  return LearnedRates(estimates);
});
