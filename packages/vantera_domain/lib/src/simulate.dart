/// P14 · the seven-day plan.
///
/// F1 answers "how long have I got". F4 answers the harder question the design
/// actually asks: *what changes, and when, and what do I do about it.* The
/// binding constraint is not a property of a van, it is a property of a van on
/// a given day — grey water binds until you dump it, and then power binds
/// because Wednesday is cloudy. The handover line the design promises
/// ("Wed: Power takes over — solar 40% after dump") is that fact, and it has to
/// *fall out* of the simulation. Nothing here is authored; every sentence in
/// this file is assembled from numbers the loop below produced.
///
/// The simulation is deliberately "if you do nothing except the unavoidable".
/// It runs each day's real conditions through the same `computeAutonomy` the
/// home screen uses, subtracts that day's consumption from what is actually in
/// the tanks, and when something reaches zero it records the stop you now have
/// to make and refills to capacity. That is what makes a constraint hand over:
/// once grey is dumped, grey stops binding, and whatever was second becomes
/// first.
///
/// Pure, deterministic, and unit-tested against hand-computed scenarios. No
/// clock is read in here — [simulateDays] is given its days.
library;

import 'dart:math';

import 'autonomy.dart';
import 'consumption_estimator.dart';
import 'forecast.dart';
import 'formatters.dart';
import 'model_parameters.dart';
import 'van_state.dart';

/// A stop the plan says you have to make.
///
/// Carries no place. Where to do it is a question about the service-point
/// cache, which this package cannot see and must not guess at — see
/// [planSentence], which is the one function allowed to name somewhere, and
/// only from a lookup the caller supplies.
class PlanAction {
  const PlanAction({
    required this.index,
    required this.day,
    required this.resourceKey,
  });

  /// Days from today. 0 = today.
  final int index;

  /// UTC midnight of the day this must happen.
  final DateTime day;

  /// water | grey | power | propane
  final String resourceKey;

  bool get isDump => resourceKey == 'grey';

  /// "dump grey", "fill fresh", "refill propane", "charge the bank".
  String get phrase => switch (resourceKey) {
    'grey' => 'dump grey',
    'water' => 'fill fresh',
    'propane' => 'refill propane',
    _ => 'charge the bank',
  };
}

/// One simulated day.
class DayPlan {
  const DayPlan({
    required this.index,
    required this.weather,
    required this.autonomy,
    required this.headroom,
    required this.daysLeft,
    required this.bindingKey,
    required this.days,
    required this.daysLow,
    required this.daysHigh,
    required this.actions,
  });

  /// Days from today. 0 = today.
  final int index;

  final DayForecast weather;

  /// The model, run against this day's conditions. Every "why" the drill-down
  /// shows is a term out of `autonomy.byKey(k).breakdown`.
  final Autonomy autonomy;

  /// What is left to consume at dawn, per resource key, canonical units. Fresh
  /// water is litres in the tank; grey is litres of *space* before it is full;
  /// power is watt-hours above the depth-of-discharge floor; propane is
  /// kilograms in the bottles.
  final Map<String, double> headroom;

  /// Days each bounded resource would last from this dawn at this day's rate.
  final Map<String, double> daysLeft;

  /// The resource that runs out first from this dawn.
  final String bindingKey;

  /// [daysLeft] for [bindingKey]. Zero means "you are stopping today".
  final double days;

  /// The band, widened by forecast horizon — see
  /// [ModelParameters.forecastSigmaPerDay].
  final double daysLow;
  final double daysHigh;

  /// Stops forced during this day, in [Autonomy.res] order.
  final List<PlanAction> actions;

  DateTime get day => weather.day;

  ForecastRung get rung => weather.rung;

  /// Array yield for this day, Wh. Read back off the model's own breakdown
  /// rather than recomputed, so the number in the handover sentence is the
  /// number the model used.
  ///
  /// Magnitude, because the sign is a display convention that differs between
  /// the two power branches — a bounded resource lists solar as a negative
  /// term against its load, an unbounded one lists it positively alongside the
  /// load it covers. "How much did the array make" has one answer either way.
  double get solarWh => (autonomy.byKey('power').breakdown['solar'] ?? 0).abs();
}

/// The whole window.
class Plan {
  const Plan(this.days);

  final List<DayPlan> days;

  bool get isEmpty => days.isEmpty;

  /// First day whose binding constraint differs from today's, or null when it
  /// never changes over the window.
  ///
  /// Derived, never told. This is the same rule `ForecastStrip` follows and for
  /// the same reason: a handover drawn on a fixed weekday is a handover that is
  /// wrong most weeks.
  int? get handoverIndex {
    if (days.isEmpty) return null;
    final first = days.first.bindingKey;
    final i = days.indexWhere((d) => d.bindingKey != first);
    return i <= 0 ? null : i;
  }

  /// Every forced stop in the window, soonest first.
  List<PlanAction> get actions => [for (final d in days) ...d.actions];

  /// The honest label for the window as a whole — the worst rung in it.
  ForecastRung get rung => worstRung(days.map((d) => d.weather));

  /// The outlook strip's input, so the home screen and this screen cannot
  /// disagree about which day the constraint flips.
  List<({DateTime day, String bindingKey})> get outlook => [
    for (final d in days) (day: d.day.toLocal(), bindingKey: d.bindingKey),
  ];
}

/// Run the model forward, one day at a time.
///
/// [start] is the headroom at dawn today, per resource key — see
/// [DayPlan.headroom]. The caller supplies it because "what is actually in the
/// tank" is a database question; a van that has never logged has no measured
/// levels, and the caller decides what to assume and says so on screen.
///
/// [weather] must be ordered from today and is the *only* source of conditions;
/// build it with `forecastLadder`, which guarantees one entry per day and a
/// rung on each. Days beyond its end are not simulated — an invented eighth day
/// would be exactly the kind of confident nonsense this file exists to avoid.
Plan simulateDays(
  VanState van, {
  required List<DayForecast> weather,
  required Map<String, double> start,
  LearnedRates learned = const LearnedRates.none(),
  ModelParameters p = kModelParameters,
  Formats formats = defaultFormats,
  int days = 7,
  double? driveHoursPerDay,
}) {
  final caps = resourceCapacities(van, p: p);
  final headroom = {
    for (final e in caps.entries)
      e.key: (start[e.key] ?? e.value).clamp(0.0, e.value),
  };

  final out = <DayPlan>[];
  for (var i = 0; i < min(days, weather.length); i++) {
    final w = weather[i];
    final a = computeAutonomy(
      van,
      conditions: Conditions(
        ambientC: w.ambientC,
        minC: w.minC,
        peakSunHours: w.peakSunHours,
        // From the van, not from the default. The plan and the hero number
        // have to agree about what the heater burns, and this is one of the
        // two places a `Conditions` is built for display.
        heaterBurnsPropane: van.heaterBurnsPropane,
        // Same rule, and the same reason it is a parameter rather than a read:
        // observed drive time comes from the phone's classified days, which is
        // app state the domain has no business reaching for. Null keeps the
        // model's own default, so a caller that does not pass it gets exactly
        // the behaviour this function had before the parameter existed.
        driveHoursPerDay:
            driveHoursPerDay ?? const Conditions().driveHoursPerDay,
      ),
      p: p,
      learned: learned,
      formats: formats,
    );

    // Only resources that can actually run out participate: a van with no grey
    // tank has capacity zero, and a van whose charging covers its use has a
    // rate of zero. Both are unbounded, and dividing by either is how a
    // "0 days" appears on a screen for a van that is fine.
    final rates = <String, double>{
      for (final r in a.res)
        if (r.ratePerDay > 0 && (caps[r.key] ?? 0) > 0) r.key: r.ratePerDay,
    };

    final atDawn = Map<String, double>.unmodifiable({...headroom});
    final daysLeft = {
      for (final e in rates.entries)
        e.key: max(0.0, headroom[e.key] ?? 0) / e.value,
    };

    // Ties break by `Autonomy.res` order, which is fixed, so the same inputs
    // always name the same constraint.
    var bindingKey = a.binding.key;
    var least = double.infinity;
    for (final r in a.res) {
      final d = daysLeft[r.key];
      if (d != null && d < least) {
        least = d;
        bindingKey = r.key;
      }
    }
    final bound = least.isFinite ? least : 0.0;

    // Rate uncertainty and forecast uncertainty are independent, so they add in
    // quadrature; the forecast term grows with how far ahead this day is, which
    // is what makes the band widen across the screen.
    final sigma = sqrt(
      pow(
            learned.byResource[bindingKey]?.relativeSd ??
                priorSigmaFor(bindingKey, p),
            2,
          ) +
          pow(p.forecastSigmaPerDay * i, 2),
    );

    // Advance the tanks, then record whatever that forced.
    final actions = <PlanAction>[];
    for (final r in a.res) {
      final rate = rates[r.key];
      if (rate == null) continue;
      final next = (headroom[r.key] ?? 0) - rate;
      if (next > 0) {
        headroom[r.key] = next;
        continue;
      }
      // Hit the stops during this day. You are not camping past this; you are
      // stopping, and the plan says so and refills to capacity.
      headroom[r.key] = caps[r.key]!;
      actions.add(PlanAction(index: i, day: w.day, resourceKey: r.key));
    }
    // You dump before you fill: it is the order of the hoses at an aire, and
    // it is the order the design's own sentence puts them in.
    actions.sort(
      (a, b) =>
          _actionOrder(a.resourceKey).compareTo(_actionOrder(b.resourceKey)),
    );

    out.add(
      DayPlan(
        index: i,
        weather: w,
        autonomy: a,
        headroom: atDawn,
        daysLeft: daysLeft,
        bindingKey: bindingKey,
        days: bound,
        daysLow: bound / (1 + sigma),
        daysHigh: bound / (1 - sigma).clamp(0.05, 1.0),
        actions: actions,
      ),
    );
  }

  return Plan(out);
}

int _actionOrder(String key) => switch (key) {
  'grey' => 0,
  'water' => 1,
  'propane' => 2,
  _ => 3,
};
