/// Every constant the autonomy model uses, in one place, each with a source and
/// a plausible range.
///
/// The rule this file exists to enforce: **any number on screen must be
/// traceable to a field here plus a formula in `autonomy.dart`**. If you find
/// yourself typing a literal into the model, put it here instead.
///
/// `*Sigma` fields are the 1-sigma *relative* uncertainty on the resulting
/// consumption rate — roughly the spread across the cited sources, not a
/// measurement error. They produce the band returned alongside every estimate.
/// Once P5 learns from real logs, the learned rate replaces the prior and the
/// band narrows; these are the priors, not the truth.
library;

class ModelParameters {
  const ModelParameters({
    // ---- water ------------------------------------------------------------
    this.showerLitres = 10.0,
    this.showersPerPersonPerDay = 0.5,
    this.dishesLitresPerPersonPerDay = 2.5,
    this.drinkingCookingLitresPerPersonPerDay = 3.0,
    this.hygieneLitresPerPersonPerDay = 1.0,
    this.dogLitresPerDay = 2.0,
    this.waterSigma = 0.25,
    // ---- grey -------------------------------------------------------------
    this.greyCaptureFraction = 0.70,
    this.cassetteUsableFraction = 1.0,
    this.blackTankUsableFraction = 0.90,
    this.greySigma = 0.30,
    // ---- power: loads -----------------------------------------------------
    this.fridgeWhPerDayAt20C = 480.0,
    this.fridgeFractionPerDegC = 0.035,
    this.fridgeMinFraction = 0.35,
    this.fridgeMaxFraction = 2.0,
    this.deviceWhPerPersonPerDay = 120.0,
    this.pumpWhPerPersonPerDay = 15.0,
    this.inverterIdleW = 20.0,
    this.inverterHoursPerDay = 3.0,
    this.parasiticW = 8.0,
    this.heaterFanW = 40.0,
    this.cabinSetpointC = 18.0,
    this.heaterHoursPerDegCDay = 0.6,
    this.heaterMaxHoursPerDay = 16.0,
    this.heaterNightWeight = 0.5,
    // ---- power: generation & storage --------------------------------------
    this.solarYieldFallbackWhPerWDay = 3.2,
    this.solarDerate = 0.80,
    this.mpptEfficiency = 0.97,
    this.panelTempCoeffPerDegC = -0.004,
    this.panelNoctRiseC = 25.0,
    this.dcdcAmps = 30.0,
    this.systemVolts = 13.8,
    this.nominalCellVolts = 12.8,
    this.depthOfDischarge = const {'lifepo4': 0.90, 'agm': 0.50, 'lead': 0.50},
    this.powerSigma = 0.30,
    // ---- propane ----------------------------------------------------------
    this.cookingKgPerPersonPerDay = 0.07,
    this.heaterKgPerHour = 0.16,
    this.propaneSigma = 0.35,
    this.closeCallFraction = 0.10,
    this.forecastSigmaPerDay = 0.04,
    this.materialHoursThreshold = 6,
    this.heroBaselineMaxAgeDays = 3,
  });

  // ===========================================================================
  // Water — split per the design promise of "your real water use, measured".
  // A single per-person litre figure cannot learn, because a shower and a
  // kettle move independently.
  // ===========================================================================

  /// Litres for one van shower. A 12 V diaphragm pump with a low-flow head
  /// runs ~5 L/min; a disciplined wet-down/soap/rinse is ~2 min of flow.
  /// Range 6–25 L (25 = a land-dweller's habits, straight through the tank).
  final double showerLitres;

  /// Showers per person per day. Van dwellers alternate days and use gym or
  /// campsite showers. Range 0.2–1.0.
  final double showersPerPersonPerDay;

  /// Washing-up, one bowl-wash per person-day. Range 1–5 L.
  final double dishesLitresPerPersonPerDay;

  /// Drinking + cooking. EFSA adequate intake is 2.0–2.5 L/day; cooking and
  /// coffee add the rest. Range 2–4 L.
  final double drinkingCookingLitresPerPersonPerDay;

  /// Teeth, hand-washing, face. Range 0.5–2 L.
  final double hygieneLitresPerPersonPerDay;

  /// Dog. ~55 mL/kg/day for a 25 kg dog, plus bowl spill and paw-rinsing.
  /// Range 0.5–4 L.
  final double dogLitresPerDay;

  /// 1-sigma on total fresh-water rate. Dominated by shower frequency.
  final double waterSigma;

  // ===========================================================================
  // Grey — not all fresh water reaches the tank, and the tank type decides how
  // much of its volume you can actually use.
  // ===========================================================================

  /// Fraction of shower + dishes + hygiene water that lands in the grey tank.
  /// The rest is outdoor showers, campsite sinks, and evaporation. Drinking
  /// and cooking water never reaches it. Range 0.5–0.95.
  final double greyCaptureFraction;

  /// A cassette is lifted out and emptied at any WC, so the whole volume is
  /// usable — the constraint is volume, not access.
  final double cassetteUsableFraction;

  /// An integrated tank needs a dump station and is emptied before it is full,
  /// because a full tank backs up through the shower tray. Range 0.85–0.95.
  final double blackTankUsableFraction;

  /// 1-sigma on grey generation. Wider than water: capture fraction is the
  /// least observable number in the model.
  final double greySigma;

  // ===========================================================================
  // Power — the load stack, not a per-person average. Most of the draw in a
  // parked van does not scale with crew size.
  // ===========================================================================

  /// 12 V compressor fridge, ~85 L, at 20 °C ambient: ~40 W running at ~50 %
  /// duty. Range 300–700 Wh/day depending on box size and insulation.
  final double fridgeWhPerDayAt20C;

  /// Duty cycle rises roughly linearly with the ambient-to-setpoint delta:
  /// ~3.5 % more energy per °C above 20 °C, symmetric below. Range 0.02–0.05.
  final double fridgeFractionPerDegC;

  /// Floor: a compressor still cycles for door openings and thermal leaks even
  /// when the van is colder than the box.
  final double fridgeMinFraction;

  /// Ceiling: past ~40 °C the compressor is effectively continuous.
  final double fridgeMaxFraction;

  /// Phones, laptop, lights, speaker — per person, because this is the part of
  /// the stack that does scale with crew. Range 60–300 Wh.
  final double deviceWhPerPersonPerDay;

  /// Water pump: ~5 A at 12 V for ~15 min/person/day of flow.
  final double pumpWhPerPersonPerDay;

  /// Inverter no-load draw. A 2 kW inverter idles at 15–30 W doing nothing.
  final double inverterIdleW;

  /// Hours per day the inverter is switched on. Most builds leave it off.
  final double inverterHoursPerDay;

  /// Parasitic, 24 h: BMS, alarm, GPS tracker, USB sockets, phantom loads.
  /// Small and constant, which makes it the load that quietly eats a
  /// long stationary week. Range 3–20 W.
  final double parasiticW;

  /// Air heater electrical draw while running: blower + ECU on a low setting.
  /// Glow-plug start (~90 W for 2 min) is ignored — it is noise at day scale.
  final double heaterFanW;

  /// Cabin temperature below which the heater runs at all.
  final double cabinSetpointC;

  /// Heater run-hours per °C of deficit below setpoint, per day. 0.6 h/°C puts
  /// a 5 °C night at ~8 h of intermittent running. Range 0.4–0.9.
  final double heaterHoursPerDegCDay;

  /// Cap: even in a hard freeze the heater cycles rather than runs flat out.
  final double heaterMaxHoursPerDay;

  /// How much of the heating temperature comes from the daily *minimum* rather
  /// than the daily mean.
  ///
  /// P13's one correction to the load stack, and the place the model was most
  /// wrong. A heater runs at night; a 24 h mean of 8 °C over a night of 1 °C
  /// and a day of 15 °C understates the run-hours by roughly a third, and that
  /// error lands on both the electrical draw and the propane burn — the two
  /// terms a winter user notices first. Half-and-half puts the heating
  /// reference at the mean of mean and minimum, which is close to the mean
  /// overnight temperature for a normal diurnal curve. Range 0.3–0.7; zero
  /// reproduces the pre-P13 model exactly, which is what a forecast with no
  /// minimum in it gets.
  final double heaterNightWeight;

  /// Fallback specific yield when there is no irradiance forecast — the
  /// prototype's `solar * 3.2`, kept deliberately. It is ≈ 4 peak-sun-hours ×
  /// 0.80 system derate, i.e. a decent shoulder-season day. Range 1.5–5.
  final double solarYieldFallbackWhPerWDay;

  /// Soiling, wiring loss, non-optimal tilt (van roofs are flat), partial
  /// shade. Range 0.70–0.85.
  final double solarDerate;

  /// MPPT controller conversion efficiency. Range 0.94–0.98. A PWM controller
  /// would be ~0.70 — not modelled, MPPT is the default in every current build.
  final double mpptEfficiency;

  /// Panel power temperature coefficient, per °C above the 25 °C STC rating.
  /// Mono-PERC is -0.35 %/°C to -0.40 %/°C.
  final double panelTempCoeffPerDegC;

  /// Cell temperature above ambient in operation (NOCT-style rise). Roof-
  /// mounted panels with no air gap run hotter; 25 °C is the flush-mount case.
  final double panelNoctRiseC;

  /// DC-DC charger size. 30 A is the common Sterling/Victron/Renogy unit.
  final double dcdcAmps;

  /// Bus voltage while charging (12 V nominal system under charge).
  final double systemVolts;

  /// Cell voltage used to turn amp-hours into watt-hours. LiFePO₄ nominal is
  /// 12.8 V; lead-acid is 12.0 V nominal but sags, so 12.8 is the optimistic
  /// end for those chemistries — a known simplification.
  final double nominalCellVolts;

  /// Usable depth of discharge by chemistry. LiFePO₄ tolerates 90 % with
  /// negligible cycle-life cost; flooded lead and AGM are held at 50 % because
  /// deeper cycling destroys them within a season.
  final Map<String, double> depthOfDischarge;

  /// 1-sigma on the net power rate. Wide, because it is a difference of two
  /// uncertain quantities (load and harvest) and differences amplify error.
  final double powerSigma;

  // ===========================================================================
  // Propane — split, because heating tracks temperature and cooking does not.
  // ===========================================================================

  /// Cooking, per person per day. A two-person van gets ~6 weeks from an 11 kg
  /// bottle cooking only. Range 0.04–0.12 kg.
  final double cookingKgPerPersonPerDay;

  /// Propane air/space heater burn at a low-to-mid setting (~2 kW thermal,
  /// 46 MJ/kg). Range 0.10–0.25 kg/h. Zero if the heater burns diesel — see
  /// [Conditions.heaterBurnsPropane].
  final double heaterKgPerHour;

  /// 1-sigma on propane. The widest band in the model: bottle fill levels are
  /// unknown, and heating demand swings with weather more than anything else.
  final double propaneSigma;

  /// Two constraints closer than this fraction of the binding estimate are
  /// treated as indistinguishable, and the UI must name both.
  ///
  /// Deliberately *not* "the marginal bands overlap". The bands are wide and
  /// strongly correlated — water and grey are both driven by the shower term,
  /// so if showers are underestimated both shrink together and the *ordering*
  /// survives. Comparing marginal bands ignores that correlation and flags
  /// almost every van as a close call, which tells the user nothing. A gap in
  /// the point estimates is the honest test until there is enough logged data
  /// to estimate the covariance for real (P5).
  final double closeCallFraction;

  /// How much the displayed number has to move before it is worth a card.
  ///
  /// The same judgement `EstimatorParameters.shiftDaysThreshold` makes for the
  /// model — "is this worth interrupting someone for" — applied to the two
  /// changes that are not the model: the day-over-day drift of the forecast,
  /// and the difference between a plan built on real tank levels and one built
  /// on the assumption that they are full.
  ///
  /// Six hours rather than a whole day, because these two are read against a
  /// number the user saw *yesterday* rather than against a prior they never
  /// saw. A shift of a day is a discovery; six hours is the difference between
  /// leaving after breakfast and leaving after lunch, which is a real decision.
  /// Below it the honest output is nothing at all — a card that announces an
  /// hour of drift teaches people to ignore the card that announces a day of it.
  final int materialHoursThreshold;

  /// How stale the day-over-day baseline may be before the comparison is
  /// dropped rather than drawn.
  ///
  /// The card says "since yesterday". Against a baseline from last week that is
  /// simply false, and the change it would be reporting is a week of weather
  /// rather than a night of it. Beyond this the app says nothing and re-baselines.
  final int heroBaselineMaxAgeDays;

  /// Extra 1-sigma relative uncertainty added per day of forecast horizon.
  ///
  /// P14 shows a seven-day plan, and day seven is not day one. Numerical
  /// weather prediction skill for cloud cover decays roughly linearly over that
  /// window; 4 %/day puts day 7 at ~24 % additional spread on top of the
  /// resource's own rate uncertainty, which matches the spread between
  /// successive daily forecast runs for the same target day. Combined in
  /// quadrature — the two errors are independent — see `simulateDays`.
  ///
  /// This is what makes the F4 band widen with horizon instead of drawing seven
  /// equally confident days.
  final double forecastSigmaPerDay;
}

/// The environment the van is parked in. Separate from [ModelParameters]
/// (which is physics and habit) and from `VanState` (which is hardware),
/// because this is the part that changes daily and that a forecast can fill in.
class Conditions {
  const Conditions({
    this.ambientC = 15.0,
    double? minC,
    this.peakSunHours,
    this.driveHoursPerDay = 0.5,
    this.shorePower = false,
    this.heaterBurnsPropane = true,
    // A named parameter cannot be a private initializing formal, and the
    // fallback to `ambientC` is the whole point of the private field.
    // ignore: prefer_initializing_formals
  }) : _minC = minC;

  /// Mean 24 h ambient temperature, °C. Default 15 °C ≈ a European shoulder
  /// season — deliberately unremarkable, so an un-located van gets a number
  /// that is neither a summer fantasy nor an Alpine one.
  final double ambientC;

  final double? _minC;

  /// Daily minimum ambient, °C. Falls back to [ambientC] when a forecast has
  /// no minimum in it, which reproduces the pre-P13 heater model exactly — see
  /// [ModelParameters.heaterNightWeight].
  double get minC => _minC ?? ambientC;

  /// Peak sun hours from a forecast, if we have one. Null means no forecast,
  /// and the model falls back to
  /// [ModelParameters.solarYieldFallbackWhPerWDay].
  final double? peakSunHours;

  /// Driving hours per day, which is what the alternator/DC-DC charge depends
  /// on. Default 0.5 h — the model's subject is a *parked* van.
  final double driveHoursPerDay;

  /// Hooked up to mains. Removes power as a constraint entirely.
  final bool shorePower;

  /// False for a diesel air heater, which is the other half of the market and
  /// consumes no propane.
  final bool heaterBurnsPropane;

  Conditions copyWith({
    double? ambientC,
    double? minC,
    Object? peakSunHours = _unset,
    double? driveHoursPerDay,
    bool? shorePower,
    bool? heaterBurnsPropane,
  }) => Conditions(
    ambientC: ambientC ?? this.ambientC,
    minC: minC ?? _minC,
    peakSunHours: peakSunHours == _unset
        ? this.peakSunHours
        : peakSunHours as double?,
    driveHoursPerDay: driveHoursPerDay ?? this.driveHoursPerDay,
    shorePower: shorePower ?? this.shorePower,
    heaterBurnsPropane: heaterBurnsPropane ?? this.heaterBurnsPropane,
  );
}

const _unset = Object();

const kModelParameters = ModelParameters();
