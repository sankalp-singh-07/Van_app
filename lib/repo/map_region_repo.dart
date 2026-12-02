import 'dart:math';

import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/app_db.dart';
import '../data/tables.dart' show newId;
import '../diagnostics/reporter.dart';

/// What is on the phone, what it cost, and what goes first when space runs out.
///
/// The tiles themselves live in MapLibre's own offline database and the points
/// live in `service_points`; this table is the *accounting* over both. It exists
/// so the storage screen can answer "what is downloaded and what is it costing
/// me" without walking three stores, and so eviction has something to sort on.
class MapRegionRepo {
  MapRegionRepo(this._db);

  final AppDb _db;

  /// Zoom range for a downloaded region.
  ///
  /// 5 is "which country am I in", 14 is "which side of the street". Beyond 14
  /// the tile count quadruples for detail nobody navigating a van needs, and
  /// `tiles_test.dart` shows two extra levels is more than ten times the
  /// download.
  static const defaultMinZoom = 5;
  static const defaultMaxZoom = 14;

  Stream<List<MapRegionRow>> watchAll() => (_db.select(
    _db.mapRegions,
  )..orderBy([(t) => OrderingTerm.desc(t.lastUsedAt)])).watch();

  /// What a download would cost, before committing to it. See [estimateRegion].
  ({int tiles, int tileBytes, int pointBytes, int forecastBytes, int total})
  estimate(
    BBox box, {
    required int pointCount,
    int minZoom = defaultMinZoom,
    int maxZoom = defaultMaxZoom,
    int forecastDays = 7,
    TileSizeModel model = const TileSizeModel(),
  }) => estimateRegion(
    box,
    pointCount: pointCount,
    minZoom: minZoom,
    maxZoom: maxZoom,
    forecastDays: forecastDays,
    model: model,
  );

  /// Record a region before its download starts.
  ///
  /// Written first, not last. A row that exists with `downloadedAt == null` is
  /// a download that was interrupted — which the storage screen can show and
  /// offer to resume or clean up. A row written only on success leaks every
  /// partial download into space nobody can account for or delete.
  Future<String> begin({
    required String name,
    required BBox box,
    required int estimatedBytes,
    required int pointCount,
    int minZoom = defaultMinZoom,
    int maxZoom = defaultMaxZoom,
  }) async {
    final id = newId();
    await _db
        .into(_db.mapRegions)
        .insert(
          MapRegionsCompanion.insert(
            id: Value(id),
            name: name,
            minLat: box.minLat,
            minLon: box.minLon,
            maxLat: box.maxLat,
            maxLon: box.maxLon,
            minZoom: Value(minZoom),
            maxZoom: Value(maxZoom),
            estimatedBytes: estimatedBytes,
            pointCount: Value(pointCount),
            lastUsedAt: DateTime.now().toUtc(),
          ),
        );
    return id;
  }

  /// Mark a download complete, with what it actually cost.
  ///
  /// [actualBytes] is recorded next to the estimate rather than replacing it,
  /// because the pair is the calibration data: P15 promises the estimate is
  /// within 5 %, and the only way to know whether it is, is to keep both.
  Future<void> complete(
    String id, {
    required int actualBytes,
    required int pointCount,
    int? tileRegionId,
  }) => (_db.update(_db.mapRegions)..where((t) => t.id.equals(id))).write(
    MapRegionsCompanion(
      actualBytes: Value(actualBytes),
      pointCount: Value(pointCount),
      tileRegionId: Value(tileRegionId),
      downloadedAt: Value(DateTime.now().toUtc()),
      lastUsedAt: Value(DateTime.now().toUtc()),
    ),
  );

  Future<void> touch(String id) =>
      (_db.update(_db.mapRegions)..where((t) => t.id.equals(id))).write(
        MapRegionsCompanion(lastUsedAt: Value(DateTime.now().toUtc())),
      );

  /// Record the native offline-pack id as soon as MapLibre hands it over,
  /// rather than waiting for completion — completion can lose that race (the
  /// pack id arrives from a future that settles after the download stream
  /// closes), and a region whose pack id was never recorded freed no bytes
  /// when deleted.
  Future<void> attachTileRegion(String id, int tileRegionId) =>
      (_db.update(_db.mapRegions)..where((t) => t.id.equals(id))).write(
        MapRegionsCompanion(tileRegionId: Value(tileRegionId)),
      );

  /// The region the van is currently inside, if any. Drives [touch] and the
  /// "you are in a downloaded region" indicator.
  ///
  /// Answered in SQL, not by loading every row into Dart: the table is small
  /// but the point is to never move a full scan into the UI thread's future.
  Future<MapRegionRow?> containing(double lat, double lon) async {
    return (_db.select(_db.mapRegions)
          ..where((t) => t.minLat.isSmallerOrEqualValue(lat))
          ..where((t) => t.maxLat.isBiggerOrEqualValue(lat))
          ..where((t) => t.minLon.isSmallerOrEqualValue(lon))
          ..where((t) => t.maxLon.isBiggerOrEqualValue(lon))
          ..limit(1))
        .getSingleOrNull();
  }

  /// Delete the accounting row. Reports and rethrows when the row survives,
  /// so the caller keeps it on screen with a retry instead of acting as if
  /// bytes were freed.
  ///
  /// Only the row: tiles live in MapLibre's offline database (delete via
  /// `deleteTilePack` *before* this, and keep the row when that fails) and
  /// points/forecast cells are shared across regions, so deleting them here
  /// would pull ground out from under the regions that remain.
  Future<void> delete(String id) async {
    try {
      await (_db.delete(_db.mapRegions)..where((t) => t.id.equals(id))).go();
    } catch (e, s) {
      Reporter.instance.report(e, stack: s);
      rethrow;
    }
  }

  /// What is on the phone, as one SUM query. Same rule as [_size]: measured
  /// once finished, estimate while running, never zero.
  Future<int> totalBytes() async {
    final row = await _db
        .customSelect(
          'SELECT COALESCE(SUM(CASE WHEN actual_bytes > 0 '
          'THEN actual_bytes ELSE estimated_bytes END), 0) AS total '
          'FROM map_regions',
        )
        .getSingle();
    return row.read<int>('total');
  }
}

/// Which regions to evict to get back under [targetBytes].
///
/// **Returns the list rather than deleting it.** Eviction throws away
/// something the user deliberately downloaded, possibly for a trip they are
/// on; that is a decision to put in front of them, not one to make silently
/// at 3 a.m. because a cache watermark tripped. The caller shows this list
/// and asks.
///
/// Least-recently-used first, and the region the van is currently inside is
/// never proposed — evicting the map you are standing on is the one case
/// that is always wrong.
Future<List<MapRegionRow>> evictionCandidates(
  AppDb db, {
  required int targetBytes,
  String? protectId,
}) async {
  final rows = await (db.select(
    db.mapRegions,
  )..orderBy([(t) => OrderingTerm(expression: t.lastUsedAt)])).get();

  var total = rows.fold<int>(0, (a, r) => a + _size(r));
  final out = <MapRegionRow>[];
  for (final r in rows) {
    if (total <= targetBytes) break;
    if (r.id == protectId) continue;
    out.add(r);
    total -= _size(r);
  }
  return out;
}

/// How far the estimate was off, across every completed download.
///
/// Surfaced in the storage screen's footer, and it is the acceptance
/// criterion made continuously visible rather than measured once before
/// launch and never again.
Future<double?> calibrationError(AppDb db) async {
  final rows =
      await (db.select(db.mapRegions)..where(
            (t) =>
                t.downloadedAt.isNotNull() & t.actualBytes.isBiggerThanValue(0),
          ))
          .get();
  if (rows.isEmpty) return null;

  final estimated = rows.fold<int>(0, (a, r) => a + r.estimatedBytes);
  final actual = rows.fold<int>(0, (a, r) => a + r.actualBytes);
  return TileSizeModel.error(estimated: estimated, actual: actual);
}

/// How many forecast cells one region download fetches. The bound lives here
/// because the estimate has to agree with it — see `HttpServiceBundleSource`.
const maxRegionForecastCells = 5;

/// What a download would cost, before committing to it.
///
/// Returned as its parts, because a single number cannot answer "why is this
/// 400 MB" and that is the question the user actually has.
({int tiles, int tileBytes, int pointBytes, int forecastBytes, int total})
estimateRegion(
  BBox box, {
  required int pointCount,
  int minZoom = MapRegionRepo.defaultMinZoom,
  int maxZoom = MapRegionRepo.defaultMaxZoom,
  int forecastDays = 7,
  TileSizeModel model = const TileSizeModel(),
}) {
  final tiles = tilesForRegion(box, minZoom: minZoom, maxZoom: maxZoom);
  final tileBytes = model.estimate(box, minZoom: minZoom, maxZoom: maxZoom);
  final points = pointBytes(pointCount);
  // One forecast cell is ~5 km, but the download only ever fetches
  // [maxRegionForecastCells] of them — counting every cell in the box put the
  // estimate ~29× over what actually lands.
  final cells = _forecastCells(box).clamp(1, maxRegionForecastCells);
  final forecast = forecastBytes(cells: cells, days: forecastDays);

  return (
    tiles: tiles,
    tileBytes: tileBytes,
    pointBytes: points,
    forecastBytes: forecast,
    total: tileBytes + points + forecast,
  );
}

/// What a region occupies. The measured figure once the download finished,
/// the estimate while it is still running — never zero, or an interrupted
/// download would look free and never be proposed for eviction.
int _size(MapRegionRow r) =>
    r.actualBytes > 0 ? r.actualBytes : r.estimatedBytes;

/// Roughly how many ~5 km forecast cells a box covers.
int _forecastCells(BBox box) {
  const cellKm = 5.0;
  final heightKm = (box.maxLat - box.minLat) * 111.19;
  final midLat = (box.minLat + box.maxLat) / 2;
  final widthKm =
      (box.maxLon - box.minLon) *
      111.19 *
      cos(midLat * pi / 180).abs().clamp(0.01, 1.0);
  final cells = (heightKm / cellKm).ceil() * (widthKm / cellKm).ceil();
  return cells < 1 ? 1 : cells;
}
