/// What the build actually weighs, against what the chassis is rated for.
///
/// This exists because of one recurring, expensive mistake: a 3.5 t van with a
/// 1,360 kg payload, a 160 L fresh tank, a 300 Ah lead bank and two 13 kg
/// bottles is over its GVWR before anyone gets in. The owner finds out at a
/// weighbridge, or at a French roadside check, or when the rear leaf springs
/// flatten — never at the point where a slider could have said so.
///
/// **This warns; it never blocks.** Every figure here is an estimate built on
/// a size class and a handful of typical densities, and the user knows their
/// van better than a lookup table does. A hard limit computed from a guess is
/// worse than no limit, because it is wrong *and* it stops you.
library;

import 'formatters.dart';
import 'measure.dart';
import 'rig_catalogue.dart';
import 'van_state.dart';

/// Densities and typical masses, each with a source and a range — same rule as
/// `ModelParameters`: no literal weights outside this class.
class PayloadParameters {
  const PayloadParameters({
    this.waterKgPerLitre = 1.0,
    this.propaneTareKgPerKgGas = 1.05,
    this.batteryKgPerAh = const {'lifepo4': 0.12, 'agm': 0.30, 'lead': 0.26},
    this.solarKgPerWatt = 0.06,
    this.personKg = 75.0,
    this.dogKg = 25.0,
    this.conversionKg = const {
      RigSize.micro: 250.0,
      RigSize.compact: 350.0,
      RigSize.midi: 500.0,
      RigSize.large: 600.0,
      RigSize.xl: 750.0,
    },
    this.singleItemWarnFraction = 0.30,
    this.tightFraction = 0.90,
  });

  /// Fresh water is 1.000 kg/L at 4 °C and 0.998 at 20 °C. Grey water is
  /// marginally denser. One is the right number and the difference is far
  /// below the uncertainty in everything else here.
  final double waterKgPerLitre;

  /// Steel bottle tare as a multiple of the gas it holds. A 6 kg Calor bottle
  /// tares ~7.4 kg, an 11 kg ~11.5 kg, a 13 kg ~14 kg — so a shade over 1:1.
  /// Composite bottles are ~40 % lighter and will read pessimistic here.
  /// Range 0.6 (composite) – 1.15 (old steel).
  final double propaneTareKgPerKgGas;

  /// Installed mass per amp-hour at 12 V, by chemistry. A 100 Ah LiFePO₄ drop-in
  /// is 11–13 kg; a 100 Ah AGM is 28–32 kg; a 100 Ah flooded leisure battery is
  /// ~26 kg. Cabling, fusing and the BMS are not counted separately — they are
  /// inside the conversion allowance.
  final Map<String, double> batteryKgPerAh;

  /// Rigid mono panels are ~5.5 kg per 100 W; roof rails, brackets and the
  /// MPPT push it to ~6. Flexible panels are half this and will read
  /// pessimistic. Range 0.02 (flexible) – 0.08 (framed with a rack).
  final double solarKgPerWatt;

  /// Per occupant. EN 1646-2 uses 75 kg per person for motor caravan mass
  /// calculations, which is the standard European converters build to.
  final double personKg;

  /// A dog, plus crate, bowls and food. Range 10–60 kg.
  final double dogKg;

  /// The conversion itself: floor, walls, insulation, furniture, bed, water
  /// system, electrics, plus clothes, tools, food and bedding. The single
  /// largest and least knowable term — a plywood-and-pine build in a midi van
  /// lands around 500 kg, a lightweight foam-core build under 350, a full
  /// hardwood fit-out with a garage over 700.
  ///
  /// It is included rather than ignored on purpose: leaving it out makes every
  /// payload look roomy and turns this whole check into flattery.
  final Map<RigSize, double> conversionKg;

  /// A single line item above this fraction of payload is called out by name,
  /// even when the total still fits. This is the "400 L of fresh water is
  /// 400 kg" case: the total may pass because the user has not added the
  /// battery yet, and by then the tank is cut into the floor.
  final double singleItemWarnFraction;

  /// Above this fraction of payload, "you fit" is not a useful thing to say.
  final double tightFraction;
}

const kPayloadParameters = PayloadParameters();

/// One line of the weight breakdown. [name] is a UI label, [kg] is canonical.
typedef PayloadItem = ({String name, double kg});

enum PayloadSeverity {
  /// Worth knowing. Shown as a note, in the muted colour.
  note,

  /// Over the rating, or within a hair of it. Shown in the warning colour.
  warn,
}

typedef PayloadWarning = ({PayloadSeverity severity, String message});

/// The whole answer: what is on board, what the chassis allows, and what to
/// say about the gap.
class PayloadCheck {
  const PayloadCheck({
    required this.items,
    required this.totalKg,
    required this.payloadKg,
    required this.warnings,
  });

  final List<PayloadItem> items;
  final double totalKg;

  /// GVWR − kerb. Null when the rig has no factory figures, in which case
  /// there is nothing to check against and [warnings] is empty.
  final double? payloadKg;

  final List<PayloadWarning> warnings;

  Measure get total => Measure.kilograms(totalKg, step: 1);
  Measure? get payload =>
      payloadKg == null ? null : Measure.kilograms(payloadKg!, step: 1);

  /// Fraction of payload used. Null when unknown, and can exceed 1.
  double? get usedFraction =>
      payloadKg == null || payloadKg! <= 0 ? null : totalKg / payloadKg!;

  bool get isOver => usedFraction != null && usedFraction! > 1;
}

/// Weigh the build described by [v] and say what is worth saying about it.
///
/// The load case is **everything full, everyone aboard** — the state the van is
/// in when it pulls away from a service point, which is the state that has to
/// be legal.
PayloadCheck payloadCheck(
  VanState v, {
  Formats formats = defaultFormats,
  PayloadParameters params = kPayloadParameters,
}) {
  final rig = v.rig;
  final p = params;

  final gasKg = (v.bottleKg * v.bottles).toDouble();

  final items = <PayloadItem>[
    (name: 'Fresh water', kg: v.freshLitres * p.waterKgPerLitre),
    (name: 'Grey water', kg: v.greyLitres * p.waterKgPerLitre),
    (name: 'Propane', kg: gasKg + gasKg * p.propaneTareKgPerKgGas),
    (
      name: 'Battery',
      kg: v.batteryAh * (p.batteryKgPerAh[v.chem] ?? p.batteryKgPerAh['agm']!),
    ),
    (name: 'Solar', kg: v.solarW * p.solarKgPerWatt),
    (name: 'Crew', kg: v.people * p.personKg + (v.dog ? p.dogKg : 0)),
    (
      name: 'Conversion (typical)',
      kg: p.conversionKg[rig?.size ?? RigSize.midi]!,
    ),
  ];

  final totalKg = items.fold(0.0, (sum, i) => sum + i.kg);
  final payloadKg = rig?.payloadKg?.toDouble();

  // No factory figures — the manual path with blank fields, or a rig we have
  // no data for. Say nothing rather than invent a limit.
  if (payloadKg == null || payloadKg <= 0) {
    return PayloadCheck(
      items: items,
      totalKg: totalKg,
      payloadKg: null,
      warnings: const [],
    );
  }

  String kg(double v) => formats.measure(Measure.kilograms(v, step: 1));

  final warnings = <PayloadWarning>[];

  // Single heavy items first: they are the actionable ones. A tank is welded
  // in; the total can still be fixed by carrying less water.
  for (final item in items) {
    if (item.kg < payloadKg * p.singleItemWarnFraction) continue;
    if (item.name == 'Conversion (typical)') continue; // not a slider

    warnings.add((
      severity: PayloadSeverity.note,
      message:
          '${item.name} is ${kg(item.kg)} when full — '
          '${(item.kg / payloadKg * 100).round()}% of your '
          '${kg(payloadKg)} payload.',
    ));
  }

  if (totalKg > payloadKg) {
    warnings.add((
      severity: PayloadSeverity.warn,
      message:
          'Everything full and everyone aboard comes to ${kg(totalKg)} — '
          '${kg(totalKg - payloadKg)} over the ${kg(payloadKg)} this '
          '${rig!.name} is rated for. You can still build it; you would be '
          'driving it overweight.',
    ));
  } else if (totalKg > payloadKg * p.tightFraction) {
    warnings.add((
      severity: PayloadSeverity.warn,
      message:
          'Everything full comes to ${kg(totalKg)} of a ${kg(payloadKg)} '
          'payload. That leaves ${kg(payloadKg - totalKg)} for everything we '
          'have not counted.',
    ));
  }

  return PayloadCheck(
    items: items,
    totalKg: totalKg,
    payloadKg: payloadKg,
    warnings: warnings,
  );
}
