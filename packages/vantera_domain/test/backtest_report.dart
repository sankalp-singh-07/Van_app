// ignore_for_file: avoid_print — this is the review tool, not app code.
import 'dart:math';

import 'package:vantera_domain/vantera_domain.dart';

import 'conditioned_backtest.dart';
import 'observations.dart';

/// `dart run test/backtest_report.dart`
///
/// Prints what the estimator actually achieves against synthetic vans with a
/// known true consumption rate. **Every accuracy claim in the UI copy has to
/// come from this table.** If the table says 12 %, the screen does not say 8 %.
///
/// `estimator_test.dart` asserts the same numbers as thresholds; this exists so
/// a human can read them rather than infer them from a passing test.
void main() {
  const priorRate = 11.5; // P4 fresh-water prior, duo
  const gapDays = 4.0;

  print('days  n    median err  p90 err  within 8%  measured  median accuracy');
  for (final horizon in [7, 14, 21, 30, 45, 60, 90]) {
    final rng = Random(99);
    final errors = <double>[];
    final accuracies = <double>[];
    var measured = 0;

    for (var i = 0; i < 200; i++) {
      final truth = 0.5 + rng.nextDouble() * 1.5;
      final logs = _synthesise(
        truth: truth,
        priorRate: priorRate,
        fills: (horizon / gapDays).floor(),
        gapDays: gapDays,
        rng: rng,
      );
      final e = ResourceEstimate.prior(priorSigmaFor('water')).updateAll(
        observeFrom(
          logs,
          defaultPriorRatePerDay: priorRate,
          now: DateTime.utc(2030),
        ),
      );
      errors.add((e.factor - truth).abs() / truth);
      if (e.accuracy != null) accuracies.add(e.accuracy!);
      if (e.confidence == Confidence.measured) measured++;
    }

    errors.sort();
    accuracies.sort();
    print(
      '${horizon.toString().padLeft(4)}  '
      '${(horizon / gapDays).floor().toString().padLeft(2)}   '
      '${_pct(errors[errors.length ~/ 2]).padLeft(9)}  '
      '${_pct(errors[(errors.length * 0.9).floor()]).padLeft(7)}  '
      '${'${(errors.where((e) => e <= 0.08).length / 2).round()}%'.padLeft(9)}  '
      '${'${(measured / 2).round()}%'.padLeft(8)}  '
      '${accuracies.isEmpty ? '  n/a' : '${accuracies[accuracies.length ~/ 2].round()}%'.padLeft(6)}',
    );
  }

  _conditioningTable();
}

/// P12: what conditioning the prior on motion and ambient temperature actually
/// buys. `conditioning_test.dart` asserts these as thresholds; this prints them
/// so the PR body can quote measured numbers rather than a passing test.
void _conditioningTable() {
  print('');
  print('P12 — prior conditioned on driving days + ambient temperature');
  print('seed  arm   median err  p90 err  intervals→truth  reached  accuracy');
  for (final seed in [1, 7, 13, 42, 99]) {
    final r = runConditioningBacktest(seed: seed);
    void row(
      String arm,
      double err,
      double p90,
      double intervals,
      double reached,
      double accuracy,
    ) => print(
      '${seed.toString().padLeft(4)}  ${arm.padRight(4)}  '
      '${_pct(err).padLeft(10)}  ${_pct(p90).padLeft(7)}  '
      '${intervals.toStringAsFixed(0).padLeft(15)}  '
      '${_pct(reached).padLeft(7)}  ${'${accuracy.round()}%'.padLeft(8)}',
    );

    row(
      'flat',
      r.flatMedianError,
      r.flatP90Error,
      r.flatMedianIntervals,
      r.flatConvergedFraction,
      r.flatMedianAccuracy,
    );
    row(
      'cond',
      r.conditionedMedianError,
      r.conditionedP90Error,
      r.conditionedMedianIntervals,
      r.conditionedConvergedFraction,
      r.conditionedMedianAccuracy,
    );
  }
}

String _pct(double v) => '${(v * 100).toStringAsFixed(1)}%';

List<Observation> _synthesise({
  required double truth,
  required double priorRate,
  required int fills,
  required double gapDays,
  required Random rng,
}) {
  final out = <Observation>[logged(DateTime.utc(2026), 1)];
  var t = DateTime.utc(2026);
  for (var i = 0; i < fills; i++) {
    final gap = gapDays * (0.7 + rng.nextDouble() * 0.6);
    final noise = 1 + _gauss(rng) * 0.35 / sqrt(gap);
    t = t.add(
      Duration(microseconds: (gap * Duration.microsecondsPerDay).round()),
    );
    out.add(logged(t, truth * priorRate * gap * max(noise, 0.05)));
  }
  return out;
}

double _gauss(Random rng) =>
    sqrt(-2 * log(1 - rng.nextDouble())) * cos(2 * pi * rng.nextDouble());
