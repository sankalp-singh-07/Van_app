/// What the autonomy model produces: one resource, and the set of them.
///
/// Split from `autonomy.dart` because these are the model's *vocabulary* and
/// the rest of that file is its arithmetic. Everything here is a value type —
/// no formula, no parameter, nothing that can be wrong about a van.
library;

import 'dart:math';

import 'consumption_estimator.dart';

part 'resource_parts.dart';

/// One of the four things that can run out.
///
/// Deliberately carries no colour. Colour is a presentation concern and
/// pulling `dart:ui` in for it is what used to tie this whole model to
/// Flutter; the UI maps [key] to a colour instead.
class Resource {
  const Resource({
    required this.key,
    required this.label,
    required this.tag,
    required this.days,
    required this.daysLow,
    required this.daysHigh,
    required this.cap,
    required this.rate,
    required this.ratePerDay,
    required this.breakdown,
    this.confidence = Confidence.estimated,
    this.accuracy,
  });

  /// Not a limiting resource: no tank fitted, or generation covers use.
  /// [days] is null rather than a sentinel like 99 — pretending a van with no
  /// grey tank runs dry in 99 days is a lie the binding-constraint logic then
  /// has to work around.
  const Resource.unbounded({
    required this.key,
    required this.label,
    required this.tag,
    required this.cap,
    required this.rate,
    required this.ratePerDay,
    required this.breakdown,
    this.confidence = Confidence.estimated,
    this.accuracy,
  }) : days = null,
       daysLow = null,
       daysHigh = null;

  /// water | grey | power | propane
  final String key;
  final String label;
  final String tag;
  final String cap;
  final String rate;

  /// [rate] as a number, in the resource's own unit per day. This is what the
  /// estimator grades its predictions against, so it must be the same value
  /// the string was rendered from.
  final double ratePerDay;

  /// Point estimate, days. Null means this resource cannot run out.
  final double? days;

  /// Uncertainty band. Same nullability as [days].
  final double? daysLow;
  final double? daysHigh;

  /// The rate's component terms, in the resource's own unit per day. This is
  /// the "show your work" payload — every term here is a named parameter times
  /// a documented formula.
  final Map<String, double> breakdown;

  /// Whether [rate] is the P4 prior or something this van's own logs taught us.
  /// Drives the dashed-vs-solid gauge and the "est." prefix.
  final Confidence confidence;

  /// `100 × (1 − MAPE)` over the trailing window, or null when there is not yet
  /// enough logged data to compute one. Null must render as *nothing* — an
  /// accuracy figure the app cannot reproduce from stored data is a lie.
  final double? accuracy;

  bool get bounded => days != null;

  /// Fraction of the 7-day ring this resource fills.
  double get ringFraction => days == null ? 1 : min(days! / 7, 1);

  /// "≈ 3.8 days", or the honest version when nothing runs out.
  String get daysLabel =>
      days == null ? 'not limiting' : '≈ ${(days! * 10).round() / 10} days';
}

class Autonomy {
  const Autonomy({
    required this.res,
    required this.binding,
    required this.contenders,
    required this.totalHours,
    required this.usableWh,
  });

  final List<Resource> res;

  /// The point-estimate binding constraint. Ties break by the fixed order of
  /// [res] so the same input always yields the same answer.
  final Resource binding;

  /// Every resource whose band overlaps [binding]'s — including [binding].
  /// More than one means the arithmetic cannot honestly single one out, and
  /// the UI must say "power or grey", not pick.
  final List<Resource> contenders;

  final int totalHours;
  final int usableWh;

  Resource byKey(String k) => res.firstWhere((r) => r.key == k);

  /// Hero number stays a point estimate; the band is what makes the
  /// "estimated" vs "measured" language honest.
  ///
  /// **Nullable, because [binding] can genuinely be unbounded.** The old
  /// version force-unwrapped on the reasoning that water is always bounded
  /// because `people >= 1` — but `freshUse` is multiplied by the learned
  /// factor, and a van whose logs teach a rate of ~0 (one absolute reading and
  /// no deltas) makes water unbounded too. With all four unbounded `binding`
  /// falls back to `res.first` and every one of these threw.
  ///
  /// [kUnboundedDays] is what the UI shows instead: the same fortnight
  /// [totalHours] already falls back to, so the two cannot disagree.
  double? get days => binding.days;
  double? get daysLow => binding.daysLow;
  double? get daysHigh => binding.daysHigh;

  /// What "nothing runs out" is worth on a screen that has to draw something.
  /// Two weeks, matching [totalHours]'s own fallback.
  static const kUnboundedDays = 14.0;

  /// [days], or [kUnboundedDays] when nothing is limiting. For the callers
  /// that must render a figure and have no better answer.
  double get daysOrUnbounded => binding.days ?? kUnboundedDays;

  /// Two or more constraints within the uncertainty band.
  bool get isCloseCall => contenders.length > 1;

  /// The hero number is only as trustworthy as the constraint behind it.
  Confidence get confidence => binding.confidence;

  /// **The verdict as data, not as English.**
  ///
  /// The sentence under the hero number is the single most-read line in the
  /// product — it is on the reveal, the dashboard and the paywall — and it was
  /// the one piece of copy the ARB could not reach, because it is derived from
  /// the model and the model has no `BuildContext`. This is the same split
  /// `Confidence` already uses: the domain decides *which* sentence is true,
  /// the app decides what words it is made of (see `verdictText`).
  ///
  /// [verdict] below is still here and still English — a widget renderer and a
  /// Siri response have no localisations to hand — but nothing on a screen
  /// reads it any more.
  VerdictFacts get verdictFacts {
    if (isCloseCall) {
      return (
        kind: VerdictKind.closeCall,
        contenderKeys: [for (final r in contenders) r.key],
        headroomDays: null,
      );
    }
    switch (binding.key) {
      case 'grey':
        return const (
          kind: VerdictKind.grey,
          contenderKeys: <String>[],
          headroomDays: null,
        );
      case 'water':
        return const (
          kind: VerdictKind.water,
          contenderKeys: <String>[],
          headroomDays: null,
        );
      case 'power':
        final grey = byKey('grey').days;
        final power = binding.days;
        // Either being unbounded means there is no headroom figure to quote,
        // and a subtraction against a missing number is how a confident wrong
        // sentence gets onto the screen.
        return (
          kind: grey == null || power == null
              ? VerdictKind.powerNoHeadroom
              : VerdictKind.power,
          contenderKeys: const <String>[],
          headroomDays: grey == null || power == null
              ? null
              : (grey - power).round(),
        );
      default:
        return const (
          kind: VerdictKind.propane,
          contenderKeys: <String>[],
          headroomDays: null,
        );
    }
  }

  /// The constraint that binds once [binding] is lifted — the runner-up
  /// resource, by point-estimate days.
  ///
  /// Null when there is no honest "behind it": a close call cannot single one
  /// out (the UI must say "power or grey", not pick), and an unbounded binding
  /// means nothing is waiting behind the wall. Callers must additionally check
  /// that lifting the wall actually moves the number — a runner-up tied with
  /// [binding] is the same date said twice.
  Resource? get nextConstraint {
    if (isCloseCall || binding.days == null) return null;
    Resource? best;
    for (final r in res) {
      if (r.key == binding.key || r.days == null) continue;
      if (best == null || r.days! < best.days!) best = r;
    }
    return best;
  }
}

/// Which verdict sentence is true for this van. See [Autonomy.verdictFacts].
enum VerdictKind {
  /// Two or more constraints inside the uncertainty band.
  closeCall,
  grey,
  water,

  /// Power binds, and there is a grey-tank headroom figure worth quoting.
  power,

  /// Power binds, but grey or power is unbounded so there is no headroom to
  /// subtract. A separate kind rather than a null check at the render site,
  /// because it is a different sentence rather than the same one with a hole.
  powerNoHeadroom,
  propane,
}

/// The verdict, reduced to the facts a sentence needs.
typedef VerdictFacts = ({
  VerdictKind kind,

  /// Every contending resource key, in [Autonomy.res] order.
  /// Empty for every kind but [VerdictKind.closeCall].
  List<String> contenderKeys,

  /// Whole days of grey-tank headroom. Non-null only for [VerdictKind.power].
  int? headroomDays,
});

/// Days a tank of [capacity] lasts at [ratePerDay], or null when the rate is
/// zero or negative — nothing is being consumed, so nothing runs out. This is
/// the only place a division happens, which is the only reason there is no
/// division-by-zero anywhere else.
