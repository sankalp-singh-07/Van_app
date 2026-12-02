import 'dart:async';

import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/app_db.dart';

part 'motion_repo_parts.dart';

/// Classified days in, classified days out. One row per day, never a fix.
///
/// The write path folds one position at a time rather than replaying a session,
/// because a session is not a reliable unit: an app opened at breakfast and
/// again at dusk may well be two processes, and the 300 km between those two
/// fixes is the whole signal. Accumulating into the day row — with the last
/// coarse position as the anchor for the next segment — is what makes that
/// survive being killed.
class MotionRepo {
  MotionRepo(this._db);

  final AppDb _db;

  // ponytail: serial chain to avoid lost-update when two observes race
  Future<void> _chain = Future<void>.value();

  /// Every classified day, oldest first. Keyed for the estimator's per-day
  /// lookup, which is a map read per interval-day and wants no scanning.
  Stream<Map<DateTime, DayContext>> watchDays() =>
      (_db.select(_db.dayContexts)
            ..orderBy([(t) => OrderingTerm(expression: t.day)]))
          .watch()
          .map((rows) => {for (final r in rows) utcDay(r.day): _decode(r)});

  /// The last [limit] coarse anchors, newest first.
  ///
  /// The one read that hands a coordinate back out of this repository, and it
  /// exists for one caller: P13's predictive prefetch, which needs a heading to
  /// know which 200 km of road to cache the weather for. What it returns is the
  /// already-rounded ~1 km anchor, never a fix — there is no un-coarsened
  /// coordinate in the table to return.
  Future<List<({double lat, double lon, DateTime at})>> recentAnchors({
    int limit = 2,
  }) async {
    final rows =
        await (_db.select(_db.dayContexts)
              ..where((t) => t.anchorLat.isNotNull())
              ..orderBy([
                (t) => OrderingTerm(expression: t.day, mode: OrderingMode.desc),
              ])
              ..limit(limit))
            .get();
    return [
      for (final r in rows)
        (lat: r.anchorLat!, lon: r.anchorLon!, at: r.anchorAt ?? r.day),
    ];
  }

  /// Fold one position fix into today.
  ///
  /// [fix] arrives at full precision and leaves this method rounded: nothing
  /// below is given the un-coarsened value, and nothing above ever sees it
  /// again. The distance is computed *before* rounding, because rounding first
  /// would quantise every short hop to zero or to 1.1 km.
  ///
  /// One row per UTC day (`day_contexts.day` is the primary key, so
  /// re-classifying today is an upsert, never a second row) and the write is
  /// serialised through [_chain]: two racing `observe` calls fold onto the
  /// same row rather than lost-updating each other.
  ///
  /// Returns the day as it now stands, or null when the fix was discarded.
  Future<DayContext?> observe(
    PositionSample fix, {
    MotionParameters p = const MotionParameters(),
  }) {
    final completer = Completer<DayContext?>();
    _chain = _chain.then((_) async {
      try {
        final r = await _db.transaction(() async {
          return await _observeLocked(fix, p: p);
        });
        completer.complete(r);
      } catch (e, st) {
        completer.completeError(e, st);
      }
    });
    return completer.future;
  }

  Future<DayContext?> _observeLocked(
    PositionSample fix, {
    required MotionParameters p,
  }) async {
    final today = utcDay(fix.at);

    final rows =
        await (_db.select(_db.dayContexts)
              ..where((t) => t.day.isSmallerOrEqualValue(today))
              ..orderBy([
                (t) => OrderingTerm(expression: t.day, mode: OrderingMode.desc),
              ])
              ..limit(1))
            .get();

    final previous = rows.isEmpty ? null : rows.first;
    // Drift hands back a DateTime flagged local, whatever went in — the instant
    // is right, the flag is not, and `==` compares both. Everything that
    // touches a stored day goes through `utcDay`, which normalises the instant
    // and the flag together.
    final current = previous != null && utcDay(previous.day) == today
        ? previous
        : null;

    var km = current?.kilometres ?? 0;
    if (previous?.anchorLat != null &&
        previous?.anchorLon != null &&
        previous?.anchorAt != null) {
      final segment = haversineKm(
        previous!.anchorLat!,
        previous.anchorLon!,
        fix.latitude,
        fix.longitude,
      );
      // A jump no vehicle could have made is the GPS lying. The anchor still
      // moves — the *new* fix is the better guess at where the van is — but the
      // distance is not credited to the alternator.
      if (plausibleSegment(
        segment,
        fix.at.difference(previous.anchorAt!),
        p: p,
      )) {
        km += segment;
      }
    }

    final day = DayContext.from(
      day: today,
      kilometres: km,
      fixes: (current?.fixes ?? 0) + 1,
      p: p,
    );

    await _db
        .into(_db.dayContexts)
        .insertOnConflictUpdate(
          DayContextsCompanion.insert(
            day: today,
            mode: day.mode,
            driveHours: day.driveHours,
            kilometres: day.kilometres,
            fixes: Value(day.fixes),
            confidence: day.confidence,
            provenance: day.provenance,
            anchorLat: Value(coarsen(fix.latitude, p)),
            anchorLon: Value(coarsen(fix.longitude, p)),
            anchorAt: Value(fix.at.toUtc()),
          ),
        );

    return day;
  }

  static DayContext _decode(DayContextRow r) => DayContext(
    day: utcDay(r.day),
    mode: r.mode,
    driveHours: r.driveHours,
    kilometres: r.kilometres,
    fixes: r.fixes,
    confidence: r.confidence,
    provenance: r.provenance,
  );
}
