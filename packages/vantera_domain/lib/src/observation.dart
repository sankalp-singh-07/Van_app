/// The one type the estimator eats.
///
/// Manual logs (P10), on-device inferences (P12) and — if the trigger
/// conditions in `docs/adr/0011-defer-ble-sensors.md` are ever met — BLE
/// readings (P12b) are three *sources* of the same thing. Keeping them one type
/// is what stops the estimator from growing a branch per source, and it is what
/// makes precedence and confidence weighting a property of the filter rather
/// than of whoever happened to call it.
///
/// [provenance] is required and non-nullable on purpose. The preamble's rule is
/// "never invent a number"; the structural version of that rule is that a value
/// with nothing to say about where it came from cannot be constructed, so it
/// cannot enter the model, so C7 and F2 can always name the source of every
/// term they show.
library;

import 'measure.dart';

/// What the number means. Two cases, because these are the two the estimator
/// can form an interval from — a level that dropped, or a change that was
/// logged. Context (a driving day, an ambient temperature) is not an
/// observation of a *resource*; it is a property of a day, and it lives in
/// `DayContext`.
enum ObservationKind {
  /// A measured level, always >= 0. "The tank reads 60 L."
  absoluteLevel,

  /// A signed change. Fill positive, dump negative.
  delta,
}

/// Who produced it. Drives nothing in the arithmetic — [Observation.confidence]
/// does that — but it is what the UI says out loud, and what an audit filters
/// on.
enum ObservationOrigin { manual, inferred, sensor }

class Observation {
  Observation({
    required this.resource,
    required this.kind,
    required this.value,
    required this.at,
    required this.provenance,
    this.origin = ObservationOrigin.manual,
    this.confidence = 1,
    this.latitude,
    this.longitude,
  }) : assert(
         provenance.trim().isNotEmpty,
         'an observation with no traceable provenance may not enter the model',
       ),
       assert(
         confidence > 0 && confidence <= 1,
         'confidence is a weight in (0, 1]; zero would divide by zero in the '
         'observation-noise term, and >1 would claim to beat the measurement',
       );

  /// `Resource.key`: water | grey | power | propane.
  final String resource;

  final ObservationKind kind;

  /// The quantity, carrying its unit — see [Measure]. The estimator reads
  /// [Measure.canonical], so a caller cannot accidentally teach the model in
  /// gallons.
  final Measure value;

  final DateTime at;

  /// Human-readable, surfaced in C7 and F2. "You logged this", "inferred from a
  /// 412 km driving day", "Victron SmartShunt".
  final String provenance;

  final ObservationOrigin origin;

  /// How much this observation should move the estimate, 0..1. Folded into the
  /// filter's observation noise, so a half-confident reading is worth a quarter
  /// of a certain one rather than being dropped or trusted outright.
  final double confidence;

  /// Coarse position, ~1 km, or null. **Never leaves the device** — see
  /// `LogRepo.add`, whose outbox payload deliberately omits it, and the CI grep
  /// that keeps it that way.
  final double? latitude;
  final double? longitude;

  bool get isAbsolute => kind == ObservationKind.absoluteLevel;

  /// The number the model does arithmetic on: litres, kilograms or watt-hours.
  double get amount => value.canonical;
}

/// The seam a sensor adapter implements. **v1.**
///
/// A function, not an interface: there is exactly one thing an observation
/// source has to be able to do, and a class with one method is that function
/// with extra steps. A BLE adapter added under P12b supplies one of these and
/// touches nothing else — the estimator's input type does not change, so
/// neither does the estimator.
///
/// Contract: emits observations as they arrive, never throws onto the stream
/// (a source that cannot read is a source that emits nothing), and every
/// emission carries a `provenance` naming the device.
typedef ObservationSource = Stream<Observation> Function();
