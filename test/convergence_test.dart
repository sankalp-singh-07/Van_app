import 'dart:math' as math;

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/auth/fake_auth_api.dart';
import 'package:vantera/data/account_tables.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/repo/identity_repo.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera/sync/fake_server.dart';
import 'package:vantera/sync/fake_sync_api.dart';
import 'package:vantera/sync/outbox_worker.dart';
import 'package:vantera/sync/pull_worker.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Two phones in one van, one shared van profile, converging logs.
///
/// The interesting half is not that two devices *can* sync — it is what
/// happens when both edit while neither can see the other, which on a European
/// road trip is most of the time.
void main() {
  late FakeServer server;
  late _Device a;
  late _Device b;

  setUp(() async {
    server = FakeServer();
    a = await _Device.signedIn(server, credential: 'shared@van.test');
    b = await _Device.signedIn(server, credential: 'shared@van.test');
  });

  tearDown(() async {
    await a.db.close();
    await b.db.close();
  });

  test('two devices, one account', () async {
    expect(a.accountId, b.accountId);
    // Same account, different devices. The cursor is per device — a shared one
    // would let phone A acknowledge changes phone B has never seen.
    expect(a.deviceId, isNot(b.deviceId));
  });

  test('logs from both phones converge, in both directions', () async {
    await a.logs.add(
      type: LogType.fillFresh,
      resource: ResourceKind.fresh,
      amount: 60,
      occurredAt: DateTime.utc(2026, 6, 1, 9),
    );
    await b.logs.add(
      type: LogType.dumpGrey,
      resource: ResourceKind.grey,
      amount: -20,
      occurredAt: DateTime.utc(2026, 6, 1, 11),
    );

    await a.push();
    await b.push();
    await a.pull();
    await b.pull();

    // Compared as sets: convergence is about *which* entries both phones hold,
    // not the order sqlite happens to return them in.
    final onA = (await a.entryIds()).toSet();
    final onB = (await b.entryIds()).toSet();
    expect(onA, hasLength(2));
    expect(onA, onB);

    // The derived levels are recomputed from the merged log, not incremented
    // by whatever arrived — an absolute reading that lands out of order would
    // break arithmetic and not a fold.
    expect(await a.levelOf(ResourceKind.grey), -20);
    expect(await b.levelOf(ResourceKind.fresh), 60);
  });

  test(
    'a tombstone written on one phone removes the entry on the other',
    () async {
      final id = await a.logs.add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 60,
        occurredAt: DateTime.utc(2026, 6, 1, 9),
      );
      await a.push();
      await b.pull();
      expect(await b.entryIds(), hasLength(1));

      await a.logs.softDelete(id);
      await a.push();
      await b.pull();

      final row = await (b.db.select(
        b.db.logEntries,
      )..where((t) => t.id.equals(id))).getSingle();
      // Tombstoned, not erased: the row is append-only on both phones, which is
      // what makes restoring it possible and syncing it safe.
      expect(row.deletedAt, isNotNull);
      expect(await b.levelOf(ResourceKind.fresh), 0);
    },
  );

  test(
    'conflicting concurrent profile edits converge on the later one',
    () async {
      // Both phones edit the same singleton profile while offline from each
      // other. This is the only entity in the schema that can genuinely
      // conflict; every other one is keyed by a client-minted UUID.
      await a.saveProfile(freshLitres: 120, at: DateTime.utc(2026, 6, 1, 10));
      await b.saveProfile(freshLitres: 150, at: DateTime.utc(2026, 6, 1, 12));

      // A pushes first, B second — the *later edit* wins, not the later push.
      await a.push();
      await b.push();
      await a.pull();
      await b.pull();

      expect((await a.profile.read())!.freshLitres, 150);
      expect((await b.profile.read())!.freshLitres, 150);

      // And the reverse push order gives the same answer, which is the actual
      // definition of convergence.
      await a.saveProfile(freshLitres: 90, at: DateTime.utc(2026, 6, 2, 9));
      await b.saveProfile(freshLitres: 200, at: DateTime.utc(2026, 6, 2, 8));
      await b.push();
      await a.push();
      await a.pull();
      await b.pull();

      expect((await a.profile.read())!.freshLitres, 90);
      expect((await b.profile.read())!.freshLitres, 90);
    },
  );

  test(
    'a pull never blanks a column the push was not allowed to carry',
    () async {
      // Position never leaves the phone that recorded it — see ProfileRepo.save
      // and test/privacy_test.dart. A pull that overwrote the profile wholesale
      // would silently erase it, which is the same promise broken from the other
      // end.
      await a.saveProfile(
        freshLitres: 120,
        at: DateTime.utc(2026, 6, 1, 10),
        latitude: 43.6,
        longitude: 1.44,
      );
      await b.saveProfile(freshLitres: 150, at: DateTime.utc(2026, 6, 1, 12));

      await b.push();
      await a.pull();

      final onA = (await a.profile.read())!;
      expect(onA.freshLitres, 150, reason: 'the later edit still wins');
      expect(
        onA.latitude,
        43.6,
        reason: 'and it cannot take the position with it',
      );
    },
  );

  test(
    'replaying an outbox three times leaves identical server state',
    () async {
      await a.logs.add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 60,
        occurredAt: DateTime.utc(2026, 6, 1, 9),
      );
      await a.push();

      final after = _snapshot(server);
      for (var i = 0; i < 3; i++) {
        // Re-enqueue the same mutations with fresh idempotency keys, which is
        // the worst case: only the entity-id dedupe can save it.
        await a.db
            .into(a.db.outbox)
            .insert(
              OutboxCompanion.insert(
                entity: 'log_entry',
                entityId: (await a.entryIds()).single,
                payload: server.records.values.first.payload,
                createdAt: DateTime.now().toUtc(),
                nextRetryAt: DateTime.now().toUtc(),
              ),
            );
        await a.push();
      }

      expect(_snapshot(server), after);
    },
  );
}

/// Owner + payload per key, which is what "identical server state" means here.
Map<String, String> _snapshot(FakeServer server) => {
  for (final r in server.records.values)
    '${r.owner}|${r.entity}|${r.entityId}': r.payload,
};

/// One phone: its own database, its own outbox worker, its own cursor, and a
/// shared view of one server.
class _Device {
  _Device._(this.db, this.sync, this.accountId, this.deviceId)
    : logs = LogRepo(db),
      profile = ProfileRepo(db),
      _outbox = OutboxWorker(db, sync, random: math.Random(7)),
      _pull = PullWorker(db, sync);

  static Future<_Device> signedIn(
    FakeServer server, {
    required String credential,
  }) async {
    final db = AppDb.forTesting(NativeDatabase.memory());
    final sync = FakeSyncApi(server: server);
    final identity = IdentityRepo(db, auth: FakeAuthApi(server: server));

    final me = await identity.ensure();
    sync.owner = me.anonymousId;
    final linked = await identity.link(
      method: AuthMethod.email,
      credential: credential,
    );
    sync.owner = linked.accountId!;

    return _Device._(db, sync, linked.accountId!, linked.deviceId);
  }

  final AppDb db;
  final FakeSyncApi sync;
  final String accountId;
  final String deviceId;
  final LogRepo logs;
  final ProfileRepo profile;
  final OutboxWorker _outbox;
  final PullWorker _pull;

  Future<void> push() => _outbox.drain();
  Future<int> pull() => _pull.pull();

  Future<List<String>> entryIds() async =>
      (await db.select(db.logEntries).get()).map((r) => r.id).toList();

  Future<double> levelOf(ResourceKind resource) async => (await (db.select(
    db.resourceLevels,
  )..where((t) => t.resource.equalsValue(resource))).getSingle()).level;

  /// Save with an explicit edit time, because "who edited later" is the whole
  /// question and `DateTime.now()` cannot express it.
  Future<void> saveProfile({
    required int freshLitres,
    required DateTime at,
    double? latitude,
    double? longitude,
  }) async {
    await profile.save(
      VanState(
        rigIdx: 2,
        freshLitres: freshLitres,
        greyLitres: 70,
        greyType: 'cassette',
        batteryAh: 200,
        chem: 'lifepo4',
        solarW: 400,
        bottleKg: 6,
        bottles: 2,
        crew: 'duo',
        latitude: latitude,
        longitude: longitude,
      ),
    );

    // `save` stamps `now`; rewrite both the row and the queued payload to the
    // edit time this test is simulating.
    await (db.update(db.vanProfiles)..where((t) => t.id.equals(1))).write(
      VanProfilesCompanion(updatedAt: Value(at)),
    );
    final queued = await (db.select(
      db.outbox,
    )..where((t) => t.entity.equals('van_profile'))).get();
    for (final row in queued) {
      await (db.update(db.outbox)..where((t) => t.id.equals(row.id))).write(
        OutboxCompanion(
          payload: Value(
            row.payload.replaceAll(
              RegExp('"updatedAt":"[^"]+"'),
              '"updatedAt":"${at.toIso8601String()}"',
            ),
          ),
        ),
      );
    }
  }
}
