import 'dart:math' as math;

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/sync/fake_sync_api.dart';
import 'package:vantera/sync/outbox_worker.dart';

void main() {
  late AppDb db;
  late LogRepo repo;
  late FakeSyncApi api;
  late OutboxWorker worker;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    repo = LogRepo(db);
    api = FakeSyncApi();
    // Seeded RNG so the jitter can't make a test flaky.
    worker = OutboxWorker(db, api, random: math.Random(1));
  });

  tearDown(() => db.close());

  Future<void> logEntries(int n) async {
    for (var i = 0; i < n; i++) {
      await repo.add(
        type: LogType.dumpGrey,
        resource: ResourceKind.grey,
        amount: -5,
      );
    }
  }

  test(
    'offline → 20 entries → reconnect → exactly 20 rows server-side',
    () async {
      api.online = false;
      await logEntries(20);

      // Offline: everything queued, nothing delivered.
      await worker.drain();
      expect(api.storedCount, 0);
      expect(await db.pendingCount(), 20);

      // Per-entity ordering means one drain only advances the head row of each
      // entity — later log entries must not overtake a failed earlier one.
      final queued = await db.select(db.outbox).get();
      final attempted = queued.where((r) => r.attempts > 0).toList();
      expect(attempted, hasLength(1), reason: 'ordering must be preserved');
      expect(
        attempted.single.nextRetryAt.isAfter(DateTime.now().toUtc()),
        isTrue,
        reason: 'a failed row must be scheduled forward, not retried hot',
      );
      expect(queued.every((r) => r.failureReason == null), isTrue);

      // Reconnect. `reconnect()` clears backoff scheduled while offline —
      // otherwise the one row that already failed sits out its delay and only
      // 19 of the 20 arrive.
      api.online = true;
      await worker.reconnect();

      expect(api.storedCount, 20);
      expect(await db.pendingCount(), 0);

      final ids = api.stored.keys.toSet();
      expect(ids, hasLength(20), reason: 'no duplicates server-side');
    },
  );

  test(
    'replaying the same outbox twice still yields exactly 20 rows',
    () async {
      await logEntries(20);

      // Snapshot the outbox before it drains, then restore and drain again —
      // this is the crash-after-send-before-delete case.
      final snapshot = await db.select(db.outbox).get();
      await worker.drain();
      expect(api.storedCount, 20);

      await db.batch((b) => b.insertAll(db.outbox, snapshot));
      expect(await db.pendingCount(), 20);

      await worker.drain();

      expect(
        api.storedCount,
        20,
        reason: 'idempotency keys must make a full replay a no-op',
      );
      expect(await db.pendingCount(), 0);
    },
  );

  test('log entries are marked synced once delivered', () async {
    await logEntries(3);
    await worker.drain();

    final rows = await db.select(db.logEntries).get();
    expect(rows, hasLength(3));
    expect(rows.every((r) => r.syncedAt != null), isTrue);
  });

  test('a permanent failure is terminal, not retried forever', () async {
    await logEntries(1);
    api.permanentFailure = 'schema rejected';

    await worker.drain();
    expect(await db.terminalFailureCount(), 1);
    expect(await db.pendingCount(), 0);

    // Even with the server healthy again, a terminal row is never resent.
    api.permanentFailure = null;
    final attemptsBefore = api.pushAttempts;
    await worker.drain();
    expect(api.pushAttempts, attemptsBefore);
  });

  test('backoff is bounded and jittered', () {
    final w = OutboxWorker(db, api, random: math.Random(7));
    for (var attempt = 1; attempt <= 20; attempt++) {
      final d = w.backoffFor(attempt);
      expect(d, greaterThanOrEqualTo(Duration.zero));
      expect(
        d,
        lessThanOrEqualTo(const Duration(hours: 6)),
        reason: 'attempt $attempt must stay under the 6h cap',
      );
    }
  });

  test('a sync failure never loses or blocks a local write', () async {
    api.online = false;
    await logEntries(5);
    await worker.drain();

    // The UI reads the database, which is unaffected by the server being down.
    expect(await repo.countEntries(), 5);
    expect(await repo.recomputeLevel(ResourceKind.grey), -25);
  });
}
