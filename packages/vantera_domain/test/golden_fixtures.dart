// ignore_for_file: avoid_print — `main()` here is the review tool, not app code.
import 'package:vantera_domain/vantera_domain.dart';

/// 25 van configurations spanning the real spread of builds — from a T6.1
/// pop-top with a 10 L waste tote to a 600 Ah full-timer — with the binding
/// constraint and autonomy each one should produce.
///
/// These are the regression net for the arithmetic. If a parameter in
/// [ModelParameters] moves, these move, and someone has to look at why.
/// `dart run test/golden_fixtures.dart` prints the current table with the
/// per-resource breakdown, which is how the expected values are reviewed
/// against the documented formulas.
class Fixture {
  const Fixture(
    this.name,
    this.state, {
    this.conditions = const Conditions(),
    required this.binding,
    required this.days,
    this.others = const {},
    this.closeCall = false,
  });

  final String name;
  final VanState state;
  final Conditions conditions;

  /// Expected binding constraint key.
  final String binding;

  /// Expected autonomy, days.
  final double days;

  /// Expected days for other resources — null means "cannot run out". Used
  /// where the interesting behaviour is in a resource that is not binding.
  final Map<String, double?> others;

  /// Expected `isCloseCall`: two constraints too near to separate.
  final bool closeCall;
}

const fixtures = <Fixture>[
  // ---- the defaults and their immediate neighbours -------------------------
  Fixture(
    'default duo · Sprinter, 100 L / 45 L cassette, 200 Ah LFP, 400 W',
    VanState(),
    binding: 'grey',
    days: 3.78,
    others: {'water': 4.35, 'power': null, 'propane': 51.40},
  ),
  Fixture(
    'solo, same rig',
    VanState(crew: 'solo'),
    binding: 'grey',
    days: 7.56,
  ),
  Fixture(
    'two adults + kids',
    VanState(crew: 'kids'),
    binding: 'grey',
    days: 2.52,
  ),
  Fixture(
    'duo + dog — dog drinks fresh but generates no grey',
    VanState(dog: true),
    binding: 'grey',
    days: 3.78,
    others: {'water': 4.00},
    closeCall: true, // 3.78 vs 4.00 — the dog pulls water down onto grey
  ),

  // ---- water-limited builds ------------------------------------------------
  Fixture(
    'small fresh tank, no grey tank',
    VanState(freshLitres: 40, greyType: 'none'),
    binding: 'water',
    days: 1.74,
    others: {'grey': null},
  ),
  Fixture(
    'weekender: 60 L fresh, 20 L cassette',
    VanState(freshLitres: 60, greyLitres: 20),
    binding: 'grey',
    days: 1.68,
  ),
  Fixture(
    'big water, grey straight to the ground',
    VanState(freshLitres: 200, greyType: 'none'),
    binding: 'water',
    days: 8.70,
    others: {'grey': null},
  ),

  // ---- grey / black --------------------------------------------------------
  Fixture(
    'integrated black tank, 90 L — 10 % held back for backflow',
    VanState(greyLitres: 90, greyType: 'black'),
    binding: 'water',
    days: 4.35,
    others: {'grey': 6.81},
  ),
  Fixture(
    'integrated black tank, 40 L',
    VanState(greyLitres: 40, greyType: 'black'),
    binding: 'grey',
    days: 3.03,
  ),
  Fixture(
    'no grey tank at all, solo',
    VanState(greyType: 'none', crew: 'solo'),
    binding: 'water',
    days: 8.70,
  ),

  // ---- power-limited builds ------------------------------------------------
  Fixture(
    'no solar, 100 Ah AGM — 50 % DoD is the whole story',
    VanState(solarW: 0, batteryAh: 100, chem: 'agm'),
    binding: 'power',
    days: 0.82,
  ),
  Fixture(
    'no solar, 200 Ah LFP',
    VanState(solarW: 0),
    binding: 'power',
    days: 2.94,
  ),
  Fixture(
    'flooded lead, 220 Ah, 100 W',
    VanState(solarW: 100, batteryAh: 220, chem: 'lead'),
    binding: 'power',
    days: 3.04,
  ),
  Fixture(
    'winter park-up at 0 °C, no solar, 200 Ah LFP',
    VanState(solarW: 0),
    conditions: Conditions(ambientC: 0),
    binding: 'power',
    days: 2.52,
  ),
  Fixture(
    'shore power removes the constraint entirely',
    VanState(solarW: 0, batteryAh: 100, chem: 'agm'),
    conditions: Conditions(shorePower: true),
    binding: 'grey',
    days: 3.78,
    others: {'power': null},
  ),
  Fixture(
    '800 W array covers the load',
    VanState(solarW: 800),
    binding: 'grey',
    days: 3.78,
    others: {'power': null},
  ),

  // ---- propane -------------------------------------------------------------
  Fixture(
    'single 6 kg bottle, mild — cooking barely touches it',
    VanState(bottleKg: 6, bottles: 1),
    binding: 'grey',
    days: 3.78,
    others: {'propane': 14.02},
  ),
  Fixture(
    'single 6 kg bottle at −5 °C — heating dominates',
    VanState(bottleKg: 6, bottles: 1, batteryAh: 600, solarW: 800),
    conditions: Conditions(ambientC: -5),
    binding: 'propane',
    days: 2.56,
  ),
  Fixture(
    'same van, diesel heater — propane is cooking only',
    VanState(bottleKg: 6, bottles: 1, batteryAh: 600, solarW: 800),
    conditions: Conditions(ambientC: -5, heaterBurnsPropane: false),
    binding: 'grey',
    days: 3.78,
    others: {'propane': 42.86},
  ),

  // ---- forecast-driven solar ----------------------------------------------
  Fixture(
    'August coast, 6.5 peak sun hours, 200 W',
    VanState(solarW: 200),
    conditions: Conditions(ambientC: 25, peakSunHours: 6.5),
    binding: 'grey',
    days: 3.78,
    others: {'power': null},
  ),
  Fixture(
    'January alpine, 1.2 peak sun hours, 150 Ah',
    VanState(solarW: 400, batteryAh: 150),
    conditions: Conditions(ambientC: -8, peakSunHours: 1.2),
    binding: 'power',
    days: 2.39,
  ),
  Fixture(
    'driving daily — the alternator carries it',
    VanState(solarW: 0, batteryAh: 100),
    conditions: Conditions(driveHoursPerDay: 3),
    binding: 'grey',
    days: 3.78,
    others: {'power': null},
  ),

  // ---- rig-shaped builds ---------------------------------------------------
  Fixture(
    'T6.1 pop-top: 30 L fresh, 10 L waste, 100 Ah, 120 W',
    VanState(
      rigIdx: 4,
      freshLitres: 30,
      greyLitres: 10,
      batteryAh: 100,
      solarW: 120,
    ),
    binding: 'grey',
    days: 0.84,
  ),
  Fixture(
    'Ducato full-time: 120 L / 90 L black, 400 Ah, 600 W',
    VanState(
      rigIdx: 1,
      freshLitres: 120,
      greyLitres: 90,
      greyType: 'black',
      batteryAh: 400,
      solarW: 600,
    ),
    binding: 'water',
    days: 5.22,
  ),
  Fixture(
    'Transit long-hauler: 150 L / 100 L black, 600 Ah, 800 W, solo + dog',
    VanState(
      rigIdx: 2,
      freshLitres: 150,
      greyLitres: 100,
      greyType: 'black',
      batteryAh: 600,
      solarW: 800,
      crew: 'solo',
      dog: true,
    ),
    binding: 'water',
    days: 11.11,
  ),
];

void main() {
  for (final f in fixtures) {
    final a = computeAutonomy(f.state, conditions: f.conditions);
    print(
      '${f.name}\n  binding=${a.binding.key} '
      'days=${a.daysOrUnbounded.toStringAsFixed(2)} '
      '[${(a.daysLow ?? double.infinity).toStringAsFixed(2)}–'
      '${(a.daysHigh ?? double.infinity).toStringAsFixed(2)}]'
      '${a.isCloseCall ? ' CLOSE(${a.contenders.map((r) => r.key).join('/')})' : ''}',
    );
    for (final r in a.res) {
      print(
        '    ${r.key.padRight(8)} ${r.days?.toStringAsFixed(2) ?? '   ∞'}'
        '  ${r.breakdown.entries.map((e) => '${e.key}=${e.value.toStringAsFixed(1)}').join(' ')}',
      );
    }
  }
}
