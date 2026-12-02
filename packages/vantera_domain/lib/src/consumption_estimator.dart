/// Learning what *this* van actually uses, from its own logs, on this device.
///
/// The thing being learned is a **scalar correction on the P4 prior**, not an
/// absolute rate. That choice does most of the work in this file:
///
///  * Context comes for free. The prior already knows that a −8 °C night burns
///    more propane than a 20 °C one, so a correction factor learned in January
///    still applies in August. Learning an absolute rate would relearn the
///    weather every season.
///  * It is auditable. "You use 1.18× what we assumed" is one number a user can
///    argue with, and it is what screen C7 shows its work from.
///  * It degrades safely. With no logs the factor is exactly 1 and the app
///    shows the P4 prior — there is no separate cold-start code path.
///
/// The filter is a scalar Kalman filter on the log of that factor: log-space so
/// the factor cannot go negative and so ±20 % is symmetric, Kalman so the
/// variance is tracked honestly and can drive the estimated → learning →
/// measured transition instead of a hand-tuned log count.
///
/// See `docs/adr/0005-learned-consumption.md`.
library;

import 'dart:math';

import 'observation.dart';

// Everything built on top of a learned rate. Imported because this file uses
// `EstimatorParameters`, and re-exported so this stays the one import for the
// estimator and its results — an `export` alone does not bring a name into
// the exporting library's own scope.
import 'learned_rates.dart';

export 'learned_rates.dart';

/// How much the app trusts its own number for one resource.
enum Confidence {
  /// Prior only. Dashed gauge, "est." prefix, no accuracy percentage.
  estimated,

  /// Enough logs to have moved off the prior, not enough to stop hedging.
  learning,

  /// The rate estimate has converged. Solid gauge, no hedging.
  measured,
}

/// One usable consumption interval, derived from the log by [observeFrom].
class Consumption {
  const Consumption({
    required this.at,
    required this.days,
    required this.amount,
    required this.priorRatePerDay,
    this.confidence = 1,
    this.provenance = 'logged',
  });

  /// When the interval ended (the fill/dump that closed it).
  final DateTime at;

  /// Length of the interval, days. Always > 0.
  final double days;

  /// Consumed over the interval, in the resource's own unit.
  final double amount;

  /// What the P4 model predicted for this interval's conditions, per day —
  /// averaged over the days the interval actually spans. This is where ambient
  /// temperature and driving days enter: an interval containing two travel days
  /// carries a different prior from one spent parked, so the ratio the filter
  /// learns from is a comparison against what *should* have happened, not
  /// against an average week.
  final double priorRatePerDay;

  /// How much this interval is allowed to move the estimate, 0..1. The lesser
  /// of the two observations that bound it — an interval is only as trustworthy
  /// as its shakier end.
  final double confidence;

  /// Carried through from the observations, for C7 and F2.
  final String provenance;

  /// Observed ÷ predicted. 1.0 means the prior was right.
  double get ratio => amount / (priorRatePerDay * days);
}

/// The learned state for one resource. Immutable; [update] returns a new one,
/// so a replay is just a fold and the backtest harness is three lines.
class ResourceEstimate {
  const ResourceEstimate({
    required this.logMean,
    required this.logVariance,
    required this.n,
    required this.lastAt,
    required this.absoluteErrors,
    required this.p,
  });

  /// A van we know nothing about: the prior is exactly right, with the prior's
  /// own spread as the uncertainty.
  factory ResourceEstimate.prior(double sigma, {EstimatorParameters? p}) =>
      ResourceEstimate(
        logMean: 0,
        logVariance: sigma * sigma,
        n: 0,
        lastAt: null,
        absoluteErrors: const [],
        p: p ?? const EstimatorParameters(),
      );

  /// Mean of ln(actual ÷ predicted).
  final double logMean;

  /// Variance of that mean. Drives [confidence] and the displayed band.
  final double logVariance;

  /// Observations folded in — intervals, not log rows.
  final int n;

  /// End of the most recent interval, for the process-noise step.
  final DateTime? lastAt;

  /// One-step-ahead absolute percentage errors, newest last. Bounded to the
  /// accuracy window; this is the *only* thing [accuracy] is computed from.
  final List<double> absoluteErrors;

  final EstimatorParameters p;

  /// The multiplier to apply to the P4 prior rate. 1.0 with no data.
  double get factor => exp(logMean);

  /// 1-sigma relative uncertainty on [factor].
  double get relativeSd => sqrt(logVariance);

  Confidence get confidence {
    if (n < p.minObservationsToLearn) return Confidence.estimated;
    if (n >= p.minObservationsToConverge && relativeSd <= p.convergedSd) {
      return Confidence.measured;
    }
    return Confidence.learning;
  }

  /// "The model is 84 % accurate."
  ///
  /// Defined precisely: `100 × (1 − MAPE)`, where MAPE is the mean absolute
  /// percentage error of **one-step-ahead predictions of interval
  /// consumption** — for each interval, what the estimator (as it stood
  /// *before* seeing that interval) predicted would be used, against what
  /// actually was — over the trailing [EstimatorParameters.accuracyWindow]
  /// intervals.
  ///
  /// Null until there are enough predictions to average. Never display a
  /// number that is not here; there is no fallback and no default.
  double? get accuracy {
    if (absoluteErrors.length < p.minObservationsForAccuracy) return null;
    final mape = absoluteErrors.reduce((a, b) => a + b) / absoluteErrors.length;
    return ((1 - mape) * 100).clamp(0.0, 99.0);
  }

  /// Fold one interval in.
  ResourceEstimate update(Consumption c) {
    // An unusable interval is not an outlier — there is nothing to learn from
    // it, so it must not advance `n` either, or it would buy confidence the
    // model has not earned. `ratio > 0` is the one that catches an infinite
    // interval: it makes the ratio zero, and ln(0) would take the estimate
    // with it.
    if (!c.days.isFinite ||
        !(c.days > 0) ||
        !(c.amount > 0) ||
        !(c.priorRatePerDay > 0) ||
        !c.ratio.isFinite ||
        !(c.ratio > 0)) {
      return this;
    }

    // ---- predict: uncertainty grows with elapsed time -----------------------
    final elapsed = lastAt == null
        ? 0.0
        : c.at.difference(lastAt!).inMicroseconds / Duration.microsecondsPerDay;
    final prior = logVariance + p.driftVariancePerDay * max(elapsed, 0);

    // ---- the prediction we are about to be graded on ------------------------
    final predicted = factor * c.priorRatePerDay * c.days;
    final apeRaw = (c.amount - predicted).abs() / c.amount;
    final ape = min(apeRaw, 1.0);

    // ---- observation noise --------------------------------------------------
    // Day-to-day variation averages out over a longer interval; gauge-reading
    // and partial-fill error does not.
    //
    // Confidence lands here, and only here. That is the point of the
    // `Observation` type: a half-confident inference is worth a quarter of a
    // certain reading — 1/conf² on the variance — rather than being dropped
    // (which throws away real evidence) or trusted outright (which is how an
    // inference poisons a model). A source's weight is a property of the
    // filter, so adding a source changes no arithmetic.
    final conf = c.confidence.clamp(0.05, 1.0);
    final obsVar =
        (p.dailyVariationCv * p.dailyVariationCv / c.days +
            p.measurementCv * p.measurementCv) /
        (conf * conf);

    // ---- robust update ------------------------------------------------------
    // Huber: a guest week or a laundry day still moves the estimate, but by a
    // bounded amount, so one anomaly cannot poison the model.
    final innovation = log(c.ratio) - logMean;
    final z = innovation.abs() / sqrt(prior + obsVar);
    final weight = z <= p.huberK ? 1.0 : p.huberK / z;
    final r = obsVar / weight;

    final k = prior / (prior + r);
    final errors = [...absoluteErrors, ape];

    return ResourceEstimate(
      logMean: logMean + k * innovation,
      logVariance: (1 - k) * prior,
      n: n + 1,
      lastAt: c.at,
      absoluteErrors: errors.length > p.accuracyWindow
          ? errors.sublist(errors.length - p.accuracyWindow)
          : errors,
      p: p,
    );
  }

  ResourceEstimate updateAll(Iterable<Consumption> cs) =>
      cs.fold(this, (e, c) => e.update(c));
}

/// Turn a resource's raw log into usable consumption intervals.
///
/// The rule: **a fill measures the consumption since the previous fill.** You
/// top up to full, so the litres that went in are the litres that came out. A
/// dump measures generation the same way. Two consecutive absolute readings
/// measure the drop between them directly.
///
/// [now] rejects entries from the future — a device with a wrong clock, or a
/// user typing 2027 into a date field, must not be able to invent a 300-day
/// interval and destroy the estimate.
///
/// [priorRateOn] is P12's entire payoff. Given a UTC midnight it returns what
/// the P4 model predicts for *that* day — conditioned on whether the van drove,
/// and on the ambient temperature the forecast cache has for it — or null where
/// nothing is known. Each interval's prior is then the mean over the days it
/// spans, instead of one flat number for every season and every kind of day.
/// Omit it and the behaviour is exactly what it was before P12.
List<Consumption> observeFrom(
  List<Observation> points, {
  required double defaultPriorRatePerDay,
  required DateTime now,
  double? Function(DateTime day)? priorRateOn,
  EstimatorParameters p = const EstimatorParameters(),
}) {
  final sorted = points.where((e) => !e.at.isAfter(now)).toList()
    ..sort((a, b) => a.at.compareTo(b.at));

  // Entries closer together than the floor are *one* event: a fill logged in
  // three taps, or 500 taps of a stuck button, is one fill. Collapsing them
  // before forming intervals is what stops log spam from teaching the model
  // that this van drinks a litre every six hours.
  final events = <_Event>[];
  for (final e in sorted) {
    final open = events.isEmpty ? null : events.last;
    final withinCluster =
        open != null &&
        e.at.difference(open.startedAt).inMicroseconds /
                Duration.microsecondsPerDay <
            p.minIntervalDays;

    if (withinCluster) {
      open.at = e.at;
      if (e.isAbsolute) {
        open.absolute = e.amount; // last reading wins
      } else {
        open.delta += e.amount.abs();
      }
      // A cluster is one event, and it is only as good as its weakest tap.
      open.confidence = min(open.confidence, e.confidence);
    } else {
      events.add(
        _Event(
          startedAt: e.at,
          at: e.at,
          delta: e.isAbsolute ? 0 : e.amount.abs(),
          absolute: e.isAbsolute ? e.amount : null,
          confidence: e.confidence,
          provenance: e.provenance,
        ),
      );
    }
  }

  final out = <Consumption>[];
  for (var i = 1; i < events.length; i++) {
    final prev = events[i - 1];
    final e = events[i];

    // A fill measures what was used since the last one. An absolute reading
    // measures the drop from the previous absolute reading — and only a drop:
    // a level that went *up* is a fill, and the fill event already counted it.
    final magnitude = e.absolute != null
        ? (prev.absolute == null ? 0.0 : prev.absolute! - e.absolute!)
        : e.delta;
    if (magnitude <= 0) continue;

    final days =
        e.at.difference(prev.at).inMicroseconds / Duration.microsecondsPerDay;
    // Clustering is bounded by the cluster's *start*, so two clusters can
    // still end moments apart. An interval that short says nothing about a
    // daily rate.
    if (days < p.minIntervalDays) continue;

    out.add(
      Consumption(
        at: e.at,
        days: days,
        amount: magnitude,
        priorRatePerDay: _priorOver(
          prev.at,
          e.at,
          defaultPriorRatePerDay,
          priorRateOn,
        ),
        confidence: min(prev.confidence, e.confidence),
        provenance: e.provenance,
      ),
    );
  }
  return out;
}

/// Mean of the per-day prior over `[from, to]`, or [fallback] where nothing is
/// known about a day.
///
/// ponytail: whole days, equally weighted, including the partial ones at each
/// end. The error is bounded by one day's difference between two adjacent
/// conditions, against intervals that are days long by construction
/// (`minIntervalDays`). Weight by hours if the backtest ever shows it matters.
double _priorOver(
  DateTime from,
  DateTime to,
  double fallback,
  double? Function(DateTime)? priorRateOn,
) {
  if (priorRateOn == null) return fallback;

  final last = DateTime.utc(to.toUtc().year, to.toUtc().month, to.toUtc().day);
  var day = DateTime.utc(
    from.toUtc().year,
    from.toUtc().month,
    from.toUtc().day,
  );

  var sum = 0.0;
  var n = 0;
  // A year of days is already far past the point where a single interval says
  // anything; the bound is here so a corrupt timestamp cannot spin.
  while (!day.isAfter(last) && n < 366) {
    sum += priorRateOn(day) ?? fallback;
    n++;
    day = day.add(const Duration(days: 1));
  }
  return n == 0 ? fallback : sum / n;
}

class _Event {
  _Event({
    required this.startedAt,
    required this.at,
    required this.delta,
    required this.absolute,
    required this.confidence,
    required this.provenance,
  });

  final DateTime startedAt;
  DateTime at;
  double delta;
  double? absolute;
  double confidence;
  final String provenance;
}

/// Emitted when learning has moved the number enough that the user should be
/// told — the D4 retention card's trigger. P18 turns this into UI.
