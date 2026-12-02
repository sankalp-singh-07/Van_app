import 'dart:convert';

import 'package:drift/drift.dart';

import '../data/app_db.dart';
import '../data/service_tables.dart' show ReportVerdict;
import '../data/tables.dart';
import '../diagnostics/reporter.dart';
import '../repo/contribution_repo.dart' show dedupeKey;
import '../repo/identity_repo.dart';
import '../repo/log_repo.dart';
import 'sync_api.dart';

/// The other half of sync: what the *other* phone in the van wrote.
///
/// Two phones, one van profile, converging logs — that is the whole feature,
/// and it is why this exists separately from [OutboxWorker]. The outbox is
/// about not losing a write when the network is gone; this is about a second
/// device existing at all, and it only runs for a linked account. An anonymous
/// install pulls nothing, because there is nothing but itself.
class PullWorker {
  PullWorker(this._db, this._api);

  final AppDb _db;
  final SyncApi _api;

  bool _running = false;

  /// Changes acknowledged without being applied, since process start.
  ///
  /// Diagnostic only. Each one was unreadable to this version — unknown enum,
  /// changed payload shape, malformed JSON — and retrying it would poison
  /// every future pull, so it is skipped and the cursor moves past it.
  int skippedChanges = 0;

  /// Drain every page. Returns how many changes were applied.
  ///
  /// A change this version cannot apply is skipped rather than fatal:
  /// throwing mid-page rolled the cursor back together with the row, so the
  /// same change re-poisoned every pull forever. Skipped rows are counted in
  /// [skippedChanges]; everything around them still lands, and the cursor
  /// still advances. Network failures propagate before any of this — they
  /// happen at fetch, before a transaction opens, and re-reading that page is
  /// free because every apply below is idempotent.
  Future<int> pull() async {
    if (_running) return 0;
    _running = true;
    try {
      final identity = await IdentityRepo(_db).read();
      if (identity?.accountId == null) return 0;

      var cursor = identity!.pullCursor;
      var applied = 0;

      // Bounded so a server bug cannot spin here forever. 200 pages is 40 000
      // changes, well past any real account.
      for (var page = 0; page < 200; page++) {
        final result = await _api.pull(cursor: cursor);
        if (result.changes.isEmpty) break;

        var landed = 0;
        final touched = <ResourceKind>{};
        await _db.transaction(() async {
          for (final change in result.changes) {
            try {
              final t = await _apply(change);
              if (t != null) touched.add(t);
              landed++;
            } on Exception catch (e, s) {
              skippedChanges++;
              // A skip is silent data loss without this: the cursor moves past
              // a row no version of this install could read. Report each one
              // (feature:'sync') so the diagnostics screen and support bundle
              // can see it; the in-memory count alone dies with the process.
              Reporter.instance.report(e, stack: s);
            } catch (_) {
              // VM errors (OutOfMemory etc) should not be swallowed as skipped
              rethrow;
            }
          }
          // Derived levels before the cursor, in the same transaction: a
          // crash between acknowledging the page and folding it would
          // otherwise leave the levels stale with no retry (the cursor
          // already moved past the entries). Only touched resources fold —
          // a full fold per page is O(table) per page.
          if (touched.isNotEmpty) await _rewriteLevelsTxn(touched);
          // Cursor last, inside the same transaction as the changes it
          // acknowledges. Storing it first turns a crash mid-apply into
          // permanent data loss, which is the classic way sync eats a row.
          await (_db.update(_db.identities)..where((t) => t.id.equals(1)))
              .write(IdentitiesCompanion(pullCursor: Value(result.cursor)));
        });

        applied += landed;
        cursor = result.cursor;
        if (!result.hasMore) break;
      }

      return applied;
    } finally {
      _running = false;
    }
  }
}

/// Applying one remote change to the local tables.
///
/// An extension rather than more methods on [PullWorker] because the two
/// halves answer to different questions: above is "what have we not seen and
/// when is it safe to acknowledge it", and below is "what does this row mean
/// here" — one rule per entity, each of which has to stay idempotent on its
/// own. Same file, so it still reaches `_db`.
extension _Apply on PullWorker {
  /// Applies one change, returning the resource whose derived level moved,
  /// or null when no level is affected. The caller folds exactly those.
  Future<ResourceKind?> _apply(RemoteChange change) async {
    final f = jsonDecode(change.payload) as Map<String, Object?>;
    switch (change.entity) {
      case 'log_entry':
        return await _applyLogEntry(f);
      case 'van_profile':
        await _applyProfile(f);
        return null;
      case 'service_report' when !change.deleted:
        await _applyReport(f);
        return null;
      // An entity this version does not understand is a newer client's, and
      // dropping it is correct: the cursor still advances, and the row is
      // still on the server for whenever this install is updated.
    }
    return null;
  }

  /// A contribution the other phone made. Append-only like a log entry; the
  /// day-bucket dedupe key is recomputed with the same function the writer
  /// used, so two devices confirming the same stop on the same day stay one
  /// statement — `dedupeKey` is unique and the conflict path (a key collision
  /// on different ids) lands in the per-change catch above as a skip. The
  /// photo never travels, so [ServiceReports.photoPath] stays null here.
  Future<void> _applyReport(Map<String, Object?> f) async {
    final id = f['id']! as String;
    final pointId = f['servicePointId']! as String;
    final verdict = ReportVerdict.values.byName(f['verdict']! as String);
    final occurredAt = DateTime.parse(f['occurredAt']! as String);

    await _db
        .into(_db.serviceReports)
        .insertOnConflictUpdate(
          ServiceReportsCompanion.insert(
            id: Value(id),
            servicePointId: pointId,
            verdict: verdict,
            note: Value(f['note'] as String?),
            dedupeKey: dedupeKey(pointId, verdict, occurredAt),
            occurredAt: occurredAt,
            syncedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  /// Append-only, so there is nothing to merge — the row either exists here or
  /// it does not — except the tombstone, which is the one field that moves.
  ///
  /// **Presence of the `deletedAt` key is meaningful, and its absence is too.**
  /// Three payload shapes reach here and they mean three different things:
  ///
  ///  * key absent — a create. Says nothing about deletion, so whatever
  ///    tombstone this device already holds is left alone. Reading an absent
  ///    key as null is how a replayed create resurrects an entry the user
  ///    deleted on their other phone.
  ///  * key present and a timestamp — a delete.
  ///  * key present and null — a restore, which `LogEdits.restore` enqueues.
  Future<ResourceKind?> _applyLogEntry(Map<String, Object?> f) async {
    final id = f['id']! as String;
    final statesDeletion = f.containsKey('deletedAt');
    final deletedAt = DateTime.tryParse(f['deletedAt'] as String? ?? '');

    // A tombstone or a restore for an entry this device never saw the creation
    // of. The server merges payloads so this normally cannot happen; if it
    // does, the honest response is to move the one field we were told about
    // rather than invent an entry around it.
    if (f['type'] == null) {
      if (statesDeletion) {
        final existing = await (_db.select(
          _db.logEntries,
        )..where((t) => t.id.equals(id))).getSingleOrNull();
        if (existing == null) return null;
        await (_db.update(_db.logEntries)..where((t) => t.id.equals(id))).write(
          LogEntriesCompanion(deletedAt: Value(deletedAt)),
        );
        return existing.resource;
      }
      return null;
    }

    final occurredAt = DateTime.parse(f['occurredAt']! as String);
    final resource = ResourceKind.values.byName(f['resource']! as String);

    await _db
        .into(_db.logEntries)
        .insertOnConflictUpdate(
          LogEntriesCompanion.insert(
            id: Value(id),
            type: LogType.values.byName(f['type']! as String),
            resource: resource,
            amount: (f['amount']! as num).toDouble(),
            isAbsolute: Value(f['isAbsolute'] as bool? ?? false),
            occurredAt: occurredAt,
            // lat/lon are absent by design and stay absent: they never leave
            // the device that logged them, so a second device shows the entry
            // without a place, which is the honest rendering.
            source: LogSource.values.byName(f['source'] as String? ?? 'manual'),
            // `createdAt` is when the row was written, not when the fill
            // happened; the payload carries the latter. Falling back to
            // `occurredAt` only when the sender did not tell us keeps a
            // backdated entry from claiming it was written in the past.
            createdAt:
                DateTime.tryParse(f['createdAt'] as String? ?? '') ??
                occurredAt,
            deletedAt: statesDeletion ? Value(deletedAt) : const Value.absent(),
            // Arriving from the server is the definition of synced.
            syncedAt: Value(DateTime.now().toUtc()),
          ),
        );
    return resource;
  }

  /// The one entity two devices can genuinely conflict on. Row-level
  /// last-writer-wins on the payload's own `updatedAt`, matching what the
  /// server does when it merges — one rule in two places beats two rules.
  ///
  /// Fields that are true of the *device* rather than the van stay local and
  /// are never taken from the payload: lat/lon (privacy — they never leave
  /// the phone), `onboardingStep` (where *this* install is in its flow), and
  /// `passiveObservation` (whether *this* phone samples positions). Everything
  /// else converges. TODO(Stream E): confirm the entitlement-adjacent columns
  /// (`trialStartedAt`, notify switches, consent) stay local-only by policy.
  Future<void> _applyProfile(Map<String, Object?> f) async {
    final remoteAt = DateTime.tryParse(f['updatedAt'] as String? ?? '');
    if (remoteAt == null) return;

    final local = await (_db.select(
      _db.vanProfiles,
    )..where((t) => t.id.equals(1))).getSingleOrNull();
    if (local != null && local.updatedAt.isAfter(remoteAt)) return;

    await _db
        .into(_db.vanProfiles)
        .insertOnConflictUpdate(
          VanProfilesCompanion.insert(
            id: const Value(1),
            rigIdx: Value(f['rigIdx'] as int? ?? -1),
            units: Value(f['units'] as String? ?? 'L'),
            freshLitres: f['fresh']! as int,
            greyLitres: f['grey']! as int,
            greyType: GreyKind.values.byName(f['greyType']! as String),
            batteryAh: f['batt']! as int,
            chemistry: Chemistry.values.byName(f['chem']! as String),
            solarW: f['solar']! as int,
            bottleKg: f['bottle']! as int,
            bottleCount: f['bottles']! as int,
            crew: CrewKind.values.byName(f['crew']! as String),
            hasDog: Value(f['dog'] as bool? ?? false),
            // `heaterPropane` is what `ProfileRepo.save` enqueues; accept the
            // long column name too, and keep the local value when the payload
            // predates the field rather than resetting diesel vans to propane.
            heaterBurnsPropane: Value(
              f['heaterPropane'] as bool? ??
                  f['heaterBurnsPropane'] as bool? ??
                  local?.heaterBurnsPropane ??
                  true,
            ),
            passiveObservation: local?.passiveObservation == null
                ? const Value.absent()
                : Value(local!.passiveObservation),
            latitude: local?.latitude == null
                ? const Value.absent()
                : Value(local!.latitude),
            longitude: local?.longitude == null
                ? const Value.absent()
                : Value(local!.longitude),
            onboardingStep: local?.onboardingStep == null
                ? const Value.absent()
                : Value(local!.onboardingStep),
            updatedAt: remoteAt,
            syncedAt: Value(DateTime.now().toUtc()),
          ),
        );
  }

  /// The derived levels, after any log entry moved.
  ///
  /// A fold rather than an increment, for the same reason `softDelete` folds:
  /// an absolute reading replaces the running level, so a pulled entry that
  /// lands *before* an existing one changes the answer in a way arithmetic on
  /// the current value cannot reproduce.
  /// Fold [resources] only. Caller must already hold the page transaction —
  /// see [pull] — so a crash cannot acknowledge entries whose fold never ran.
  /// Idempotent (a fold, not an increment), so a retried page still converges.
  Future<void> _rewriteLevelsTxn(Set<ResourceKind> resources) async {
    final repo = LogRepo(_db);
    for (final resource in resources) {
      final level = await repo.recomputeLevel(resource);
      final last =
          await (_db.select(_db.logEntries)
                ..where((t) => t.resource.equalsValue(resource))
                ..where((t) => t.deletedAt.isNull())
                ..orderBy([
                  (t) => OrderingTerm(
                    expression: t.occurredAt,
                    mode: OrderingMode.desc,
                  ),
                ])
                ..limit(1))
              .getSingleOrNull();

      await _db
          .into(_db.resourceLevels)
          .insertOnConflictUpdate(
            ResourceLevelsCompanion.insert(
              resource: resource,
              level: level,
              asOf: last?.occurredAt ?? DateTime.now().toUtc(),
              lastEntryId: Value(last?.id),
            ),
          );
    }
  }
}
