import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The degradation ladder, rung by rung.
///
/// P13's acceptance criterion is "airplane mode for 5 days → the screen still
/// renders, correctly labelled with data age, never blank, never
/// wrong-without-saying-so". The rendering half is a widget test; this is the
/// half that decides *what there is to render*, and the invariant it has to
/// keep is that `forecastLadder` returns exactly the requested number of days
/// no matter what it is handed.
void main() {
  final now = DateTime.utc(2026, 3, 10, 9);

  DayForecast cached(int offsetDays, {required ForecastRung rung}) =>
      DayForecast(
        day: DateTime.utc(2026, 3, 10).add(Duration(days: offsetDays)),
        peakSunHours: 4.2,
        ambientC: 12,
        minC: 6,
        rung: rung,
        fetchedAt: now.subtract(const Duration(hours: 3)),
      );

  test('a full cache is handed straight back', () {
    final days = forecastLadder(
      cached: [for (var i = 0; i < 7; i++) cached(i, rung: ForecastRung.live)],
      now: now,
      latitude: 45,
    );
    expect(days, hasLength(7));
    expect(days.every((d) => d.rung == ForecastRung.live), isTrue);
    expect(worstRung(days), ForecastRung.live);
  });

  test('holes fill from climatology, and are labelled as climatology', () {
    final days = forecastLadder(
      cached: [cached(0, rung: ForecastRung.cached)],
      now: now,
      latitude: 45,
    );
    expect(days, hasLength(7));
    expect(days.first.rung, ForecastRung.cached);
    expect(
      days.skip(1).every((d) => d.rung == ForecastRung.climatology),
      isTrue,
    );
    // Climatology is a number, not a shrug: it has sun in it, and a night that
    // is colder than the day.
    expect(days.last.peakSunHours, greaterThan(1));
    expect(days.last.minC, lessThan(days.last.ambientC));
    // And the window as a whole is described by its weakest day.
    expect(worstRung(days), ForecastRung.climatology);
  });

  test(
    'with no position at all it is the prior — null sun, never zero sun',
    () {
      final days = forecastLadder(cached: const [], now: now);
      expect(days, hasLength(7));
      expect(days.every((d) => d.rung == ForecastRung.prior), isTrue);
      // The distinction the whole model rests on: null falls back to the flat
      // specific yield, zero would compute a week of polar night in Provence.
      expect(days.every((d) => d.peakSunHours == null), isTrue);
      expect(
        computeAutonomy(
          const VanState(),
          conditions: Conditions(peakSunHours: days.first.peakSunHours),
        ).byKey('power').breakdown['solar']!.abs(),
        // 400 W × the 3.2 Wh/W fallback.
        closeTo(1280, 1e-9),
      );
    },
  );

  test('yesterday in the cache does not become today on screen', () {
    // A row for a day that has passed is not a day in the window, and must not
    // silently shift forward to fill the hole it left.
    final days = forecastLadder(
      cached: [cached(-1, rung: ForecastRung.live)],
      now: now,
      latitude: 45,
    );
    expect(days.first.day, DateTime.utc(2026, 3, 10));
    expect(days.first.rung, ForecastRung.climatology);
  });

  test('five days offline still renders five days, aged', () {
    final stale = now.subtract(const Duration(days: 5));
    final days = forecastLadder(
      cached: [
        for (var i = 0; i < 7; i++)
          DayForecast(
            day: DateTime.utc(2026, 3, 10).add(Duration(days: i)),
            peakSunHours: 3.1,
            ambientC: 9,
            rung: ForecastRung.cached,
            fetchedAt: stale,
          ),
      ],
      now: now,
      latitude: 45,
    );
    expect(days, hasLength(7));
    expect(days.first.ageAt(now)!.inDays, 5);
    expect(defaultFormats.age(days.first.ageAt(now)!), '5 days ago');
  });

  test(
    'the age label is coarse, and says "just now" rather than "0 h ago"',
    () {
      expect(defaultFormats.age(const Duration(minutes: 12)), 'just now');
      expect(defaultFormats.age(const Duration(hours: 4)), '4 h ago');
      expect(
        defaultFormats.age(const Duration(days: 1, hours: 2)),
        '1 day ago',
      );
    },
  );
}
