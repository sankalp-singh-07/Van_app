import 'dart:math';

import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'golden_fixtures.dart';

/// The autonomy arithmetic is the product. If it drifts, the one number the app
/// exists to show is wrong — so it gets the tests: goldens for "is it right",
/// properties for "is it coherent", fuzz for "does it ever blow up".
void main() {
  group('golden fixtures', () {
    for (final f in fixtures) {
      test(f.name, () {
        final a = computeAutonomy(f.state, conditions: f.conditions);

        expect(a.binding.key, f.binding, reason: 'binding constraint');
        expect(a.days, closeTo(f.days, 0.01), reason: 'autonomy in days');
        expect(a.isCloseCall, f.closeCall, reason: 'close call');
        expect(a.totalHours, (f.days * 24).floor());

        f.others.forEach((key, expected) {
          final actual = a.byKey(key).days;
          if (expected == null) {
            expect(actual, isNull, reason: '$key should not be a constraint');
          } else {
            expect(actual, closeTo(expected, 0.01), reason: '$key days');
          }
        });
      });
    }
  });

  group('properties', () {
    test('more capacity never shortens autonomy', () {
      const base = VanState();
      final baseline = computeAutonomy(base).daysOrUnbounded;

      for (final bigger in [
        base.copyWith(freshLitres: base.freshLitres + 50),
        base.copyWith(greyLitres: base.greyLitres + 50),
        base.copyWith(batteryAh: base.batteryAh + 100),
        base.copyWith(solarW: base.solarW + 200),
        base.copyWith(bottles: base.bottles + 1),
        base.copyWith(bottleKg: base.bottleKg + 5),
      ]) {
        final grown = computeAutonomy(bigger);
        expect(
          grown.binding.days ?? double.infinity,
          greaterThanOrEqualTo(baseline - 1e-9),
        );
      }
    });

    test('more people never lengthens autonomy', () {
      // Enough capacity that every resource is in play, not pinned at a floor.
      const rich = VanState(
        freshLitres: 200,
        greyLitres: 150,
        batteryAh: 400,
        solarW: 200,
      );
      final solo = computeAutonomy(rich.copyWith(crew: 'solo')).daysOrUnbounded;
      final duo = computeAutonomy(rich.copyWith(crew: 'duo')).daysOrUnbounded;
      final kids = computeAutonomy(rich.copyWith(crew: 'kids')).daysOrUnbounded;

      expect(duo, lessThanOrEqualTo(solo + 1e-9));
      expect(kids, lessThanOrEqualTo(duo + 1e-9));
    });

    test('a dog never lengthens autonomy', () {
      const base = VanState(freshLitres: 200, greyLitres: 150);
      expect(
        computeAutonomy(base.copyWith(dog: true)).daysOrUnbounded,
        lessThanOrEqualTo(computeAutonomy(base).daysOrUnbounded + 1e-9),
      );
    });

    test('unit invariance: every system produces identical days', () {
      // Conversion happens on the way to a string and nowhere else, so the
      // arithmetic cannot drift between systems. If this ever fails, a
      // conversion has leaked into the model.
      const base = VanState();
      final days = {
        for (final system in UnitSystem.values)
          system: computeAutonomy(base.copyWith(system: system)).days,
      };
      expect(days.values.toSet(), hasLength(1));
      for (final system in UnitSystem.values) {
        expect(
          computeAutonomy(base.copyWith(system: system)).binding.key,
          'grey',
        );
      }
    });

    test('exact ties break deterministically, and name both constraints', () {
      // Grey is tuned to land exactly on water's 4.3478 days.
      final water = computeAutonomy(const VanState()).byKey('water').days!;
      const p = kModelParameters;
      final greyGen = (10.0 + 5.0 + 2.0) * p.greyCaptureFraction;
      final tied = VanState(greyLitres: (water * greyGen).round());

      final a = computeAutonomy(tied);
      expect(a.binding.key, computeAutonomy(tied).binding.key); // stable
      expect(a.isCloseCall, isTrue);
      expect(a.contenders.map((r) => r.key), containsAll(['water', 'grey']));
      expect(a.verdict.$1, contains('run out together'));
    });

    test('a close call that excludes water still reads as a sentence', () {
      // **The regression this exists for.** The close-call headline joins
      // resource names, and the names used to carry their own capitalisation —
      // 'Fresh water' capital, everything else lowercase. Whether the sentence
      // began with a capital therefore depended on *which* resources were
      // contending, and water is first in `res` order, so it was only ever
      // right when water was one of them.
      //
      // A big fresh tank takes water out of contention and leaves grey and
      // power to tie, which is the pairing the product is actually about. The
      // headline used to render "grey water and power run out together." at
      // 20pt on the reveal, on the dashboard, and as the paywall's subhead.
      final a = computeAutonomy(
        const VanState(
          freshLitres: 200,
          greyLitres: 20,
          batteryAh: 70,
          solarW: 100,
          bottles: 1,
        ),
      );

      // Guard the guard: if the model ever moves and this van stops being a
      // water-free close call, the assertion below would pass vacuously.
      expect(a.isCloseCall, isTrue, reason: 'fixture is not a close call');
      expect(
        a.contenders.map((r) => r.key),
        isNot(contains('water')),
        reason: 'fixture no longer excludes water',
      );

      final headline = a.verdict.$1;
      expect(headline, startsWith('Grey water and power'));
      expect(headline[0], headline[0].toUpperCase());
    });

    test('verdictFacts and verdict agree about which sentence is true', () {
      // `verdict` is the English fallback and `verdictFacts` is what the app
      // localises from. They are two renderings of one decision, so a van that
      // reports a headroom figure in one must report a headroom kind in the
      // other — otherwise the localised screens and the home-screen widget
      // would disagree about the same van.
      for (var battery = 40; battery <= 600; battery += 20) {
        final a = computeAutonomy(
          VanState(batteryAh: battery, solarW: 0, greyLitres: 200),
        );
        final facts = a.verdictFacts;
        expect(
          facts.headroomDays != null,
          facts.kind == VerdictKind.power,
          reason: 'headroom is quoted exactly when the kind says it is',
        );
        expect(
          facts.contenderKeys.isNotEmpty,
          facts.kind == VerdictKind.closeCall,
          reason: 'contenders are carried exactly when the kind is closeCall',
        );
        if (facts.kind == VerdictKind.power) {
          expect(a.verdict.$2, contains('${facts.headroomDays}'));
        }
      }
    });

    test('nextConstraint is the bounded runner-up behind the binding', () {
      // The wall beat may only name a wall that is one resource's. A shared
      // wall (close call) or an unbounded field names nothing, and otherwise
      // the runner-up is exactly the minimum of the rest — never the binding.
      for (final f in fixtures) {
        final a = computeAutonomy(f.state, conditions: f.conditions);
        final next = a.nextConstraint;
        if (a.isCloseCall || a.binding.days == null) {
          expect(
            next,
            isNull,
            reason: '${f.name}: a shared or unbounded wall names nothing',
          );
          continue;
        }
        final rest = [
          for (final r in a.res)
            if (r.key != a.binding.key && r.days != null) r.days!,
        ];
        if (rest.isEmpty) {
          expect(next, isNull, reason: '${f.name}: nothing behind the wall');
        } else {
          expect(
            next,
            isNotNull,
            reason: '${f.name}: something real sits behind the wall',
          );
          expect(
            next!.days,
            rest.reduce(min),
            reason: '${f.name}: the runner-up is the minimum of the rest',
          );
          expect(next.key, isNot(a.binding.key));
        }
      }
    });

    test('an empty tank is zero days, not a crash', () {
      final a = computeAutonomy(const VanState(freshLitres: 0));
      expect(a.days, 0);
      expect(a.binding.key, 'water');
      expect(a.totalHours, 0);
    });

    test('no bottles is zero propane days', () {
      expect(
        computeAutonomy(const VanState(bottles: 0)).binding.key,
        'propane',
      );
    });

    test('the band brackets the point estimate', () {
      for (final f in fixtures) {
        final a = computeAutonomy(f.state, conditions: f.conditions);
        expect(a.daysLow, lessThanOrEqualTo(a.daysOrUnbounded));
        expect(a.daysHigh, greaterThanOrEqualTo(a.daysOrUnbounded));
      }
    });

    test('AGM and lead halve usable capacity against LiFePO₄', () {
      expect(computeAutonomy(const VanState()).usableWh, 2304);
      expect(computeAutonomy(const VanState(chem: 'agm')).usableWh, 1280);
      expect(computeAutonomy(const VanState(chem: 'lead')).usableWh, 1280);
    });

    test('no forecast reproduces the 3.2 Wh/W fallback exactly', () {
      const s = VanState(solarW: 0, batteryAh: 200);
      final none = computeAutonomy(s).byKey('power').days!;
      final some = computeAutonomy(
        const VanState(solarW: 100, batteryAh: 200),
      ).byKey('power').days!;
      // 100 W × 3.2 = 320 Wh/day of the deficit removed.
      final deficitNone = 2304 / none;
      final deficitSome = 2304 / some;
      expect(deficitNone - deficitSome, closeTo(320, 0.01));
    });

    test('grey with no tank is not a constraint at any crew size', () {
      for (final crew in ['solo', 'duo', 'kids']) {
        final a = computeAutonomy(VanState(greyType: 'none', crew: crew));
        expect(a.byKey('grey').days, isNull);
        expect(a.byKey('grey').ringFraction, 1);
        expect(a.byKey('grey').daysLabel, 'not limiting');
        expect(a.binding.key, isNot('grey'));
      }
    });
  });

  test('fuzz: every reachable configuration produces a usable number', () {
    final rng = Random(20260809);
    var checked = 0;

    for (var rig = -1; rig < rigs.length; rig++) {
      for (final chem in ['lifepo4', 'agm', 'lead']) {
        for (final crew in ['solo', 'duo', 'kids']) {
          for (final greyType in ['cassette', 'black', 'none']) {
            for (var i = 0; i < 12; i++) {
              final s = VanState(
                rigIdx: rig,
                chem: chem,
                crew: crew,
                greyType: greyType,
                dog: rng.nextBool(),
                freshLitres: rng.nextInt(401), // 0–400 L
                greyLitres: rng.nextInt(201),
                batteryAh: rng.nextInt(801),
                solarW: rng.nextInt(1601),
                bottleKg: rng.nextInt(16),
                bottles: rng.nextInt(5),
                system:
                    UnitSystem.values[rng.nextInt(UnitSystem.values.length)],
              );
              final c = Conditions(
                ambientC: -25 + rng.nextDouble() * 70, // −25 °C to +45 °C
                peakSunHours: rng.nextBool() ? rng.nextDouble() * 9 : null,
                driveHoursPerDay: rng.nextDouble() * 8,
                shorePower: rng.nextBool(),
                heaterBurnsPropane: rng.nextBool(),
              );

              final a = computeAutonomy(s, conditions: c);
              checked++;

              final why =
                  '$chem/$crew/$greyType fresh=${s.freshLitres} '
                  'grey=${s.greyLitres} batt=${s.batteryAh} solar=${s.solarW} '
                  'bottles=${s.bottles}×${s.bottleKg} amb=${c.ambientC}';

              for (final r in a.res) {
                if (r.days == null) continue;
                expect(r.days!.isFinite, isTrue, reason: '${r.key} $why');
                expect(
                  r.days,
                  greaterThanOrEqualTo(0),
                  reason: '${r.key} $why',
                );
                expect(r.days, lessThan(1e5), reason: '${r.key} $why');
                expect(r.daysLow, lessThanOrEqualTo(r.days!), reason: why);
                expect(r.daysHigh, greaterThanOrEqualTo(r.days!), reason: why);
                expect(r.ringFraction, inInclusiveRange(0, 1), reason: why);
              }
              expect(a.contenders, contains(a.binding), reason: why);
              expect(a.totalHours, greaterThanOrEqualTo(0), reason: why);
              expect(a.usableWh, greaterThanOrEqualTo(0), reason: why);
              expect(a.verdict.$1, isNotEmpty, reason: why);
              // Every rate line is a real sentence, not "NaN" or "Infinity".
              for (final r in a.res) {
                expect(r.rate, isNot(contains('NaN')), reason: why);
                expect(r.cap, isNot(contains('Infinity')), reason: why);
              }
            }
          }
        }
      }
    }
    expect(checked, (rigs.length + 1) * 3 * 3 * 3 * 12);
  });

  test('formatters match the design copy', () {
    const f = defaultFormats;
    expect(f.duration(90), '3d 18h');
    expect(f.days(20), '14d+');
    expect(f.days(null), '14d+');
    expect(f.integer(12000), '12,000');
    expect(f.measure(const Measure.litres(100, step: 5)), '100 L');
  });

  test('copyWith preserves untouched fields and equality holds', () {
    const base = VanState();
    final wetter = base.copyWith(freshLitres: 180);

    expect(wetter.freshLitres, 180);
    expect(wetter.greyLitres, base.greyLitres);
    expect(wetter.crew, base.crew);
    expect(base.copyWith(), base); // value equality, not identity
    expect(base == wetter, isFalse);
  });
}
