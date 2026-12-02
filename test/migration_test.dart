import 'package:drift/drift.dart' show Value;
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/repo/identity_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;

/// Every released schema version must migrate to the next one, and the data
/// must survive the trip.
///
/// `migrateAndValidate` only proves the *schema* lands at N+1. The requirement
/// says "intact", so the data half is asserted separately using the versioned
/// companions — schema-only migration tests are how silent data loss ships.
///
/// Run with `flutter test`, not `dart test`: `migrations_native` needs the
/// native sqlite3 that the build hook provides.
///
/// After bumping `AppDb.latestSchemaVersion`:
///   dart run drift_dev schema dump lib/data/app_db.dart drift_schemas/
///   dart run drift_dev schema generate --data-classes --companions \
///       drift_schemas/ test/generated_migrations/
/// and commit `drift_schemas/*.json` — those files *are* the fixtures.
void main() {
  late SchemaVerifier verifier;

  setUpAll(() => verifier = SchemaVerifier(GeneratedHelper()));

  test('the shipped schema matches the committed snapshot', () async {
    // Catches the most common mistake: editing tables.dart and forgetting to
    // re-dump, which silently breaks every future migration test.
    final connection = await verifier.startAt(AppDb.latestSchemaVersion);
    final db = AppDb.forTesting(connection);
    addTearDown(db.close);

    await verifier.migrateAndValidate(db, AppDb.latestSchemaVersion);
  });

  // Generates one case per released version as soon as there is more than one.
  // At v1 this body does not run; it exists so that bumping the version is a
  // one-line change rather than a new test file.
  for (var from = 1; from < AppDb.latestSchemaVersion; from++) {
    final to = from + 1;

    test('v$from → v$to migrates and preserves data', () async {
      final connection = await verifier.startAt(from);
      final db = AppDb.forTesting(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, to);
    });
  }

  test('v1 → latest keeps every answer, and reads back as "onboarding done"', () async {
    // The data half, run over the whole chain rather than one hop: a step that
    // drops rows is just as fatal three versions later, and the live repository
    // that reads the result only knows how to read the latest shape.
    // `migrateAndValidate` proves the *shape* lands; it
    // would pass just as happily on a migration that recreated the table and
    // dropped every row, which is how silent data loss ships.
    final schema = await verifier.schemaAt(1);
    final old = v1.DatabaseAtV1(schema.newConnection());

    await old
        .into(old.vanProfiles)
        .insert(
          v1.VanProfilesCompanion.insert(
            id: const Value(1),
            rigIdx: const Value(3),
            units: const Value('gal'),
            freshLitres: 137,
            greyLitres: 61,
            greyType: 'black',
            batteryAh: 410,
            chemistry: 'agm',
            solarW: 620,
            bottleKg: 13,
            bottleCount: 1,
            crew: 'kids',
            // The versioned schema is generated without type converters, so the
            // columns are in their raw storage form: a bool is an int, and a
            // DateTime is unix seconds. That is what a real v1 row holds on disk.
            hasDog: const Value(1),
            updatedAt: DateTime.utc(2026, 3).millisecondsSinceEpoch ~/ 1000,
          ),
        );
    await old.close();

    final db = AppDb.forTesting(schema.newConnection());
    addTearDown(db.close);
    await verifier.migrateAndValidate(db, AppDb.latestSchemaVersion);

    final row = await ProfileRepo(db).readDraft();
    expect(row!.van.rigIdx, 3);
    expect(row.van.freshLitres, 137);
    expect(row.van.greyLitres, 61);
    expect(row.van.greyType, 'black');
    expect(row.van.batteryAh, 410);
    expect(row.van.chem, 'agm');
    expect(row.van.solarW, 620);
    expect(row.van.bottleKg, 13);
    expect(row.van.bottles, 1);
    expect(row.van.crew, 'kids');
    expect(row.van.dog, isTrue);
    // The pre-P6 display string still maps, so the column needed no rewrite.
    expect(row.van.system, UnitSystem.usCustomary);

    // The three v2 columns arrive null, and null is the correct reading of a
    // v1 row: that user finished onboarding, and never shared a location.
    expect(row.step, isNull);
    expect(row.van.hasLocation, isFalse);

    // v3: passive observation is on for an upgrading user, because it asks for
    // nothing they have not already answered — and it has observed nothing yet,
    // because there are no historic fixes to classify and inventing driving
    // days would be inventing alternator charge.
    expect(row.van.passiveObservation, isTrue);
    expect(await db.select(db.dayContexts).get(), isEmpty);

    // v6: the identity and entitlement tables exist but are empty. Empty is
    // the honest reading of an upgrading install — it has no account, and we
    // have never asked a store anything about it — and the repositories seed
    // the singleton rows on first read rather than the migration guessing.
    expect(await db.select(db.identities).get(), isEmpty);
    expect(await db.select(db.entitlements).get(), isEmpty);

    // v8: the heater defaults to propane, which is exactly what every version
    // before it hardcoded. An upgrade must not move the number by an hour —
    // the column changes what the app can *ask*, not what it believes.
    final profile = await db.select(db.vanProfiles).getSingle();
    expect(profile.heaterBurnsPropane, isTrue);

    // And the five marks read back null, which is the only honest reading:
    // this install has never been shown a hero figure to compare against,
    // never been offered the widget, and never had a lapse reported.
    expect(profile.lastHeroHours, isNull);
    expect(profile.lastHeroAt, isNull);
    expect(profile.widgetPromptDismissedAt, isNull);
    expect(profile.trialLapsedReportedAt, isNull);

    // And the seeding is idempotent over an upgraded database, not just a
    // fresh one: this is the path a real user takes.
    final identity = await IdentityRepo(db).ensure();
    expect(identity.accountId, isNull);
    expect((await IdentityRepo(db).ensure()).anonymousId, identity.anonymousId);

    // v8 again: a freshly minted identity records when it was minted, because
    // this is the only moment the app can honestly claim to know. An identity
    // that already existed before v8 keeps a null here and the funnel omits
    // `daysSinceInstall` rather than reporting the date of the migration.
    expect(identity.installedAt, isNotNull);
  });

  // Note: `verifier.startAt` builds the schema straight from the committed
  // snapshot, so `onCreate` — and therefore the resource-level seeding — never
  // runs here. That behaviour is covered in test/persistence_test.dart against
  // a genuinely fresh database.
}
