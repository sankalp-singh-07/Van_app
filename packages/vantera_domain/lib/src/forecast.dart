/// One day of weather, and the honest label for where it came from.
///
/// The whole of P13's promise is in [ForecastRung]. The app is expected to run
/// for a week in airplane mode in a Pyrenean valley, and the design's answer to
/// that is not "show nothing" and not "show last Tuesday as if it were today" —
/// it is a ladder, where every rung produces a usable number *and says which
/// rung it is*. A screen that cannot tell the user which rung it is on is a
/// screen that is lying by omission, so the rung travels with the data rather
/// than being reconstructed at the point of display.
library;

import 'model_parameters.dart';
import 'solar.dart';

/// Where a day's weather came from, best first.
///
/// Ordered, and the order is load-bearing: [worst] over a window is what the
/// screen labels itself with, because a seven-day plan built from two live days
/// and five climatological ones is a climatological plan.
enum ForecastRung {
  /// Fetched from the provider, still inside its TTL.
  live,

  /// Fetched from the provider, past its TTL, not yet past
  /// [ForecastCacheParameters.maxStaleDays]. Perfectly usable, and labelled
  /// with its age.
  cached,

  /// No fetch for this cell has survived. Latitude and the calendar still know
  /// most of what a day is worth — see `climatologyDay`.
  climatology,

  /// Not even a position. The model falls back to
  /// [ModelParameters.solarYieldFallbackWhPerWDay], which is a real number from
  /// a documented parameter rather than a guess, and this is the rung that says
  /// so.
  prior,
}

/// TTLs and staleness limits. Same rules as [ModelParameters]: sourced, ranged,
/// and the only place each number lives.
class ForecastCacheParameters {
  const ForecastCacheParameters({
    this.ttl = const Duration(hours: 6),
    this.maxStaleDays = 10,
    this.horizonDays = 7,
    this.prefetchAheadKm = 200,
  });

  /// How long a fetched day counts as [ForecastRung.live]. Open-Meteo refreshes
  /// its forecast every hour and the underlying models run every 6 h, so
  /// re-fetching more often than that buys nothing but battery.
  final Duration ttl;

  /// Past this, a cached day is dropped rather than shown. Ten days is well
  /// past the point where a forecast carries any skill — beyond it, the
  /// climatology rung is *more* accurate, not less, and showing an eleven-day-old
  /// forecast would be worse than admitting we have none.
  final int maxStaleDays;

  /// How far ahead the plan runs. Seven, because F4 is a seven-day screen and
  /// because provider skill is essentially gone past it.
  final int horizonDays;

  /// How far along the road to pre-cache. The design promises "cached 200 km
  /// ahead", which is roughly a day's travel for a van.
  final double prefetchAheadKm;
}

const kForecastCacheParameters = ForecastCacheParameters();

/// One cached — or synthesised — day of weather.
///
/// [peakSunHours] is nullable and null means exactly one thing: *we do not know
/// what the sun did*. It must never be zero for that case. Zero is a real
/// value that means polar night, and `computeAutonomy` treats the two
/// differently on purpose — null falls back to the flat specific yield, zero
/// computes a day with no sun in it.
class DayForecast {
  const DayForecast({
    required this.day,
    required this.peakSunHours,
    required this.ambientC,
    required this.rung,
    double? minC,
    this.ghiWhM2,
    this.fetchedAt,
    // A named parameter cannot be a private initializing formal, and the
    // fallback to `ambientC` is the whole point of the private field.
    // ignore: prefer_initializing_formals
  }) : _minC = minC;

  /// UTC midnight of the day this describes.
  final DateTime day;

  /// Peak sun hours in the plane of the array, after shading. The number solar
  /// yield is actually computed from. Null on [ForecastRung.prior].
  final double? peakSunHours;

  /// Mean 24 h ambient, °C. Drives the fridge duty cycle.
  final double ambientC;

  final double? _minC;

  /// Daily minimum, °C. Drives the heater, which runs at night — see
  /// [ModelParameters.heaterNightWeight]. Defaults to [ambientC], which is the
  /// no-information case and reproduces the pre-P13 model exactly.
  double get minC => _minC ?? ambientC;

  /// Global horizontal irradiation the day was computed from, Wh/m². Carried
  /// for provenance: it is what the provider actually said, before any geometry
  /// or shading was applied.
  final double? ghiWhM2;

  final ForecastRung rung;

  /// When the provider was asked. Null on the two synthesised rungs, which have
  /// no age because they were not fetched.
  final DateTime? fetchedAt;

  Duration? ageAt(DateTime now) =>
      fetchedAt == null ? null : now.toUtc().difference(fetchedAt!.toUtc());
}

/// The degradation ladder, as one function.
///
/// Takes whatever the cache had and returns exactly [days] entries starting
/// today — never fewer, never a gap, never an invented fetch. A day the cache
/// covers keeps its rung and its age; a day it does not is filled from
/// climatology when there is a latitude, and from the flat prior when there is
/// not.
///
/// This is the only place the ladder is climbed. `ForecastRepo` decides what is
/// still worth keeping, this decides what to do about the holes, and the UI
/// reads [ForecastRung] off the result — three responsibilities that were one
/// tangled `if` in the prototype.
List<DayForecast> forecastLadder({
  required List<DayForecast> cached,
  required DateTime now,
  double? latitude,
  ArrayGeometry array = const ArrayGeometry(),
  int days = 7,
  Conditions base = const Conditions(),
}) {
  final byDay = {for (final d in cached) _utcMidnight(d.day): d};
  final today = _utcMidnight(now);

  return [
    for (var i = 0; i < days; i++)
      _dayAt(
        today.add(Duration(days: i)),
        byDay,
        latitude: latitude,
        array: array,
        base: base,
      ),
  ];
}

DayForecast _dayAt(
  DateTime day,
  Map<DateTime, DayForecast> cached, {
  required double? latitude,
  required ArrayGeometry array,
  required Conditions base,
}) {
  final hit = cached[day];
  if (hit != null) return hit;

  if (latitude == null) {
    return DayForecast(
      day: day,
      peakSunHours: null,
      ambientC: base.ambientC,
      rung: ForecastRung.prior,
    );
  }

  final doy = dayOfYear(day);
  final c = climatologyDay(latitude: latitude, doy: doy);
  return DayForecast(
    day: day,
    peakSunHours: peakSunHours(
      ghiWhM2: c.ghiWhM2,
      latitude: latitude,
      doy: doy,
      array: array,
    ),
    ambientC: c.ambientC,
    minC: c.minC,
    ghiWhM2: c.ghiWhM2,
    rung: ForecastRung.climatology,
  );
}

/// The rung a whole window is honestly on: the worst one in it.
///
/// A plan is only as good as its weakest day, and a header that said "live"
/// because today happened to be fresh would be describing one seventh of the
/// screen.
ForecastRung worstRung(Iterable<DayForecast> days) => days.isEmpty
    ? ForecastRung.prior
    : days.map((d) => d.rung).reduce((a, b) => a.index >= b.index ? a : b);

DateTime _utcMidnight(DateTime t) {
  final u = t.toUtc();
  return DateTime.utc(u.year, u.month, u.day);
}
