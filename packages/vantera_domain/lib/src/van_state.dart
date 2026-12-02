import 'measure.dart';
import 'rig_catalogue.dart';

/// Everything the user tells us in onboarding.
///
/// Capacities are stored canonically — litres, kilograms, amp-hours, watts —
/// and every field name says so. Nothing named `fresh` crosses a boundary any
/// more: callers either do canonical arithmetic against `freshLitres`, or ask
/// for the [Measure] and let [Formats] convert once on the way to a string.
class VanState {
  const VanState({
    this.rigIdx = -1,
    this.system = UnitSystem.metric,
    this.freshLitres = 100,
    this.greyLitres = 45,
    this.greyType = 'cassette',
    this.batteryAh = 200,
    this.chem = 'lifepo4',
    this.solarW = 400,
    this.bottleKg = 11,
    this.bottles = 2,
    this.crew = 'duo',
    this.dog = false,
    this.manualRig,
    this.latitude,
    this.longitude,
    this.passiveObservation = true,
    this.heaterBurnsPropane = true,
  });

  final int rigIdx;

  /// Display only. The model never reads it — see [Measure].
  final UnitSystem system;

  final int freshLitres;
  final int greyLitres;

  /// cassette | black | none
  final String greyType;

  /// Amp-hours.
  final int batteryAh;

  /// lifepo4 | agm | lead
  final String chem;

  /// Watts.
  final int solarW;

  /// Kilograms per bottle.
  final int bottleKg;
  final int bottles;

  /// solo | duo | kids
  final String crew;
  final bool dog;

  /// Filled in by the "Something else" path. When set it takes precedence over
  /// [rigIdx], so the manual entry survives the user tapping back into the
  /// picker and out again.
  final Rig? manualRig;

  /// Where the van is, if the user let us find out. Solar yield swings by more
  /// than 3× between 60°N in December and 37°N in June, so latitude is the
  /// single most valuable optional fact in this state.
  ///
  /// Null means "we did not ask, or the user said no". The app is fully
  /// functional either way — the model falls back to
  /// `ModelParameters.solarYieldFallbackWhPerWDay`.
  final double? latitude;
  final double? longitude;

  /// P12's one switch: may the phone observe for itself?
  ///
  /// Off means no position sampling, no day classification and no prompts. On
  /// is the default, because it grants nothing the user has not already granted
  /// — it runs on the same `whenInUse` permission, in the foreground only, and
  /// with location refused it does nothing regardless.
  final bool passiveObservation;

  /// Whether the heater burns propane. False means diesel.
  ///
  /// [Conditions.heaterBurnsPropane] has always existed; what did not exist was
  /// anywhere for the user to answer it, so every van in the app was treated as
  /// propane-heated. In cold weather the heater is most of the propane rate, so
  /// for a diesel-heated van that assumption did not merely shade the figure —
  /// it routinely made propane the *binding* constraint, out of a burn that was
  /// not happening.
  ///
  /// Defaults true, which is what the app computed before this field existed.
  /// An install upgrading to schema v8 sees its number move by nothing at all.
  final bool heaterBurnsPropane;

  /// Whether we have a position at all. One name for the check, so the UI does
  /// not spread `latitude != null` across five screens.
  bool get hasLocation => latitude != null && longitude != null;

  VanState copyWith({
    int? rigIdx,
    UnitSystem? system,
    int? freshLitres,
    int? greyLitres,
    String? greyType,
    int? batteryAh,
    String? chem,
    int? solarW,
    int? bottleKg,
    int? bottles,
    String? crew,
    bool? dog,
    Rig? manualRig,
    double? latitude,
    double? longitude,
    bool? passiveObservation,
    bool? heaterBurnsPropane,
  }) => VanState(
    rigIdx: rigIdx ?? this.rigIdx,
    system: system ?? this.system,
    freshLitres: freshLitres ?? this.freshLitres,
    greyLitres: greyLitres ?? this.greyLitres,
    greyType: greyType ?? this.greyType,
    batteryAh: batteryAh ?? this.batteryAh,
    chem: chem ?? this.chem,
    solarW: solarW ?? this.solarW,
    bottleKg: bottleKg ?? this.bottleKg,
    bottles: bottles ?? this.bottles,
    crew: crew ?? this.crew,
    dog: dog ?? this.dog,
    manualRig: manualRig ?? this.manualRig,
    latitude: latitude ?? this.latitude,
    longitude: longitude ?? this.longitude,
    passiveObservation: passiveObservation ?? this.passiveObservation,
    heaterBurnsPropane: heaterBurnsPropane ?? this.heaterBurnsPropane,
  );

  /// Forget the position. Not expressible through [copyWith], whose `??` can
  /// only ever set a value — the "user changed their mind and revoked" path
  /// needs an explicit door.
  VanState withoutLocation() => VanState(
    rigIdx: rigIdx,
    system: system,
    freshLitres: freshLitres,
    greyLitres: greyLitres,
    greyType: greyType,
    batteryAh: batteryAh,
    chem: chem,
    solarW: solarW,
    bottleKg: bottleKg,
    bottles: bottles,
    crew: crew,
    dog: dog,
    manualRig: manualRig,
    passiveObservation: passiveObservation,
    heaterBurnsPropane: heaterBurnsPropane,
  );

  /// Select a rig *and* adopt its typical systems.
  ///
  /// The defaults move only when the rig actually changes. Re-tapping the van
  /// you already chose — which is what happens when someone walks back through
  /// onboarding to fix a typo — must not silently throw away the tank sizes
  /// they just set.
  VanState withRig(int index) {
    if (index == rigIdx) return this;

    final size = (index >= 0 && index < rigs.length)
        ? rigs[index].size
        : RigSize.midi;

    return copyWith(
      rigIdx: index,
      freshLitres: size.freshLitres,
      greyLitres: size.greyLitres,
      batteryAh: size.batteryAh,
      solarW: size.solarW,
      bottleKg: size.bottleKg,
      bottles: size.bottles,
    );
  }

  Rig? get rig =>
      manualRig ?? (rigIdx >= 0 && !isManualRig ? rigs[rigIdx] : null);

  /// The "Something else" entry in [rigs] — the one with no factory data.
  bool get isManualRig => rigIdx == kManualRigIndex;

  String get rigShort => rig?.name ?? 'Sprinter';

  int get people => const {'solo': 1, 'duo': 2, 'kids': 3}[crew]!;

  String get peopleLabel =>
      const {
        'solo': 'one person',
        'duo': 'two people',
        'kids': 'two + kids',
      }[crew]! +
      (dog ? ' + dog' : '');

  // ---- the boundary: quantities leave here carrying their unit --------------

  /// Step 5, because that is the slider's resolution — see [Measure.step].
  Measure get freshWater => Measure.litres(freshLitres.toDouble(), step: 5);
  Measure get greyWater => Measure.litres(greyLitres.toDouble(), step: 5);
  Measure get propane =>
      Measure.kilograms((bottleKg * bottles).toDouble(), step: 1);

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VanState &&
          other.rigIdx == rigIdx &&
          other.system == system &&
          other.freshLitres == freshLitres &&
          other.greyLitres == greyLitres &&
          other.greyType == greyType &&
          other.batteryAh == batteryAh &&
          other.chem == chem &&
          other.solarW == solarW &&
          other.bottleKg == bottleKg &&
          other.bottles == bottles &&
          other.crew == crew &&
          other.dog == dog &&
          other.manualRig == manualRig &&
          other.latitude == latitude &&
          other.longitude == longitude &&
          other.passiveObservation == passiveObservation &&
          other.heaterBurnsPropane == heaterBurnsPropane;

  @override
  int get hashCode => Object.hash(
    rigIdx,
    system,
    freshLitres,
    greyLitres,
    greyType,
    batteryAh,
    chem,
    solarW,
    bottleKg,
    bottles,
    crew,
    dog,
    manualRig,
    latitude,
    longitude,
    passiveObservation,
    heaterBurnsPropane,
  );
}
