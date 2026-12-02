import 'dart:async';
import 'dart:math' as math;

import 'package:drift/drift.dart';
import 'package:flutter/widgets.dart';

import '../data/app_db.dart';
import '../diagnostics/reporter.dart';
import 'sync_api.dart';

/// Drains the outbox. Nothing else in the app talks to the network.
///
/// A sync failure never blocks or fails a UI write — writes land in the
/// database and the worker catches up whenever it can.
class OutboxWorker {
  OutboxWorker(this._db, this._api, {math.Random? random})
    : _rng = random ?? math.Random();

  /// Give up after this many attempts (~6 h ceiling by then).
  static const maxAttempts = 12;

  /// How many rows one drain handles before yielding.
  static const batchSize = 20;

  static const _tick = Duration(seconds: 30);

  /// How long a dead row is kept so the diagnostics screen can still report it.
  static const _terminalRetention = Duration(days: 14);

  /// How long [scheduleDrain] lets a burst of enqueues settle before one
  /// drain runs for all of them. Short enough that the sync pill moves within
  /// a beat of the write; long enough that a multi-row save is one request
  /// batch, not one per row.
  static const _enqueueDelay = Duration(seconds: 2);

  final AppDb _db;
  final SyncApi _api;
  final math.Random _rng;

  Timer? _timer;
  Timer? _debounce;
  AppLifecycleListener? _lifecycle;
  bool _running = false;

  /// Four triggers, no extra packages:
  ///  * on enqueue ([scheduleDrain] — repos hold no reference to this worker,
  ///    so whoever owns the instance calls it after writes; it is idempotent),
  ///  * on app resume,
  ///  * a retry tick, armed only while something is actually waiting to go out.
  ///
  /// Deliberately no `connectivity_plus` and no `workmanager`: a failed request
  /// *is* the connectivity signal, and the tick catches reconnection.
  ///
  /// **The tick is a rescheduling one-shot, not a `Timer.periodic`.** A
  /// periodic timer woke the process every 30 seconds for the entire life of
  /// the app to run a query against an empty table — which is the state the
  /// outbox is in almost all of the time, because a drain that succeeds
  /// deletes every row it sent. Now the timer exists only between a failed
  /// push and the next attempt, so an app with nothing to sync holds no timer
  /// at all.
  // ponytail: foreground-only sync; add workmanager when background delivery matters.
  void start() {
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(reconnect()));
    unawaited(sweep());
    unawaited(drain());
  }

  /// Coalesced fire-and-forget drain trigger, safe to call after any enqueue.
  ///
  /// Latched: calls inside the window are absorbed by the pending timer, and
  /// [drain]'s own `_running` latch makes overlap impossible even where the
  /// delay loses a race with the retry tick.
  void scheduleDrain() {
    _debounce ??= Timer(_enqueueDelay, () {
      _debounce = null;
      unawaited(drain());
    });
  }

  /// Drop terminal rows that are older than [_terminalRetention].
  ///
  /// A row with a `failureReason` is excluded from every query the worker
  /// makes, so without this they accumulate forever — each one carrying a full
  /// JSON payload of a mutation that will never be sent. They are kept for a
  /// fortnight rather than deleted on failure because
  /// `terminalFailureCount` feeds the diagnostics screen, and "three writes
  /// were lost last week" is exactly the fact a support conversation needs.
  Future<void> sweep({DateTime? now}) async {
    final cutoff = (now ?? DateTime.now().toUtc()).subtract(_terminalRetention);
    await (_db.delete(_db.outbox)
          ..where((t) => t.failureReason.isNotNull())
          ..where((t) => t.createdAt.isSmallerThanValue(cutoff)))
        .go();
  }

  /// Drain now, ignoring any backoff already scheduled.
  ///
  /// Backoff exists to avoid hammering a server that is down. When something
  /// tells us the situation changed — the user reopened the app, or the
  /// network came back — waiting out a delay computed while offline just makes
  /// the app look broken. Terminal failures are left alone.
  Future<void> reconnect() async {
    await (_db.update(_db.outbox)..where((t) => t.failureReason.isNull()))
        .write(OutboxCompanion(nextRetryAt: Value(DateTime.now().toUtc())));
    await drain();
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
    _debounce?.cancel();
    _debounce = null;
    _lifecycle?.dispose();
    _lifecycle = null;
  }
}

/// How long to wait before trying again.
///
/// Its own extension because it is the one piece of this file that is pure:
/// a number in, a duration out, no database and no clock. That is what makes
/// it the only part with a direct unit test.
extension OutboxBackoff on OutboxWorker {
  /// Full jitter (AWS "Exponential Backoff and Jitter"): 5 s base, doubling,
  /// capped at 6 h. One line, and it cannot synchronise retries across
  /// devices the way fixed backoff can.
  /// Floored at 1 s: pure full jitter can draw ~0, and a zero-delay retry
  /// against a server that is still down is a hot loop.
  Duration backoffFor(int attempts) {
    const baseMs = 5000;
    const capMs = 6 * 60 * 60 * 1000;
    const floorMs = 1000;
    final ceiling = math.min(baseMs << math.min(attempts, 12), capMs);
    return Duration(milliseconds: math.max(floorMs, _rng.nextInt(ceiling)));
  }

  /// Push everything that is due. Overlapping triggers coalesce into one run.
  Future<void> drain() async {
    if (_running) return;
    _running = true;
    try {
      final now = DateTime.now().toUtc();
      final due =
          await (_db.select(_db.outbox)
                ..where((t) => t.failureReason.isNull())
                ..where((t) => t.nextRetryAt.isSmallerOrEqualValue(now))
                // UUIDv7 sorts chronologically, so this is oldest-first with
                // no extra sequence column.
                ..orderBy([(t) => OrderingTerm(expression: t.id)])
                ..limit(OutboxWorker.batchSize))
              .get();

      // Two different concerns, which used to be conflated into one set keyed
      // on the entity *type*:
      //
      //  * **Ordering** has to hold between mutations of the same row — a
      //    create and its later tombstone, a delete and its undo. That is per
      //    `entity/entityId`, and keying it on the type meant one flaky log
      //    entry stalled every unrelated log entry behind it.
      //
      //  * **A dead network** is not a property of any row. When a push fails
      //    transiently the next nineteen will fail the same way, so the drain
      //    stops rather than burning the whole batch's retry budget — and,
      //    offline, rather than making twenty doomed requests where one
      //    answers the question.
      final blocked = <String>{};

      for (final row in due) {
        if (blocked.contains('${row.entity}/${row.entityId}')) continue;

        try {
          await _api.push(
            entity: row.entity,
            entityId: row.entityId,
            idempotencyKey: row.id,
            payload: row.payload,
          );
          // One transaction: a kill between the delete and the mark would
          // otherwise lose the sync state (row gone, `syncedAt` never set).
          await _db.transaction(() async {
            await (_db.delete(
              _db.outbox,
            )..where((t) => t.id.equals(row.id))).go();
            await _markSynced(row.entity, row.entityId);
          });
        } on SyncAuthExpired catch (e) {
          // 401 is recoverable via a silent re-handshake, never terminal.
          // Must catch before [SyncPermanentFailure]: it subclasses it, and
          // reaching that handler would brick the row forever on an expired
          // session. Back off like a transient failure and stop the batch.
          Reporter.instance.leaveBreadcrumb(
            'sync: auth expired, will retry (${e.reason})',
          );
          blocked.add('${row.entity}/${row.entityId}');
          final attempts = row.attempts + 1;
          if (attempts >= OutboxWorker.maxAttempts) {
            await _fail(row.id, 'gave up after $attempts attempts: $e');
          } else {
            await (_db.update(
              _db.outbox,
            )..where((t) => t.id.equals(row.id))).write(
              OutboxCompanion(
                attempts: Value(attempts),
                nextRetryAt: Value(
                  DateTime.now().toUtc().add(backoffFor(attempts)),
                ),
              ),
            );
          }
          break;
        } on SyncPermanentFailure catch (e) {
          // This row will never be accepted, but the next one might: a
          // rejected payload says nothing about the connection.
          await _fail(row.id, e.reason);
        } on Object catch (e) {
          blocked.add('${row.entity}/${row.entityId}');
          final attempts = row.attempts + 1;
          if (attempts >= OutboxWorker.maxAttempts) {
            await _fail(row.id, 'gave up after $attempts attempts: $e');
          } else {
            await (_db.update(
              _db.outbox,
            )..where((t) => t.id.equals(row.id))).write(
              OutboxCompanion(
                attempts: Value(attempts),
                nextRetryAt: Value(
                  DateTime.now().toUtc().add(backoffFor(attempts)),
                ),
              ),
            );
          }
          // The connection, not the row. Stop the batch.
          break;
        }
      }
    } finally {
      _running = false;
    }
    // Outside the `finally` so a rearm cannot mask an error from the drain
    // itself, and after `_running` is cleared so the timer it may set is free
    // to run immediately.
    await _rearm();
  }
}

/// The bookkeeping the drain runs on.
///
/// An extension rather than more methods on [OutboxWorker], and for the same
/// reason [OutboxStats] is one: the class above should read as *what gets sent
/// and when we give up*, which is the policy anybody opening this file came to
/// find. Marking a row synced and computing a jittered delay are how that
/// policy is carried out, and neither is interesting until something is wrong.
/// Same file, so it still reaches the private fields.
extension OutboxMechanics on OutboxWorker {
  Future<void> _fail(String id, String reason) =>
      (_db.update(_db.outbox)..where((t) => t.id.equals(id))).write(
        OutboxCompanion(failureReason: Value(reason)),
      );

  Future<void> _markSynced(String entity, String entityId) async {
    final now = DateTime.now().toUtc();
    if (entity == 'log_entry') {
      await (_db.update(_db.logEntries)..where((t) => t.id.equals(entityId)))
          .write(LogEntriesCompanion(syncedAt: Value(now)));
    } else if (entity == 'van_profile') {
      await (_db.update(_db.vanProfiles)..where((t) => t.id.equals(1))).write(
        VanProfilesCompanion(syncedAt: Value(now)),
      );
    } else if (entity == 'service_report') {
      await (_db.update(_db.serviceReports)
            ..where((t) => t.id.equals(entityId)))
          .write(ServiceReportsCompanion(syncedAt: Value(now)));
    } else {
      // A newer client enqueued something this version does not mark. The
      // outbox row is already deleted above, so this is observability, not
      // correctness — but silence here is how a sync gap hides for months.
      Reporter.instance.report(
        StateError('outbox: unknown entity $entity/$entityId'),
      );
    }
  }

  /// Arm the retry tick if — and only if — something is still queued.
  ///
  /// Fires at the earliest row's `nextRetryAt`, capped at [_tick]: a row backed
  /// off for 5 s must not wait out the full 30 s tick, and a row backed off
  /// for hours must not hold a timer past the next cheap wake-up. [reconnect]
  /// is unaffected — it rewrites `nextRetryAt` to now and drains directly.
  Future<void> _rearm() async {
    _timer?.cancel();
    _timer = null;

    final pending =
        await (_db.select(_db.outbox)
              ..where((t) => t.failureReason.isNull())
              ..orderBy([(t) => OrderingTerm(expression: t.nextRetryAt)])
              ..limit(1))
            .get();
    if (pending.isEmpty) return;

    final now = DateTime.now().toUtc();
    var delay = pending.first.nextRetryAt.difference(now);
    if (delay.isNegative) delay = Duration.zero;
    if (delay > OutboxWorker._tick) delay = OutboxWorker._tick;

    _timer = Timer(delay, () => unawaited(drain()));
  }
}

/// Outbox counters, used for the passive "not synced" indicator.
///
/// Split off the worker so the worker stays about draining, not reporting.
extension OutboxStats on AppDb {
  Future<int> _countOutbox({required bool terminal}) async {
    final q = selectOnly(outbox)
      ..addColumns([outbox.id.count()])
      ..where(
        terminal
            ? outbox.failureReason.isNotNull()
            : outbox.failureReason.isNull(),
      );
    return (await q.getSingle()).read(outbox.id.count()) ?? 0;
  }

  /// Rows that will never be sent.
  Future<int> terminalFailureCount() => _countOutbox(terminal: true);

  /// Rows still waiting to go out.
  Future<int> pendingCount() => _countOutbox(terminal: false);
}
