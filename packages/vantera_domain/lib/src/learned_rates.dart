/// What the estimator has learned, and when that is worth saying out loud.
///
/// Split from `consumption_estimator.dart`, which is the Bayesian update
/// itself. These are the things built *on top* of a learned rate: the D4 shift
/// card's trigger, the tuning constants, and the per-resource lookup the model
/// reads. Re-exported from there, so the split changes no import anywhere.
library;

import 'consumption_estimator.dart';
import 'model_parameters.dart';

class RateShift {
  const RateShift({
    required this.resource,
    required this.priorRatePerDay,
    required this.learnedRatePerDay,
    required this.priorDays,
    required this.learnedDays,
  });

  final String resource;
  final double priorRatePerDay;
  final double learnedRatePerDay;
  final double priorDays;
  final double learnedDays;

  /// Signed: positive means the van got *more* autonomous than we assumed.
  double get daysGained => learnedDays - priorDays;
}

/// Is this shift worth interrupting someone for?
///
/// Two gates, both required: the estimate must be off the prior (nothing to
/// announce while still `estimated`), and the change must be material in the
/// unit the user actually reads — days, not litres.
RateShift? detectShift({
  required String resource,
  required ResourceEstimate estimate,
  required double priorRatePerDay,
  required double capacity,
  EstimatorParameters p = const EstimatorParameters(),
}) {
  if (estimate.confidence == Confidence.estimated) return null;
  if (priorRatePerDay <= 0 || capacity <= 0) return null;

  final learnedRate = priorRatePerDay * estimate.factor;
  if (learnedRate <= 0) return null;

  final shift = RateShift(
    resource: resource,
    priorRatePerDay: priorRatePerDay,
    learnedRatePerDay: learnedRate,
    priorDays: capacity / priorRatePerDay,
    learnedDays: capacity / learnedRate,
  );
  return shift.daysGained.abs() >= p.shiftDaysThreshold ? shift : null;
}

/// Tuning for the estimator. Same rules as [ModelParameters]: sourced, ranged,
/// and the only place a number lives.
class EstimatorParameters {
  const EstimatorParameters({
    this.dailyVariationCv = 0.35,
    this.measurementCv = 0.10,
    this.driftVariancePerDay = 0.0002,
    this.huberK = 1.5,
    this.minIntervalDays = 0.25,
    this.minObservationsToLearn = 2,
    this.minObservationsToConverge = 4,
    this.convergedSd = 0.10,
    this.minObservationsForAccuracy = 3,
    this.accuracyWindow = 8,
    this.shiftDaysThreshold = 1.0,
  });

  /// Day-to-day coefficient of variation in real consumption. A week with
  /// friends, a rest day, a long drive. Divided by interval length, because a
  /// 6-day interval averages six of these out. Range 0.25–0.5.
  final double dailyVariationCv;

  /// Error in the measurement itself: a "full" tank that was not quite full, a
  /// gauge read at an angle, a partial fill logged as a full one. Range
  /// 0.05–0.20.
  final double measurementCv;

  /// Process noise. Lets the estimate track a genuine change in habits, and
  /// sets the floor on how certain the model is ever allowed to become —
  /// without it, the filter would eventually claim 99 % confidence in a number
  /// derived from a dozen fills. At 0.0002/day the steady-state 1-sigma is
  /// ~7 %, which is the honest ceiling on this design.
  final double driftVariancePerDay;

  /// Huber threshold in standard deviations. Beyond it, an observation's
  /// influence is capped rather than dropped — a guest week is real data, just
  /// not representative. 1.5 is the conventional choice for ~95 % efficiency
  /// against a Gaussian.
  final double huberK;

  /// Intervals shorter than this are corrections, not measurements.
  final double minIntervalDays;

  /// Intervals before the app stops calling the number an estimate.
  final int minObservationsToLearn;

  /// Intervals before "measured" is even possible, regardless of variance.
  /// Guards against a run of suspiciously agreeing observations.
  final int minObservationsToConverge;

  /// 1-sigma on the correction factor at which the rate counts as measured.
  final double convergedSd;

  /// Predictions needed before an accuracy percentage may be displayed.
  final int minObservationsForAccuracy;

  /// Trailing predictions the accuracy percentage averages over.
  final int accuracyWindow;

  /// Days of change that make a shift worth telling the user about.
  final double shiftDaysThreshold;
}

/// The learned corrections for every resource, ready to hand to
/// `computeAutonomy`. Absent keys mean "no data, use the prior".
class LearnedRates {
  const LearnedRates(this.byResource);

  const LearnedRates.none() : byResource = const {};

  /// Keyed by `Resource.key`: water | grey | power | propane.
  final Map<String, ResourceEstimate> byResource;

  double factorFor(String key) => byResource[key]?.factor ?? 1.0;

  Confidence confidenceFor(String key) =>
      byResource[key]?.confidence ?? Confidence.estimated;

  double? accuracyFor(String key) => byResource[key]?.accuracy;

  /// How many more logged intervals [key] needs before it *could* be measured,
  /// or null once it already is.
  ///
  /// Exists to make the calibration visible while it happens. The mechanics
  /// were already there and entirely invisible: rings render dashed until a
  /// rate is measured and solid afterwards (State Rule 2, ADR 0009), and the
  /// uncertainty band narrows with every fill — but nothing ever told anyone
  /// that this was a progress bar with a finish line. On a seven-day trial
  /// that is the difference between an app you open on day four and one you do
  /// not.
  ///
  /// **A floor, not a promise, and the copy has to say so.** Reaching
  /// [EstimatorParameters.minObservationsToConverge] makes "measured" possible;
  /// it does not make it certain, because the variance condition has to be met
  /// too and a van whose use genuinely varies will take longer. Wording this as
  /// "two more fills and it's measured" would be the app inventing a certainty
  /// the estimator does not have.
  ///
  /// Counts intervals rather than entries, which is why an untouched resource
  /// needs the full count: the first log establishes a level, and it takes a
  /// second to make an interval out of it.
  int? fillsUntilMeasured(String key) {
    final est = byResource[key];
    if (est != null && est.confidence == Confidence.measured) return null;

    final need =
        est?.p.minObservationsToConverge ??
        const EstimatorParameters().minObservationsToConverge;
    final have = est?.n ?? 0;
    return have >= need ? null : need - have;
  }
}

/// Prior sigma per resource key, so a caller can build a
/// [ResourceEstimate.prior] without reaching into [ModelParameters] by hand.
double priorSigmaFor(String key, [ModelParameters p = kModelParameters]) =>
    switch (key) {
      'water' => p.waterSigma,
      'grey' => p.greySigma,
      'power' => p.powerSigma,
      _ => p.propaneSigma,
    };
