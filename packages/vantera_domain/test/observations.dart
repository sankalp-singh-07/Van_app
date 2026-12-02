import 'package:vantera_domain/vantera_domain.dart';

/// A fresh-water log entry as the app records one: manual, fully confident,
/// litres.
///
/// `Observation` requires a provenance string by design — there is no
/// zero-argument way to construct one — so the fixtures say what they are
/// rather than the type going soft to make tests shorter.
Observation logged(
  DateTime at,
  double litres, {
  bool isAbsolute = false,
  double confidence = 1,
  ObservationOrigin origin = ObservationOrigin.manual,
}) => Observation(
  resource: 'water',
  kind: isAbsolute ? ObservationKind.absoluteLevel : ObservationKind.delta,
  value: Measure.litres(litres),
  at: at,
  provenance: 'test fixture',
  confidence: confidence,
  origin: origin,
);
