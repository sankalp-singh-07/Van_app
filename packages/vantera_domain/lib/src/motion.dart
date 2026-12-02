/// Was the van driving today, or parked?
///
/// This is the highest-value thing the phone already knows, because it makes
/// three terms visible that the model currently guesses at:
///
///  * **Alternator.** `Conditions.driveHoursPerDay` has a coefficient in P4 and
///    nothing feeding it. A driving day recharges the bank; this measures how
///    much of one there was.
///  * **Autonomy in off-grid days.** "3 days" is meant to mean three days
///    *parked*. Someone who drives every other day currently gets the wrong
///    number.
///  * **Consumption attribution.** Water and grey use differ a lot between a
///    travel day and a settled one. Conditioning the prior on which kind of day
///    it was is what turns that difference from noise into signal — see
///    `observeFrom`'s `priorRateOn`.
///
/// Pure functions over a list of positions. No plugin, no permission, no
/// platform: the app layer decides whether it is allowed to sample at all, and
/// with no samples every function here returns an empty list, which the
/// estimator reads correctly as "no context, use the flat prior".
library;

import 'dart:math';

import 'model_parameters.dart';
// Distance is already solved here for the service finder. Two haversines in one
// package is one haversine too many.
import 'service_finder.dart' show haversineKm;

/// One position fix. Deliberately not a geolocator `Position` — this package
/// has no plugins in it and is not about to grow one.
class PositionSample {
  const PositionSample({
    required this.at,
    required this.latitude,
    required this.longitude,
  });

  final DateTime at;
  final double latitude;
  final double longitude;
}

/// What kind of day it was.
///
/// Two values, not three. Shore power is not inferred here: the log already has
/// a `shorePower` entry type the user can state as fact, and "battery charging
/// without sun" is weak evidence for something the app would then have to be
/// wrong about out loud. See the deferred list in
/// `docs/adr/0010-passive-observation.md`.
enum DayMode { driving, parked }

/// One classified day. This is the unit that gets stored — never the raw
/// samples — which is what makes coarse-by-construction the default rather than
/// a policy someone has to remember.
class DayContext {
  const DayContext({
    required this.day,
    required this.mode,
    required this.driveHours,
    required this.kilometres,
    required this.confidence,
    required this.provenance,
    this.fixes = 0,
  });

  /// The one rule for turning "how far, seen how often" into a classified day.
  ///
  /// Both producers go through here: [classifyDays], which sees a whole
  /// session's fixes at once, and `MotionRepo.observe`, which accumulates a
  /// day one fix at a time across process deaths. Two implementations of this
  /// is how the number on screen ends up disagreeing with the number in the
  /// test.
  factory DayContext.from({
    required DateTime day,
    required double kilometres,
    required int fixes,
    MotionParameters p = const MotionParameters(),
  }) {
    final driving = kilometres >= p.minDrivingKm;
    return DayContext(
      day: day,
      mode: driving ? DayMode.driving : DayMode.parked,
      driveHours: driving
          ? min(kilometres / p.roadSpeedKmh, p.maxDriveHoursPerDay)
          : 0,
      kilometres: kilometres,
      fixes: fixes,
      confidence: _confidenceFor(fixes),
      provenance: fixes == 0
          ? 'no fixes — assumed parked'
          : '$fixes ${fixes == 1 ? 'fix' : 'fixes'} · '
                '${kilometres.round()} km',
    );
  }

  /// UTC midnight of the day this describes.
  final DateTime day;

  final DayMode mode;

  /// Hours the alternator plausibly ran. Zero on a parked day.
  final double driveHours;

  /// Ground distance covered, km.
  final double kilometres;

  /// 0..1. Low on a day we only saw one fix of, or none at all.
  final double confidence;

  /// "4 fixes · 412 km", "no fixes — assumed parked". Carried so the C7
  /// explainer can say why the model thought the alternator ran.
  final String provenance;

  /// Position fixes this day was seen with. Drives [confidence], and is what
  /// `MotionRepo` increments when it folds one more fix into a stored day.
  final int fixes;
}

/// Is a jump between two fixes a journey, or the GPS lying?
///
/// Shared by [classifyDays] and `MotionRepo.observe` for the same reason
/// [DayContext.from] is: one rule, one place.
///
/// **Two bounds, not one.** A speed check alone is only a filter on *short*
/// gaps: stretch the elapsed time far enough and any distance on Earth becomes
/// plausible. A user who parks in Spain, does not open the app for three weeks
/// and then drives 2,000 km home produces a segment at 4 km/h — comfortably
/// under the speed ceiling — and the whole trip lands on the single day they
/// happened to reopen the app. That day is then classified as driving with a
/// full [MotionParameters.maxDriveHoursPerDay] of alternator credit, which is
/// several kWh of charge the battery never received, on the day the number
/// most needs to be right.
///
/// So a segment also has to be *recent*. Beyond [MotionParameters.maxSegmentGap]
/// the two fixes are not the ends of one journey, they are two unrelated
/// sightings of a van, and the distance between them is not attributable to any
/// day. The fix itself is still kept — it is the better guess at where the van
/// is now, and the anchor it becomes makes the next segment good.
bool plausibleSegment(
  double kilometres,
  Duration elapsed, {
  MotionParameters p = const MotionParameters(),
}) {
  if (elapsed > p.maxSegmentGap) return false;
  final hours = elapsed.inMicroseconds / Duration.microsecondsPerHour;
  return hours > 0 && kilometres / hours <= p.maxPlausibleSpeedKmh;
}

/// Tuning. Same rules as [ModelParameters]: sourced, ranged, and the only place
/// each number lives.
class MotionParameters {
  const MotionParameters({
    this.roadSpeedKmh = 65,
    this.maxPlausibleSpeedKmh = 200,
    this.minDrivingKm = 15,
    this.maxDriveHoursPerDay = 8,
    this.settledDays = 2,
    this.coarseDegrees = 0.01,
    this.maxGapDaysFilled = 30,
    this.maxSegmentGap = const Duration(hours: 36),
    this.minDaysForConditions = 3,
    this.minConfidenceForConditions = 0.6,
  });

  /// Average door-to-door speed for a van, including stops. Not a motorway
  /// cruise: the number this feeds is *hours the engine ran*, and a 400 km day
  /// is six-plus hours of that, not four. Range 50–75.
  final double roadSpeedKmh;

  /// How many classified days it takes before the observed drive time is
  /// allowed to replace the default in the number on screen. Below this the
  /// sample is one weekend and a guess.
  final int minDaysForConditions;

  /// How well a day has to have been seen before it counts towards that.
  /// 0.6 is two fixes — enough to distinguish a drive from a parked day.
  final double minConfidenceForConditions;

  /// Above this, the two fixes are a GPS glitch rather than a journey — a
  /// cold start indoors, or a cell-tower fix 30 km wide. The segment's distance
  /// is discarded; the sample itself is kept, because the *next* segment from it
  /// may be perfectly good.
  final double maxPlausibleSpeedKmh;

  /// Below this, the day was a supermarket run and a laundrette, not travel.
  /// Charging for twenty minutes does not change any answer, and calling it a
  /// driving day would move the autonomy number for no reason.
  final double minDrivingKm;

  /// Ceiling on a single day's alternator credit, however far the van went.
  /// Two drivers doing 900 km still only charge one battery bank.
  final double maxDriveHoursPerDay;

  /// Parked days that make a departure worth noticing. Someone who stopped for
  /// one night and moved on has not "left a spot"; someone who stayed three has.
  final int settledDays;

  /// Storage resolution, degrees. 0.01° ≈ 1.1 km — enough to tell one valley
  /// from the next, nowhere near enough to point at a parking spot. This is the
  /// privacy rule expressed as arithmetic; see [coarsen].
  final double coarseDegrees;

  /// How many unobserved days [classifyDays] will fill in as low-confidence
  /// parked before it gives up. A user who did not open the app for four months
  /// does not need 120 fabricated rows.
  final int maxGapDaysFilled;

  /// The longest gap between two fixes that can still be read as one journey.
  ///
  /// 36 hours, not 24: a van driven over a night crosses midnight, and the
  /// natural rhythm of this app is opened-in-the-morning and
  /// opened-in-the-evening, which a 24-hour ceiling would clip on the days it
  /// most wants to measure. Beyond a day and a half the app simply did not see
  /// the journey, and saying so is the honest answer — the estimator reads an
  /// unmeasured day as the flat prior, which is a state it is built for.
  final Duration maxSegmentGap;
}

/// Round a coordinate to [MotionParameters.coarseDegrees]. The only rounding
/// there is, so there is one place to change it and one place to test it.
double coarsen(
  double degrees, [
  MotionParameters p = const MotionParameters(),
]) => (degrees / p.coarseDegrees).roundToDouble() * p.coarseDegrees;

/// Turn position fixes into one classified day per calendar day.
///
/// Days between the first and last fix that contain no fixes at all are emitted
/// as low-confidence parked, because that is what they almost always are — a
/// van that moved would have been seen moving. Days outside that span are not
/// invented.
List<DayContext> classifyDays(
  List<PositionSample> samples, {
  MotionParameters p = const MotionParameters(),
}) {
  if (samples.isEmpty) return const [];

  final sorted = [...samples]..sort((a, b) => a.at.compareTo(b.at));

  final kmByDay = <DateTime, double>{};
  final fixesByDay = <DateTime, int>{};
  for (final s in sorted) {
    fixesByDay.update(utcDay(s.at), (n) => n + 1, ifAbsent: () => 1);
  }

  for (var i = 1; i < sorted.length; i++) {
    final a = sorted[i - 1];
    final b = sorted[i];
    final km = haversineKm(a.latitude, a.longitude, b.latitude, b.longitude);
    // A jump no vehicle could have made is the GPS lying, not a journey.
    if (!plausibleSegment(km, b.at.difference(a.at), p: p)) continue;

    // ponytail: the whole segment lands on the day it ended, rather than being
    // split across midnight. A drive that straddles midnight is rare and the
    // error it causes is one day of alternator credit on the wrong side of a
    // boundary. Split proportionally if the backtest ever cares.
    kmByDay.update(utcDay(b.at), (v) => v + km, ifAbsent: () => km);
  }

  final first = utcDay(sorted.first.at);
  final last = utcDay(sorted.last.at);
  final span = last.difference(first).inDays;

  final out = <DayContext>[];
  for (var i = 0; i <= min(span, p.maxGapDaysFilled); i++) {
    final day = first.add(Duration(days: i));
    out.add(
      DayContext.from(
        day: day,
        kilometres: kmByDay[day] ?? 0,
        fixes: fixesByDay[day] ?? 0,
        p: p,
      ),
    );
  }
  return out;
}

/// The drive-hours the *displayed* number should assume, or null to keep the
/// default.
///
/// `Conditions.driveHoursPerDay` defaults to 0.5, and until now that constant
/// was what every hero number and every seven-day plan ran on — while the
/// phone was separately classifying what the van actually did and feeding it
/// only to the estimator's prior. For a van parked for a fortnight the constant
/// credits about 207 Wh a day of alternator charge that is not happening, and
/// that is the dangerous direction to be wrong in: it tells someone they have
/// more power than they do.
///
/// Three guards, because the failure mode runs the other way. A phone on a
/// ferry, on a train, or in a friend's car produces motion the van never made,
/// and crediting *that* to the alternator would make the number optimistic in
/// exactly the way this function exists to fix:
///
/// * only days seen often enough to mean something
/// ([MotionParameters.minConfidenceForConditions] — two fixes or more),
/// * at least [MotionParameters.minDaysForConditions] of them, and
/// * the **median**, not the mean, so one anomalous day cannot move it. Same
///   reasoning as the estimator's Huber loss, for the same reason.
///
/// Null means "not enough to say", and every caller falls back to the constant.
double? observedDriveHours(
  Iterable<DayContext> days, {
  MotionParameters p = const MotionParameters(),
}) {
  final usable = <double>[
    for (final d in days)
      if (d.confidence >= p.minConfidenceForConditions) d.driveHours,
  ]..sort();

  if (usable.length < p.minDaysForConditions) return null;
  return usable[usable.length ~/ 2];
}

/// One fix says where the van was, not what it did; a day we never saw at all
/// says less again. The estimator uses this as a weight, so an unseen day
/// nudges the prior instead of asserting it.
double _confidenceFor(int fixes) => switch (fixes) {
  0 => 0.2,
  1 => 0.4,
  2 => 0.6,
  _ => 0.9,
};

/// Arriving somewhere, and leaving after a stay.
enum DwellEvent {
  /// First parked day after a drive. Levels are accurate now and the user is
  /// standing still — the cheapest possible moment to ask for a reading.
  arrived,

  /// Driving again after [MotionParameters.settledDays] or more parked. What
  /// was used during the stay is now a closed interval.
  departed,
}

class DwellTransition {
  const DwellTransition({required this.day, required this.event});

  final DateTime day;
  final DwellEvent event;
}

/// The moments worth a one-tap prompt. Nothing else in this file schedules
/// anything — frequency capping and quiet hours are the app layer's problem,
/// because they depend on a clock and a preference this package cannot see.
List<DwellTransition> dwellTransitions(
  List<DayContext> days, {
  MotionParameters p = const MotionParameters(),
}) {
  final out = <DwellTransition>[];
  var parkedRun = 0;

  for (var i = 0; i < days.length; i++) {
    final d = days[i];
    if (d.mode == DayMode.parked) {
      if (i > 0 && days[i - 1].mode == DayMode.driving) {
        out.add(DwellTransition(day: d.day, event: DwellEvent.arrived));
      }
      parkedRun++;
    } else {
      if (parkedRun >= p.settledDays) {
        out.add(DwellTransition(day: d.day, event: DwellEvent.departed));
      }
      parkedRun = 0;
    }
  }
  return out;
}

/// What the P4 model should be run against for one particular day.
///
/// This is the join between the two halves of P12: motion supplies the
/// alternator term, the forecast cache supplies the two terms the model is most
/// wrong about in winter (fridge duty cycle, heater burn). Both are optional and
/// both fall back to the [base] defaults, so a user who denied location and has
/// no forecast gets exactly today's behaviour.
Conditions conditionsForDay({
  DayContext? motion,
  double? ambientC,
  double? peakSunHours,
  Conditions base = const Conditions(),
}) {
  var c = base.copyWith(
    ambientC: ambientC,
    driveHoursPerDay: motion?.driveHours,
  );
  if (peakSunHours != null) c = c.copyWith(peakSunHours: peakSunHours);
  return c;
}

/// UTC midnight of [t]. One definition, because "which day was that" disagreeing
/// between the classifier and the store is the kind of bug that only shows up
/// for users east of Greenwich.
DateTime utcDay(DateTime t) {
  final u = t.toUtc();
  return DateTime.utc(u.year, u.month, u.day);
}
