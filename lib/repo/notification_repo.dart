import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/app_db.dart';

/// The ledger of everything this install has scheduled.
///
/// It exists so that two of P18's rules survive a process death, which on a
/// phone happens several times a day:
///
///  * a fact is announced once — [scheduledKeys];
///  * the weekly cap counts what was actually sent, not what this session sent
///    — [recentOperational].
///
/// Deliberately not synced. What one device chose to say is not a fact about
/// the van, and a second device replaying the first one's notification log is a
/// bug rather than a feature.
class NotificationRepo {
  NotificationRepo(this._db);

  final AppDb _db;

  /// How long a spent key blocks a repeat. Longer than the cap window, so a key
  /// cannot be swept and then re-announced inside the same seven days.
  static const _retention = Duration(days: 30);

  Future<Set<String>> scheduledKeys({DateTime? now}) async {
    // Filter to retention window so the set and the cap window are anchored
    // to the same `now` — otherwise a swept key could re-announce inside cap.
    if (now != null) {
      final cutoff = now.subtract(_retention);
      final rows = await (_db.select(
        _db.notifications,
      )..where((t) => t.firesAt.isBiggerOrEqualValue(cutoff))).get();
      return {for (final r in rows) r.id};
    }
    final rows = await _db.select(_db.notifications).get();
    return {for (final r in rows) r.id};
  }

  /// Fire times of operational notifications in the trailing seven days, which
  /// is exactly what [kOperationalWeeklyCap] counts.
  Future<List<DateTime>> recentOperational(DateTime now) async {
    final since = now.subtract(const Duration(days: 7));
    final rows =
        await (_db.select(_db.notifications)..where(
              (t) =>
                  t.category.equals(NotifyCategory.operational.name) &
                  t.firesAt.isBiggerOrEqualValue(since),
            ))
            .get();
    return [for (final r in rows) r.firesAt];
  }

  /// Record what was handed to the OS. One transaction, so a kill between the
  /// scheduler call and the ledger write cannot leave a notification that will
  /// fire and be re-planned as if it never had.
  Future<void> record(List<VanNotification> sent, {required DateTime now}) =>
      _db.transaction(() async {
        await _db.batch(
          (b) => b.insertAll(_db.notifications, [
            for (final n in sent)
              NotificationsCompanion.insert(
                id: n.key,
                category: n.category.name,
                firesAt: n.at,
                scheduledAt: now,
              ),
          ], mode: InsertMode.insertOrReplace),
        );
      });

  /// Drop the keys nobody can be re-notified about any more.
  Future<void> sweep(DateTime now) => (_db.delete(
    _db.notifications,
  )..where((t) => t.firesAt.isSmallerThanValue(now.subtract(_retention)))).go();

  /// Everything, forgotten. What "turn notifications off" means for the ledger:
  /// the switches stop new ones, and this makes sure turning them back on does
  /// not immediately fire a backlog of facts that are no longer true.
  Future<void> clear() => _db.delete(_db.notifications).go();
}
