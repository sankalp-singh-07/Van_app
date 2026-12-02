import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/app_db.dart';
import '../data/tables.dart';

/// A profile read back off disk, plus where in onboarding it was abandoned.
///
/// [step] is null once onboarding has been completed — which is also what a
/// pre-v2 row reads as, correctly: those users finished.
typedef ProfileDraft = ({VanState van, String? step});

/// The van profile: onboarding's answers.
///
/// **Written on every change, not once at the end.** The earlier design kept
/// the wizard in memory and wrote on completion, on the reasoning that eleven
/// slider drags should not be eleven writes. That reasoning was about the
/// *outbox*, and it survives here — [saveDraft] enqueues nothing. What it got
/// wrong was the failure case: a user who is killed by the OS at step 3 (which
/// on a mid-range Android backgrounded for a minute is not an edge case) came
/// back to a blank first screen and did not come back again.
///
/// A draft write is one upserted row into an already-open database. It costs
/// well under a millisecond, and [OnboardingController] coalesces slider drags
/// on top of that.
class ProfileRepo {
  ProfileRepo(this._db);

  final AppDb _db;

  Stream<VanState?> watch() => (_db.select(
    _db.vanProfiles,
  )..where((t) => t.id.equals(1))).watchSingleOrNull().map(_toDomain);

  Future<VanState?> read() async => (await readDraft())?.van;

  /// The resume path, called once in `bootstrap` before the first frame.
  Future<ProfileDraft?> readDraft() async {
    final row = await (_db.select(
      _db.vanProfiles,
    )..where((t) => t.id.equals(1))).getSingleOrNull();

    final van = _toDomain(row);
    return van == null ? null : (van: van, step: row!.onboardingStep);
  }

  /// Persist mid-onboarding progress. No outbox row: a half-answered profile
  /// is not something the server has any use for, and syncing every keystroke
  /// would be the thing the old comment was rightly afraid of.
  Future<void> saveDraft(VanState v, String step) => _db
      .into(_db.vanProfiles)
      .insertOnConflictUpdate(_companion(v, step: Value(step)));

  /// Clear the resume/funnel marker without enqueueing a sync.
  ///
  /// Same column as [saveDraft], null step, no outbox row: the profile was
  /// already synced by [save] at [VanNotifier.complete], and the funnel writer
  /// ([VanNotifier.enterRoute]) re-marks on every arrival. Called when the
  /// funnel is abandoned for home (purchase, dismiss).
  Future<void> clearStep(VanState v) => _db
      .into(_db.vanProfiles)
      .insertOnConflictUpdate(_companion(v, step: const Value(null)));

  /// Onboarding is finished. Clears the resume marker in the same transaction
  /// that enqueues the profile for sync, so there is no window in which the
  /// server has the answers but the app still thinks it is mid-flow.
  ///
  /// Row-level last-writer-wins: correct for a single user on a single device.
  /// Per-field LWW would need eleven timestamps and a merge function; revisit
  /// if multi-device editing ever ships.
  Future<void> save(VanState v) {
    final now = DateTime.now().toUtc();

    return _db.transaction(() async {
      await _db
          .into(_db.vanProfiles)
          .insertOnConflictUpdate(
            _companion(v, step: const Value(null), now: now),
          );

      await _db
          .into(_db.outbox)
          .insert(
            OutboxCompanion.insert(
              entity: 'van_profile',
              entityId: '1',
              payload: jsonEncode({
                'rigIdx': v.rigIdx,
                'units': v.system.name,
                'fresh': v.freshLitres,
                'grey': v.greyLitres,
                'greyType': v.greyType,
                'batt': v.batteryAh,
                'chem': v.chem,
                'solar': v.solarW,
                'bottle': v.bottleKg,
                'bottles': v.bottles,
                'crew': v.crew,
                'dog': v.dog,
                'heaterPropane': v.heaterBurnsPropane,
                // Deliberately absent: latitude and longitude. The location
                // primer promises "your position never leaves the phone", and
                // a payload is exactly how that promise gets broken by
                // accident. If a future feature needs it server-side, it needs
                // its own consent, not this one.
                'updatedAt': now.toIso8601String(),
              }),
              createdAt: now,
              nextRetryAt: now,
            ),
          );
    });
  }

  VanProfilesCompanion _companion(
    VanState v, {
    required Value<String?> step,
    DateTime? now,
  }) => VanProfilesCompanion.insert(
    id: const Value(1),
    rigIdx: Value(v.rigIdx),
    units: Value(v.system.name),
    freshLitres: v.freshLitres,
    greyLitres: v.greyLitres,
    greyType: GreyKind.values.byName(v.greyType),
    batteryAh: v.batteryAh,
    chemistry: Chemistry.values.byName(v.chem),
    solarW: v.solarW,
    bottleKg: v.bottleKg,
    bottleCount: v.bottles,
    crew: CrewKind.values.byName(v.crew),
    hasDog: Value(v.dog),
    latitude: Value(v.latitude),
    longitude: Value(v.longitude),
    passiveObservation: Value(v.passiveObservation),
    heaterBurnsPropane: Value(v.heaterBurnsPropane),
    onboardingStep: step,
    updatedAt: now ?? DateTime.now().toUtc(),
  );

  VanState? _toDomain(VanProfileRow? r) => r == null
      ? null
      : VanState(
          rigIdx: r.rigIdx,
          // Rows written before P6 hold 'L' or 'gal'; [UnitSystem.parse] maps
          // them, so no data migration is needed for a column whose old values
          // are still unambiguous.
          system: UnitSystem.parse(r.units),
          freshLitres: r.freshLitres,
          greyLitres: r.greyLitres,
          greyType: r.greyType.name,
          batteryAh: r.batteryAh,
          chem: r.chemistry.name,
          solarW: r.solarW,
          bottleKg: r.bottleKg,
          bottles: r.bottleCount,
          crew: r.crew.name,
          dog: r.hasDog,
          latitude: r.latitude,
          longitude: r.longitude,
          passiveObservation: r.passiveObservation,
          heaterBurnsPropane: r.heaterBurnsPropane,
        );
}
