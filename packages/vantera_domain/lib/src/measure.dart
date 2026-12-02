/// Quantities that know what they are measured in.
///
/// The rule this file exists to enforce: **a number crossing a boundary
/// carries its unit**. The old code had `int litres` and a `× 0.264` at the
/// display layer, which is how you end up showing a UK van-lifer US gallons
/// and never hearing about it, or converting twice and losing 8 %.
///
/// Storage and arithmetic stay canonical — litres, kilograms, watt-hours,
/// Celsius, kilometres — because a model that converts mid-calculation is a
/// model with rounding error baked into it. [Measure.to] is the *only*
/// conversion, and it happens on the way to a string.
library;

import 'dart:math';

enum Dimension { volume, mass, energy, temperature, distance }

/// Every unit the app can display, with its conversion to the dimension's
/// canonical unit as `canonical = value × factor + offset`.
enum Unit {
  // ---- volume, canonical litre ---------------------------------------------
  litre(Dimension.volume, 1, 'L'),

  /// US liquid gallon: 231 in³ exactly.
  usGallon(Dimension.volume, 3.785411784, 'gal'),

  /// Imperial gallon: 4.54609 L exactly (1985 Weights and Measures Act).
  /// **20 % larger than a US gallon.** A 100 L tank is 26.4 US gal but 22.0
  /// UK gal, and a UK van-lifer shown the US figure will notice immediately.
  ukGallon(Dimension.volume, 4.54609, 'gal'),

  // ---- mass, canonical kilogram --------------------------------------------
  kilogram(Dimension.mass, 1, 'kg'),
  pound(Dimension.mass, 0.45359237, 'lb'),

  // ---- energy, canonical watt-hour -----------------------------------------
  wattHour(Dimension.energy, 1, 'Wh'),
  kilowattHour(Dimension.energy, 1000, 'kWh'),

  // ---- temperature, canonical Celsius --------------------------------------
  celsius(Dimension.temperature, 1, '°C'),
  fahrenheit(Dimension.temperature, 5 / 9, '°F', offset: -160 / 9),

  // ---- distance, canonical kilometre ---------------------------------------
  kilometre(Dimension.distance, 1, 'km'),
  mile(Dimension.distance, 1.609344, 'mi');

  const Unit(this.dimension, this.factor, this.symbol, {this.offset = 0});

  final Dimension dimension;

  /// Multiply a value in this unit by [factor] to reach the canonical unit.
  final double factor;

  /// Added *after* scaling. Non-zero only for temperature.
  final double offset;

  final String symbol;

  double toCanonical(double v) => v * factor + offset;

  double fromCanonical(double v) => (v - offset) / factor;
}

/// The three systems a van dweller actually uses. Not two — the UK uses
/// imperial gallons, metric propane bottles, Celsius and miles all at once,
/// and a two-way metric/US toggle gets every one of those wrong.
enum UnitSystem {
  metric({
    Dimension.volume: Unit.litre,
    Dimension.mass: Unit.kilogram,
    Dimension.energy: Unit.wattHour,
    Dimension.temperature: Unit.celsius,
    Dimension.distance: Unit.kilometre,
  }, 'Metric'),

  usCustomary({
    Dimension.volume: Unit.usGallon,
    Dimension.mass: Unit.pound,
    Dimension.energy: Unit.wattHour,
    Dimension.temperature: Unit.fahrenheit,
    Dimension.distance: Unit.mile,
  }, 'US'),

  /// Great Britain: imperial gallons and miles, but propane is sold by the
  /// kilogram and the weather is in Celsius.
  imperial({
    Dimension.volume: Unit.ukGallon,
    Dimension.mass: Unit.kilogram,
    Dimension.energy: Unit.wattHour,
    Dimension.temperature: Unit.celsius,
    Dimension.distance: Unit.mile,
  }, 'UK');

  const UnitSystem(this._units, this.label);

  final Map<Dimension, Unit> _units;
  final String label;

  Unit unitFor(Dimension d) => _units[d]!;

  /// Tolerant of the pre-P6 stored values, which were the display strings
  /// `'L'` and `'gal'`. Those rows are already in users' databases; rejecting
  /// them would mean a migration to rewrite data that maps cleanly.
  static UnitSystem parse(String? s) => switch (s) {
    'gal' || 'us' || 'usCustomary' => usCustomary,
    'imperial' || 'uk' => imperial,
    _ => metric,
  };
}

/// A number that knows its unit and how precisely it is known.
class Measure {
  const Measure(this.value, this.unit, {this.step = 1});

  /// A quantity stored canonically — the form everything inside the model uses.
  const Measure.litres(double v, {double step = 1})
    : this(v, Unit.litre, step: step);
  const Measure.kilograms(double v, {double step = 1})
    : this(v, Unit.kilogram, step: step);
  const Measure.wattHours(double v, {double step = 1})
    : this(v, Unit.wattHour, step: step);
  const Measure.celsius(double v, {double step = 1})
    : this(v, Unit.celsius, step: step);
  const Measure.kilometres(double v, {double step = 1})
    : this(v, Unit.kilometre, step: step);

  final double value;
  final Unit unit;

  /// How precisely the *source* value is known, in [unit]. A tank the user
  /// picked off a 5 L slider has a step of 5; showing it as "26.42 gal" would
  /// claim precision that was never entered. The step converts along with the
  /// value, and the display rounds to it — this is the whole rounding policy.
  final double step;

  Dimension get dimension => unit.dimension;

  double get canonical => unit.toCanonical(value);

  /// Convert. This is the only conversion in the codebase, and it happens
  /// once, on the way to a string — never on the way into a calculation, and
  /// never on an already-converted value.
  Measure to(Unit target) {
    assert(
      target.dimension == dimension,
      'cannot convert ${unit.name} to ${target.name}',
    );
    if (target == unit) return this;
    return Measure(
      target.fromCanonical(canonical),
      target,
      // Only the scale carries over; an offset shifts a value, not a
      // resolution. 1 °C of precision is 1.8 °F of precision.
      step: step * unit.factor / target.factor,
    );
  }

  Measure inSystem(UnitSystem system) => to(system.unitFor(dimension));

  /// Decimal places that [step] justifies: enough to show the step, never
  /// more. 5 L → 0 places; 0.264 gal → 1; capped at 3 because nobody needs a
  /// millilitre of grey tank.
  int get decimals => step <= 0 ? 0 : (-log(step) / ln10).ceil().clamp(0, 3);

  @override
  String toString() => '${value.toStringAsFixed(decimals)} ${unit.symbol}';
}

/// A canonical stored double, re-attached to the unit its resource is measured
/// in.
///
/// The boundary between "the model does arithmetic in litres" and "the user
/// reads gallons". One definition, because two of them is how a notification
/// ends up quoting litres on a screen showing gallons. Keyed by
/// `Resource.key` — water | grey | power | propane.
Measure canonicalMeasure(String resourceKey, double amount) =>
    switch (resourceKey) {
      'power' => Measure.wattHours(amount),
      'propane' => Measure.kilograms(amount),
      _ => Measure.litres(amount),
    };
