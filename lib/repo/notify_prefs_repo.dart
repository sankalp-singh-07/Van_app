import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../analytics/analytics.dart';
import '../data/app_db.dart';

/// P18's slice of the profile row: the two switches, whether the OS has been
/// asked, and when the trial clock started.
///
/// Kept out of [VanState] on purpose. `VanState` is *the van* — the thing
/// `computeAutonomy` runs on and every golden test constructs — and putting a
/// subscription date inside the model's input type would mean every fixture in
/// the suite carries one.
typedef NotifyPrefs = ({
  NotifySettings settings,
  bool permissionAsked,
  DateTime? trialStartedAt,

  /// Null until the user has answered — which is not the same as "no", and is
  /// why `Consent` has three values. See `AnalyticsCard`.
  Consent? analytics,
});

const kDefaultNotifyPrefs = (
  settings: NotifySettings(),
  permissionAsked: false,
  trialStartedAt: null,
  analytics: null,
);

/// Reads and writes the four P18 columns on `van_profiles`, and nothing else.
///
/// Separate from `ProfileRepo` because they write disjoint columns for
/// different reasons: `ProfileRepo` owns the onboarding answers and syncs them,
/// this owns preferences that are local to the device and are never synced —
/// what one phone chose to be notified about is not a fact about the van.
///
/// Every write here is an `update`, never an upsert. With no profile row there
/// is nothing to prefer, and inserting one would create a half-built van; the
/// write returns silently instead, which is what every caller wants.
class NotifyPrefsRepo {
  NotifyPrefsRepo(this._db);

  final AppDb _db;

  /// Defaults with no row at all — a user who has not finished onboarding has
  /// no preferences yet, and reading that as "notifications off" would silently
  /// change behaviour for the one install that has nothing to notify about.
  Stream<NotifyPrefs> watch() => _row().watchSingleOrNull().map(_toDomain);

  Future<NotifyPrefs> read() async => _toDomain(await _row().getSingleOrNull());

  /// Both switches at once, so "turn everything off" is one write and cannot
  /// half-apply.
  Future<void> setSettings(NotifySettings s) => _patch(
    VanProfilesCompanion(
      notifyOperational: Value(s.operational),
      notifyLifecycle: Value(s.lifecycle),
      updatedAt: Value(DateTime.now().toUtc()),
    ),
  );

  /// P29's opt-in, persisted so an answer survives a relaunch.
  ///
  /// Not idempotent-with-a-first-writer-wins like [startTrial]: consent is
  /// withdrawable by law and by design, so the last answer is the one that
  /// counts.
  Future<void> setAnalyticsConsent(Consent consent) => _patch(
    VanProfilesCompanion(
      analyticsConsent: Value(consent.name),
      updatedAt: Value(DateTime.now().toUtc()),
    ),
  );

  Future<void> markPermissionAsked() =>
      _patch(const VanProfilesCompanion(notifyPermissionAsked: Value(true)));

  /// Idempotent: the paywall's button is reachable more than once, and a trial
  /// whose end date moves every time you tap through is the exact dishonesty
  /// the E1 screen exists to avoid.
  Future<void> startTrial(DateTime at) async {
    await (_db.update(_db.vanProfiles)
          ..where((t) => t.id.equals(1))
          ..where((t) => t.trialStartedAt.isNull()))
        .write(VanProfilesCompanion(trialStartedAt: Value(at.toUtc())));
  }

  SimpleSelectStatement<$VanProfilesTable, VanProfileRow> _row() =>
      _db.select(_db.vanProfiles)..where((t) => t.id.equals(1));

  Future<void> _patch(VanProfilesCompanion patch) =>
      (_db.update(_db.vanProfiles)..where((t) => t.id.equals(1))).write(patch);

  NotifyPrefs _toDomain(VanProfileRow? r) => r == null
      ? kDefaultNotifyPrefs
      : (
          settings: NotifySettings(
            operational: r.notifyOperational,
            lifecycle: r.notifyLifecycle,
          ),
          permissionAsked: r.notifyPermissionAsked,
          trialStartedAt: r.trialStartedAt,
          // An unrecognised value — a downgrade from a later release that knew
          // a fourth state — reads as unknown, which collects nothing. Failing
          // safe here means failing closed.
          analytics: Consent.values
              .where((c) => c.name == r.analyticsConsent)
              .firstOrNull,
        );
}

/// The first-run say-once marks, and the day-over-day baseline.
///
/// An extension for the same reason `IdentityLifecycle` is one: these live on
/// `van_profiles` beside the preferences and share their rules — local to the
/// device, never synced, never part of `VanState` — but they answer to a
/// different question. A preference is what the user chose; a mark is what the
/// app has already said to them, and saying it twice is the bug they prevent.
typedef FirstRunMarks = ({
  /// The hero figure this install last saw, and when. Both null until a
  /// dashboard has rendered one.
  int? lastHeroHours,
  DateTime? lastHeroAt,
  DateTime? widgetPromptDismissedAt,
});

const kDefaultFirstRunMarks = (
  lastHeroHours: null,
  lastHeroAt: null,
  widgetPromptDismissedAt: null,
);

extension FirstRunMarking on NotifyPrefsRepo {
  Stream<FirstRunMarks> watchMarks() =>
      _row().watchSingleOrNull().map(_toMarks);

  Future<FirstRunMarks> readMarks() async =>
      _toMarks(await _row().getSingleOrNull());

  /// Remember what the user was shown, so tomorrow can be compared against it.
  ///
  /// Deliberately not `updatedAt`-bumping: this is a record of what this device
  /// displayed, not a change to the van, and marking the profile dirty would
  /// push a sync for a column that is never synced.
  Future<void> recordHero({required int hours, required DateTime at}) => _patch(
    VanProfilesCompanion(
      lastHeroHours: Value(hours),
      lastHeroAt: Value(at.toUtc()),
    ),
  );

  Future<void> dismissWidgetPrompt(DateTime at) =>
      _patch(VanProfilesCompanion(widgetPromptDismissedAt: Value(at.toUtc())));

  /// Claim the right to report `Event.trialLapsed`, once ever.
  ///
  /// Returns true exactly once per install. A read-then-write rather than a
  /// conditional update because the caller is a single lifecycle listener, not
  /// a race — and because the marker has to survive process death, which an
  /// in-memory `trackOnce` does not: an expired install relaunched daily would
  /// otherwise report a fresh lapse every morning.
  Future<bool> claimTrialLapsedReport(DateTime at) async {
    final row = await _row().getSingleOrNull();
    if (row == null || row.trialLapsedReportedAt != null) return false;
    await _patch(
      VanProfilesCompanion(trialLapsedReportedAt: Value(at.toUtc())),
    );
    return true;
  }

  FirstRunMarks _toMarks(VanProfileRow? r) => r == null
      ? kDefaultFirstRunMarks
      : (
          lastHeroHours: r.lastHeroHours,
          lastHeroAt: r.lastHeroAt,
          widgetPromptDismissedAt: r.widgetPromptDismissedAt,
        );
}
