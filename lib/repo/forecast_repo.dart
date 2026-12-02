import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/app_db.dart';
import '../diagnostics/reporter.dart';

/// The forecast cache: reads, writes, and the two decisions about time.
///
/// The table has one row per (cell, day) and a `fetchedAt` + `ttlSeconds` pair
/// rather than an expiry column, so the two questions the ladder asks — *is
/// this still live?* and *is this too old to show at all?* — are both answered
/// here and nowhere else:
///
///  * inside the TTL → [ForecastRung.live];
///  * past it but inside [ForecastCacheParameters.maxStaleDays] →
///    [ForecastRung.cached], and the caller must render its age;
///  * past that → not returned, and the ladder fills the hole from climatology,
///    which by then is the more accurate answer of the two.
///
/// Nothing here fetches. [WeatherSync] does that, and keeping the two apart is
/// what makes "zero API calls on a screen with fresh cache" a property of the
/// code rather than a thing to remember.
class ForecastRepo {
  ForecastRepo(this._db, {this.parameters = kForecastCacheParameters});

  final AppDb _db;
  final ForecastCacheParameters parameters;

  /// Cached days for [cell] that are still worth showing, soonest first.
  ///
  /// [cell] is the geohash the van is currently in. Null keeps every cell,
  /// which is what a van with no position has and what the pre-P13 behaviour
  /// was; with a cell it is a primary-key range scan, which is what makes
  /// caching a route's worth of cells free at read time.
  ///
  /// [now] overrides the wall clock for the `[midnight, midnight + horizon)`
  /// cutoff. The cutoff is baked in at listen time, so callers whose notion of
  /// "today" rolls over (the app clock provider) pass it here — a stream opened
  /// on Tuesday must serve Wednesday's window after midnight, not Tuesday's
  /// forever.
  Stream<List<DayForecast>> watchDays({
    String? cell,
    int? days,
    DateTime? now,
  }) {
    final horizon = days ?? parameters.horizonDays;
    final at = now ?? DateTime.now().toUtc();
    final query = _db.select(_db.forecastCache)
      ..where((t) => t.day.isBiggerOrEqualValue(_midnight(at)))
      ..where(
        (t) => t.day.isSmallerThanValue(
          _midnight(at).add(Duration(days: horizon)),
        ),
      )
      ..orderBy([(t) => OrderingTerm(expression: t.day)]);
    if (cell != null) query.where((t) => t.cell.equals(cell));

    return query.watch().map(
      (rows) => rows.map((r) => _decode(r, at)).nonNulls.toList(),
    );
  }

  /// The same read, once, for code that is deciding whether to fetch.
  Future<List<DayForecast>> days({String? cell, int? days, DateTime? now}) =>
      watchDays(cell: cell, days: days, now: now).first;

  /// How many days of [cell] are still [ForecastRung.live].
  ///
  /// This is the counter the "no request when the cache is fresh" rule is
  /// built on — [WeatherSync] compares it to the horizon and returns without
  /// touching the network.
  Future<int> freshDays(String cell) async {
    final rows = await days(cell: cell);
    return rows.where((d) => d.rung == ForecastRung.live).length;
  }

  /// Write a fetched forecast for one cell.
  ///
  /// Upsert on (cell, day), one transaction, because a partially-replaced
  /// window is a window where today is fresh and tomorrow is four days old and
  /// nothing says so.
  Future<void> save(String cell, List<DayForecast> forecast) async {
    final now = DateTime.now().toUtc();
    await _db.batch((b) {
      b.insertAllOnConflictUpdate(
        _db.forecastCache,
        [
          for (final d in forecast)
            ForecastCacheCompanion.insert(
              cell: cell,
              day: _midnight(d.day),
              payload: jsonEncode({
                'peakSunHours': d.peakSunHours,
                'ambientC': d.ambientC,
                'minC': d.minC,
                'ghiWhM2': d.ghiWhM2,
              }),
              fetchedAt: d.fetchedAt ?? now,
              ttlSeconds: Value(parameters.ttl.inSeconds),
            ),
        ],
      );
    });
  }

  /// Drop rows that no rung can use any more: days that have passed, and days
  /// fetched so long ago that climatology beats them.
  ///
  /// Housekeeping, called once at startup. The read path already filters both,
  /// so this reclaims disk rather than fixing correctness — which is why it is
  /// a sweep and not a trigger.
  Future<int> sweep() {
    final now = DateTime.now().toUtc();
    final tooOld = now.subtract(Duration(days: parameters.maxStaleDays));
    return (_db.delete(_db.forecastCache)..where(
          (t) =>
              t.day.isSmallerThanValue(_midnight(now)) |
              t.fetchedAt.isSmallerThanValue(tooOld),
        ))
        .go();
  }

  static DateTime _midnight(DateTime d) {
    final u = d.toUtc();
    return DateTime.utc(u.year, u.month, u.day);
  }

  /// A row whose payload we cannot read is a row from a newer version of the
  /// feed, or a corrupt one. Either way it is dropped, never guessed at — the
  /// ladder's climatology rung is already correct and already tested.
  DayForecast? _decode(ForecastCacheRow r, DateTime now) {
    final age = now.difference(r.fetchedAt.toUtc());
    if (age.inDays >= parameters.maxStaleDays) return null;

    try {
      final json = jsonDecode(r.payload) as Map<String, dynamic>;
      final psh = (json['peakSunHours'] as num?)?.toDouble();
      final ambient = (json['ambientC'] as num?)?.toDouble();
      if (psh == null || ambient == null) {
        Reporter.instance.report(
          FormatException('forecast row missing required fields: ${r.payload}'),
        );
        return null;
      }
      return DayForecast(
        day: _midnight(r.day),
        peakSunHours: psh,
        ambientC: ambient,
        minC: (json['minC'] as num?)?.toDouble(),
        ghiWhM2: (json['ghiWhM2'] as num?)?.toDouble(),
        rung: age.inSeconds <= r.ttlSeconds
            ? ForecastRung.live
            : ForecastRung.cached,
        fetchedAt: r.fetchedAt.toUtc(),
      );
    } on FormatException catch (e, s) {
      Reporter.instance.report(e, stack: s);
      return null;
    } on TypeError catch (e, s) {
      Reporter.instance.report(e, stack: s);
      return null;
    }
  }
}
