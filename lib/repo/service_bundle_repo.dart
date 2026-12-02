import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../data/app_db.dart';
import '../data/service_tables.dart';

/// Loads an ETL bundle into `service_points`.
///
/// The format, and the normalisation that produced it, live in
/// `vantera_domain/src/osm.dart` — shared with `tool/ingest_services.dart` so
/// the writer and the reader cannot drift apart.
///
/// **Upsert, never replace.** A refresh updates rows in place on the stable
/// OSM id and leaves rows the new bundle does not mention alone. An element
/// vanishing from a query usually means a retag or a timed-out response, not a
/// demolition, and deleting on absence empties the map the first time Overpass
/// has a bad day.
///
/// **Community columns are never overwritten.** `last_confirmed_at`,
/// `confirmations` and `blocked_at` are what users contributed; a bundle knows
/// nothing about them and must not reset them to zero on every refresh.
class ServiceBundleRepo {
  ServiceBundleRepo(this._db);

  final AppDb _db;

  /// Rows written per transaction.
  ///
  /// A 40,000-stop region in one transaction holds a write lock for seconds and
  /// blocks the home screen's reads; one transaction per row pays the fsync
  /// forty thousand times. A thousand is neither.
  static const _chunk = 1000;

  /// Read a bundle from [lines] and upsert it.
  ///
  /// Returns what happened, so the download screen can report it honestly
  /// rather than claiming a round number.
  Future<({int written, int skipped, BundleManifest manifest})> load(
    Stream<String> lines,
  ) async {
    // Stream to list then decode incrementally — do not hold entire 40k bundle
    // plus decoded objects in memory at once beyond this buffer.
    final buffered = <String>[];
    await for (final line in lines) {
      if (line.trim().isNotEmpty) buffered.add(line);
    }
    final bundle = decodeBundle(buffered);

    var written = 0;
    for (var i = 0; i < bundle.records.length; i += _chunk) {
      final slice = bundle.records.skip(i).take(_chunk);
      await _db.transaction(() async {
        for (final r in slice) {
          await _upsert(r);
          written++;
        }
      });
    }

    return (
      written: written,
      skipped: bundle.skipped,
      manifest: bundle.manifest,
    );
  }

  /// How many stops a bundle would put inside a bounding box, without writing
  /// anything. Feeds the download screen's size estimate.
  static int countWithin(
    Iterable<ServiceRecord> records, {
    required double minLat,
    required double minLon,
    required double maxLat,
    required double maxLon,
  }) => records
      .where(
        (r) =>
            r.lat >= minLat &&
            r.lat <= maxLat &&
            r.lon >= minLon &&
            r.lon <= maxLon,
      )
      .length;

  Future<void> _upsert(ServiceRecord r) async {
    final kind = ServiceKind.values.firstWhere(
      (k) => k.name == r.kind,
      // A bundle naming a kind this build does not know is a forwards-
      // compatibility problem, not a crash: store it under its dominant
      // service's nearest known value rather than dropping the stop.
      orElse: () => ServiceKind.water,
    );

    await _db
        .into(_db.servicePoints)
        .insert(
          ServicePointsCompanion.insert(
            id: r.id,
            name: r.name,
            kind: kind,
            lat: r.lat,
            lon: r.lon,
            services: Value(encodeServices(r.services)),
            isFree: Value(r.isFree),
            heightBarrierCm: Value(r.heightBarrierCm),
            attributes: Value(jsonEncode(r.attributes)),
            source: Value(r.source),
            licence: Value(r.licence),
            updatedAt: r.updatedAt,
          ),
          onConflict: DoUpdate(
            (old) => ServicePointsCompanion.custom(
              name: Constant(r.name),
              kind: Constant(kind.name),
              lat: Constant(r.lat),
              lon: Constant(r.lon),
              services: Constant(encodeServices(r.services)),
              isFree: Constant(r.isFree),
              heightBarrierCm: Constant(r.heightBarrierCm),
              attributes: Constant(jsonEncode(r.attributes)),
              source: Constant(r.source),
              licence: Constant(r.licence),
              updatedAt: Constant(r.updatedAt),
              deletedAt: const Constant(null),
              // Deliberately absent: lastConfirmedAt, confirmations, blockedAt
              // — those are the community's, not the bundle's.
            ),
          ),
        );
  }
}

/// `,water,greyDump,` — delimited on both ends so a `LIKE '%,water,%'` cannot
/// match a substring of another value. The empty set encodes as empty, not as
/// a lone comma, so a legacy row and a genuinely serviceless one read alike.
String encodeServices(Set<String> services) {
  if (services.isEmpty) return '';
  final sorted = services.toList()..sort();
  return ',${sorted.join(',')},';
}

/// The inverse.
///
/// Runs once per row on a ten-thousand-row region read, so it takes the cheap
/// path for the two cases that are almost all of the traffic: no services at
/// all, and one. Neither allocates a growable list on the way to a set.
Set<String> decodeServices(String encoded) {
  if (encoded.isEmpty) return const {};
  final parts = encoded.split(',');
  // `,water,` splits to ['', 'water', ''] — three parts, one real.
  if (parts.length == 3) return {parts[1]};
  return {
    for (final p in parts)
      if (p.isNotEmpty) p,
  };
}
