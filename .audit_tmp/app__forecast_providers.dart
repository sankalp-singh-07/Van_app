/// P13 and P14: the weather ladder and the seven-day plan.
///
/// Split out of `providers.dart` because it is one coherent chain and it is
/// long: cell -> cache -> ladder -> conditions -> simulation -> sentence. Every
/// provider here is a link in it, and every one of them exists so that exactly
/// one thing computes each step. The specific failure this file's existence
/// prevents is the one ADR 0009 called out and ADR 0012 removed: the home
/// screen's outlook strip and the plan screen computing the same forecast twice
/// and disagreeing about which day the constraint flips.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/geohash.dart';
import '../data/tables.dart';
import 'data_providers.dart';
import 'providers.dart';

/// The geohash cell the van is in, or null with no position.
///
/// The forecast cache's key, and the reason two nights parked in the same
/// valley share a row instead of missing each other by four decimal places.
final forecastCellProvider = Provider<String?>((ref) {
  final van = ref.watch(vanStateProvider);
  return van.hasLocation ? forecastCell(van.latitude!, van.longitude!) : null;
});

/// What is actually on disk for the van's cell, live and stale rows alike.
///
/// The *cache*, not the forecast: holes in it are holes, and filling them is
/// [weatherProvider]'s job. Empty is a fully supported state and must read as
/// "no forecast", never as "no sun".
final forecastProvider = StreamProvider<List<DayForecast>>(
  (ref) => ref
      .watch(forecastRepoProvider)
      .watchDays(cell: ref.watch(forecastCellProvider)),
);

/// **The degradation ladder.** Seven days, always, each labelled with where it
/// came from.
///
/// Never empty and never short — that is the whole point, and it is what makes
/// "airplane mode for five days still renders a forecast screen" true rather
/// than aspirational. Cached rows keep their rung and their age; the holes fill
/// from climatology when there is a latitude and from the flat prior when there
/// is not.
final weatherProvider = Provider<List<DayForecast>>((ref) {
  final van = ref.watch(vanStateProvider);
  return forecastLadder(
    cached: ref.watch(forecastProvider).asData?.value ?? const [],
    now: DateTime.now().toUtc(),
    latitude: van.latitude,
    days: kForecastCacheParameters.horizonDays,
  );
});

/// The weather the model runs against, today.
///
/// On the prior rung `peakSunHours` is null, which is what makes
/// `computeAutonomy` fall back to its flat specific yield. A missing forecast
/// must never read as zero sun, and this is the one place that is decided.
final conditionsProvider = Provider<Conditions>((ref) {
  final today = ref.watch(weatherProvider).first;
  return Conditions(
    ambientC: today.ambientC,
    minC: today.minC,
    peakSunHours: today.peakSunHours,
  );
});

/// Which rung the screen is honestly standing on — the worst day in the window.
final forecastRungProvider = Provider<ForecastRung>(
  (ref) => worstRung(ref.watch(weatherProvider)),
);

/// Whether the number on screen used anything better than the flat prior.
///
/// Drives the inline error card — "Solar forecast unavailable. Using your
/// setup's typical yield." — which states what *is* known rather than what
/// failed. Climatology counts: it is latitude and the calendar, which is real
/// information, and the strip says so.
final hasForecastProvider = Provider<bool>(
  (ref) => ref.watch(forecastRungProvider) != ForecastRung.prior,
);

/// How stale the freshest thing on screen is, or null when nothing was fetched.
final forecastAgeProvider = Provider<Duration?>((ref) {
  final now = DateTime.now().toUtc();
  final ages = ref
      .watch(weatherProvider)
      .map((d) => d.ageAt(now))
      .nonNulls
      .toList();
  return ages.isEmpty ? null : ages.reduce((a, b) => a < b ? a : b);
});

/// Which resources we actually know the level of.
///
/// A van that has never logged a fill has no measured levels — the derived
/// table is seeded at zero, and reading that as "your tanks are empty" would
/// put a van that is fine on a screen telling it to stop today. So an unlogged
/// resource is assumed full, and [planAssumesFull] is how the screen says so
/// out loud instead of quietly presenting an assumption as a measurement.
final planAssumesFull = Provider<Set<String>>((ref) {
  final rows = ref.watch(resourceLevelsProvider).asData?.value ?? const {};
  bool known(ResourceKind k) => rows[k]?.lastEntryId != null;
  return {
    if (!known(ResourceKind.fresh)) 'water',
    if (!known(ResourceKind.grey) && !known(ResourceKind.black)) 'grey',
    if (!known(ResourceKind.power)) 'power',
    if (!known(ResourceKind.propane)) 'propane',
  };
});

/// Headroom at dawn today: how much of each resource is still consumable.
///
/// Fresh water and propane are what is in the tank; grey is the *space* left in
/// it, which is why a full grey tank is zero headroom and not a full one; power
/// is watt-hours above the depth-of-discharge floor.
final startHeadroomProvider = Provider<Map<String, double>>((ref) {
  final van = ref.watch(vanStateProvider);
  final caps = resourceCapacities(van);
  final rows = ref.watch(resourceLevelsProvider).asData?.value ?? const {};
  final assumed = ref.watch(planAssumesFull);

  double? level(ResourceKind k) =>
      rows[k]?.lastEntryId == null ? null : rows[k]!.level;

  return {
    'water': assumed.contains('water')
        ? caps['water']!
        : level(ResourceKind.fresh)!,
    'grey': assumed.contains('grey')
        ? caps['grey']!
        : caps['grey']! -
              (level(ResourceKind.grey) ?? level(ResourceKind.black)!),
    'power': assumed.contains('power')
        ? caps['power']!
        : level(ResourceKind.power)!,
    'propane': assumed.contains('propane')
        ? caps['propane']!
        : level(ResourceKind.propane)!,
  };
});

/// **P14.** The seven-day plan: the model run forward, one day at a time.
///
/// One simulation, three consumers — F4's day list, the home screen's outlook
/// strip, and the plan sentence. Computing the strip separately is exactly how
/// a dashboard ends up drawing a constraint flip on a day the plan screen does
/// not agree with.
final weekPlanProvider = Provider<Plan>(
  (ref) => simulateDays(
    ref.watch(vanStateProvider),
    weather: ref.watch(weatherProvider),
    start: ref.watch(startHeadroomProvider),
    learned: ref.watch(learnedRatesProvider),
    formats: ref.watch(formatsProvider),
    days: kForecastCacheParameters.horizonDays,
  ),
);

/// The best cached stop for a given resource, or null.
///
/// **The only source of a place name in the app.** The plan sentence, the
/// notifications and anything else that wants to say "at Aire de Périgueux"
/// goes through here, so none of them can name somewhere the local table does
/// not have — which is the acceptance criterion P14 states and P18 inherits.
///
/// Null lookup (no position, or nothing cached) is a supported state: callers
/// still say what to do and simply do not say where.
final stopLookupProvider = Provider<RankedService? Function(String)>((ref) {
  final van = ref.watch(vanStateProvider);
  final nearby = van.hasLocation
      ? ref
                .watch(
                  nearbyServicesProvider((
                    lat: van.latitude!,
                    lon: van.longitude!,
                  )),
                )
                .asData
                ?.value ??
            const <ServicePoint>[]
      : const <ServicePoint>[];
  if (nearby.isEmpty) return (_) => null;

  return (key) {
    final ranked = rankByDetour(
      nearby,
      lat: van.latitude!,
      lon: van.longitude!,
      resourceKey: key,
    );
    return ranked.isEmpty ? null : ranked.first;
  };
});

/// "Dump grey Tuesday at Aire de Périgueux, fill fresh at the same stop."
final planSentenceProvider = Provider<String?>((ref) {
  final stopFor = ref.watch(stopLookupProvider);
  return planSentence(
    ref.watch(weekPlanProvider),
    formats: ref.watch(formatsProvider),
    stopFor: (key) => stopFor(key)?.point,
  );
});

/// Why the constraint changes, for the outlook strip's one explanatory line.
/// Null when nothing moved enough to name — the strip then states the flip
/// without inventing a cause for it.
final planReasonProvider = Provider<String?>((ref) {
  final reasons = handoverReasons(ref.watch(weekPlanProvider));
  return reasons.isEmpty ? null : reasons.join(', ');
});

/// The outlook strip: which resource binds on each day of the plan.
///
/// Every dot is a day of [weekPlanProvider], so the day the constraint flips
/// is a model output rather than a hardcoded index — and it is the *same* model
/// output F4 draws. Empty on the prior rung, where the caller shows the inline
/// error card instead of a strip of invented weather.
///
/// The record shape is structural, so it satisfies `vantera_ui`'s `ForecastDay`
/// without this layer importing the UI package.
final forecastOutlookProvider =
    Provider<List<({DateTime day, String bindingKey})>>(
      (ref) => ref.watch(hasForecastProvider)
          ? ref.watch(weekPlanProvider).outlook
          : const [],
    );
// x
