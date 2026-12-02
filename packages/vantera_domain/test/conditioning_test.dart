import 'package:test/test.dart';

import 'conditioned_backtest.dart';

/// P12's ship-or-delete gate.
///
/// The phase says: replay the histories with and without motion/temperature
/// inference, and if the inference does not improve the number, ship the
/// pipeline and delete the inference. This test is that decision, made in code
/// and re-made on every CI run. If conditioning ever stops paying — because the
/// P4 model changed, or the filter did — this goes red and the honest response
/// is to delete `priorRateOn` and its callers, not to loosen the thresholds.
///
/// Measured deltas at the time of writing, five seeds × 100 synthetic vans:
///
///   median factor error      5.0–6.9 %  →  4.2–5.2 %
///   intervals to within 8 %  17–19      →  14–17
///   displayed accuracy       62–63 %    →  73–75 %
void main() {
  // More than one seed, because a single one is an anecdote. Each is a fresh
  // population of 100 vans.
  for (final seed in [1, 7, 13, 42, 99]) {
    group('seed $seed', () {
      final r = runConditioningBacktest(seed: seed);

      test('conditioning lands the learned factor closer to the truth', () {
        expect(r.conditionedMedianError, lessThan(r.flatMedianError));
        expect(r.conditionedP90Error, lessThan(r.flatP90Error));
      });

      test('conditioning converges on the truth sooner', () {
        // At least one whole interval — roughly four days of a user's life —
        // and never fewer vans getting there at all.
        expect(
          r.conditionedMedianIntervals,
          lessThanOrEqualTo(r.flatMedianIntervals - 1),
        );
        expect(
          r.conditionedConvergedFraction,
          greaterThanOrEqualTo(r.flatConvergedFraction),
        );
      });

      test('the accuracy percentage on screen goes up, by a lot', () {
        // The most consistent effect, and the one a user can see: MAPE is a
        // residual measure, so removing explainable variance from the residual
        // shows up here first. Observed +11 to +12 points; asserted at +8 so a
        // small model change does not fail the build for nothing.
        expect(
          r.conditionedMedianAccuracy,
          greaterThanOrEqualTo(r.flatMedianAccuracy + 8),
        );
      });
    });
  }
}
