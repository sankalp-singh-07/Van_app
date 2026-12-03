import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' show SqliteException;
// `part` files share this library's scope, and the generated data classes name
// `DayMode` — a `show` on tables.dart's own import does not reach them.
import 'package:vantera_domain/vantera_domain.dart'
    show DayMode, EntitlementState;

import 'account_tables.dart';
import 'db_key.dart';
import 'schema_versions.dart';
import 'service_tables.dart';
import 'tables.dart';

part 'app_db.g.dart';

@DriftDatabase(
  tables: [
    VanProfiles,
    LogEntries,
    ResourceLevels,
    Outbox,
    ServicePoints,
    ServiceReports,
    MapRegions,
    ForecastCache,
    DayContexts,
    Notifications,
    Identities,
    Entitlements,
  ],
)
class AppDb extends _$AppDb {
  AppDb(super.e);

  /// In-memory database for tests. No key, no file, no keystore.
  AppDb.forTesting(super.e);

  /// Bump this and re-run the schema dump; `test/migration_test.dart` reads it
  /// to generate one case per released version.
  static const latestSchemaVersion = 8;

  @override
  int get schemaVersion => latestSchemaVersion;

  /// The migration chain lives outside the class — it is 100 lines of history
  /// that the size gate is right to say does not belong in a class body, and
  /// it reads better as one continuous story anyway.
  @override
  MigrationStrategy get migration => _migration(this);
}

/// Every released version gets a step. See `test/migration_test.dart`, which
/// generates one case per hop and asserts the data survives each one.
MigrationStrategy _migration(AppDb db) => MigrationStrategy(
  onCreate: (m) async {
    await m.createAll();
    // Seed the derived table so the home screen always has rows to read,
    // even before the first log entry exists.
    for (final r in ResourceKind.values) {
      await db
          .into(db.resourceLevels)
          .insert(
            ResourceLevelsCompanion.insert(
              resource: r,
              level: 0,
              asOf: DateTime.now().toUtc(),
            ),
          );
    }
  },
  // Every released version gets a step here. `drift_dev schema steps`
  // generates the scaffolding; test/migration_test.dart proves each hop.
  //
  // `stepByStep` hands each step the *frozen* schema for that version, so a
  // migration written today keeps meaning what it meant today — the classic
  // way a migration chain rots is a step that reaches for the live table
  // definition and silently changes shape three releases later.
  onUpgrade: stepByStep(
    // v1 → v2: onboarding stops being a transient wizard. The answers were
    // already columns; what was missing was somewhere to record *where the
    // user got to*, so a process death mid-flow resumes instead of starting
    // over. Latitude and longitude arrive in the same step because the
    // location primer is the step that would otherwise have nowhere to put
    // its answer.
    //
    // All three are nullable with no default, so existing rows migrate
    // untouched and read back as "finished onboarding, no location" — which
    // is exactly what a v1 profile row means.
    from1To2: (m, schema) async {
      await m.addColumn(schema.vanProfiles, schema.vanProfiles.latitude);
      await m.addColumn(schema.vanProfiles, schema.vanProfiles.longitude);
      await m.addColumn(schema.vanProfiles, schema.vanProfiles.onboardingStep);
    },
    // v2 → v3: P12. The phone starts contributing observations of its own.
    //
    // `day_contexts` is new and empty, which is the correct state for every
    // existing install — nothing is backfilled, because there are no historic
    // fixes to classify and inventing driving days would be inventing
    // alternator charge. The estimator reads a missing day as "no context"
    // and uses the flat prior, which is exactly v2's behaviour.
    //
    // `passive_observation` defaults to true so an upgrading user gets the
    // feature, and gets it under the same `whenInUse` permission they already
    // granted or already refused. Nothing new is asked for at upgrade.
    from2To3: (m, schema) async {
      await m.createTable(schema.dayContexts);
      await m.addColumn(
        schema.vanProfiles,
        schema.vanProfiles.passiveObservation,
      );
    },
    // v3 → v4: P15–P17. `service_points` stops being a stub with a name and
    // a coordinate and becomes the thing the finder ranks, filters and
    // attributes.
    //
    // Every added column has a default, so the rows an existing install
    // already has — which is none, because nothing wrote them before this
    // release — would migrate to "unknown everything", which is the correct
    // reading of a row from before the columns existed.
    from3To4: (m, schema) async {
      final p = schema.servicePoints;
      for (final c in [
        p.services,
        p.isFree,
        p.heightBarrierCm,
        p.lastConfirmedAt,
        p.confirmations,
        p.blockedAt,
        p.source,
        p.licence,
      ]) {
        // Idempotent: a previous half-run that added some columns must not
        // fail the retry on a duplicate-column error.
        try {
          await m.addColumn(p, c);
        } on Object catch (e) {
          if (!e.toString().toLowerCase().contains('duplicate')) rethrow;
        }
      }

      // `service_reports` is recreated rather than altered. It gains a
      // NOT NULL UNIQUE `dedupe_key`, and SQLite can add neither a unique
      // constraint nor a NOT NULL column without a default via ALTER TABLE.
      // A recreate is safe here and only here: no code path in any released
      // version ever inserted a row, so there is nothing to preserve. The
      // guard below makes that assumption loud: if a row ever exists, the
      // migration fails instead of silently discarding a contribution, and
      // the fix is a TableMigration with a `columnTransformer`, not a drop.
      final existing = await db
          .customSelect('SELECT COUNT(*) AS c FROM service_reports')
          .getSingle();
      if ((existing.read<int>('c')) > 0) {
        throw StateError(
          'from3To4: service_reports is not empty; '
          'replace the drop with a TableMigration preserving rows',
        );
      }
      await m.drop(schema.serviceReports);
      await m.createTable(schema.serviceReports);
      await m.createIndex(schema.serviceReportByPoint);

      await m.createTable(schema.mapRegions);
    },
    // v4 → v5: P18. The app is allowed to speak while it is closed.
    //
    // `notifications` is new and empty, which reads correctly for an
    // upgrading install: nothing has been said yet, so nothing is deduped
    // against and the weekly cap starts fresh.
    //
    // The two category switches default to true, which changes nothing on
    // its own — `notify_permission_asked` defaults to false, so an upgrading
    // user is asked at their next logged fill exactly like a new one, and
    // until they say yes the switches decide nothing. `trial_started_at` is
    // null, which is the honest reading of every existing row: we never
    // recorded when their trial began, so no lifecycle notification is
    // scheduled for them rather than one guessed from the install date.
    from4To5: (m, schema) async {
      await m.createTable(schema.notifications);
      final p = schema.vanProfiles;
      for (final c in [
        p.notifyOperational,
        p.notifyLifecycle,
        p.notifyPermissionAsked,
        p.trialStartedAt,
      ]) {
        await m.addColumn(p, c);
      }
    },
    // v5 → v6: P21 and P23. The install gets a name, and the subscription
    // gets somewhere to be remembered offline.
    //
    // Both tables are new and both are seeded lazily by their repositories
    // rather than here — `IdentityRepo.ensure` and `EntitlementRepo.read`
    // insert the singleton row on first read. That is one code path for a
    // fresh install and an upgrading one, instead of a migration that seeds
    // and an `onCreate` that seeds the same thing slightly differently.
    //
    // Nothing is backfilled and nothing is asked of the user: an upgrading
    // install reads back as "anonymous, never linked, no entitlement", which
    // is precisely what a v5 install was.
    from5To6: (m, schema) async {
      await m.createTable(schema.identities);
      await m.createTable(schema.entitlements);
    },
    // v6 → v7: P29. Analytics consent gets somewhere to live.
    //
    // Nullable with no default, which reads as `Consent.unknown` for every
    // existing install — and that is the only correct reading. Defaulting it to
    // 'denied' would be a decision the user never made, and defaulting it to
    // 'granted' would begin collecting from people who were never asked. Both
    // are the failure the opt-in exists to prevent; "we have not asked you yet"
    // is the truth, and the switch on the build screen is what asks.
    from6To7: (m, schema) async {
      await m.addColumn(
        schema.vanProfiles,
        schema.vanProfiles.analyticsConsent,
      );
    },
    // v7 → v8: the first 48 hours get somewhere to remember what they already
    // said, and the model stops asserting one thing it never asked.
    //
    // `heater_burns_propane` defaults **true**, which is the value the app has
    // hardcoded since P4. An upgrading install's number therefore does not move
    // by one hour on upgrade — the column changes what the app is able to ask,
    // not what it currently believes. Only a user who answers "diesel" sees a
    // different propane constraint, and for them the old one was fiction.
    //
    // The four say-once and baseline columns are nullable with no default, and
    // null is the correct reading of every existing row: we have not shown this
    // user a hero figure to compare against, have not offered them the widget,
    // and have not reported a lapse for them. Defaulting any of them to a
    // timestamp would suppress a card the user has never seen; defaulting
    // `last_hero_hours` to zero would make the next render claim their
    // autonomy had changed by all of it.
    //
    // `identities.installed_at` is nullable for the same reason and one more:
    // there is no honest value to backfill. Every other column on that row has
    // been rewritten by linking or signing out, so an upgrading install's
    // install date is genuinely unknown, and the funnel omits
    // `daysSinceInstall` rather than reporting the date of the migration.
    from7To8: (m, schema) async {
      final p = schema.vanProfiles;
      for (final c in [
        p.heaterBurnsPropane,
        p.lastHeroHours,
        p.lastHeroAt,
        p.widgetPromptDismissedAt,
        p.trialLapsedReportedAt,
      ]) {
        await m.addColumn(p, c);
      }
      await m.addColumn(schema.identities, schema.identities.installedAt);
    },
  ),
  beforeOpen: (details) async {
    // Only `service_reports.service_point_id` is a declared FK (references
    // `service_points.id`, default NO ACTION): points are soft-deleted and
    // bundle reloads rewrite them, so CASCADE would delete contributions and
    // SET NULL has no nullable column to target. `resource_levels.last_entry_id`
    // is intentionally unenforced too — levels are rewritten by fold and the
    // pointer is nulled when empty, so a constraint would only turn a stale
    // pointer into a write failure. Orphans are swept in code instead: see
    // `sweepOrphanReports` in `service_repo.dart`.
    await db.customStatement('PRAGMA foreign_keys = ON');
  },
);

/// Opens the real, encrypted database.
///
/// Encryption comes from the `sqlite3mc` build hook declared in pubspec.yaml,
/// not from a plugin: `sqlite3_flutter_libs` and `sqlcipher_flutter_libs` are
/// both EOL no-ops under sqlite3 3.x, and drift has not needed them since
/// 2.32.
///
/// When the stored key does not open the file — an iOS device restore migrates
/// the database but not its keychain item, Android can invalidate the keystore
/// under both — the unreadable vault is moved aside as `.orphaned-<timestamp>`
/// rather than deleted, a fresh vault is created under a *freshly read* key,
/// and [DbKeyStore.markRecoveredAfterLoss] records the loss so the UI can say
/// so once instead of the data vanishing silently.
///
/// Re-reading the key after the reset is load-bearing: recovering with the
/// first-read value built the new vault under a key nothing had persisted,
/// so every later launch failed to open the previous session's file and
/// discarded it — a wipe on every launch, forever.
Future<AppDb> openAppDb({DbKeyStore keys = const DbKeyStore()}) async {
  QueryExecutor executor(String keyHex) => driftDatabase(
    name: 'vantera',
    native: DriftNativeOptions(
      // Raw key form — see DbKeyStore.readOrCreate for why this is not a
      // passphrase.
      setup: (raw) {
        raw.execute('PRAGMA key = "x\'$keyHex\'"');
        raw.execute('PRAGMA journal_mode = WAL');
        raw.execute('PRAGMA synchronous = NORMAL');
      },
    ),
  );

  Future<AppDb> probe(String keyHex) async {
    final db = AppDb(executor(keyHex));
    try {
      // Force a real read so a wrong key fails here rather than at first query.
      await db.customSelect('SELECT count(*) FROM sqlite_master').get();
      return db;
    } on Object {
      await db.close();
      rethrow;
    }
  }

  try {
    return await probe(await keys.readOrCreate());
  } on SqliteException catch (e) {
    // "file is not a database" — the file exists but the key does not open it.
    if (!_isBadKey(e)) rethrow;
    return _recoverUnreadableVault(keys, executor);
  } on StoredKeyCorrupt {
    // The stored value cannot be a raw key at all. Same recovery: the vault
    // is preserved aside either way, and the corrupt value leaves only via
    // the reset below — never by being silently overwritten.
    return _recoverUnreadableVault(keys, executor);
  }
}

bool _isBadKey(SqliteException e) =>
    e.resultCode == 26 || // SQLITE_NOTADB
    e.message.toLowerCase().contains('not a database');

/// The shared recovery for a key that cannot open its vault: set the old
/// files aside, persist a fresh key, build the new vault under it.
Future<AppDb> _recoverUnreadableVault(
  DbKeyStore keys,
  QueryExecutor Function(String keyHex) executor,
) async {
  final lostVault = await _orphanDatabaseFile();
  await keys.reset();
  final freshKey = await keys.readOrCreate();
  if (lostVault) await keys.markRecoveredAfterLoss();
  return AppDb(executor(freshKey));
}

/// Moves an unreadable vault aside instead of deleting it.
///
/// Returns whether anything actually moved: a fresh install whose only fault
/// is a corrupt key remnant has no vault to lose and must not raise the
/// recovery notice. The copies keep their `-wal`/`-shm` suffixes so they can
/// still be opened offline with whatever the old key was, if one ever turns up.
Future<bool> _orphanDatabaseFile() async {
  final dir = await getApplicationDocumentsDirectory();
  final stamp = DateTime.now().toUtc().millisecondsSinceEpoch;
  var moved = false;
  for (final suffix in ['', '-wal', '-shm']) {
    final f = File('${dir.path}${Platform.pathSeparator}vantera.sqlite$suffix');
    try {
      if (!f.existsSync()) continue;
      await f.rename('${f.path}.orphaned-$stamp');
      moved = true;
    } on FileSystemException {
      // WAL file locked (Windows) — leave aside, recovery still succeeds
      // with main file moved; next launch will retry.
      continue;
    }
  }
  return moved;
}
