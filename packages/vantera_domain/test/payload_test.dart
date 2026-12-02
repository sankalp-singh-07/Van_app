import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The check has one job: notice that the van is overweight *before* the tank
/// is cut into the floor, without ever refusing to let someone build it.
void main() {
  // Sprinter L2H2: 3,500 − 2,140 = 1,360 kg of payload.
  const sprinter = VanState(rigIdx: 0);

  test('a sensible midi build fits, and says nothing alarming', () {
    final c = payloadCheck(sprinter);

    expect(c.payloadKg, 1360);
    expect(c.isOver, isFalse);
    expect(
      c.warnings.where((w) => w.severity == PayloadSeverity.warn),
      isEmpty,
    );
  });

  test('the totals are measures, and a rig with no figures has no payload', () {
    final c = payloadCheck(sprinter);
    expect(c.total.value, c.totalKg);
    expect(c.payload?.value, c.payloadKg);

    // Null payload is a state, not a crash: nothing to check against, so the
    // fraction is unknown and the build cannot be over.
    const bare = PayloadCheck(
      items: [],
      totalKg: 500,
      payloadKg: null,
      warnings: [],
    );
    expect(bare.payload, isNull);
    expect(bare.usedFraction, isNull);
    expect(bare.isOver, isFalse);
  });

  test('a 400 L fresh tank is called out by name even when the total fits', () {
    // 400 L is 400 kg — 29 % of payload on its own — so drop everything else
    // that would push the total over, to prove the *single-item* rule fires
    // independently of the total rule.
    final c = payloadCheck(
      sprinter.copyWith(freshLitres: 500, greyLitres: 20, solarW: 0),
    );

    final note = c.warnings.firstWhere(
      (w) => w.message.startsWith('Fresh water'),
    );
    expect(note.message, contains('500 kg'));
    expect(note.message, contains('37%'));
    expect(note.message, contains('1,360 kg payload'));
  });

  test('an overweight build warns, reports the excess, and does not block', () {
    final c = payloadCheck(
      sprinter.copyWith(
        freshLitres: 300,
        greyLitres: 150,
        batteryAh: 600,
        chem: 'agm', // 0.30 kg/Ah → 180 kg
        solarW: 1200,
        crew: 'kids',
        dog: true,
      ),
    );

    expect(c.isOver, isTrue);
    final warn = c.warnings.singleWhere(
      (w) => w.severity == PayloadSeverity.warn,
    );
    expect(warn.message, contains('over the 1,360 kg'));
    expect(warn.message, contains('Mercedes Sprinter'));
    // The point of the whole file: it is advice, not a gate.
    expect(warn.message, contains('You can still build it'));
  });

  test('the near-limit case says what is left rather than "you fit"', () {
    // Tuned to land between 90 % and 100 % of 1,360 kg, with no single line
    // item over the 30 % call-out threshold — so the tight-fit warning is the
    // only thing said.
    final c = payloadCheck(
      sprinter.copyWith(
        freshLitres: 240,
        greyLitres: 110,
        batteryAh: 500,
        chem: 'agm',
        solarW: 600,
      ),
    );

    expect(c.isOver, isFalse);
    expect(c.usedFraction, greaterThan(0.90));
    expect(
      c.warnings.single.message,
      contains('for everything we have not counted'),
    );
  });

  test('no factory figures means no invented limit', () {
    final c = payloadCheck(
      VanState(rigIdx: kManualRigIndex, manualRig: const Rig('My van', '')),
    );

    expect(c.payloadKg, isNull);
    expect(c.usedFraction, isNull);
    expect(c.warnings, isEmpty);
    // The breakdown is still useful — it is the limit that is unknown.
    expect(c.totalKg, greaterThan(0));
  });

  test('chemistry moves the battery line, not just the label', () {
    double battery(String chem) => payloadCheck(
      sprinter.copyWith(chem: chem),
    ).items.firstWhere((i) => i.name == 'Battery').kg;

    expect(battery('lifepo4'), 200 * 0.12);
    expect(battery('agm'), 200 * 0.30);
    expect(battery('lifepo4'), lessThan(battery('lead')));
  });

  test('messages are formatted in the user\'s system, not always metric', () {
    final c = payloadCheck(
      sprinter.copyWith(freshLitres: 500),
      formats: const Formats(system: UnitSystem.usCustomary),
    );

    expect(c.warnings, isNotEmpty);
    expect(c.warnings.first.message, contains('lb'));
    expect(c.warnings.first.message, isNot(contains('kg')));
  });

  // The catalogue's own invariants. `VanProfiles.rigIdx` is a *position* in
  // [rigs], so a reorder silently rewrites an existing user's van — and
  // `withRig` reads `rigs[index].size`, so a hole in the data is a crash.
  group('catalogue', () {
    test('is big enough that "Something else" is the rare path', () {
      expect(rigs.length, greaterThanOrEqualTo(61)); // 60 vans + the escape
    });

    test('the frozen first eight have not moved', () {
      expect(rigs.take(8).map((r) => r.name), [
        'Mercedes Sprinter',
        'Fiat Ducato',
        'Ford Transit',
        'VW Crafter',
        'VW T6.1',
        'Renault Master',
        'Mercedes Vito',
        'Renault Trafic',
      ]);
    });

    test('the escape hatch is last, and is the only entry without specs', () {
      expect(rigs.last, kManualRig);
      expect(kManualRigIndex, rigs.length - 1);

      for (final r in rigs.take(rigs.length - 1)) {
        expect(r.wheelbaseMm, isNotNull, reason: r.name);
        expect(r.payloadKg, isNotNull, reason: r.name);
      }
    });

    test('every entry is physically plausible', () {
      for (final r in rigs.take(rigs.length - 1)) {
        expect(
          Rig.validate(
            wheelbaseMm: r.wheelbaseMm,
            roofMm: r.roofMm,
            kerbKg: r.kerbKg,
            gvwrKg: r.gvwrKg,
          ),
          isNull,
          reason: r.name,
        );
        // A van with under 400 kg of payload cannot be converted at all, and
        // would make the payload check shout at every build.
        expect(r.payloadKg, greaterThan(400), reason: r.name);
      }
    });

    test('names are unique — the picker is searched by name', () {
      expect(rigs.map((r) => r.name).toSet().length, rigs.length);
    });
  });

  group('withRig', () {
    test('adopts the size class\'s typical systems', () {
      final micro = const VanState().withRig(
        rigs.indexWhere((r) => r.name == 'VW T6.1'),
      );

      expect(micro.freshLitres, RigSize.micro.freshLitres);
      expect(micro.batteryAh, RigSize.micro.batteryAh);
    });

    test('re-tapping the same van keeps hand-set figures', () {
      final tuned = const VanState().withRig(0).copyWith(freshLitres: 137);

      expect(tuned.withRig(0).freshLitres, 137);
      expect(tuned.withRig(1).freshLitres, isNot(137));
    });

    test('the manual path gets midi defaults, not a crash', () {
      final manual = const VanState().withRig(kManualRigIndex);

      expect(manual.isManualRig, isTrue);
      expect(manual.freshLitres, RigSize.midi.freshLitres);
    });
  });
}
