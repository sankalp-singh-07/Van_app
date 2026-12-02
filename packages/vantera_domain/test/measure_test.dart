import 'dart:math';

import 'package:intl/date_symbol_data_local.dart';
import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

void main() {
  // intl ships only `en` date symbols until this is called. The app does the
  // same thing in `bootstrap`.
  setUpAll(() => initializeDateFormatting());

  group('conversion', () {
    test('a UK gallon is not a US gallon', () {
      // The bug this whole type exists to prevent. 20 % apart: a 100 L tank
      // reads 26 gal in Texas and 22 gal in Wales, and both are correct.
      const tank = Measure.litres(100, step: 5);
      expect(tank.to(Unit.usGallon).value, closeTo(26.417, 0.001));
      expect(tank.to(Unit.ukGallon).value, closeTo(21.997, 0.001));
      expect(
        tank.to(Unit.ukGallon).value,
        lessThan(tank.to(Unit.usGallon).value),
      );
      expect(
        Unit.ukGallon.factor / Unit.usGallon.factor,
        closeTo(1.20095, 0.00001),
      );
    });

    test('round-trips through every unit without drift', () {
      final rng = Random(20260809);
      for (final from in Unit.values) {
        for (final to in Unit.values) {
          if (to.dimension != from.dimension) continue;
          for (var i = 0; i < 200; i++) {
            final v = -50 + rng.nextDouble() * 1000;
            final there = Measure(v, from).to(to);
            final back = there.to(from);
            expect(
              back.value,
              closeTo(v, 1e-9),
              reason: '${from.name} → ${to.name} → ${from.name}',
            );
            // The step survives too, or the displayed precision would drift
            // every time a user toggled the unit and back.
            expect(back.step, closeTo(1, 1e-12));
          }
        }
      }
    });

    test('temperature carries an offset, and precision is not an offset', () {
      expect(
        const Measure.celsius(0).to(Unit.fahrenheit).value,
        closeTo(32, 1e-9),
      );
      expect(
        const Measure.celsius(100).to(Unit.fahrenheit).value,
        closeTo(212, 1e-9),
      );
      expect(
        const Measure.celsius(-40).to(Unit.fahrenheit).value,
        closeTo(-40, 1e-9),
      );
      // 1 °C of resolution is 1.8 °F of resolution — the offset must not touch
      // the step, only the value.
      expect(
        const Measure.celsius(15).to(Unit.fahrenheit).step,
        closeTo(1.8, 1e-9),
      );
    });
  });

  group('rounding policy', () {
    const f = defaultFormats;

    test('never shows more precision than the source has', () {
      // 100 L off a 5 L slider is 26.4172 US gal. Showing "26.42 gal" would
      // claim the user entered something to 40 mL.
      expect(f.measure(const Measure.litres(100, step: 5)), '100 L');
      expect(
        f.measure(
          const Measure.litres(100, step: 5),
          system: UnitSystem.usCustomary,
        ),
        '26 gal',
      );
      expect(
        f.measure(
          const Measure.litres(100, step: 5),
          system: UnitSystem.imperial,
        ),
        '22 gal',
      );
      // A rate is known to a tenth of a litre, so a tenth of a gallon is fair.
      expect(
        f.measure(
          const Measure.litres(11.5, step: 0.1),
          system: UnitSystem.usCustomary,
        ),
        '3.04 gal',
      );
    });

    test('never rounds twice', () {
      // Converting a rounded value again would give 26 gal → 98.4 L → "98 L".
      const tank = Measure.litres(100, step: 5);
      final roundTrip = tank.to(Unit.usGallon).to(Unit.litre);
      expect(f.measure(roundTrip), '100 L');
    });

    test('propane bottles read in kg in the UK and lb in the US', () {
      const bottle = Measure.kilograms(11);
      expect(f.measure(bottle), '11 kg');
      expect(f.measure(bottle, system: UnitSystem.imperial), '11 kg');
      expect(f.measure(bottle, system: UnitSystem.usCustomary), '24 lb');
    });

    test('a height barrier never reads taller than it really is', () {
      // 202 cm is 79.53 in: floored to 79 in (6′7″). Rounding would claim
      // 80 in (6′8″) — a clearance shown taller than it is costs someone
      // their roof.
      expect(f.height(202), '2.0 m');
      expect(
        const Formats(system: UnitSystem.imperial).height(202),
        '6′7″ (2.0 m)',
      );
      expect(
        const Formats(system: UnitSystem.usCustomary).height(202),
        '6′7″ (2.0 m)',
      );
    });
  });

  group('locale', () {
    test('thousands grouping follows the locale, not a regex', () {
      expect(const Formats().integer(12000), '12,000');
      expect(const Formats(locale: 'de').integer(12000), '12.000');
      expect(
        const Formats(locale: 'fr').integer(12000).replaceAll(' ', ' '),
        '12 000',
      );
    });

    test('dates and weekdays come from intl, not a hardcoded month list', () {
      final d = DateTime(2026, 8, 9);
      expect(const Formats().date(d), 'August 9');
      expect(const Formats(locale: 'en_GB').date(d), '9 August');
      expect(const Formats(locale: 'de').date(d), '9. August');
      expect(const Formats().weekday(d), 'Sun');
      expect(const Formats(locale: 'de').weekday(d), 'So');
    });
  });

  group('the hero number and gauge labels in every system', () {
    // Golden strings. These are what a user actually reads, in each system, so
    // a conversion regression shows up as a diff a human can judge.
    for (final system in UnitSystem.values) {
      test(system.name, () {
        final a = computeAutonomy(VanState(system: system));
        const f = defaultFormats;

        expect(f.duration(a.totalHours), '3d 18h', reason: 'hero number');
        expect(a.binding.key, 'grey');
        expect(f.days(a.byKey('water').days), '4d 8h');

        expect(a.byKey('water').cap, switch (system) {
          UnitSystem.metric => '100 L capacity',
          UnitSystem.usCustomary => '26 gal capacity',
          UnitSystem.imperial => '22 gal capacity',
        });
        expect(a.byKey('grey').cap, switch (system) {
          UnitSystem.metric => '45 L cassette · emptied at any WC',
          UnitSystem.usCustomary => '12 gal cassette · emptied at any WC',
          UnitSystem.imperial => '10 gal cassette · emptied at any WC',
        });
        expect(a.byKey('propane').cap, switch (system) {
          UnitSystem.usCustomary => '2 × 24 lb bottles',
          _ => '2 × 11 kg bottles',
        });
        expect(a.byKey('water').rate, switch (system) {
          // 23 L/day for two people — 11.5 each, per ModelParameters.
          UnitSystem.metric => 'est. 23.0 L/day · two people',
          UnitSystem.usCustomary => 'est. 6.08 gal/day · two people',
          UnitSystem.imperial => 'est. 5.06 gal/day · two people',
        });
      });
    }

    test('watt-hours are watt-hours everywhere — nobody sells a US amp', () {
      for (final system in UnitSystem.values) {
        final a = computeAutonomy(
          VanState(system: system, solarW: 0),
        ).byKey('power');
        expect(a.cap, '2,304 Wh usable (90% DoD)');
      }
    });
  });

  group('manual rig entry', () {
    test('accepts a plausible van', () {
      expect(
        Rig.validate(
          wheelbaseMm: 3500,
          roofMm: 2400,
          kerbKg: 2000,
          gvwrKg: 3500,
        ),
        isNull,
      );
    });

    test('rejects a typo, a missing field, and an impossible payload', () {
      expect(
        Rig.validate(
          wheelbaseMm: 400,
          roofMm: 2400,
          kerbKg: 2000,
          gvwrKg: 3500,
        ),
        (
          kind: RigIssueKind.outOfRange,
          field: RigField.wheelbase,
          range: Rig.wheelbaseRangeMm,
        ),
      );
      expect(
        Rig.validate(
          wheelbaseMm: 3500,
          roofMm: null,
          kerbKg: 2000,
          gvwrKg: 3500,
        ),
        (
          kind: RigIssueKind.missing,
          field: RigField.roofHeight,
          range: Rig.roofRangeMm,
        ),
      );
      expect(
        Rig.validate(
          wheelbaseMm: 3500,
          roofMm: 2400,
          kerbKg: 40000,
          gvwrKg: 3500,
        ),
        (
          kind: RigIssueKind.outOfRange,
          field: RigField.kerbWeight,
          range: Rig.kerbRangeKg,
        ),
      );
      expect(
        Rig.validate(
          wheelbaseMm: 3500,
          roofMm: 2400,
          kerbKg: 3500,
          gvwrKg: 3500,
        )?.kind,
        RigIssueKind.payloadNotPositive,
      );
    });

    test('a manually entered rig is the one the app uses', () {
      const mine = Rig(
        'My van',
        'entered manually',
        wheelbaseMm: 3300,
        roofMm: 2100,
        kerbKg: 1900,
        gvwrKg: 3200,
      );
      final s = VanState(rigIdx: kManualRigIndex, manualRig: mine);
      expect(s.isManualRig, isTrue);
      expect(s.rig, mine);
      expect(s.rigShort, 'My van');
      expect(s.rig!.payload!.value, 1300);
      expect(
        const Formats(system: UnitSystem.usCustomary).measure(s.rig!.payload!),
        '2,866 lb',
      );
    });

    test('"Something else" with nothing entered has no specs to show', () {
      final s = VanState(rigIdx: kManualRigIndex);
      expect(s.rig, isNull);
      expect(s.isManualRig, isTrue);
    });
  });
}
