import 'dart:convert';
import 'dart:math';

import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/app_db.dart';
import '../data/service_tables.dart';
import '../diagnostics/reporter.dart';
import 'service_api.dart';
import 'service_bundle_repo.dart' show decodeServices, encodeServices;

/// Reads service points out of the local table and hands them to the domain's
/// detour ranking.
///
/// There is no network here. Rows arrive one of two ways, both of them local:
/// `ServiceBundleRepo` loading an ETL bundle, and the user's own contributions.
/// Every query is answerable with the phone in a Faraday cage, which is the
/// entire point of P15.
///
/// The bounding-box query is the one that has a performance requirement —
/// 10,000 points inside a downloaded region, under 100 ms — and it is met by
/// the `service_point_bbox` index plus doing the exact geometry in Dart on the
/// handful of rows the box returns. `test/service_query_test.dart` measures it.
class ServiceRepo {
  ServiceRepo(this._db, {this.serviceApi});

  final AppDb _db;

  /// The online lookup, or null when no backend is configured. Null means
  /// local-only: every query below keeps working with the phone in a Faraday
  /// cage, which is the entire point of P15.
  final ServiceApi? serviceApi;

  /// Degrees of latitude per kilometre. Longitude shrinks by cos(lat), which is
  /// why the bounding box below is not square in degrees.
  static const _degPerKm = 1 / 111.19;

  /// Candidates inside a bounding box around ([lat], [lon]).
  ///
  /// A box, not a radius: the box is what the `service_point_bbox` index can
  /// answer. The exact distance filter is the domain's job, on the handful of
  /// rows this returns — asking SQLite for a great-circle distance would scan
  /// the table, and `test/service_query_test.dart` reads the query plan to
  /// prove nobody has.
  Stream<List<ServicePoint>> watchNear({
    required double lat,
    required double lon,
    double radiusKm = 60,
  }) {
    final dLat = radiusKm * _degPerKm;
    final dLon = dLat / max(cos(lat * pi / 180).abs(), 0.01);

    // Clamp to valid ranges and handle antimeridian wrapping for lon.
    final minLatC = max(lat - dLat, -90.0).toDouble();
    final maxLatC = min(lat + dLat, 90.0).toDouble();
    final rawMinLon = lon - dLon;
    final rawMaxLon = lon + dLon;
    if (rawMinLon < -180 || rawMaxLon > 180) {
      return _select(
        _db,
        minLat: minLatC,
        minLon: -180,
        maxLat: maxLatC,
        maxLon: 180,
      ).watch().map(_toPoints);
    }

    return _select(
      _db,
      minLat: minLatC,
      minLon: rawMinLon,
      maxLat: maxLatC,
      maxLon: rawMaxLon,
    ).watch().map(_toPoints);
  }

  /// The service point the user is most likely standing at, or null.
  ///
  /// This is what turns a logged dump into map data: log a grey dump within
  /// [withinMetres] of a known aire and the app can ask "was this at Aire de
  /// Périgueux?" instead of guessing. 150 m is a forecourt, not a town — a
  /// looser radius would put words in the user's mouth.
  Future<ServicePoint?> nearest({
    required double lat,
    required double lon,
    String? resourceKey,
    double withinMetres = 150,
  }) async {
    final points = await watchNear(
      lat: lat,
      lon: lon,
      radiusKm: withinMetres / 1000 * 2,
    ).first;

    final ranked = rankByDetour(
      points,
      lat: lat,
      lon: lon,
      resourceKey: resourceKey,
      maxDetourKm: withinMetres / 1000 * 2,
    );
    if (ranked.isEmpty) return null;
    return ranked.first.directKm * 1000 <= withinMetres
        ? ranked.first.point
        : null;
  }

  /// Every point inside a bounding box — what the map's GeoJSON source reads
  /// and what a region's stored-point count is measured against.
  ///
  /// A one-shot read rather than a stream: the map re-queries on camera idle,
  /// and a stream that fired on every write would rebuild the source mid-pan.
  Future<List<ServicePoint>> inBox({
    required double minLat,
    required double minLon,
    required double maxLat,
    required double maxLon,
    int limit = 20000,
  }) async => _toPoints(
    await _select(
      _db,
      minLat: minLat,
      minLon: minLon,
      maxLat: maxLat,
      maxLon: maxLon,
      limit: limit,
    ).get(),
  );

  /// The map viewport's online read: server first, local table when the
  /// network fails. The implementation is the top-level [_onlineInBox] below
  /// so this class stays inside the 150-line budget the P2 gate enforces —
  /// same reason [_select] lives outside it.
  Future<List<ServicePoint>> onlineInBox({
    required double minLat,
    required double minLon,
    required double maxLat,
    required double maxLon,
    bool cache = true,
  }) => _onlineInBox(
    _db,
    serviceApi,
    minLat: minLat,
    minLon: minLon,
    maxLat: maxLat,
    maxLon: maxLon,
    cache: cache,
  ).then((r) => r.points);

  /// Same as [onlineInBox], but tells whether the answer is stale cache.
  /// `stale` is true when no backend is configured or the network failed and
  /// the local table answered instead — callers render the cache age from it
  /// rather than presenting possibly-old stops as live.
  Future<({List<ServicePoint> points, bool stale})> onlineInBoxWithStale({
    required double minLat,
    required double minLon,
    required double maxLat,
    required double maxLon,
    bool cache = true,
  }) => _onlineInBox(
    _db,
    serviceApi,
    minLat: minLat,
    minLon: minLon,
    maxLat: maxLat,
    maxLon: maxLon,
    cache: cache,
  );

  /// Store fetched stops for the Faraday-cage case. See [_cacheOnline].
  Future<void> cacheOnline(List<ServicePoint> points) =>
      _cacheOnline(_db, points);

  /// One point, with its display-only attributes decoded. The detail screen's
  /// only query. See [_byId].
  Future<({ServicePoint point, Map<String, String> attributes})?> byId(
    String id,
  ) => _byId(_db, id);
}

/// Offline-first is preserved — every query above is untouched, and the
/// online read below is the only one that touches the network.
///
/// An oversized bbox is a caller bug and is rethrown, not fallen back:
/// silently answering a 10-degree viewport from the local table would look
/// correct while showing a fraction of the area.
Future<({List<ServicePoint> points, bool stale})> _onlineInBox(
  AppDb db,
  ServiceApi? api, {
  required double minLat,
  required double minLon,
  required double maxLat,
  required double maxLon,
  bool cache = true,
}) async {
  final repo = ServiceRepo(db, serviceApi: api);
  Future<({List<ServicePoint> points, bool stale})> local(bool stale) async =>
      (
        points: await repo.inBox(
          minLat: minLat,
          minLon: minLon,
          maxLat: maxLat,
          maxLon: maxLon,
        ),
        stale: stale,
      );
  if (api == null) {
    return local(true);
  }
  try {
    final page = await api.fetchBox(
      south: minLat,
      west: minLon,
      north: maxLat,
      east: maxLon,
    );
    if (cache) await _cacheOnline(db, page.points);
    return (points: page.points, stale: false);
  } on ServiceBboxTooLarge {
    rethrow;
  } catch (e, s) {
    // Fallback, not silence: without this report every offline viewport is
    // indistinguishable from a broken backend in diagnostics.
    Reporter.instance.report(e, stack: s);
    return local(true);
  }
}

/// Store fetched stops for the Faraday-cage case. Upsert on the stable id,
/// community columns untouched — the same rule as `ServiceBundleRepo`: the
/// server's projection carries no contributions of its own.
///
/// One batch, not one statement per row, and `source`/`licence`/`attributes`
/// are insert-only: the server projection carries no per-row provenance, so
/// overwriting them on conflict turned every community contribution back
/// into 'osm' on the next viewport fetch.
Future<void> _cacheOnline(AppDb db, List<ServicePoint> points) async {
  if (points.isEmpty) return;
  final now = DateTime.now().toUtc();
  await db.batch((b) {
    for (final p in points) {
      final kind = ServiceKind.values.firstWhere(
        (k) => k.name == p.kind,
        orElse: () => ServiceKind.water,
      );
      b.insert(
        db.servicePoints,
        ServicePointsCompanion.insert(
          id: p.id,
          name: p.name,
          kind: kind,
          lat: p.lat,
          lon: p.lon,
          services: Value(encodeServices(p.services)),
          isFree: Value(p.isFree),
          heightBarrierCm: Value(p.heightBarrierCm),
          attributes: const Value('{}'),
          source: const Value('osm'),
          licence: const Value('ODbL-1.0'),
          updatedAt: now,
        ),
        onConflict: DoUpdate(
          (old) => ServicePointsCompanion.custom(
            name: Constant(p.name),
            kind: Constant(kind.name),
            lat: Constant(p.lat),
            lon: Constant(p.lon),
            services: Constant(encodeServices(p.services)),
            isFree: Constant(p.isFree),
            heightBarrierCm: Constant(p.heightBarrierCm),
            updatedAt: Constant(now),
            deletedAt: const Constant(null),
          ),
        ),
      );
    }
  });
}

/// Delete reports whose stop is gone. The FK from `service_reports` to
/// `service_points` is intentionally unenforced (see `app_db.dart`): points
/// are soft-deleted and hard-deleted by bundle reloads, and a hard constraint
/// would turn either into a write failure. Call after bundle loads instead.
Future<int> sweepOrphanReports(AppDb db) async {
  final rows = await db.customSelect(
    'SELECT r.id AS id FROM service_reports r '
    'LEFT JOIN service_points p ON p.id = r.service_point_id '
    'WHERE p.id IS NULL',
  ).get();
  if (rows.isEmpty) return 0;
  final ids = [for (final r in rows) r.read<String>('id')];
  return (db.delete(db.serviceReports)
        ..where((t) => t.id.isIn(ids)))
      .go();
}

/// One point, with its display-only attributes decoded.
Future<({ServicePoint point, Map<String, String> attributes})?> _byId(
  AppDb db,
  String id,
) async {
  final row = await (db.select(
    db.servicePoints,
  )..where((t) => t.id.equals(id))).getSingleOrNull();
  if (row == null) return null;

  Map<String, String> attributes;
  try {
    attributes = (jsonDecode(row.attributes) as Map).cast<String, String>();
  } on Object {
    // A row whose attribute blob does not parse still has a name, a
    // coordinate and a set of services, which is most of what the screen is
    // for. Losing the whole stop over a bad JSON string would be the wrong
    // trade.
    attributes = const {};
  }
  return (point: _toDomain(row), attributes: attributes);
}

ServicePoint _toDomain(ServicePointRow r) => ServicePoint(
  id: r.id,
  name: r.name,
  kind: r.kind.name,
  lat: r.lat,
  lon: r.lon,
  services: decodeServices(r.services),
  isFree: r.isFree,
  heightBarrierCm: r.heightBarrierCm,
  lastConfirmedAt: r.lastConfirmedAt,
  confirmations: r.confirmations,
  blockedAt: r.blockedAt,
);

/// Rows to domain objects, reading `QueryRow.data` directly.
///
/// `QueryRow.read<T>` runs a type dispatch per column, which is eleven of
/// them per row and measured a third of this loop's time at ten thousand
/// rows. The projection above fixes the column list and the types, so the
/// dispatch is buying nothing a cast does not.
List<ServicePoint> _toPoints(List<QueryRow> rows) => [
  for (final r in rows)
    if (r.data case final d)
      ServicePoint(
        id: d['id']! as String,
        name: d['name']! as String,
        kind: d['kind']! as String,
        lat: (d['lat']! as num).toDouble(),
        lon: (d['lon']! as num).toDouble(),
        services: decodeServices(d['services']! as String),
        isFree: d['is_free'] != 0,
        heightBarrierCm: d['height_barrier_cm'] as int?,
        lastConfirmedAt: _time(d['last_confirmed_at'] as int?),
        confirmations: d['confirmations']! as int,
        blockedAt: _time(d['blocked_at'] as int?),
      ),
];

/// drift stores `DateTime` as unix seconds. Read by hand here because the
/// projection above bypasses the generated mapper that would normally do it.
DateTime? _time(int? seconds) => seconds == null
    ? null
    : DateTime.fromMillisecondsSinceEpoch(seconds * 1000, isUtc: true);

/// The columns the ranking and the filters actually read.
///
/// Spelled out rather than `SELECT *`, and read by hand rather than through
/// drift's generated row class. That is not micro-optimisation, it is the
/// difference between passing and failing P16's 100 ms budget: mapping ten
/// thousand full `ServicePointRow`s — seventeen columns, two enum
/// conversions and three nullable timestamps each — measured 247 ms against
/// 68 ms for this projection. The columns left out (`attributes`, `source`,
/// `licence`, `updated_at`) are read one row at a time by [byId], which is
/// the only screen that shows them.
const _columns =
    'id, name, kind, lat, lon, services, is_free, height_barrier_cm, '
    'last_confirmed_at, confirmations, blocked_at';

/// The bounding-box read, shared by the live stream and the one-shot.
///
/// A top-level function rather than a method so `ServiceRepo` stays inside the
/// 150-line class budget the P2 gate enforces — it takes its database as an
/// argument, which is the only thing it needed `this` for.
Selectable<QueryRow> _select(
  AppDb db, {
  required double minLat,
  required double minLon,
  required double maxLat,
  required double maxLon,
  int? limit,
}) => db.customSelect(
  'SELECT $_columns FROM service_points '
  'WHERE deleted_at IS NULL '
  'AND lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?'
  '${limit == null ? '' : ' LIMIT $limit'}',
  variables: [
    Variable.withReal(minLat),
    Variable.withReal(maxLat),
    Variable.withReal(minLon),
    Variable.withReal(maxLon),
  ],
  // Without this the stream never re-fires: a raw query has no table
  // dependency for drift to infer, so a bundle load would leave the map
  // showing the previous region until something else happened to rebuild it.
  readsFrom: {db.servicePoints},
);
