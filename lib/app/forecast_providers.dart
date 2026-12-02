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
import 'clock.dart';
import 'data_providers.dart';
import 'flags.dart';
import 'providers.dart';

part 'forecast_plan_providers.dart';

/// How old a motion anchor may be and still count as "where the van is". A day
/// covers a parked weekend and yesterday's drive; past that the anchor
/// describes somewhere else.
const kAnchorFreshWindow = Duration(hours: 24);

/// The newest anchor inside [window], else [seed]. One definition for the
/// provider below and for one-shot callers that must not wait on a stream.
({double lat, double lon})? freshestPosition(
  List<({double lat, double lon, DateTime at})> anchors,
  ({double lat, double lon})? seed, {
  Duration window = kAnchorFreshWindow,
  DateTime? now,
}) {
  final a = anchors.firstOrNull;
  if (a == null) return seed;
  final age = (now ?? DateTime.now().toUtc()).difference(a.at);
  return age <= window ? (lat: a.lat, lon: a.lon) : seed;
}

/// The freshest known position: the newest motion anchor inside
/// [kAnchorFreshWindow], else the position captured at onboarding.
///
/// `vanStateProvider`'s latitude was written once, at the location primer, and
/// never moved — a van driven 300 km since kept being ranked, centred and
/// forecast against where it *was*. `MotionRepo.recentAnchors` holds the
/// already-coarsened ~1 km anchors the sampler stores one per foreground, so
/// this reads the newest one and falls back to the seed when there is nothing
/// fresh enough (no database, switch off, van parked for a week).
///
/// Watching [dayContextsProvider] is both the subscription and the
/// invalidation: every fix the sampler folds in re-runs this. While that
/// table's first read is still in flight the seed answers — null position has
/// always been a supported state — and the rebuild lands milliseconds later.
/// Awaiting another provider's first value from inside a build deadlocks, so
/// there is deliberately no `.future` here.
final currentLocationProvider = FutureProvider<({double lat, double lon})?>((
  ref,
) async {
  ref.watch(todayProvider);
  final motion = ref.watch(dayContextsProvider);

  final seed = _seed(ref);
  if (ref.read(maybeAppDbProvider) == null || !motion.hasValue) {
    return seed;
  }

  return freshestPosition(
    await ref.read(motionRepoProvider).recentAnchors(),
    seed,
  );
});

/// Settled view of [currentLocationProvider] for synchronous consumers.
///
/// Falls back to the onboarding seed while the motion table's first read is in
/// flight, so a screen built this frame already answers with *somewhere* —
/// exactly the semantics `vanStateProvider` used to provide — and upgrades to
/// the anchor the moment it lands. Null only when there is truly no position.
final currentPositionProvider = Provider<({double lat, double lon})?>(
  (ref) => ref.watch(currentLocationProvider).asData?.value ?? _seed(ref),
);

({double lat, double lon})? _seed(Ref ref) {
  final van = ref.read(vanStateProvider);
  return van.hasLocation ? (lat: van.latitude!, lon: van.longitude!) : null;
}

/// The geohash cell the van is in, or null with no position.
///
/// The forecast cache's key, and the reason two nights parked in the same
/// valley share a row instead of missing each other by four decimal places.
final forecastCellProvider = Provider<String?>((ref) {
  final at = ref.watch(currentPositionProvider);
  return at == null ? null : forecastCell(at.lat, at.lon);
});

/// What is actually on disk for the van's cell, live and stale rows alike.
///
/// The *cache*, not the forecast: holes in it are holes, and filling them is
/// [weatherProvider]'s job. Empty is a fully supported state and must read as
/// "no forecast", never as "no sun".
///
/// `watchDays` bakes its `[midnight, midnight + horizon)` cutoff into the
/// query at listen time and takes the day as a parameter, so this passes the
/// watched [todayProvider] value through: when the day rolls over, the stream
/// re-listens with Wednesday's cutoff instead of serving Tuesday's window
/// offline, indefinitely.
final forecastProvider = StreamProvider<List<DayForecast>>((ref) async* {
  // The watched day is passed through as the cutoff, so the window genuinely
  // moves when the day does — the repo's own wall clock cannot see this
  // invalidation.
  final today = ref.watch(todayProvider);
  yield* ref
      .watch(forecastRepoProvider)
      .watchDays(cell: ref.watch(forecastCellProvider), now: today);
});

/// **The degradation ladder.** Seven days, always, each labelled with where it
/// came from.
///
/// Never empty and never short — that is the whole point, and it is what makes
/// "airplane mode for five days still renders a forecast screen" true rather
/// than aspirational. Cached rows keep their rung and their age; the holes fill
/// from climatology when there is a latitude and from the flat prior when there
/// is not.
final weatherProvider = Provider<List<DayForecast>>((ref) {
  // Watch the day, read the instant — same pattern as `observationsProvider`.
  // The ladder's window has to move at midnight even when nothing else
  // invalidates; the value stays the true time so live/cached is not aged by
  // up to a day.
  ref.watch(todayProvider);
  return forecastLadder(
    cached: ref.watch(forecastProvider).asData?.value ?? const [],
    now: DateTime.now().toUtc(),
    latitude: ref.watch(currentPositionProvider)?.lat,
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
  final observed = ref.watch(observedDriveHoursProvider);
  const fallback = Conditions();
  return Conditions(
    ambientC: today.ambientC,
    minC: today.minC,
    peakSunHours: today.peakSunHours,
    // The other of the two places a displayed `Conditions` is built — see
    // `simulateDays`. Both read the van, so the hero number and the seven-day
    // plan cannot disagree about the heater.
    heaterBurnsPropane: ref.watch(vanStateProvider).heaterBurnsPropane,
    driveHoursPerDay: observed ?? fallback.driveHoursPerDay,
  );
});

/// How long the van has actually been driven per day, or null to keep the
/// model's default.
///
/// The phone has been classifying this since P12 and feeding it only to the
/// estimator's prior; the number on screen kept running on the 0.5 h/day
/// constant. For a parked van that constant invents about 207 Wh a day of
/// alternator charge, which is the direction of error that flattens a battery.
///
/// Everything that could make this *worse* than the constant is guarded — see
/// `observedDriveHours` for the three domain rules, and `Flag.observedDriveHours`
/// for the fourth, which is the ability to switch it off without a release.
/// The passive-observation switch is honoured here as well as at the sampler:
/// a user who turned it off is not asking us to keep using what we already saw.
final observedDriveHoursProvider = Provider<double?>((ref) {
  if (!Flags.instance.isOn(Flag.observedDriveHours)) return null;
  if (!ref.watch(vanStateProvider).passiveObservation) return null;

  // The trailing fortnight, matching the F2 chart's window. A driving pattern
  // from two months ago is not evidence about this week.
  final since = ref
      .watch(todayProvider)
      .subtract(const Duration(days: kObservedDriveWindowDays));
  final days = ref.watch(dayContextsProvider).asData?.value ?? const {};

  return observedDriveHours(
    days.entries.where((e) => !e.key.isBefore(since)).map((e) => e.value),
  );
});

/// How far back the observed drive time looks. Fourteen days, the same window
/// the daily-use chart uses, so the two describe the same stretch of trip.
const kObservedDriveWindowDays = 14;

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

/// How stale the *stalest* fetched day in the window is, or null when nothing
/// was fetched.
///
/// The worst day, not the best one, for the same reason [forecastRungProvider]
/// reports the worst rung: the source line sits next to a plan built from the
/// whole window, and quoting the one day that refreshed an hour ago while the
/// rest are two days old is the card overstating exactly what it exists to be
/// honest about.
final forecastAgeProvider = Provider<Duration?>((ref) {
  // Same watch-the-day pattern as [weatherProvider]: the age has to keep
  // growing while the app sits open, and the clock is not a dependency.
  ref.watch(todayProvider);
  final now = DateTime.now().toUtc();
  final ages = ref
      .watch(weatherProvider)
      .map((d) => d.ageAt(now))
      .nonNulls
      .toList();
  return ages.isEmpty ? null : ages.reduce((a, b) => a > b ? a : b);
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
    driveHoursPerDay: ref.watch(observedDriveHoursProvider),
  ),
);

/// The same seven-day run with every tank assumed full.
///
/// The counterfactual, and the *only* honest way to say what a first log
/// bought. `simulateDays` reads a missing key in `start` as that resource's
/// capacity, so an empty map is exactly "assume everything is full" — the state
/// the app is in before anything has been logged.
///
/// Note what this is not measured against: the hero number. `autonomyProvider`
/// runs from full capacity by construction, so logging your levels does not
/// move it at all — what moves is the plan, which is where headroom lives.
/// Comparing the hero before and after a log would report zero, every time.
final assumedFullPlanProvider = Provider<Plan>(
  (ref) => simulateDays(
    ref.watch(vanStateProvider),
    weather: ref.watch(weatherProvider),
    start: const {},
    learned: ref.watch(learnedRatesProvider),
    formats: ref.watch(formatsProvider),
    days: kForecastCacheParameters.horizonDays,
    driveHoursPerDay: ref.watch(observedDriveHoursProvider),
  ),
);

/// What the first log was worth, in hours off today's plan, or null.
///
/// Null in every case where there is nothing true to say: before the first log,
/// after the second (by then "you were assuming full tanks" has stopped being
/// the interesting fact), while every resource is still assumed full, and when
/// the difference is too small to be worth a card.
///
/// Scoped to exactly one logged entry rather than persisted behind a say-once
/// marker. The condition is self-limiting and, more importantly, it stays
/// *true* for as long as it is shown: with one log on file, some tanks really
/// are still being assumed full, and the card is a standing invitation to log
/// the rest rather than a notice that expires.
final firstLogPayoffProvider = Provider<({int fromHours, int toHours})?>((ref) {
  if (ref.watch(logCountProvider) != 1) return null;

  // Nothing has been measured, so there is no counterfactual to draw.
  if (ref.watch(planAssumesFull).length == 4) return null;

  final actual = ref.watch(weekPlanProvider).days;
  final full = ref.watch(assumedFullPlanProvider).days;
  if (actual.isEmpty || full.isEmpty) return null;

  final to = (actual.first.days * 24).floor();
  final from = (full.first.days * 24).floor();
  if ((from - to).abs() < kModelParameters.materialHoursThreshold) return null;

  return (fromHours: from, toHours: to);
});

/// How many leading days of the current window are better than the flat prior.
///
/// The input to [autonomyHorizon]'s "may the app name a weekday" question. A
/// provider rather than a call at the use site so the two consumers on the
/// reveal — the line and its analytics parameter — cannot answer it differently.
final realForecastDaysProvider = Provider<int>(
  (ref) => leadingRealForecastDays(ref.watch(weatherProvider)),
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
  final pos = ref.watch(currentPositionProvider);
  var nearby = const <ServicePoint>[];
  if (pos != null) {
    nearby =
        ref.watch(nearbyServicesProvider(pos)).asData?.value ??
        const <ServicePoint>[];
  }
  // The explicit guard re-promotes `pos` past here, which the closure below
  // relies on.
  if (pos == null || nearby.isEmpty) return (_) => null;

  return (key) {
    final ranked = rankByDetour(
      nearby,
      lat: pos.lat,
      lon: pos.lon,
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
