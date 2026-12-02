import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/app_db.dart';
import '../data/service_tables.dart';
import '../data/tables.dart' show newId;

/// What the user says about a stop: the one-tap Confirm, and the structured
/// reports.
///
/// Three properties matter more than anything else here, and each is enforced
/// by the schema rather than by a code path somebody has to remember:
///
///  * **Offline-safe.** A contribution is a local row plus an outbox row, in
///    one transaction. There is no network call on this path at all.
///  * **Idempotent.** `service_reports.dedupe_key` is unique. Tapping Confirm
///    four times in a tunnel writes one row; replaying an unacknowledged outbox
///    writes none.
///  * **Position never leaves.** The payload carries a stop id and a verdict.
///    It does not carry where the user was, and `tool/check_no_position_egress`
///    fails the build if anyone adds it.
class ContributionRepo {
  ContributionRepo(this._db);

  final AppDb _db;

  /// What one person may contribute. Generous — the target is a flood, not an
  /// enthusiast working through a campsite.
  static const rateLimit = RateLimit();

  /// Confirm a stop still works. The highest-value, lowest-friction
  /// contribution there is, and the one that has to survive being tapped with
  /// no signal and a dying battery.
  ///
  /// Returns false when the rate limit refused it — the caller says so quietly
  /// rather than pretending it worked.
  Future<bool> confirm(String servicePointId, {DateTime? at}) => _record(
    servicePointId: servicePointId,
    verdict: ReportVerdict.working,
    at: at,
  );

  /// A structured report: closed, blocked, price changed, barrier wrong.
  Future<bool> report({
    required String servicePointId,
    required ReportVerdict verdict,
    String? note,
    String? photoPath,
    DateTime? at,
  }) => _record(
    servicePointId: servicePointId,
    verdict: verdict,
    // Scrubbed on write, not on display. A redaction that only runs on render
    // is a redaction the sync payload skipped.
    note: note == null || note.trim().isEmpty ? null : scrubNote(note),
    photoPath: photoPath,
    at: at,
  );

  Future<bool> _record({
    required String servicePointId,
    required ReportVerdict verdict,
    String? note,
    String? photoPath,
    DateTime? at,
  }) async {
    final now = DateTime.now().toUtc();
    final occurredAt = at ?? now;

    if (!rateLimit.allows(await _recentTimes(), now: now)) return false;

    final id = newId();
    final key = dedupeKey(servicePointId, verdict, occurredAt);

    await _db.transaction(() async {
      // `insertReturningOrNull`, not `insert`. `insert` reports the rowid, and
      // an `OR IGNORE` that ignored leaves `last_insert_rowid()` pointing at
      // whatever was written last — so its result is non-zero even when
      // nothing was inserted, and every duplicate tap would still queue an
      // outbox row. Returning the row itself is the only unambiguous answer to
      // "did this write happen".
      final inserted = await _db
          .into(_db.serviceReports)
          .insertReturningOrNull(
            ServiceReportsCompanion.insert(
              id: Value(id),
              servicePointId: servicePointId,
              verdict: verdict,
              note: Value(note),
              photoPath: Value(photoPath),
              dedupeKey: key,
              occurredAt: occurredAt,
            ),
            // The unique constraint does the dedupe, so no code path has to
            // remember to. A repeat is not an error — it is the same statement
            // made twice, and the correct response is to keep the first one.
            mode: InsertMode.insertOrIgnore,
          );
      if (inserted == null) return;

      // Optimistic local update, so the detail screen reflects the tap before
      // any server has ever heard of it. The server owns the real counts and
      // will overwrite these on the next bundle; until then this is the honest
      // local view — one more van, just now.
      if (verdict == ReportVerdict.working) {
        await _db.customStatement(
          'UPDATE service_points SET last_confirmed_at = ?, '
          'confirmations = confirmations + 1, blocked_at = NULL WHERE id = ?',
          [occurredAt.millisecondsSinceEpoch ~/ 1000, servicePointId],
        );
      } else if (verdict == ReportVerdict.blocked ||
          verdict == ReportVerdict.closed) {
        await _db.customStatement(
          'UPDATE service_points SET blocked_at = ? WHERE id = ?',
          [occurredAt.millisecondsSinceEpoch ~/ 1000, servicePointId],
        );
      }

      await _db
          .into(_db.outbox)
          .insert(
            OutboxCompanion.insert(
              entity: 'service_report',
              entityId: id,
              payload: jsonEncode({
                'id': id,
                'servicePointId': servicePointId,
                'verdict': verdict.name,
                'note': ?note,
                'occurredAt': occurredAt.toIso8601String(),
                // Deliberately absent: where the user was when they tapped it,
                // and the photo. The photo is a separate upload that only
                // happens once the user has consented to it and only to a
                // server that screens it — see ADR 0015. A file path in a JSON
                // payload would be neither.
                'hasPhoto': photoPath != null,
              }),
              createdAt: now,
              nextRetryAt: now,
            ),
          );
    });
    return true;
  }

  /// Every contribution about one stop, newest first. What the detail screen
  /// renders as "you confirmed this on Tuesday".
  Stream<List<ServiceReportRow>> watchFor(String servicePointId) =>
      (_db.select(_db.serviceReports)
            ..where((t) => t.servicePointId.equals(servicePointId))
            ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
          .watch();

  /// When this device last confirmed a stop, or null. Drives the "Confirmed"
  /// state on the button, which has to survive a restart — a Confirm that
  /// forgets itself invites the user to tap it again.
  Future<DateTime?> lastConfirmed(String servicePointId) async {
    final row =
        await (_db.select(_db.serviceReports)
              ..where((t) => t.servicePointId.equals(servicePointId))
              ..where((t) => t.verdict.equalsValue(ReportVerdict.working))
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)])
              ..limit(1))
            .getSingleOrNull();
    return row?.occurredAt;
  }

  Future<List<DateTime>> _recentTimes() => _recentContributionTimes(_db);
}

/// Local contribution times, for the rate limit. Only the last day matters, so
/// only the last day is read.
Future<List<DateTime>> _recentContributionTimes(AppDb db) async {
  final since = DateTime.now().toUtc().subtract(const Duration(days: 1));
  final rows = await (db.select(
    db.serviceReports,
  )..where((t) => t.occurredAt.isBiggerThanValue(since))).get();
  return [for (final r in rows) r.occurredAt];
}

/// `<pointId>:<verdict>:<yyyy-mm-dd>`.
///
/// A day bucket rather than a lifetime one: confirming the same tap again next
/// month is new information, confirming it twice in one afternoon is not.
String dedupeKey(String servicePointId, ReportVerdict verdict, DateTime at) {
  final d = at.toUtc();
  final day =
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
  return '$servicePointId:${verdict.name}:$day';
}
// x
