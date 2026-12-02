/// Regression cover for the Stream A (data/sync/offline) fixes.
///
/// Each case targets a behaviour that previously failed silently: a 401 that
/// bricked the outbox row, an LWW comparison that defaulted to "newer", a
/// level fold that ran outside the page it belonged to, and region accounting
/// that scanned whole tables in Dart.
library;

import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/auth/fake_auth_api.dart';
import 'package:vantera/data/account_tables.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/diagnostics/reporter.dart';
import 'package:vantera/repo/identity_repo.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/repo/map_region_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera/sync/fake_server.dart';
import 'package:vantera/sync/fake_sync_api.dart';
import 'package:vantera/sync/outbox_worker.dart';
import 'package:vantera/sync/pull_worker.dart';
import 'package:vantera/sync/sync_api.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Fails the first push of every row with a 401, then behaves.
class _FlakyAuthApi implements SyncApi {
  _FlakyAuthApi(this._inner);

  final FakeSyncApi _inner;
  var expired = 0;

  @override
  Future<void> push({
    required String entity,
    required String entityId,
    required String idempotencyKey,
    required String payload,
  }) async {
    if (expired == 0) {
      expired++;
      throw const SyncAuthExpired('HTTP 401');
    }
    return _inner.push(
      entity: entity,
      entityId: entityId,
      idempotencyKey: idempotencyKey,
      payload: payload,
    );
  }

  @override
  Future<PullResult> pull({String? cursor}) => _inner.pull(cursor: cursor);
}

void main() {
  late AppDb db;
  late InMemoryCrashSink sink;
  late Reporter previous;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    sink = InMemoryCrashSink();
    previous = Reporter.instance;
    Reporter.instance = Reporter(sink: sink);
  });

  tearDown(() async {
    Reporter.instance = previous;
    await db.close();
  });

  test('a 401 is retried with backoff, never terminal', () async {
    final api = FakeSyncApi();
    final flaky = _FlakyAuthApi(api);
    final worker = OutboxWorker(db, flaky, random: math.Random(1));
    final logs = LogRepo(db);

    await logs.add(
      type: LogType.dumpGrey,
      resource: ResourceKind.grey,
      amount: -5,
    );

    await worker.drain();

    // Still queued with backoff — not failed, not lost.
    expect(await db.terminalFailureCount(), 0);
    expect(await db.pendingCount(), 1);
    final row = await db.select(db.outbox).getSingle();
    expect(row.attempts, 1);
    expect(
      row.nextRetryAt.isAfter(DateTime.now().toUtc()),
      isTrue,
      reason: 'a 401 must schedule forward, not retry hot',
    );

    // The session is fresh now: reconnect clears the backoff and the row lands.
    await worker.reconnect();
    expect(api.storedCount, 1);
    expect(await db.pendingCount(), 0);
    final entry = await db.select(db.logEntries).getSingle();
    expect(entry.syncedAt, isNotNull);
  });

  test('draining an unknown entity deletes the row and reports it', () async {
    final api = FakeSyncApi();
    final worker = OutboxWorker(db, api, random: math.Random(1));
    final now = DateTime.now().toUtc();

    await db
        .into(db.outbox)
        .insert(
          OutboxCompanion.insert(
            entity: 'future_thing',
            entityId: 'x',
            payload: '{"id":"x"}',
            createdAt: now,
            nextRetryAt: now,
          ),
        );

    // Must not throw: one unknown row must never stall the drain behind it.
    await worker.drain();

    expect(await db.pendingCount(), 0);
    expect(
      sink.reports.any((r) => r.message.contains('future_thing')),
      isTrue,
      reason: 'unknown entities must be visible in diagnostics',
    );
  });

  test('log outbox payloads carry the LWW clock', () async {
    final logs = LogRepo(db);
    final id = await logs.add(
      type: LogType.fillFresh,
      resource: ResourceKind.fresh,
      amount: 50,
    );
    await logs.softDelete(id);

    final rows = await (db.select(
      db.outbox,
    )..where((t) => t.entityId.equals(id))).get();
    expect(rows, hasLength(2));
    for (final r in rows) {
      expect(
        r.payload.contains('"updatedAt"'),
        isTrue,
        reason: 'every payload needs the merge clock, tombstones included',
      );
    }
  });

  test('stale profile writes lose; timeless replays never clobber', () {
    final server = FakeServer();
    const key = 'a|van_profile|1';
    String payload(DateTime at, int fresh) =>
        '{"rigIdx":2,"fresh":$fresh,"updatedAt":"${at.toIso8601String()}"}';

    final t1 = DateTime.utc(2026, 5, 1);
    final t2 = DateTime.utc(2026, 5, 2);
    server.push(
      owner: 'a',
      entity: 'van_profile',
      entityId: '1',
      idempotencyKey: 'k1',
      payload: payload(t2, 100),
    );
    // A stale write from a device that was offline: accepted, discarded.
    server.push(
      owner: 'a',
      entity: 'van_profile',
      entityId: '1',
      idempotencyKey: 'k2',
      payload: payload(t1, 5),
    );
    expect(server.records[key]?.fields['fresh'], 100);

    // A payload with no clock at all must not beat a timestamped row.
    server.push(
      owner: 'a',
      entity: 'van_profile',
      entityId: '1',
      idempotencyKey: 'k3',
      payload: '{"rigIdx":2,"fresh":7}',
    );
    expect(server.records[key]?.fields['fresh'], 100);
  });

  test('pulled entries fold only their own resource, in the page', () async {
    final server = FakeServer();
    final a = await _Device._device(server, credential: 'fold@van.test');
    final b = await _Device._device(server, credential: 'fold@van.test');
    addTearDown(() async {
      await a.db.close();
      await b.db.close();
    });

    await a.logs.add(
      type: LogType.dumpGrey,
      resource: ResourceKind.grey,
      amount: -20,
    );
    await a.push();
    expect(await b.pull(), 1);

    expect(await b.levelOf(ResourceKind.grey), -20);
    // Untouched resources keep their seeded zero, with no fold run for them.
    expect(await b.levelOf(ResourceKind.fresh), 0);
  });

  test('diesel-heater vans converge instead of resetting to propane', () async {
    final server = FakeServer();
    final a = await _Device._device(server, credential: 'heat@van.test');
    final b = await _Device._device(server, credential: 'heat@van.test');
    addTearDown(() async {
      await a.db.close();
      await b.db.close();
    });

    await a.profile.save(const VanState(heaterBurnsPropane: false));
    await a.push();
    await b.pull();

    expect((await b.profile.read())?.heaterBurnsPropane, isFalse);
  });

  test('log history pages; estimator input is untouched', () async {
    final logs = LogRepo(db);
    for (var i = 0; i < 3; i++) {
      await logs.add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 10,
        occurredAt: DateTime.utc(2026, 6, 1 + i),
      );
    }

    final first = await logs.watchPage(limit: 2).first;
    final second = await logs.watchPage(limit: 2, offset: 2).first;
    expect(first, hasLength(2));
    expect(second, hasLength(1));
    expect(await logs.watchAll().first, hasLength(3));
    // The estimator still reads the full per-resource history.
    expect(await logs.watchHistory(ResourceKind.fresh).first, hasLength(3));
  });

  test('region containing/totalBytes answer in SQL; delete removes', () async {
    final regions = MapRegionRepo(db);
    final id = await regions.begin(
      name: 'test',
      box: (minLat: 44.0, minLon: 1.0, maxLat: 45.0, maxLon: 2.0),
      estimatedBytes: 1000,
      pointCount: 0,
    );

    expect(await regions.containing(44.5, 1.5), isNotNull);
    expect(await regions.containing(50, 1.5), isNull);
    expect(await regions.totalBytes(), 1000);

    await regions.delete(id);
    expect(await regions.containing(44.5, 1.5), isNull);
    expect(await regions.totalBytes(), 0);
  });
}

/// One phone on a shared server, mirroring `convergence_test.dart`.
class _Device {
  _Device._(this.db, this.sync)
    : logs = LogRepo(db),
      profile = ProfileRepo(db),
      _outbox = OutboxWorker(db, sync, random: math.Random(7)),
      _pull = PullWorker(db, sync);

  final AppDb db;
  final FakeSyncApi sync;
  final LogRepo logs;
  final ProfileRepo profile;
  final OutboxWorker _outbox;
  final PullWorker _pull;

  static Future<_Device> _device(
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
    return _Device._(db, sync);
  }

  Future<void> push() => _outbox.drain();
  Future<int> pull() => _pull.pull();

  Future<double> levelOf(ResourceKind resource) async => (await (db.select(
    db.resourceLevels,
  )..where((t) => t.resource.equalsValue(resource))).getSingle()).level;
}
