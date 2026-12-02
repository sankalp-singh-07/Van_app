import 'dart:math';

import 'package:vantera_domain/vantera_domain.dart';

import 'observations.dart';

/// Does conditioning the prior on motion and temperature actually pay?
///
/// P12's acceptance criterion, as runnable code. The same synthetic histories
/// are fitted twice — once against one flat prior, once against a prior
/// recomputed per day from that day's driving hours and ambient temperature —
/// and the two are compared on the two things that matter: how close the
/// learned factor lands, and how many intervals it takes to earn "measured".
///
/// The baseline is deliberately the *fair* one. The flat prior is the mean of
/// the true daily priors over the whole history, not today's default
/// conditions, so the comparison cannot be won by removing a bias that a
/// one-line constant change would also have removed. What is left is the only
/// honest claim: conditioning removes variance the model can explain, and a
/// filter fed less unexplained variance converges sooner and lands tighter.
///
/// `conditioning_test.dart` asserts these numbers; `backtest_report.dart`
/// prints them. One simulation, two consumers — the way a chart ends up
/// disagreeing with the number above it is by computing them separately.
class ConditioningResult {
  const ConditioningResult({
    required this.flatErrors,
    required this.conditionedErrors,
    required this.flatIntervalsToTruth,
    required this.conditionedIntervalsToTruth,
    required this.flatAccuracies,
    required this.conditionedAccuracies,
    required this.vans,
  });

  /// |learned factor − truth| ÷ truth, one per van, sorted.
  final List<double> flatErrors;
  final List<double> conditionedErrors;

  /// Intervals folded before the learned factor got within 8 % of the truth
  /// *and stayed there*, one per van that got there, sorted.
  ///
  /// This, and not `Confidence.measured`, is time-to-convergence. The
  /// confidence gate is driven by the filter's own variance, which is a
  /// function of assumed observation noise and elapsed time — it moves at the
  /// same speed in both arms by construction, and measuring it would be
  /// measuring nothing. Convergence to the *truth* is what conditioning can
  /// move, so that is what is measured.
  final List<int> flatIntervalsToTruth;
  final List<int> conditionedIntervalsToTruth;

  /// The accuracy percentage the app would have displayed at the end — one
  /// minus MAPE, the number on screen. Sorted.
  final List<double> flatAccuracies;
  final List<double> conditionedAccuracies;

  final int vans;

  double get flatMedianError => _median(flatErrors);
  double get conditionedMedianError => _median(conditionedErrors);

  double get flatP90Error => _p90(flatErrors);
  double get conditionedP90Error => _p90(conditionedErrors);

  double get flatMedianIntervals => _median(flatIntervalsToTruth);
  double get conditionedMedianIntervals => _median(conditionedIntervalsToTruth);

  double get flatConvergedFraction => flatIntervalsToTruth.length / vans;
  double get conditionedConvergedFraction =>
      conditionedIntervalsToTruth.length / vans;

  double get flatMedianAccuracy => _median(flatAccuracies);
  double get conditionedMedianAccuracy => _median(conditionedAccuracies);

  /// Fraction of the flat arm's error that conditioning removes. Positive is
  /// an improvement.
  double get errorReduction =>
      (flatMedianError - conditionedMedianError) / flatMedianError;

  static double _median(List<num> xs) =>
      xs.isEmpty ? double.nan : xs[xs.length ~/ 2].toDouble();

  static double _p90(List<num> xs) =>
      xs.isEmpty ? double.nan : xs[(xs.length * 0.9).floor()].toDouble();
}

/// The van the experiment runs on: modest solar, a real battery, so the power
/// deficit is positive on every day and the resource never goes unbounded
/// mid-history. Power is the right resource to test on — it is the one with an
/// alternator term, and the one whose daily rate swings hardest between a
/// travel day and a settled one.
const _van = VanState(solarW: 200, batteryAh: 200, crew: 'duo');

ConditioningResult runConditioningBacktest({
  int vans = 100,
  int seed = 7,
  int horizonDays = 90,
  double fillGapDays = 4,
}) {
  final rng = Random(seed);
  final flatErrors = <double>[];
  final condErrors = <double>[];
  final flatIntervals = <int>[];
  final condIntervals = <int>[];
  final flatAccuracies = <double>[];
  final condAccuracies = <double>[];

  for (var v = 0; v < vans; v++) {
    final start = DateTime.utc(2026, 1, 1);
    final truth = 0.6 + rng.nextDouble() * 0.8;

    // ---- the world this van actually lived in ------------------------------
    // Roughly one day in three is a travel day, and the ambient swings through
    // a year. Both are what the phone can see; neither is in the model today.
    final priorByDay = <DateTime, double>{};
    final trueUseByDay = <DateTime, double>{};
    for (var d = 0; d < horizonDays + 2; d++) {
      final day = start.add(Duration(days: d));
      final driving = rng.nextDouble() < 0.33;
      final motion = DayContext(
        day: day,
        mode: driving ? DayMode.driving : DayMode.parked,
        driveHours: driving ? 1.5 + rng.nextDouble() * 3 : 0,
        kilometres: driving ? 150 : 0,
        confidence: 0.9,
        provenance: 'backtest',
      );
      final ambient = 8 + 10 * sin(d / 365 * 2 * pi) + _gauss(rng) * 2;

      final rate = computeAutonomy(
        _van,
        conditions: conditionsForDay(motion: motion, ambientC: ambient),
      ).byKey('power').ratePerDay;

      priorByDay[day] = rate;
      // The truth: this van uses `truth ×` what the model says it should,
      // every day, plus day-to-day noise the estimator is entitled to average
      // out. The learnable signal is a constant; everything else is context.
      trueUseByDay[day] = truth * rate * max(1 + _gauss(rng) * 0.35, 0.05);
    }

    // ---- what got logged ---------------------------------------------------
    final logs = <Observation>[logged(start, 1)];
    var cursor = start;
    while (cursor.difference(start).inDays < horizonDays) {
      final gap = (fillGapDays * (0.7 + rng.nextDouble() * 0.6)).round().clamp(
        1,
        14,
      );
      var used = 0.0;
      for (var i = 0; i < gap; i++) {
        used += trueUseByDay[cursor.add(Duration(days: i))] ?? 0;
      }
      cursor = cursor.add(Duration(days: gap));
      logs.add(logged(cursor, used));
    }

    final now = start.add(Duration(days: horizonDays + 10));
    final flatPrior =
        priorByDay.values.reduce((a, b) => a + b) / priorByDay.length;

    // ---- arm A: one prior for every day ------------------------------------
    final flat = observeFrom(logs, defaultPriorRatePerDay: flatPrior, now: now);
    // ---- arm B: the prior this day actually deserved ------------------------
    final conditioned = observeFrom(
      logs,
      defaultPriorRatePerDay: flatPrior,
      now: now,
      priorRateOn: (day) => priorByDay[day],
    );

    _score(flat, truth, flatErrors, flatIntervals, flatAccuracies);
    _score(conditioned, truth, condErrors, condIntervals, condAccuracies);
  }

  flatErrors.sort();
  condErrors.sort();
  flatIntervals.sort();
  condIntervals.sort();
  flatAccuracies.sort();
  condAccuracies.sort();

  return ConditioningResult(
    flatErrors: flatErrors,
    conditionedErrors: condErrors,
    flatIntervalsToTruth: flatIntervals,
    conditionedIntervalsToTruth: condIntervals,
    flatAccuracies: flatAccuracies,
    conditionedAccuracies: condAccuracies,
    vans: vans,
  );
}

/// Fold one arm's intervals in one at a time, recording where the factor ends
/// up, when it first got within 8 % of the truth *and stayed*, and the accuracy
/// the app would have printed.
void _score(
  List<Consumption> intervals,
  double truth,
  List<double> errors,
  List<int> intervalsToTruth,
  List<double> accuracies,
) {
  var e = ResourceEstimate.prior(priorSigmaFor('power'));
  final trail = <double>[];
  for (final c in intervals) {
    e = e.update(c);
    trail.add((e.factor - truth).abs() / truth);
  }

  errors.add(trail.isEmpty ? double.nan : trail.last);
  if (e.accuracy != null) accuracies.add(e.accuracy!);

  // Walk back from the end: the first index from which every later estimate is
  // also within 8 %. A single lucky crossing on the way past is not
  // convergence.
  var i = trail.length;
  while (i > 0 && trail[i - 1] <= 0.08) {
    i--;
  }
  if (i < trail.length) intervalsToTruth.add(i + 1);
}

double _gauss(Random rng) =>
    sqrt(-2 * log(1 - rng.nextDouble())) * cos(2 * pi * rng.nextDouble());
