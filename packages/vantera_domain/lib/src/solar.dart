/// Sunlight, as physics rather than as a vibe.
///
/// Two jobs, one geometry:
///
///  * **Forecast → array yield.** A provider gives us broadband horizontal
///    irradiation for a day. The array is a plane with a tilt and a bearing, so
///    what reaches it is not what reaches the ground — [planeOfArrayWhM2] does
///    the transposition, and [peakSunHours] hands P4 the one number it asks for.
///  * **Climatology.** The third rung of the degradation ladder is "what a day
///    at this latitude, at this time of year, is usually worth". That is the
///    same geometry with the atmosphere replaced by a single clearness index —
///    see [climatologyDay].
///
/// Every formula here is the standard textbook one (Duffie & Beckman, *Solar
/// Engineering of Thermal Processes*, ch. 1–2), cited at the point of use. Same
/// rule as `model_parameters.dart`: no unattributed number.
library;

import 'dart:math';

/// Solar constant, W/m². WMO/CODATA value, 1361 ± 1.
const solarConstantWM2 = 1361.0;

/// Watt-hours per m² in one peak sun hour. Definitional: a "peak sun hour" is
/// an hour at the 1000 W/m² standard test condition, which is why specific
/// yield in Wh per watt of array is numerically peak sun hours × derate.
const whPerPeakSunHour = 1000.0;

double _rad(double deg) => deg * pi / 180;

/// Day of the year, 1–366. The only place a `DateTime` becomes an angle.
int dayOfYear(DateTime d) {
  final u = d.toUtc();
  return u.difference(DateTime.utc(u.year)).inDays + 1;
}

/// Solar declination, radians. Cooper (1969) — good to ±0.5°, which is far
/// inside the error on a cloud forecast.
double declination(int doy) => _rad(23.45) * sin(2 * pi * (284 + doy) / 365);

/// Sunset hour angle, radians. Zero inside the polar night, π inside the
/// midnight sun — both real states for a van in Norway in January, and both
/// wrong-by-NaN if the `acos` argument is not clamped.
double sunsetHourAngle(double latitude, double decl) =>
    acos((-tan(_rad(latitude)) * tan(decl)).clamp(-1.0, 1.0));

/// Daily extraterrestrial irradiation on a horizontal surface, Wh/m².
///
/// The ceiling on any day, anywhere: what would arrive with no atmosphere at
/// all. Every irradiance number below is a fraction of this one, which is what
/// makes the clearness index a dimensionless sanity check rather than a fudge.
double extraterrestrialWhM2(double latitude, int doy) {
  final d = declination(doy);
  final ws = sunsetHourAngle(latitude, d);
  final phi = _rad(latitude);
  // Earth–sun distance correction, ±3.3 % over the year.
  final eccentricity = 1 + 0.033 * cos(2 * pi * doy / 365);
  return (24 / pi) *
      solarConstantWM2 *
      eccentricity *
      max(0.0, ws * sin(phi) * sin(d) + cos(phi) * cos(d) * sin(ws));
}

/// Fraction of daily global irradiation that arrives as diffuse sky radiation,
/// given the daily clearness index. Erbs et al. (1982), the daily correlation.
///
/// This is why the API request asks for one number and not three: the diffuse
/// split is recoverable from the global total and the geometry, and a provider
/// field we do not have to depend on is a provider field that cannot break us.
double diffuseFraction(double clearnessIndex) {
  final kt = clearnessIndex.clamp(0.0, 1.0);
  if (kt <= 0.22) return 1 - 0.09 * kt;
  if (kt <= 0.80) {
    return 0.9511 -
        0.1604 * kt +
        4.388 * kt * kt -
        16.638 * kt * kt * kt +
        12.336 * kt * kt * kt * kt;
  }
  // Above 0.80 the correlation flattens; a perfectly clear day still has ~16 %
  // diffuse because the sky is not black.
  return 0.165;
}

/// How the panels are mounted.
///
/// The default is the case that needs no transposition at all: flat on the
/// roof, where the plane of the array *is* the horizontal plane and
/// [planeOfArrayWhM2] returns its input untouched. That is the overwhelming
/// majority of van builds, and it is why this is a default rather than a
/// question.
///
/// ponytail: not persisted. Nothing writes a non-default [ArrayGeometry] yet —
/// onboarding does not ask, and there is no profile column. The arithmetic is
/// here and tested so that adding the question is a column plus a constructor
/// argument; adding it before anyone tilts a panel would be a migration for a
/// value that is zero on every van we have seen.
class ArrayGeometry {
  const ArrayGeometry({
    this.tiltDeg = 0,
    this.azimuthDeg = 0,
    this.shadeFactor = 1.0,
    this.groundAlbedo = 0.20,
  }) : assert(tiltDeg >= 0 && tiltDeg <= 90, 'tilt is 0–90° from horizontal'),
       assert(shadeFactor > 0 && shadeFactor <= 1, 'shading is a fraction');

  /// Degrees from horizontal. 0 = flush-mounted on a flat van roof.
  final double tiltDeg;

  /// Degrees from equator-facing, positive towards the afternoon sun. 0 faces
  /// due south in the northern hemisphere and due north in the southern, which
  /// is the convention that lets one number mean the same thing in both.
  final double azimuthDeg;

  /// Multiplier for a horizon that is not clear — trees, a wall, the taller van
  /// next to you. 1.0 is an open sky. Distinct from
  /// `ModelParameters.solarDerate`, which is soiling and wiring: that applies
  /// to every van, this one is about where *this* van is parked.
  final double shadeFactor;

  /// Reflectance of the ground in front of the van. 0.2 is grass or tarmac;
  /// fresh snow is 0.8 and is the one case where it matters, which is also the
  /// case where the heater is running.
  final double groundAlbedo;

  /// A flat array needs none of the transposition below, and saying so once
  /// here keeps the fast path out of the maths.
  bool get isFlat => tiltDeg.abs() < 0.5;
}

/// Half-hour steps across the daylight span. Fine enough that the numeric
/// integral below matches the closed-form Liu–Jordan daily `Rb` to better than
/// 1 %, coarse enough to be free. Even, so the span is symmetric about noon.
const _integrationSteps = 48;

/// Daily irradiation in the plane of the array, Wh/m².
///
/// Numeric integration over the daylight hours rather than the closed-form
/// daily `Rb`, for one reason: the closed form only holds for an
/// equator-facing surface, and "the panels point somewhere else" is exactly the
/// case a user would be answering the question to tell us about. Integrating
/// handles any bearing with the same eight lines.
///
/// Global horizontal is split into beam and diffuse by [diffuseFraction], the
/// beam is re-projected onto the tilted plane, the diffuse is treated as
/// isotropic, and the ground contributes its albedo. Isotropic sky is the
/// conservative choice — Perez would add a few percent on clear days by
/// modelling circumsolar brightening, and the model is not accurate enough
/// elsewhere for that to be the thing worth improving.
double planeOfArrayWhM2({
  required double ghiWhM2,
  required double latitude,
  required int doy,
  ArrayGeometry array = const ArrayGeometry(),
}) {
  if (ghiWhM2 <= 0) return 0;
  if (array.isFlat) return ghiWhM2;

  final extra = extraterrestrialWhM2(latitude, doy);
  if (extra <= 0) return 0;

  final diffuseWhM2 = ghiWhM2 * diffuseFraction(ghiWhM2 / extra);
  final beamWhM2 = ghiWhM2 - diffuseWhM2;

  // Southern hemisphere: "equator-facing" is north, which is the same geometry
  // mirrored, so the surface azimuth flips sign with the latitude.
  final beta = _rad(array.tiltDeg);
  final gamma = _rad(latitude >= 0 ? array.azimuthDeg : -array.azimuthDeg);
  final phi = _rad(latitude);
  final decl = declination(doy);
  final ws = sunsetHourAngle(latitude, decl);
  if (ws <= 0) return 0; // polar night: no beam, no diffuse, no argument

  // Both integrals use the same weights, so the beam:diffuse ratio the day
  // actually had is preserved rather than re-derived per step.
  var weight = 0.0;
  var projected = 0.0;
  for (var i = 0; i < _integrationSteps; i++) {
    final w = -ws + ws * 2 * (i + 0.5) / _integrationSteps;

    // Duffie & Beckman eq. 1.6.2, cos of the solar zenith angle.
    final cosZenith = sin(decl) * sin(phi) + cos(decl) * cos(phi) * cos(w);
    if (cosZenith <= 0.01) continue; // sun on the horizon: no useful beam

    // Duffie & Beckman eq. 1.6.2 in full, cos of the angle of incidence on the
    // tilted plane.
    final cosIncidence =
        sin(decl) * sin(phi) * cos(beta) -
        sin(decl) * cos(phi) * sin(beta) * cos(gamma) +
        cos(decl) * cos(phi) * cos(beta) * cos(w) +
        cos(decl) * sin(phi) * sin(beta) * cos(gamma) * cos(w) +
        cos(decl) * sin(beta) * sin(gamma) * sin(w);

    // Beam through the day is distributed in proportion to cos(zenith) — the
    // clear-sky shape. Its ratio to the projection is what `Rb` is.
    weight += cosZenith;
    projected += max(0.0, cosIncidence);
  }
  if (weight <= 0) return 0;

  final rb = projected / weight;
  final skyView = (1 + cos(beta)) / 2;
  final groundView = (1 - cos(beta)) / 2;

  return beamWhM2 * rb +
      diffuseWhM2 * skyView +
      ghiWhM2 * array.groundAlbedo * groundView;
}

/// The number `computeAutonomy` wants: peak sun hours in the plane of the
/// array, after shading.
///
/// Deliberately *not* after soiling, wiring or MPPT losses. Those are
/// `ModelParameters.solarDerate` and `mpptEfficiency`, they belong to the
/// build rather than to the sky, and applying them here would apply them twice.
double peakSunHours({
  required double ghiWhM2,
  required double latitude,
  required int doy,
  ArrayGeometry array = const ArrayGeometry(),
}) =>
    planeOfArrayWhM2(
      ghiWhM2: ghiWhM2,
      latitude: latitude,
      doy: doy,
      array: array,
    ) *
    array.shadeFactor /
    whPerPeakSunHour;

/// Rung three of the ladder: what this cell is *usually* worth, with no
/// forecast at all.
///
/// Latitude and the calendar decide most of a day's solar yield — the
/// extraterrestrial term above swings by more than 5× between 60°N in December
/// and 37°N in June, and no weather is needed to know that. What the weather
/// decides is the clearness index, and for that this uses a single annual mean.
///
/// ponytail: one global clearness index and a latitude sinusoid for
/// temperature, instead of a gridded climatology. The ceiling is real —
/// maritime and continental cells at the same latitude differ by ~8 °C in
/// January — and it is why this rung is labelled as "seasonal average" on
/// screen rather than passed off as a forecast. Upgrade path: ship a coarse
/// per-cell monthly table as an asset and look it up here; the call site does
/// not change.
({double ghiWhM2, double ambientC, double minC}) climatologyDay({
  required double latitude,
  required int doy,
}) {
  final extra = extraterrestrialWhM2(latitude, doy);

  // Annual-mean clearness index. 0.50 is the broad mid-latitude value; the
  // range across inhabited land is roughly 0.35 (north-west Europe, winter) to
  // 0.70 (Sahara). Using the mean means the climatology rung is optimistic in a
  // Scottish January and pessimistic in a Spanish one, in both cases by less
  // than the flat 3.2 Wh/W prior it replaces.
  const clearness = 0.50;

  // Mean annual air temperature falls ~0.35 °C per degree of latitude from a
  // ~27 °C tropical mean, and the seasonal swing grows with latitude at
  // ~0.20 °C per degree. Peak on 15 July north of the equator, 15 January
  // south of it.
  final absLat = latitude.abs();
  final mean = 27.0 - 0.35 * absLat;
  final amplitude = 0.20 * absLat;
  final peakDay = latitude >= 0 ? 196 : 15;
  final seasonal = amplitude * cos(2 * pi * (doy - peakDay) / 365);

  // Diurnal range, night to day. Wider inland and in summer; 8 °C is the
  // broad mid-latitude value and the heater is what reads it.
  const diurnalRangeC = 8.0;

  return (
    ghiWhM2: extra * clearness,
    ambientC: mean + seasonal,
    minC: mean + seasonal - diurnalRangeC / 2,
  );
}
