/// The autonomy model: how long this van lasts, and what runs out first.
///
/// The value types it produces — [Resource] and [Autonomy] — live in
/// `resource.dart` and are re-exported here, so this stays the one import for
/// the whole model.
library;

import 'dart:math';

import 'consumption_estimator.dart';
import 'formatters.dart';
import 'measure.dart';
import 'model_parameters.dart';
import 'resource.dart';
import 'van_state.dart';

// The value types the model produces. Re-exported so `autonomy.dart` stays
// the single import for the whole model.
export 'resource.dart';

double? _days(double capacity, double ratePerDay) =>
    ratePerDay > 0 ? max(capacity, 0) / ratePerDay : null;

/// Usable capacity per `Resource.key`, in the resource's own canonical unit —
/// litres, litres, watt-hours, kilograms.
///
/// One definition, because two things divide by these numbers: the model, which
/// turns them into days remaining, and P14's simulation, which refills to them
/// when a day's plan says to stop. A grey tank that was 90 % usable in one and
/// 100 % in the other is how a seven-day plan ends up disagreeing with the
/// gauge above it.
///
/// A van with no grey tank gets 0, and the caller must read that as *unbounded*
/// rather than as *full* — the grey branch in [computeAutonomy] does.
Map<String, double> resourceCapacities(
  VanState s, {
  ModelParameters p = kModelParameters,
}) => {
  'water': s.freshLitres.toDouble(),
  'grey': switch (s.greyType) {
    'cassette' => s.greyLitres * p.cassetteUsableFraction,
    'black' => s.greyLitres * p.blackTankUsableFraction,
    _ => 0.0,
  },
  'power':
      s.batteryAh *
      p.nominalCellVolts *
      (p.depthOfDischarge[s.chem] ?? p.depthOfDischarge['lead']!),
  'propane': (s.bottleKg * s.bottles).toDouble(),
};

Autonomy computeAutonomy(
  VanState s, {
  Conditions conditions = const Conditions(),
  ModelParameters p = kModelParameters,
  LearnedRates learned = const LearnedRates.none(),
  Formats formats = defaultFormats,
}) {
  final people = s.people;
  final ambient = conditions.ambientC;

  // What this van's own logs have taught us, as a multiplier on each prior
  // rate. Exactly 1.0 with no logs, so there is no cold-start branch.
  double factor(String k) => learned.factorFor(k);

  /// Band width: the learned uncertainty once there is data, the prior's
  /// spread until then. This is why the band narrows as the app learns.
  double sigma(String k, double prior) =>
      learned.byResource[k]?.relativeSd ?? prior;

  String prefix(String k) =>
      learned.confidenceFor(k) == Confidence.measured ? 'measured' : 'est.';

  // --- shared derived quantities --------------------------------------------

  /// Heater run-hours per day. Drives both the heater's electrical draw and,
  /// on a propane heater, most of the propane burn.
  ///
  /// Referenced against a blend of the daily mean and the daily minimum, not
  /// the mean alone: a heater runs at night, and a 24 h mean hides the night.
  /// With no minimum in the forecast the blend collapses to the mean, which is
  /// exactly the pre-P13 behaviour — see [ModelParameters.heaterNightWeight].
  final heatingRefC =
      ambient * (1 - p.heaterNightWeight) +
      conditions.minC * p.heaterNightWeight;
  final heaterHours =
      (p.cabinSetpointC - heatingRefC).clamp(0.0, 1e6) *
      p.heaterHoursPerDegCDay;
  final heaterHoursCapped = min(heaterHours, p.heaterMaxHoursPerDay);

  // --- water ----------------------------------------------------------------

  final showerL = p.showerLitres * p.showersPerPersonPerDay * people;
  final dishesL = p.dishesLitresPerPersonPerDay * people;
  final drinkL = p.drinkingCookingLitresPerPersonPerDay * people;
  final hygieneL = p.hygieneLitresPerPersonPerDay * people;
  final dogL = s.dog ? p.dogLitresPerDay : 0.0;
  final freshUse =
      (showerL + dishesL + drinkL + hygieneL + dogL) * factor('water');

  // --- grey -----------------------------------------------------------------

  // Only water that goes down a drain becomes grey. Drinking and cooking
  // water leaves in a mug, a body, or a pan of pasta.
  final greyGen =
      (showerL + dishesL + hygieneL) * p.greyCaptureFraction * factor('grey');
  // 'none' yields 0 and is handled as unbounded below.
  final caps = resourceCapacities(s, p: p);
  final greyUsable = caps['grey']!;

  // --- power: load stack ----------------------------------------------------

  final fridgeWh =
      p.fridgeWhPerDayAt20C *
      (1 + (ambient - 20) * p.fridgeFractionPerDegC).clamp(
        p.fridgeMinFraction,
        p.fridgeMaxFraction,
      );
  final deviceWh = p.deviceWhPerPersonPerDay * people;
  final pumpWh = p.pumpWhPerPersonPerDay * people;
  final heaterWh = p.heaterFanW * heaterHoursCapped;
  final inverterWh = p.inverterIdleW * p.inverterHoursPerDay;
  final parasiticWh = p.parasiticW * 24;
  final loadWh =
      fridgeWh + deviceWh + pumpWh + heaterWh + inverterWh + parasiticWh;

  // --- power: harvest -------------------------------------------------------

  // No forecast → the prototype's flat 3.2 Wh per watt of array per day.
  // With a forecast → irradiance × derate × MPPT × panel temperature.
  final psh = conditions.peakSunHours;
  final specificYield = psh == null
      ? p.solarYieldFallbackWhPerWDay
      : psh *
            p.solarDerate *
            p.mpptEfficiency *
            (1 + p.panelTempCoeffPerDegC * (ambient + p.panelNoctRiseC - 25))
                .clamp(0.0, 1.5);
  final solarWh = s.solarW * specificYield;
  final alternatorWh = p.dcdcAmps * p.systemVolts * conditions.driveHoursPerDay;
  // The learned factor lands on the *deficit*, not the load: what a battery
  // monitor or a state-of-charge log measures is net drain, so net drain is
  // the only thing the estimator can honestly be graded against.
  final deficit = conditions.shorePower
      ? 0.0
      : max(loadWh - solarWh - alternatorWh, 0.0) * factor('power');

  final dod = p.depthOfDischarge[s.chem] ?? p.depthOfDischarge['lead']!;
  final usableWh = caps['power']!.round();

  // --- propane --------------------------------------------------------------

  final cookingKg = p.cookingKgPerPersonPerDay * people;
  final heatingKg = conditions.heaterBurnsPropane
      ? p.heaterKgPerHour * heaterHoursCapped
      : 0.0;
  final propaneUse = (cookingKg + heatingKg) * factor('propane');

  // --- assemble -------------------------------------------------------------

  // Display only. Every string below converts exactly once, here, on the way
  // out — the arithmetic above is canonical litres, kilograms and watt-hours.
  final f = formats.withSystem(s.system);
  String perDay(Measure m) => '${f.measure(m)}/day';

  final res = <Resource>[
    _band(
      key: 'water',
      label: 'Fresh water',
      tag: 'H₂O',
      capacity: s.freshLitres.toDouble(),
      rate: freshUse,
      sigma: sigma('water', p.waterSigma),
      learned: learned,
      cap: '${f.measure(s.freshWater)} capacity',
      rateText:
          '${prefix('water')} ${perDay(Measure.litres(freshUse, step: 0.1))} · '
          '${s.peopleLabel}',
      breakdown: {
        'showers': showerL,
        'dishes': dishesL,
        'drinking + cooking': drinkL,
        'hygiene': hygieneL,
        if (s.dog) 'dog': dogL,
      },
    ),
    if (s.greyType == 'none')
      Resource.unbounded(
        key: 'grey',
        label: 'Grey water',
        tag: 'GRY',
        cap: 'no grey tank',
        rate: 'drains to the ground · never a constraint',
        ratePerDay: greyGen,
        breakdown: {'generated': greyGen},
        confidence: learned.confidenceFor('grey'),
        accuracy: learned.accuracyFor('grey'),
      )
    else
      _band(
        key: 'grey',
        label: 'Grey water',
        tag: 'GRY',
        capacity: greyUsable,
        rate: greyGen,
        sigma: sigma('grey', p.greySigma),
        learned: learned,
        cap: s.greyType == 'black'
            ? '${f.measure(s.greyWater)} tank · '
                  '${f.measure(Measure.litres(greyUsable))} usable before '
                  'backflow'
            : '${f.measure(s.greyWater)} cassette · emptied at any WC',
        rateText:
            '${prefix('grey')} ${perDay(Measure.litres(greyGen, step: 0.1))} · '
            '${s.peopleLabel}',
        breakdown: {
          'shower + dishes + hygiene': showerL + dishesL + hygieneL,
          'captured': greyGen,
        },
      ),
    if (deficit <= 0)
      Resource.unbounded(
        key: 'power',
        label: 'Power',
        tag: 'PWR',
        cap:
            '${f.measure(Measure.wattHours(usableWh.toDouble()))} usable '
            '(${(dod * 100).round()}% DoD)',
        rate: conditions.shorePower
            ? 'on shore power'
            : 'charging covers daily use',
        ratePerDay: deficit,
        breakdown: {
          'load': loadWh,
          'solar': solarWh,
          'alternator': alternatorWh,
        },
        confidence: learned.confidenceFor('power'),
        accuracy: learned.accuracyFor('power'),
      )
    else
      _band(
        key: 'power',
        label: 'Power',
        tag: 'PWR',
        capacity: usableWh.toDouble(),
        rate: deficit,
        sigma: sigma('power', p.powerSigma),
        learned: learned,
        cap:
            '${f.measure(Measure.wattHours(usableWh.toDouble()))} usable '
            '(${(dod * 100).round()}% DoD)',
        rateText:
            '${prefix('power')} '
            '${perDay(Measure.wattHours(deficit))} net of charging',
        breakdown: {
          'fridge': fridgeWh,
          'devices': deviceWh,
          'water pump': pumpWh,
          'heater fan': heaterWh,
          'inverter idle': inverterWh,
          'parasitic': parasiticWh,
          'solar': -solarWh,
          'alternator': -alternatorWh,
        },
      ),
    _band(
      key: 'propane',
      label: 'Propane',
      tag: 'LPG',
      capacity: (s.bottleKg * s.bottles).toDouble(),
      rate: propaneUse,
      sigma: sigma('propane', p.propaneSigma),
      learned: learned,
      cap:
          '${s.bottles} × '
          '${f.measure(Measure.kilograms(s.bottleKg.toDouble()))} bottles',
      rateText:
          '${prefix('propane')} '
          '${perDay(Measure.kilograms(propaneUse, step: 0.01))} · '
          '${heatingKg > 0 ? 'cooking + heat' : 'cooking only'}',
      breakdown: {'cooking': cookingKg, 'heating': heatingKg},
    ),
  ];

  final bounded = res.where((r) => r.bounded).toList();
  // Water is always bounded (people ≥ 1, so freshUse > 0), so this never
  // reduces an empty list — but a van with everything unbounded would be a
  // van that never has to move, and the fallback says exactly that.
  final binding = bounded.isEmpty
      ? res.first
      : bounded.reduce((a, b) => b.days! < a.days! ? b : a);
  final contenders = bounded
      .where((r) => r.days! <= binding.days! * (1 + p.closeCallFraction))
      .toList();

  return Autonomy(
    res: res,
    binding: binding,
    contenders: contenders,
    totalHours: binding.days == null ? 14 * 24 : (binding.days! * 24).floor(),
    usableWh: usableWh,
  );
}

/// A bounded resource plus its band. The band comes from the rate's relative
/// uncertainty: a rate that could be [sigma] higher empties the tank sooner.
Resource _band({
  required String key,
  required String label,
  required String tag,
  required double capacity,
  required double rate,
  required double sigma,
  required String cap,
  required String rateText,
  required Map<String, double> breakdown,
  required LearnedRates learned,
}) {
  final mid = _days(capacity, rate);
  if (mid == null) {
    return Resource.unbounded(
      key: key,
      label: label,
      tag: tag,
      cap: cap,
      rate: rateText,
      ratePerDay: rate,
      breakdown: breakdown,
      confidence: learned.confidenceFor(key),
      accuracy: learned.accuracyFor(key),
    );
  }
  return Resource(
    key: key,
    label: label,
    tag: tag,
    days: mid,
    daysLow: _days(capacity, rate * (1 + sigma))!,
    daysHigh: _days(capacity, rate * (1 - sigma).clamp(0.05, 1.0))!,
    cap: cap,
    rate: rateText,
    ratePerDay: rate,
    breakdown: breakdown,
    confidence: learned.confidenceFor(key),
    accuracy: learned.accuracyFor(key),
  );
}
