import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Acceptance (a): "kill the app mid-write → no corruption, no lost entry,
/// outbox intact."
///
/// SQLite's WAL journal already guarantees you cannot get a torn row, and a
/// true SIGKILL is not reachable from `flutter test`. The risk that IS ours is
/// the derived `resource_levels` table: if it were ever updated outside the
/// transaction that inserts the log entry, a kill between the two would
/// permanently desync the displayed level from the log — and no
/// `PRAGMA integrity_check` would ever notice.
///
/// So this is verified by invariant, not by killing: the aggregate must always
/// equal a fold over the log.
void main() {
  late AppDb db;
  late LogRepo logs;
  late ProfileRepo profiles;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    logs = LogRepo(db);
    profiles = ProfileRepo(db);
  });

  tearDown(() => db.close());

  test('the aggregate always equals a fold over the log', () async {
    for (var i = 0; i < 500; i++) {
      await logs.add(
        type: i.isEven ? LogType.dumpGrey : LogType.fillFresh,
        resource: i.isEven ? ResourceKind.grey : ResourceKind.fresh,
        amount: i.isEven ? -3 : 7,
      );
    }

    for (final kind in [ResourceKind.grey, ResourceKind.fresh]) {
      final stored = await (db.select(
        db.resourceLevels,
      )..where((t) => t.resource.equalsValue(kind))).getSingle();
      final recomputed = await logs.recomputeLevel(kind);

      expect(
        stored.level,
        closeTo(recomputed, 0.0001),
        reason: '$kind aggregate drifted from the log',
      );
    }
  });

  test(
    'an absolute reading resets the level rather than accumulating',
    () async {
      await logs.add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 40,
      );
      await logs.add(
        type: LogType.manualLevel,
        resource: ResourceKind.fresh,
        amount: 12,
        isAbsolute: true,
      );

      expect(await logs.recomputeLevel(ResourceKind.fresh), 12);
      final row = await (db.select(
        db.resourceLevels,
      )..where((t) => t.resource.equalsValue(ResourceKind.fresh))).getSingle();
      expect(row.level, 12);
    },
  );

  test('a backdated entry folds rather than accumulating', () async {
    // The log sheet can now say *when* something happened, which means an
    // entry can arrive out of order. The fast path in `add` assumes the new
    // entry is the newest: it replaces the stored level outright for an
    // absolute reading and stamps `asOf` with the entry's own time. Both are
    // wrong backwards — "the tank read 12 L yesterday" would overwrite today's
    // known 40 L with yesterday's reading, and age the aggregate.
    final now = DateTime.now().toUtc();

    await logs.add(
      type: LogType.manualLevel,
      resource: ResourceKind.fresh,
      amount: 40,
      isAbsolute: true,
      occurredAt: now.subtract(const Duration(hours: 1)),
    );
    // Backdated a full day: older than the reading above.
    await logs.add(
      type: LogType.manualLevel,
      resource: ResourceKind.fresh,
      amount: 12,
      isAbsolute: true,
      occurredAt: now.subtract(const Duration(days: 1)),
    );

    final row = await (db.select(
      db.resourceLevels,
    )..where((t) => t.resource.equalsValue(ResourceKind.fresh))).getSingle();

    // The newest *reading* still wins, not the newest *write*.
    expect(row.level, 40, reason: 'a backdated entry overwrote a newer one');
    expect(row.level, await logs.recomputeLevel(ResourceKind.fresh));
    expect(
      row.asOf.isBefore(now.subtract(const Duration(hours: 2))),
      isFalse,
      reason: 'the aggregate was stamped older than its newest evidence',
    );
  });

  test('a backdated delta lands in the right place in the fold', () async {
    final now = DateTime.now().toUtc();
    await logs.add(
      type: LogType.fillFresh,
      resource: ResourceKind.fresh,
      amount: 10,
      occurredAt: now.subtract(const Duration(hours: 1)),
    );
    await logs.add(
      type: LogType.fillFresh,
      resource: ResourceKind.fresh,
      amount: 5,
      occurredAt: now.subtract(const Duration(days: 2)),
    );

    // Deltas commute, so the total is the same either way — but the stored
    // aggregate still has to equal the fold, which is the invariant the whole
    // file exists to protect.
    expect(await logs.recomputeLevel(ResourceKind.fresh), 15);
    final row = await (db.select(
      db.resourceLevels,
    )..where((t) => t.resource.equalsValue(ResourceKind.fresh))).getSingle();
    expect(row.level, closeTo(15, 0.0001));
  });

  test('one write produces exactly one entry and one outbox row', () async {
    await logs.add(
      type: LogType.dumpGrey,
      resource: ResourceKind.grey,
      amount: -5,
    );

    expect(await logs.countEntries(), 1);
    expect(await db.select(db.outbox).get(), hasLength(1));
  });

  test('the DB rejects a zero delta and a negative absolute reading', () async {
    // The CHECK constraints live in SQLite, not in Dart, so they hold even for
    // writes that bypass the repository.
    await expectLater(
      db
          .into(db.logEntries)
          .insert(
            LogEntriesCompanion.insert(
              type: LogType.dumpGrey,
              resource: ResourceKind.grey,
              amount: 0,
              occurredAt: DateTime.now().toUtc(),
              source: LogSource.manual,
              createdAt: DateTime.now().toUtc(),
            ),
          ),
      throwsA(anything),
    );

    await expectLater(
      db
          .into(db.logEntries)
          .insert(
            LogEntriesCompanion.insert(
              type: LogType.manualLevel,
              resource: ResourceKind.fresh,
              amount: -1,
              isAbsolute: const Value(true),
              occurredAt: DateTime.now().toUtc(),
              source: LogSource.manual,
              createdAt: DateTime.now().toUtc(),
            ),
          ),
      throwsA(anything),
    );
  });

  test('the profile round-trips through the database unchanged', () async {
    const v = VanState(
      rigIdx: 2,
      system: UnitSystem.usCustomary,
      freshLitres: 180,
      greyLitres: 60,
      greyType: 'black',
      batteryAh: 300,
      chem: 'agm',
      solarW: 600,
      bottleKg: 13,
      bottles: 1,
      crew: 'kids',
      dog: true,
    );

    await profiles.save(v);
    expect(await profiles.read(), v);
  });

  test(
    'the profile is a singleton — saving twice updates, never duplicates',
    () async {
      await profiles.save(const VanState());
      await profiles.save(const VanState(freshLitres: 250));

      final rows = await db.select(db.vanProfiles).get();
      expect(rows, hasLength(1));
      expect(rows.single.freshLitres, 250);
    },
  );

  test(
    'every resource has a level row from the moment the DB is created',
    () async {
      final rows = await db.select(db.resourceLevels).get();
      expect(
        rows.map((r) => r.resource).toSet(),
        ResourceKind.values.toSet(),
        reason: 'home must have rows to read on a cold start with no logs',
      );
    },
  );
}
