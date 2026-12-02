import 'package:intl/date_symbol_data_local.dart';
import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P14's acceptance criterion: *the simulation is deterministic and unit-tested
/// against hand-computed scenarios, including the constraint-handover case.*
///
/// Every expected number below is worked out in the comment above it from
/// `ModelParameters` and the formulas in `autonomy.dart`. That is the only way
/// a test of a model is worth anything — an expectation copied out of a failing
/// run tests that the code still does what it did, not that it does what it
/// should.
void main() {
  // Weekday sentences render through intl's DateFormat, whose symbols live
  // behind initializeDateFormatting in a pure-Dart isolate. In the app the
  // Flutter localization delegates do this at startup; here the suite does.
  // Same pattern as measure_test.dart.
  setUpAll(() => initializeDateFormatting());

  // The default rig: 100 L fresh, 45 L cassette, 200 Ah LiFePO₄, 400 W solar,
  // 2 × 11 kg propane, two people, no dog.
  const van = VanState();

  DayForecast day(int i, double psh, {double ambient = 15}) => DayForecast(
    day: DateTime.utc(2026, 3, 1).add(Duration(days: i)),
    peakSunHours: psh,
    ambientC: ambient,
    minC: ambient,
    rung: ForecastRung.live,
  );

  group('rates the whole file depends on', () {
    // shower 10 × 0.5 × 2 = 10, dishes 2.5 × 2 = 5, drink 3 × 2 = 6,
    // hygiene 1 × 2 = 2 → 23 L/day. Grey captures shower + dishes + hygiene
    // at 70 %: (10 + 5 + 2) × 0.7 = 11.9 L/day.
    test('fresh 23 L/day, grey 11.9 L/day at the default rig', () {
      final a = computeAutonomy(van, conditions: const Conditions(minC: 15));
      expect(a.byKey('water').ratePerDay, closeTo(23, 1e-9));
      expect(a.byKey('grey').ratePerDay, closeTo(11.9, 1e-9));
    });

    // 200 Ah × 12.8 V × 0.90 DoD = 2304 Wh; cassette is 100 % usable.
    test('capacities are one definition, shared with the model', () {
      final caps = resourceCapacities(van);
      expect(caps['water'], 100);
      expect(caps['grey'], 45);
      expect(caps['power'], closeTo(2304, 1e-9));
      expect(caps['propane'], 22);
    });
  });

  group('the handover case', () {
    // One clear day, then six overcast ones, with the grey tank nearly full.
    //
    //  Day 0, 4.0 peak sun hours:
    //    load  = fridge 480 × (1 − 5 × 0.035) 396 + devices 240 + pump 30
    //          + heater fan 40 × (18 − 15) × 0.6 = 72 + inverter 60
    //          + parasitic 192 = 990 Wh
    //    solar = 400 × 4.0 × 0.80 × 0.97 × 0.94 = 1167 Wh
    //    alt   = 30 × 13.8 × 0.5 = 207 Wh  →  deficit 0, power unbounded
    //    grey  = 6 L of space ÷ 11.9 = 0.50 days   ← binds
    //    water = 100 ÷ 23 = 4.35 days
    //
    //  Day 1, 0.2 peak sun hours, after the grey dump reset it to 45 L:
    //    solar = 400 × 0.2 × 0.72944 = 58.4 → deficit 724.6 Wh
    //    power = 2304 ÷ 724.6 = 3.18 days   ← binds
    //    water = 77 ÷ 23     = 3.35 days
    //    grey  = 45 ÷ 11.9   = 3.78 days
    final weather = [day(0, 4.0), for (var i = 1; i < 7; i++) day(i, 0.2)];
    final plan = simulateDays(van, weather: weather, start: const {'grey': 6});

    test('grey binds today and power takes over tomorrow', () {
      expect(plan.days, hasLength(7));
      expect(plan.days[0].bindingKey, 'grey');
      expect(plan.days[0].days, closeTo(6 / 11.9, 1e-9));
      expect(plan.days[1].bindingKey, 'power');
      expect(plan.days[1].days, closeTo(2304 / 724.64, 1e-3));
      expect(plan.handoverIndex, 1);
    });

    test('the dump is a forced stop, not a suggestion', () {
      expect(plan.days[0].actions, hasLength(1));
      expect(plan.days[0].actions.single.resourceKey, 'grey');
      expect(plan.days[0].actions.single.isDump, isTrue);
      // And the tank is full again the next morning, which is the *reason*
      // power gets to take over.
      expect(plan.days[1].headroom['grey'], 45);
    });

    test('the handover sentence is assembled, not authored', () {
      final s = handoverSentence(plan);
      expect(s, isNotNull);
      expect(s, contains('power takes over'));
      // 0.2 ÷ 4.0 of the array yield.
      expect(s, contains('5 %'));
      expect(s, contains('after the grey water stop'));
    });

    test('the band widens with the horizon', () {
      // Same constraint, same rate, six days further out: only the forecast
      // term differs, and it is the only thing that may widen the band.
      final a = plan.days[1];
      final b = plan.days[6];
      expect(
        (b.daysHigh - b.daysLow) / b.days,
        greaterThan((a.daysHigh - a.daysLow) / a.days),
      );
    });

    test('it is deterministic', () {
      final again = simulateDays(
        van,
        weather: weather,
        start: const {'grey': 6},
      );
      expect(
        again.days.map((d) => '${d.bindingKey}:${d.days}').toList(),
        plan.days.map((d) => '${d.bindingKey}:${d.days}').toList(),
      );
    });
  });

  group('no handover', () {
    test('a steady stretch names no flip and no reason', () {
      // Full tanks, three clear days: grey binds throughout — 45 ÷ 11.9 =
      // 3.78 days against fresh water's 100 ÷ 23 = 4.35 — and nothing has to
      // hand over to anything.
      final plan = simulateDays(
        van,
        weather: [for (var i = 0; i < 3; i++) day(i, 4.0)],
        start: const {},
      );
      expect(plan.days.every((d) => d.bindingKey == 'grey'), isTrue);
      expect(plan.handoverIndex, isNull);
      expect(handoverSentence(plan), isNull);
    });
  });

  group('the plan sentence', () {
    final plan = simulateDays(
      van,
      weather: [for (var i = 0; i < 7; i++) day(i, 4.0)],
      // Grey full today, fresh empty today: two stops, one day.
      start: const {'grey': 0, 'water': 0},
    );

    test('two stops on one day become one sentence', () {
      expect(planSentence(plan), 'Dump grey today, fill fresh.');
    });

    test('a stop later in the week names the weekday, not today', () {
      // Full tanks over a full week: grey binds around day 3 (45 ÷ 11.9),
      // so the first forced stop renders through the weekday branch.
      final later = simulateDays(
        van,
        weather: [for (var i = 0; i < 7; i++) day(i, 4.0)],
        start: const {},
      );
      final s = planSentence(later)!;
      expect(s, contains('Dump grey'));
      expect(s, isNot(contains('today')));
      expect(s, isNot(contains('tomorrow')));
    });

    test('it names a place only when the caller has one cached', () {
      const aire = ServicePoint(
        id: 'sp1',
        name: 'Aire de Périgueux',
        kind: 'greyDump',
        lat: 45.18,
        lon: 0.72,
      );
      expect(
        planSentence(plan, stopFor: (_) => aire),
        'Dump grey today at Aire de Périgueux, fill fresh at the same stop.',
      );
    });

    test(
      'with nothing in the local cache it says what to do and not where',
      () {
        // The acceptance criterion, structurally: `stopFor` is the only source
        // of a name, so a miss cannot produce one.
        final s = planSentence(plan, stopFor: (_) => null)!;
        expect(s, isNot(contains('at')));
        expect(s, 'Dump grey today, fill fresh.');
      },
    );

    test('a week with nothing to do produces no sentence at all', () {
      final quiet = simulateDays(
        van,
        weather: [for (var i = 0; i < 3; i++) day(i, 4.0)],
        start: const {},
      );
      expect(quiet.actions, isEmpty);
      expect(planSentence(quiet), isNull);
    });
  });

  group('degenerate rigs', () {
    test('no grey tank never produces a grey stop or a zero-day plan', () {
      final plan = simulateDays(
        const VanState(greyType: 'none'),
        weather: [for (var i = 0; i < 7; i++) day(i, 4.0)],
        start: const {},
      );
      expect(plan.actions.any((a) => a.resourceKey == 'grey'), isFalse);
      expect(plan.days.every((d) => d.days > 0), isTrue);
      expect(plan.days.first.bindingKey, 'water');
    });

    test('a forecast shorter than the window simulates only what it has', () {
      final plan = simulateDays(van, weather: [day(0, 3)], start: const {});
      expect(plan.days, hasLength(1));
    });
  });

  group('cold weather', () {
    // The heater is referenced against the mean of the mean and the minimum, so
    // a night at −5 °C costs more than a flat 5 °C day of the same mean.
    test('a cold night burns more propane than its daily mean implies', () {
      final flat = computeAutonomy(
        van,
        conditions: const Conditions(ambientC: 5, minC: 5),
      ).byKey('propane').ratePerDay;
      final swinging = computeAutonomy(
        van,
        conditions: const Conditions(ambientC: 5, minC: -5),
      ).byKey('propane').ratePerDay;
      expect(swinging, greaterThan(flat));
      // heaterHours goes from (18−5)×0.6 = 7.8 to (18−0)×0.6 = 10.8, so the
      // heating term rises by 3.0 × 0.16 = 0.48 kg/day.
      expect(swinging - flat, closeTo(0.48, 1e-9));
    });

    test(
      'a forecast with no minimum in it reproduces the old model exactly',
      () {
        expect(
          computeAutonomy(
            van,
            conditions: const Conditions(ambientC: 5),
          ).byKey('propane').ratePerDay,
          computeAutonomy(
            van,
            conditions: const Conditions(ambientC: 5, minC: 5),
          ).byKey('propane').ratePerDay,
        );
      },
    );
  });

  group('the heater fuel comes from the van', () {
    // `Conditions.heaterBurnsPropane` has always existed and the arithmetic for
    // it is already pinned by `golden_fixtures.dart`. What is new is that a
    // user can answer it — so what needs asserting here is the wiring: the two
    // places a `Conditions` is built for display must read the van rather than
    // the default, or the answer goes nowhere.
    final cold = [for (var i = 0; i < 7; i++) day(i, 1, ambient: -5)];
    const start = <String, double>{};

    test('the default is propane, exactly as before the field existed', () {
      // The regression that matters most: an install upgrading to schema v8
      // must see its plan move by nothing at all.
      expect(const VanState().heaterBurnsPropane, isTrue);

      final plan = simulateDays(van, weather: cold, start: start);
      final explicit = simulateDays(
        const VanState(heaterBurnsPropane: true),
        weather: cold,
        start: start,
      );
      expect(plan.days.first.daysLeft, explicit.days.first.daysLeft);
    });

    test('a diesel heater takes the heating burn out of propane', () {
      double propaneRate(bool propaneHeater) => simulateDays(
        VanState(
          bottleKg: 6,
          bottles: 1,
          batteryAh: 600,
          solarW: 800,
          heaterBurnsPropane: propaneHeater,
        ),
        weather: cold,
        start: start,
      ).days.first.autonomy.byKey('propane').ratePerDay;

      // Cooking only: 0.07 kg/person/day × 2 = 0.14 kg/day, with the whole
      // heating term — 0.16 kg/h × heaterHours — gone.
      expect(propaneRate(false), closeTo(0.14, 1e-9));
      expect(propaneRate(true), greaterThan(propaneRate(false)));
    });

    test('and stops propane binding out of a burn that is not happening', () {
      // The reason this is a correctness fix rather than a preference. At
      // −5 °C the heating term is most of the propane rate, so a diesel-heated
      // van on one 6 kg bottle was being told propane was its limit.
      Plan plan(bool propaneHeater) => simulateDays(
        VanState(
          bottleKg: 6,
          bottles: 1,
          batteryAh: 600,
          solarW: 800,
          heaterBurnsPropane: propaneHeater,
        ),
        weather: cold,
        start: start,
      );

      expect(plan(true).days.first.bindingKey, 'propane');
      expect(plan(false).days.first.bindingKey, isNot('propane'));
    });
  });
}
