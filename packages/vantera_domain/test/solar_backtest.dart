/// P13's acceptance criterion: *predicted vs. actual solar yield over a month
/// of recorded shunt data, with a documented error figure.*
///
/// **Read this before quoting the number.** There is no month of recorded shunt
/// data in this repository, and there will not be until the app has been in a
/// van for a month. What is here is the harness that will grade that data —
/// [gradeYield] takes days of (forecast GHI, measured Wh) and returns the error
/// figure — plus a synthetic month, generated from a stated physical truth, so
/// the harness is exercised and the figure is reproducible today.
///
/// The synthetic figure is therefore a *bound on the model chain*, not a field
/// measurement: it says how much error the irradiance → yield conversion adds
/// on top of a forecast with realistic skill and an array whose real derate has
/// drifted from the assumed one. It cannot capture what the synthesis does not
/// know about — a tree over the van, a controller that clips, snow.
///
/// `solar_test.dart` asserts the figure; nothing else may quote it.
library;

import 'dart:math';

import 'package:vantera_domain/vantera_domain.dart';

/// One day of the backtest.
class YieldDay {
  const YieldDay({
    required this.day,
    required this.forecastGhiWhM2,
    required this.measuredWh,
    required this.ambientC,
  });

  final DateTime day;

  /// What the provider said the day would deliver, horizontal, Wh/m².
  final double forecastGhiWhM2;

  /// What the shunt actually counted into the battery from the array, Wh.
  final double measuredWh;

  final double ambientC;
}

class YieldError {
  const YieldError({
    required this.mape,
    required this.bias,
    required this.worstDay,
    required this.days,
  });

  /// Mean absolute percentage error over the month. The headline figure.
  final double mape;

  /// Mean signed error ÷ mean measured. Positive means the model is
  /// optimistic, which is the direction that strands people.
  final double bias;

  /// Worst single day's absolute percentage error.
  final double worstDay;

  final int days;

  @override
  String toString() =>
      'solar yield over $days days: MAPE ${(mape * 100).toStringAsFixed(1)} %, '
      'bias ${(bias * 100).toStringAsFixed(1)} %, '
      'worst day ${(worstDay * 100).toStringAsFixed(1)} %';
}

/// Grade the model chain against measured yield.
///
/// The prediction is exactly what the app computes — `peakSunHours` through the
/// same `ModelParameters` terms `computeAutonomy` uses — so a change to either
/// moves this number, which is the only reason a backtest is worth keeping.
YieldError gradeYield(
  List<YieldDay> days, {
  required double latitude,
  required int solarW,
  ArrayGeometry array = const ArrayGeometry(),
  ModelParameters p = kModelParameters,
}) {
  var absolute = 0.0;
  var signed = 0.0;
  var measured = 0.0;
  var worst = 0.0;

  for (final d in days) {
    final psh = peakSunHours(
      ghiWhM2: d.forecastGhiWhM2,
      latitude: latitude,
      doy: dayOfYear(d.day),
      array: array,
    );
    final predicted = predictedYieldWh(
      peakSunHours: psh,
      solarW: solarW,
      ambientC: d.ambientC,
      p: p,
    );

    final error = predicted - d.measuredWh;
    absolute += error.abs();
    signed += error;
    measured += d.measuredWh;
    if (d.measuredWh > 0) {
      worst = max(worst, error.abs() / d.measuredWh);
    }
  }

  return YieldError(
    mape: measured == 0 ? 0 : absolute / measured,
    bias: measured == 0 ? 0 : signed / measured,
    worstDay: worst,
    days: days.length,
  );
}

/// The specific-yield chain, extracted so the backtest and `computeAutonomy`
/// cannot drift apart. Same three terms, same order.
double predictedYieldWh({
  required double peakSunHours,
  required int solarW,
  required double ambientC,
  ModelParameters p = kModelParameters,
}) =>
    solarW *
    peakSunHours *
    p.solarDerate *
    p.mpptEfficiency *
    (1 + p.panelTempCoeffPerDegC * (ambientC + p.panelNoctRiseC - 25)).clamp(
      0.0,
      1.5,
    );

/// A month of synthetic days, from a stated truth.
///
/// The truth is deliberately *not* the model: the real array is dirtier than
/// assumed, the shunt has noise, and the forecast is wrong by an amount that
/// grows with how cloudy the day is — which is how forecast error actually
/// behaves, because a clear day is easy to predict and a broken-cloud day is
/// not.
List<YieldDay> syntheticMonth({
  required double latitude,
  required int solarW,
  required DateTime from,
  int seed = 7,
  int days = 31,

  /// The real array, after two months on French roads. The model assumes 0.80.
  double trueDerate = 0.74,
}) {
  final rng = Random(seed);
  final out = <YieldDay>[];

  // Clearness index as an AR(1) walk: weather is autocorrelated, and a month of
  // independent draws would flatter any model by averaging its errors away.
  var kt = 0.50;

  for (var i = 0; i < days; i++) {
    final day = from.add(Duration(days: i));
    final doy = dayOfYear(day);

    kt = (0.65 * kt + 0.35 * 0.50 + (rng.nextDouble() - 0.5) * 0.28).clamp(
      0.08,
      0.78,
    );

    final trueGhi = extraterrestrialWhM2(latitude, doy) * kt;
    final ambientC = 6 + 22 * kt + (rng.nextDouble() - 0.5) * 4;

    final truePsh = peakSunHours(
      ghiWhM2: trueGhi,
      latitude: latitude,
      doy: doy,
    );
    final trueWh =
        solarW *
        truePsh *
        trueDerate *
        kModelParameters.mpptEfficiency *
        (1 +
            kModelParameters.panelTempCoeffPerDegC *
                (ambientC + kModelParameters.panelNoctRiseC - 25));

    // Forecast error: small on a clear day, large in broken cloud, and
    // unbiased. Roughly the day-ahead skill of a global model.
    final difficulty = 1 - (kt - 0.43).abs() / 0.35;
    final forecastError =
        (rng.nextDouble() - 0.5) * 0.30 * difficulty.clamp(0.15, 1.0);

    out.add(
      YieldDay(
        day: day,
        forecastGhiWhM2: trueGhi * (1 + forecastError),
        // Shunt noise: ±2 %, which is a decent 12 V current sensor.
        measuredWh: trueWh * (1 + (rng.nextDouble() - 0.5) * 0.04),
        ambientC: ambientC,
      ),
    );
  }

  return out;
}
