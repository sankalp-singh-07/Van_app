import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The labelled fixture set P12 asks for: a driving day, a week parked, a ferry
/// crossing, a city with poor GPS, and a tunnel — plus the GPS glitch that is
/// the failure mode all of them share.
///
/// Coordinates are real places, so the distances are real distances and a
/// wrong Earth radius or a swapped lat/lon shows up as a number a human can
/// sanity-check rather than as a passing test.
void main() {
  final day1 = DateTime.utc(2026, 3, 1);

  PositionSample at(
    DateTime day,
    int hour,
    double lat,
    double lon, [
    int minute = 0,
  ]) => PositionSample(
    at: day.add(Duration(hours: hour, minutes: minute)),
    latitude: lat,
    longitude: lon,
  );

  group('classifyDays', () {
    test('a driving day: Bordeaux to Périgueux', () {
      final days = classifyDays([
        at(day1, 8, 44.8400, -0.5800),
        at(day1, 10, 45.0000, 0.1000),
        at(day1, 12, 45.1800, 0.7200),
      ]);

      expect(days, hasLength(1));
      expect(days.single.mode, DayMode.driving);
      expect(days.single.kilometres, inInclusiveRange(100, 120));
      // ~109 km at the 65 km/h door-to-door average.
      expect(days.single.driveHours, inInclusiveRange(1.4, 2.0));
      expect(days.single.confidence, 0.9);
      expect(days.single.provenance, contains('3 fixes'));
    });

    test('a week parked: seven days, no alternator credit', () {
      final samples = [
        for (var d = 0; d < 7; d++) ...[
          at(day1.add(Duration(days: d)), 8, 42.5000, 1.5000),
          at(day1.add(Duration(days: d)), 14, 42.5012, 1.5015),
          at(day1.add(Duration(days: d)), 20, 42.4995, 1.4990),
        ],
      ];

      final days = classifyDays(samples);

      expect(days, hasLength(7));
      expect(days.every((d) => d.mode == DayMode.parked), isTrue);
      expect(days.every((d) => d.driveHours == 0), isTrue);
    });

    test('a ferry crossing reads as driving — the known ceiling', () {
      // Calais → Dover, ~42 km in 90 minutes. Nothing on the phone can tell
      // this from a road journey without a coastline, and the cost of being
      // wrong is bounded: 0.6 h of alternator credit the engine did not
      // actually produce, once per crossing. Documented in ADR 0010 rather
      // than papered over with a heuristic that would misfire on real driving.
      final days = classifyDays([
        at(day1, 9, 50.9700, 1.8500),
        at(day1, 10, 51.0500, 1.5800, 30),
      ]);

      expect(days.single.mode, DayMode.driving);
      expect(days.single.driveHours, lessThan(1.0));
    });

    test('a city with poor GPS stays parked', () {
      // Porto, urban canyon: fixes bouncing about a kilometre either way all
      // day. `minDrivingKm` is what stops this reading as a travel day — and
      // it is why the threshold is 15 km and not 1.
      final days = classifyDays([
        at(day1, 8, 41.1500, -8.6100),
        at(day1, 11, 41.1560, -8.6180),
        at(day1, 14, 41.1500, -8.6100),
        at(day1, 17, 41.1560, -8.6180),
        at(day1, 20, 41.1500, -8.6100),
      ]);

      expect(days.single.mode, DayMode.parked);
      expect(days.single.kilometres, lessThan(15));
    });

    test('a tunnel is a gap in fixes, not a gap in the journey', () {
      // Sallanches → Chamonix → Mont Blanc tunnel → Courmayeur. Twenty minutes
      // with no sky implies ~49 km/h, which is a plausible speed, so the
      // distance is kept.
      final days = classifyDays([
        at(day1, 9, 45.9900, 6.6300),
        at(day1, 9, 45.9200, 6.8700, 40),
        at(day1, 10, 45.7900, 6.9700),
      ]);

      expect(days.single.mode, DayMode.driving);
      expect(days.single.kilometres, greaterThan(30));
    });

    test('a GPS glitch is discarded, not driven', () {
      // 222 km and back inside two minutes: a cell-tower fix, not a van.
      final days = classifyDays([
        at(day1, 9, 45.0000, 3.0000),
        at(day1, 9, 47.0000, 3.0000, 1),
        at(day1, 9, 45.0000, 3.0000, 2),
      ]);

      expect(days.single.mode, DayMode.parked);
      expect(days.single.kilometres, 0);
    });

    test('unseen days are filled in as parked, and say so', () {
      final days = classifyDays([
        at(day1, 9, 42.5000, 1.5000),
        at(day1.add(const Duration(days: 4)), 9, 42.5000, 1.5000),
      ]);

      expect(days, hasLength(5));
      expect(days.every((d) => d.mode == DayMode.parked), isTrue);
      expect(days[2].confidence, 0.2);
      expect(days[2].provenance, contains('assumed parked'));
    });

    test('no samples is a supported state, not an empty day', () {
      expect(classifyDays(const []), isEmpty);
    });
  });

  group('dwellTransitions', () {
    test('arriving and leaving after a stay', () {
      final days = classifyDays([
        // Travel day.
        at(day1, 8, 44.8400, -0.5800),
        at(day1, 14, 45.1800, 0.7200),
        // Four days settled.
        for (var d = 1; d <= 4; d++)
          at(day1.add(Duration(days: d)), 12, 45.1800, 0.7200),
        // Moving on.
        at(day1.add(const Duration(days: 5)), 9, 45.1800, 0.7200),
        at(day1.add(const Duration(days: 5)), 15, 44.8400, -0.5800),
      ]);

      final t = dwellTransitions(days);

      expect(t, hasLength(2));
      expect(t.first.event, DwellEvent.arrived);
      expect(t.first.day, day1.add(const Duration(days: 1)));
      expect(t.last.event, DwellEvent.departed);
      expect(t.last.day, day1.add(const Duration(days: 5)));
    });

    test('an overnight stop is not a departure worth mentioning', () {
      final days = [
        for (final m in [DayMode.driving, DayMode.parked, DayMode.driving])
          DayContext(
            day: day1,
            mode: m,
            driveHours: m == DayMode.driving ? 2 : 0,
            kilometres: m == DayMode.driving ? 130 : 0,
            confidence: 0.9,
            provenance: 'fixture',
          ),
      ];

      expect(dwellTransitions(days).map((t) => t.event), [DwellEvent.arrived]);
    });
  });

  test('coarsen rounds to about a kilometre, and stays put', () {
    // The privacy rule as arithmetic: a parking spot and the one 300 m away
    // land on the same stored value.
    expect(coarsen(45.18437), closeTo(45.18, 1e-9));
    expect(coarsen(45.18712), closeTo(45.19, 1e-9));
    expect(coarsen(-0.58312), closeTo(-0.58, 1e-9));
    expect(coarsen(coarsen(45.18437)), coarsen(45.18437));
  });

  test('conditionsForDay feeds the alternator and leaves the rest alone', () {
    const base = Conditions();
    final driving = DayContext(
      day: day1,
      mode: DayMode.driving,
      driveHours: 3.2,
      kilometres: 208,
      confidence: 0.9,
      provenance: 'fixture',
    );

    final c = conditionsForDay(
      motion: driving,
      ambientC: -4,
      peakSunHours: 1.1,
    );
    expect(c.driveHoursPerDay, 3.2);
    expect(c.ambientC, -4);
    expect(c.peakSunHours, 1.1);

    // Nothing known: today's behaviour, unchanged.
    final none = conditionsForDay();
    expect(none.driveHoursPerDay, base.driveHoursPerDay);
    expect(none.ambientC, base.ambientC);
    expect(none.peakSunHours, isNull);
  });

  group('observedDriveHours', () {
    DayContext seen(double km, {int fixes = 4, int day = 1}) => DayContext.from(
      day: DateTime.utc(2026, 8, day),
      kilometres: km,
      fixes: fixes,
    );

    test('says nothing until there are enough days to mean anything', () {
      // Two days is one weekend. The model keeps its own default rather than
      // rebuilding the number on a sample this thin.
      expect(
        observedDriveHours([seen(200, day: 1), seen(200, day: 2)]),
        isNull,
      );
    });

    test('ignores days the phone barely saw', () {
      // One fix says where the van was, not what it did. Three such days are
      // still not three observations.
      expect(
        observedDriveHours([
          seen(200, fixes: 1, day: 1),
          seen(200, fixes: 1, day: 2),
          seen(200, fixes: 1, day: 3),
        ]),
        isNull,
      );
    });

    test('a parked week reads as parked, which is the whole point', () {
      // The default credits 0.5 h/day of alternator charge to a van that has
      // not moved — about 207 Wh a day the battery never received. This is the
      // error that direction, corrected.
      final hours = observedDriveHours([
        for (var d = 1; d <= 5; d++) seen(0, day: d),
      ]);
      expect(hours, 0);
      expect(hours, lessThan(const Conditions().driveHoursPerDay));
    });

    test('one anomalous day cannot move it', () {
      // A ferry, a train, or a lift in someone else's car: motion the van
      // never made. The median is what stops it becoming alternator charge.
      final hours = observedDriveHours([
        seen(0, day: 1),
        seen(0, day: 2),
        seen(520, day: 3),
        seen(0, day: 4),
        seen(0, day: 5),
      ]);
      expect(hours, 0);
    });

    test('a genuinely travelling fortnight is believed', () {
      // 300 km at 65 km/h is 4.6 h, well inside the 8 h cap.
      final hours = observedDriveHours([
        for (var d = 1; d <= 5; d++) seen(300, day: d),
      ]);
      expect(hours, closeTo(300 / 65, 1e-9));
    });

    test('and never exceeds the day cap, however far the fixes claim', () {
      final hours = observedDriveHours([
        for (var d = 1; d <= 5; d++) seen(5000, day: d),
      ]);
      expect(hours, const MotionParameters().maxDriveHoursPerDay);
    });
  });
}
