/// The base-vehicle catalogue.
///
/// Figures are **nominal manufacturer base-spec**: the wheelbase and roof
/// height off the brochure, the kerb weight of the panel-van variant in its
/// lightest trim, and the standard GVWR for that market. Real vehicles vary by
/// trim, drivetrain and options — which is exactly why every screen that shows
/// a payload figure also shows where it came from, and why the manual-entry
/// path exists. A user with a V5C or a door-jamb sticker should always be able
/// to override us.
///
/// The catalogue is deliberately flat data, not a database table: it changes
/// when we ship a build, never at runtime, and a table would need a sync path,
/// a migration and a conflict policy for information that is the same for every
/// user on earth.
library;

import 'measure.dart';

// The rows themselves. Re-exported so `rig_catalogue.dart` stays the one
// import anybody needs — splitting the file must not split its API.
export 'rig_data.dart';

/// Size class. It exists for one reason: it decides the default tank, battery
/// and solar figures the systems screen opens with.
///
/// Getting those defaults close is what makes the "Something else" path rare,
/// and a rare "Something else" path is what makes onboarding finish in a
/// minute. The classes are cut by *usable interior volume*, not by GVWR — a
/// 7 t Iveco Daily and a 3.5 t Ducato of the same length hold the same water.
enum RigSize {
  /// Car-derived and compact panel vans. Weekender builds, no shower.
  micro(
    freshLitres: 45,
    greyLitres: 20,
    batteryAh: 100,
    solarW: 150,
    bottleKg: 6,
    bottles: 1,
  ),

  /// Mid-size panel vans (Transit Custom, Trafic, Vito, Proace). Fixed bed,
  /// portable toilet, usually no indoor shower.
  compact(
    freshLitres: 70,
    greyLitres: 30,
    batteryAh: 150,
    solarW: 250,
    bottleKg: 6,
    bottles: 1,
  ),

  /// The centre of the market: L2H2 Sprinter, Ducato, Master, Transit.
  midi(
    freshLitres: 100,
    greyLitres: 45,
    batteryAh: 200,
    solarW: 400,
    bottleKg: 11,
    bottles: 2,
  ),

  /// Long-wheelbase high-roof. Full wet room, garage, permanent bed.
  large(
    freshLitres: 130,
    greyLitres: 60,
    batteryAh: 300,
    solarW: 600,
    bottleKg: 11,
    bottles: 2,
  ),

  /// Extended-length and heavy-chassis conversions. Off-grid for weeks.
  xl(
    freshLitres: 170,
    greyLitres: 80,
    batteryAh: 400,
    solarW: 800,
    bottleKg: 13,
    bottles: 2,
  );

  const RigSize({
    required this.freshLitres,
    required this.greyLitres,
    required this.batteryAh,
    required this.solarW,
    required this.bottleKg,
    required this.bottles,
  });

  final int freshLitres;
  final int greyLitres;
  final int batteryAh;
  final int solarW;
  final int bottleKg;
  final int bottles;
}

/// The manual-entry field a [RigIssue] is about.
enum RigField { wheelbase, roofHeight, kerbWeight, gvwr }

/// What was wrong with a set of manual specs.
enum RigIssueKind {
  /// The field was left blank.
  missing,

  /// Outside the plausible range in [RigIssue.range] — a typo, not a van.
  outOfRange,

  /// GVWR at or below kerb weight: the payload would be zero or negative.
  payloadNotPositive,
}

/// One rejected spec, with the range the UI can quote back.
typedef RigIssue = ({RigIssueKind kind, RigField field, (int, int) range});

class Rig {
  const Rig(
    this.name,
    this.sub, {
    this.wheelbaseMm,
    this.roofMm,
    this.kerbKg,
    this.gvwrKg,
    this.size = RigSize.midi,
  });

  final String name;
  final String sub;
  final int? wheelbaseMm;
  final int? roofMm;
  final int? kerbKg;
  final int? gvwrKg;

  /// Decides the systems screen's opening figures. [RigSize.midi] for a
  /// manually entered rig — it is the modal build and therefore the least
  /// wrong guess when we know nothing.
  final RigSize size;

  // Wheelbase and roof height stay in millimetres in every market — they are
  // quoted off a factory spec sheet, not measured by the user — so they are
  // not [Measure]s and never convert.
  Measure? get kerb =>
      kerbKg == null ? null : Measure.kilograms(kerbKg!.toDouble(), step: 1);
  Measure? get gvwr =>
      gvwrKg == null ? null : Measure.kilograms(gvwrKg!.toDouble(), step: 1);
  Measure? get payload => gvwrKg == null || kerbKg == null
      ? null
      : Measure.kilograms((gvwrKg! - kerbKg!).toDouble(), step: 1);

  int? get payloadKg =>
      gvwrKg == null || kerbKg == null ? null : gvwrKg! - kerbKg!;

  /// What the search box matches against. Precomputed at const-construction
  /// time is not possible, so it is a getter — the list is 60-odd entries and
  /// the filter runs on a keystroke, which is nothing.
  String get searchText => '$name $sub'.toLowerCase();

  /// Plausible ranges for the manual-entry form. Anything outside them is a
  /// typo — a 400 mm wheelbase or a 40 t kerb weight is not a van, and letting
  /// it through would produce a confident number from nonsense.
  static const wheelbaseRangeMm = (2000, 5500);
  static const roofRangeMm = (1500, 3200);
  static const kerbRangeKg = (1000, 5000);
  static const gvwrRangeKg = (1500, 7500);

  /// Null when valid; otherwise why not, as data rather than a sentence — this
  /// package cannot see the app's localisations, so the UI owns the words.
  /// Same thresholds and same first-failure-wins order as always.
  static RigIssue? validate({
    required int? wheelbaseMm,
    required int? roofMm,
    required int? kerbKg,
    required int? gvwrKg,
  }) {
    RigIssue? range(RigField field, int? v, (int, int) r) {
      if (v == null) {
        return (kind: RigIssueKind.missing, field: field, range: r);
      }
      if (v < r.$1 || v > r.$2) {
        return (kind: RigIssueKind.outOfRange, field: field, range: r);
      }
      return null;
    }

    return range(RigField.wheelbase, wheelbaseMm, wheelbaseRangeMm) ??
        range(RigField.roofHeight, roofMm, roofRangeMm) ??
        range(RigField.kerbWeight, kerbKg, kerbRangeKg) ??
        range(RigField.gvwr, gvwrKg, gvwrRangeKg) ??
        (gvwrKg! <= kerbKg!
            ? (
                kind: RigIssueKind.payloadNotPositive,
                field: RigField.gvwr,
                range: gvwrRangeKg,
              )
            : null);
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Rig &&
          other.name == name &&
          other.sub == sub &&
          other.wheelbaseMm == wheelbaseMm &&
          other.roofMm == roofMm &&
          other.kerbKg == kerbKg &&
          other.gvwrKg == gvwrKg &&
          other.size == size;

  @override
  int get hashCode =>
      Object.hash(name, sub, wheelbaseMm, roofMm, kerbKg, gvwrKg, size);
}

// ── the catalogue ────────────────────────────────────────────────────────────
//
// Ordering is *not* alphabetical. The first eight are the vehicles that account
// for most conversions in Europe, because a picker that opens on the answer is
// faster than a picker that opens on Abarth. Everything after that is grouped
// by market and manufacturer, and the search box is the real navigation.
//
// Index stability matters: `VanProfiles.rigIdx` stores a position in this list.
// **Append, never insert or reorder** — a shifted index silently gives an
// existing user a different van. "Something else" is found by identity
// ([kManualRig]), not by position, so it is free to sit at the end.
