import 'dart:convert';

import 'package:drift/drift.dart';

import '../analytics/analytics.dart';
import '../analytics/events.dart';
import '../data/app_db.dart';
import '../data/tables.dart';

/// Reads come from the database; writes go to the database. Nothing here
/// touches the network — the outbox is how anything leaves the device.
class LogRepo {
  LogRepo(this._db);

  final AppDb _db;

  /// Live current levels, one row per resource. This is what the home screen
  /// watches: six rows, not a fold over the entire log history.
  Stream<Map<ResourceKind, ResourceLevelRow>> watchLevels() => _db
      .select(_db.resourceLevels)
      .watch()
      .map((rows) => {for (final r in rows) r.resource: r});

  /// Append an entry.
  ///
  /// **The insert, the derived level, and the outbox row are one transaction.**
  /// That is the whole correctness story: if the aggregate could be written
  /// separately, a kill between the two would permanently desync the displayed
  /// level from the log, and no `PRAGMA integrity_check` would ever notice.
  Future<String> add({
    required LogType type,
    required ResourceKind resource,
    required double amount,
    bool isAbsolute = false,
    DateTime? occurredAt,
    double? lat,
    double? lon,
    LogSource source = LogSource.manual,
  }) {
    final now = DateTime.now().toUtc();
    final at = occurredAt ?? now;
    final id = newId();

    return _db.transaction(() async {
      await _db
          .into(_db.logEntries)
          .insert(
            LogEntriesCompanion.insert(
              id: Value(id),
              type: type,
              resource: resource,
              amount: amount,
              isAbsolute: Value(isAbsolute),
              occurredAt: at,
              lat: Value(lat),
              lon: Value(lon),
              source: source,
              createdAt: now,
            ),
          );

      final current = await (_db.select(
        _db.resourceLevels,
      )..where((t) => t.resource.equalsValue(resource))).getSingleOrNull();

      // **An entry that did not happen last cannot be accumulated onto the
      // running level.**
      //
      // The fast path below assumes `at` is the newest reading: it adds a delta
      // to the stored level, or replaces it outright for an absolute one, and
      // stamps `asOf` with this entry's time. Both are wrong for a backdated
      // entry — "the tank read 60% yesterday" would overwrite today's known
      // level with yesterday's, and stamp the aggregate as older than it is.
      //
      // Folding the surviving rows in `occurredAt` order is the same thing
      // `softDelete` and `restore` already do, and it is correct regardless of
      // insertion order. Only taken when the entry really is out of order, so
      // the ordinary "log it now" path still costs one read and one write.
      if (current != null && at.isBefore(current.asOf)) {
        await _rewriteLevel(resource);
      } else {
        final next = isAbsolute ? amount : (current?.level ?? 0) + amount;
        await _db
            .into(_db.resourceLevels)
            .insertOnConflictUpdate(
              ResourceLevelsCompanion.insert(
                resource: resource,
                level: next,
                asOf: at,
                lastEntryId: Value(id),
              ),
            );
      }

      await _db
          .into(_db.outbox)
          .insert(
            OutboxCompanion.insert(
              entity: 'log_entry',
              entityId: id,
              payload: jsonEncode({
                'id': id,
                'type': type.name,
                'resource': resource.name,
                'amount': amount,
                'isAbsolute': isAbsolute,
                'occurredAt': at.toIso8601String(),
                'createdAt': now.toIso8601String(),
                // Last-writer-wins clock for sync. The server and the other
                // phone merge on this; without it the payload is timeless
                // and a stale replay wins by default.
                'updatedAt': now.toIso8601String(),
                // Deliberately absent: `deletedAt`. A create states nothing
                // about deletion, and a second device must not read this
                // payload as evidence that an entry it already tombstoned is
                // alive again — see `_applyLogEntry`.
                //
                // Deliberately absent: lat and lon. They are stored locally so
                // a log can say "at Aire de Périgueux", and that is the only
                // job they have. The same promise the location primer makes and
                // `ProfileRepo.save` keeps — "your position never leaves the
                // phone" — is kept here, and `test/privacy_test.dart` plus the
                // CI grep make sure it stays kept.
                'source': source.name,
              }),
              createdAt: now,
              nextRetryAt: now,
            ),
          );

      // P29 · the funnel's "first log" step, at the one place every log write
      // goes through. Instrumenting the quick-log sheet instead would miss the
      // deep link, the surface intent and the undo-then-redo path.
      //
      // **Inside the transaction, after the insert**, because the comment that
      // used to sit above this call was right and the code was not: recording
      // it first counted a tap whose write then failed — and since this is
      // `trackOnce`, a single failed first write permanently consumed the
      // event and the real first log was never counted at all.
      Analytics.instance.trackOnce(
        Event.firstLog,
        params: {'resource': resource.name},
      );

      return id;
    });
  }
}

/// Reading the log.
///
/// An extension for the same reason [LogEdits] is one: `add` is the write
/// path and its transaction boundary is the whole correctness story of this
/// file. Everything here is a query with no side effect, and mixing the two
/// is what makes a repository hard to reason about.
extension LogQueries on LogRepo {
  /// Surviving entries for one resource, oldest first. The one place the
  /// "not tombstoned, ordered by time" filter is written.
  SimpleSelectStatement<$LogEntriesTable, LogEntryRow> _historyQuery(
    ResourceKind resource,
  ) => _db.select(_db.logEntries)
    ..where((t) => t.resource.equalsValue(resource))
    ..where((t) => t.deletedAt.isNull())
    ..orderBy([(t) => OrderingTerm(expression: t.occurredAt)]);

  /// Every surviving entry, newest first — the log history screen (H3).
  ///
  /// Unfiltered by resource because the screen groups by day across all of
  /// them; filtering by resource is a client-side `where` on a list that is
  /// already in memory, not a second query.
  Stream<List<LogEntryRow>> watchAll() =>
      (_db.select(_db.logEntries)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm(
                expression: t.occurredAt,
                mode: OrderingMode.desc,
              ),
            ]))
          .watch();

  /// A bounded page of the history above, newest first. Prefer this over
  /// [watchAll] for screens: the log grows without bound and the full table
  /// does not belong in one stream. Keyset callers can page on the last
  /// row's `occurredAt`/`id` instead of using [offset].
  Stream<List<LogEntryRow>> watchPage({int limit = 100, int offset = 0}) =>
      (_db.select(_db.logEntries)
            ..where((t) => t.deletedAt.isNull())
            ..orderBy([
              (t) => OrderingTerm(
                expression: t.occurredAt,
                mode: OrderingMode.desc,
              ),
            ])
            ..limit(limit, offset: offset))
          .watch();

  /// Live log history per resource, oldest first — the estimator's input.
  ///
  /// A full history rather than a window: a fold over a few hundred rows is
  /// cheap, and dropping old intervals would make the learned rate jump when
  /// they fell off the end.
  Stream<List<LogEntryRow>> watchHistory(ResourceKind resource) =>
      _historyQuery(resource).watch();

  Future<int> countEntries() async {
    final q = _db.selectOnly(_db.logEntries)
      ..addColumns([_db.logEntries.id.count()])
      ..where(_db.logEntries.deletedAt.isNull());
    final row = await q.getSingle();
    return row.read(_db.logEntries.id.count()) ?? 0;
  }

  /// Recomputes a level from the log. Used only by the consistency test —
  /// production reads the aggregate. If these two ever disagree, the
  /// transaction boundary above has been broken.
  Future<double> recomputeLevel(ResourceKind resource) async =>
      _fold(await _historyQuery(resource).get());
}

/// The level a list of entries implies. An absolute reading replaces the
/// running total; a delta adds to it.
///
/// Top-level rather than a static, because both the class and the [LogEdits]
/// extension fold, and an extension cannot reach an unqualified private static
/// on the type it extends.
double _fold(List<LogEntryRow> rows) {
  var level = 0.0;
  for (final r in rows) {
    level = r.isAbsolute ? r.amount : level + r.amount;
  }
  return level;
}

/// Correcting the log: the undo window and delete-from-history.
///
/// An extension rather than more methods on [LogRepo] because the two halves
/// answer to different rules. `add` is append-only and can never conflict
/// during sync; everything here mutates a tombstone and has to put the derived
/// level back afterwards, which is the only place in the data layer that
/// recomputes rather than accumulates.
extension LogEdits on LogRepo {
  /// Tombstone an entry, and put the derived level back where it belongs.
  ///
  /// This is what Undo and "delete from history" both call. A mis-tapped log
  /// corrupts the learned model, so removing one has to be exact — and it
  /// cannot be exact by subtraction. An absolute reading ("tank reads 60 %")
  /// *replaces* the running level rather than adding to it, so undoing the
  /// entry before it is not `level -= amount`; there is no amount to subtract.
  /// The only correct answer is to fold the surviving rows again, which is what
  /// this does, inside the same transaction as the tombstone.
  ///
  /// Idempotent: undoing twice, or racing the 5-second undo against a manual
  /// delete, is a no-op the second time rather than a double-applied fold.
  Future<void> softDelete(String id) => _db.transaction(() async {
    final row = await (_db.select(
      _db.logEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null || row.deletedAt != null) return;

    final now = DateTime.now().toUtc();
    await (_db.update(_db.logEntries)..where((t) => t.id.equals(id))).write(
      LogEntriesCompanion(deletedAt: Value(now)),
    );

    await _rewriteLevel(row.resource);

      await _db
          .into(_db.outbox)
          .insert(
            OutboxCompanion.insert(
              entity: 'log_entry',
              entityId: id,
              payload: jsonEncode({
                'id': id,
                'deletedAt': now.toIso8601String(),
                // Same LWW clock as the create above, later than it, so a
                // server merging by timestamp resolves create-then-delete in
                // the order the user did them.
                'updatedAt': now.toIso8601String(),
              }),
              createdAt: now,
              nextRetryAt: now,
            ),
          );
  });

  /// Lift a tombstone. The undo of [softDelete], and the reason deleting from
  /// history is safe to make a swipe.
  ///
  /// The entry is never really gone — the table is append-only and `deletedAt`
  /// is the only thing that moved — so restoring is the same transaction run
  /// backwards, right down to the level recompute *and the outbox row*.
  ///
  /// **The outbox row is the half that used to be missing, and its absence lost
  /// data.** `softDelete` enqueues a tombstone; the undo window is five seconds
  /// and the worker used to drain on a thirty-second tick, so the delete had
  /// usually
  /// already been pushed by the time the user tapped Undo. Lifting the
  /// tombstone locally and saying nothing left the server holding the entry as
  /// deleted forever — and the next pull applied that tombstone straight back
  /// over the restored row. The entry vanished a second time, silently, after
  /// the undo toast said it was back.
  Future<void> restore(String id) => _db.transaction(() async {
    final row = await (_db.select(
      _db.logEntries,
    )..where((t) => t.id.equals(id))).getSingleOrNull();
    if (row == null || row.deletedAt == null) return;

    await (_db.update(_db.logEntries)..where((t) => t.id.equals(id))).write(
      const LogEntriesCompanion(deletedAt: Value(null)),
    );
    await _rewriteLevel(row.resource);

    // An explicit null, not an absent key: `_applyLogEntry` distinguishes the
    // two, and a payload that merely omitted `deletedAt` would read as "no
    // opinion" rather than as "this is not deleted".
    final now = DateTime.now().toUtc();
    await _db
        .into(_db.outbox)
        .insert(
          OutboxCompanion.insert(
            entity: 'log_entry',
            entityId: id,
            payload: jsonEncode({
              'id': id,
              'type': row.type.name,
              'resource': row.resource.name,
              'amount': row.amount,
              'isAbsolute': row.isAbsolute,
              'occurredAt': row.occurredAt.toIso8601String(),
              'source': row.source.name,
              'deletedAt': null,
              // Later than the tombstone's, so a server merging by timestamp
              // resolves the pair the way the user just resolved it.
              'updatedAt': now.toIso8601String(),
            }),
            createdAt: now,
            nextRetryAt: now,
          ),
        );
  });

  /// Recompute [resource]'s derived level from the surviving log and store it.
  ///
  /// Caller must already be inside a transaction — the whole point of the
  /// derived table is that it never exists in a state the log disagrees with.
  Future<void> _rewriteLevel(ResourceKind resource) async {
    final rows = await _historyQuery(resource).get();
    final level = _fold(rows);

    await _db
        .into(_db.resourceLevels)
        .insertOnConflictUpdate(
          ResourceLevelsCompanion.insert(
            resource: resource,
            level: level,
            // With every entry gone the level is zero "as of" now; there is no
            // last entry to point at, and pointing at the tombstoned one would
            // resurrect it in the UI.
            asOf: rows.isEmpty ? DateTime.now().toUtc() : rows.last.occurredAt,
            lastEntryId: Value(rows.isEmpty ? null : rows.last.id),
          ),
        );
  }
}
