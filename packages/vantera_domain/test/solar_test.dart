import 'dart:math';

import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'solar_backtest.dart';

/// The geometry, checked against the cases where the answer is known without a
/// model: the poles in midwinter, the equator at the equinox, and the identity
/// a flat roof has to satisfy.
void main() {
  group('geometry', () {
    test('equinox at the equator is the textbook 10.4 kWh/m²', () {
      // Top of atmosphere, 20 March. Every irradiance number in the app is a
      // fraction of this one, so if this is wrong everything downstream is.
      expect(extraterrestrialWhM2(0, 79), closeTo(10440, 120));
    });

    test('polar night is zero, and is zero rather than NaN', () {
      final h = extraterrestrialWhM2(75, 355);
      expect(h, 0);
      expect(h.isNaN, isFalse);
      expect(sunsetHourAngle(75, declination(355)), 0);
    });

    test('the midnight sun is the highest daily total on Earth', () {
      // 70°N at the solstice out-earns the equator, because the sun never sets
      // even though it never gets high. The `acos` clamp is what makes this
      // computable at all.
      expect(sunsetHourAngle(70, declination(172)), closeTo(pi, 1e-9));
      expect(
        extraterrestrialWhM2(70, 172),
        greaterThan(extraterrestrialWhM2(0, 172)),
      );
    });

    test('a day of the year is 1-based and wraps at the year boundary', () {
      expect(dayOfYear(DateTime.utc(2026, 1, 1)), 1);
      expect(dayOfYear(DateTime.utc(2026, 12, 31)), 365);
      expect(dayOfYear(DateTime.utc(2024, 12, 31)), 366);
    });
  });

  group('diffuse split', () {
    test('an overcast day is almost all diffuse, a clear one is not', () {
      expect(diffuseFraction(0.05), closeTo(0.9955, 1e-3));
      expect(diffuseFraction(0.75), lessThan(0.30));
      expect(diffuseFraction(0.95), 0.165);
    });

    test('it is a fraction for every input, including nonsense ones', () {
      for (var kt = -0.5; kt <= 1.5; kt += 0.01) {
        final f = diffuseFraction(kt);
        expect(f, inInclusiveRange(0, 1), reason: 'kt=$kt');
      }
    });
  });

  group('plane of array', () {
    test('a flat roof is the identity — no transposition, no rounding', () {
      // The overwhelming majority of van builds, and the default. If this ever
      // stops being exact, every existing user's number moves for no reason.
      expect(planeOfArrayWhM2(ghiWhM2: 4321, latitude: 45, doy: 15), 4321);
    });

    test('tilting towards the winter sun beats lying flat', () {
      const winter = 15; // mid-January
      final flat = planeOfArrayWhM2(ghiWhM2: 1200, latitude: 48, doy: winter);
      final tilted = planeOfArrayWhM2(
        ghiWhM2: 1200,
        latitude: 48,
        doy: winter,
        array: const ArrayGeometry(tiltDeg: 60),
      );
      expect(tilted, greaterThan(flat * 1.3));
    });

    test('pointing the array at the pole is worse than lying flat', () {
      final away = planeOfArrayWhM2(
        ghiWhM2: 5000,
        latitude: 48,
        doy: 172,
        array: const ArrayGeometry(tiltDeg: 60, azimuthDeg: 180),
      );
      expect(
        away,
        lessThan(planeOfArrayWhM2(ghiWhM2: 5000, latitude: 48, doy: 172)),
      );
    });

    test('the southern hemisphere mirrors, it does not invert', () {
      // The same "equator-facing, 40°" array, one in each hemisphere, at the
      // matching point of each one's summer. One number, one meaning.
      final north = planeOfArrayWhM2(
        ghiWhM2: 6000,
        latitude: 45,
        doy: 172,
        array: const ArrayGeometry(tiltDeg: 40),
      );
      final south = planeOfArrayWhM2(
        ghiWhM2: 6000,
        latitude: -45,
        doy: 355,
        array: const ArrayGeometry(tiltDeg: 40),
      );
      expect(south, closeTo(north, north * 0.05));
    });

    test('no sun in, no sun out', () {
      expect(planeOfArrayWhM2(ghiWhM2: 0, latitude: 45, doy: 1), 0);
      // Polar night: the sun does not rise, so a tilted plane sees nothing —
      // and gets zero rather than a division by a zero-length day.
      expect(
        planeOfArrayWhM2(
          ghiWhM2: 3000,
          latitude: 80,
          doy: 355,
          array: const ArrayGeometry(tiltDeg: 45),
        ),
        0,
      );
    });
  });

  group('peak sun hours', () {
    test(
      '1000 Wh/m² on a flat roof with a clear horizon is one peak sun hour',
      () {
        expect(peakSunHours(ghiWhM2: 1000, latitude: 45, doy: 100), 1.0);
      },
    );

    test('shading scales it and nothing else does', () {
      // Soiling, wiring and MPPT are ModelParameters and must not be applied
      // here — applying them in both places is how a yield gets derated twice.
      expect(
        peakSunHours(
          ghiWhM2: 5000,
          latitude: 45,
          doy: 100,
          array: const ArrayGeometry(shadeFactor: 0.6),
        ),
        closeTo(3.0, 1e-9),
      );
    });
  });

  group('climatology', () {
    test('summer beats winter, everywhere, by more the further north', () {
      final julyAt50 = climatologyDay(latitude: 50, doy: 196);
      final janAt50 = climatologyDay(latitude: 50, doy: 15);
      expect(julyAt50.ghiWhM2, greaterThan(janAt50.ghiWhM2 * 3));
      expect(julyAt50.ambientC, greaterThan(janAt50.ambientC + 15));
    });

    test('the seasons swap across the equator', () {
      expect(
        climatologyDay(latitude: -35, doy: 15).ambientC,
        greaterThan(climatologyDay(latitude: -35, doy: 196).ambientC),
      );
    });

    test('the night is colder than the day, always', () {
      for (var lat = -60.0; lat <= 60; lat += 10) {
        for (final doy in const [15, 105, 196, 288]) {
          final c = climatologyDay(latitude: lat, doy: doy);
          expect(c.minC, lessThan(c.ambientC), reason: '$lat°, day $doy');
        }
      }
    });

    test('it beats the flat prior it replaces, over a year at 48°N', () {
      // The rung only earns its place if it is better than the rung below it.
      // 48°N is Paris; the flat prior is 3.2 Wh per watt of array per day,
      // which is one number for every day of the year.
      var climatologyError = 0.0;
      var priorError = 0.0;
      for (var doy = 1; doy <= 365; doy += 5) {
        // "Truth" here is the same geometry with a seasonally varying clearness
        // index — clearer in summer, murkier in winter, which is the one thing
        // a single constant cannot represent.
        final kt = 0.42 + 0.14 * -cos(2 * pi * (doy - 196) / 365);
        final truth =
            peakSunHours(
              ghiWhM2: extraterrestrialWhM2(48, doy) * kt,
              latitude: 48,
              doy: doy,
            ) *
            0.80;
        final climate =
            peakSunHours(
              ghiWhM2: climatologyDay(latitude: 48, doy: doy).ghiWhM2,
              latitude: 48,
              doy: doy,
            ) *
            0.80;
        climatologyError += (climate - truth).abs();
        priorError += (3.2 - truth).abs();
      }
      // ~32 % less total absolute error across the year. The gap is bounded by
      // the single clearness index: latitude and season are captured, and the
      // fact that a northern winter is also *murkier* than a northern summer
      // is not. That is the ceiling named in `climatologyDay`.
      expect(climatologyError, lessThan(priorError * 0.75));
    });

    test('it never claims more sun than the atmosphere could deliver', () {
      for (var lat = -70.0; lat <= 70; lat += 5) {
        for (var doy = 1; doy <= 365; doy += 7) {
          expect(
            climatologyDay(latitude: lat, doy: doy).ghiWhM2,
            lessThanOrEqualTo(extraterrestrialWhM2(lat, doy)),
          );
        }
      }
    });
  });

  group('backtest', () {
    // P13's error figure. See the header of `solar_backtest.dart` before
    // quoting it anywhere: it is a bound on the model chain against synthetic
    // days, not a field measurement, and it stays that way until a real month
    // of shunt data exists to feed the same harness.
    //
    // Five seeds, a month each, 400 W at 45°N, against an array whose real
    // derate has drifted to 0.74 against the assumed 0.80.
    for (final seed in const [1, 7, 13, 42, 99]) {
      final month = syntheticMonth(
        latitude: 45,
        solarW: 400,
        from: DateTime.utc(2026, 3),
        seed: seed,
      );
      final error = gradeYield(month, latitude: 45, solarW: 400);

      test('seed $seed lands inside 12 % MAPE over a month', () {
        expect(error.days, 31);
        expect(error.mape, lessThan(0.12), reason: '$error');
      });

      test('seed $seed is optimistic by roughly the derate gap, not more', () {
        // 0.74 ÷ 0.80 − 1 = −7.5 %, so the model over-predicts by about that.
        // A bias much larger than the parameter gap would mean the geometry is
        // wrong; a bias near zero would mean the synthesis is not exercising
        // the thing the backtest exists to catch.
        expect(error.bias, inInclusiveRange(0.04, 0.12), reason: '$error');
      });
    }

    test('a perfect forecast and a correct derate leave nothing behind', () {
      // The floor: with the assumed derate true and no forecast error, the
      // chain is exact. Anything else would be a bug in the chain itself
      // rather than in what it is fed.
      final day = DateTime.utc(2026, 6, 15);
      final psh = peakSunHours(
        ghiWhM2: 6000,
        latitude: 45,
        doy: dayOfYear(day),
      );
      final wh = predictedYieldWh(peakSunHours: psh, solarW: 400, ambientC: 20);
      final error = gradeYield(
        [
          YieldDay(
            day: day,
            forecastGhiWhM2: 6000,
            measuredWh: wh,
            ambientC: 20,
          ),
        ],
        latitude: 45,
        solarW: 400,
      );
      expect(error.mape, closeTo(0, 1e-12));
    });
  });
}
