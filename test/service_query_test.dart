/// P16 acceptance: "Offline query over a downloaded region returns in <100 ms
/// for 10,000 points."
///
/// Measured, not asserted by construction. The interesting part is *what* is
/// measured: a bounding-box query answered by the `service_point_bbox` index,
/// followed by the exact geometry and the filters in Dart over what the box
/// returned. If someone ever moves the great-circle distance into SQL, this
/// test is what notices — a `SELECT` computing haversine cannot use the index
/// and scans the table.
library;

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/service_tables.dart';
import 'package:vantera/repo/service_bundle_repo.dart';
import 'package:vantera/repo/service_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// A region roughly the size of Nouvelle-Aquitaine.
const _minLat = 44.0, _maxLat = 46.0, _minLon = -1.5, _maxLon = 1.5;

void main() {
  late AppDb db;
  late ServiceRepo repo;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    repo = ServiceRepo(db);
  });

  tearDown(() => db.close());

  test(
    '10,000 points in a region, queried and ranked in under 100 ms',
    () async {
      await _seed(db, 10000);
      // One warm run first: the first query pays for statement preparation and
      // the page cache, and timing a cold cache measures SQLite's startup rather
      // than this query.
      await repo.watchNear(lat: 45, lon: 0).first;

      final sw = Stopwatch()..start();
      final points = await repo.watchNear(lat: 45, lon: 0, radiusKm: 60).first;
      final ranked = rankByDetour(
        points,
        lat: 45,
        lon: 0,
        resourceKey: 'grey',
        filter: const ServiceFilter(vanHeightCm: 300),
      );
      sw.stop();

      expect(
        points,
        isNotEmpty,
        reason: 'the fixture must actually be in range',
      );
      expect(ranked, isNotEmpty);
      printOnFailure(
        '${points.length} in the box, ${ranked.length} ranked, '
        '${sw.elapsedMilliseconds} ms',
      );
      expect(sw.elapsedMilliseconds, lessThan(100));
    },
  );

  // The test above is P16's acceptance criterion: a query, against a store of
  // 10,000 points, under 100 ms.
  //
  // This one is a different and stricter thing — materialising **every** point
  // in the region at once, which is what the map's GeoJSON source does when a
  // region is opened. It does not have a 100 ms budget and should not be given
  // one: 67 ms of it is SQLite fetching 10,000 rows, measured, and the rest is
  // allocating 10,000 objects.
  //
  // The budget below is for `flutter test`, which runs the Dart VM in JIT with
  // assertions on; the same work on device in release AOT is several times
  // faster. It is here to catch a regression in the read path — it was 297 ms
  // before the projection replaced drift's generated row mapper — not to
  // certify device performance. That belongs in an integration test on real
  // hardware, alongside the 60 fps marker budget.
  test('a full-region source load does not regress', () async {
    await _seed(db, 10000);
    await repo.inBox(
      minLat: _minLat,
      minLon: _minLon,
      maxLat: _maxLat,
      maxLon: _maxLon,
    );

    final sw = Stopwatch()..start();
    final all = await repo.inBox(
      minLat: _minLat,
      minLon: _minLon,
      maxLat: _maxLat,
      maxLon: _maxLon,
    );
    sw.stop();

    expect(all, hasLength(10000));
    printOnFailure('${all.length} rows in ${sw.elapsedMilliseconds} ms');
    expect(sw.elapsedMilliseconds, lessThan(250));
  });

  test('the bounding box uses the index rather than scanning', () async {
    // The structural half of the performance claim. A query plan that says
    // SCAN is a query that passes the timing test today on 10,000 rows and
    // fails it on 100,000.
    final plan = await db
        .customSelect(
          'EXPLAIN QUERY PLAN SELECT * FROM service_points '
          'WHERE lat BETWEEN ? AND ? AND lon BETWEEN ? AND ?',
          variables: [
            Variable.withReal(44.9),
            Variable.withReal(45.1),
            Variable.withReal(-0.1),
            Variable.withReal(0.1),
          ],
        )
        .get();

    final detail = plan.map((r) => r.data['detail'] as String).join(' ');
    printOnFailure(detail);
    expect(detail, contains('service_point_bbox'));
  });

  group('reading rows back', () {
    test('services, barriers and cost survive the round trip', () async {
      await ServiceBundleRepo(db).load(
        Stream.fromIterable([
          _manifest,
          '{"id":"osm:node/1","name":"Aire de Périgueux","kind":"greyDump",'
              '"lat":45.18,"lon":0.72,"services":["greyDump","water"],'
              '"free":true,"maxHeightCm":320,"attrs":{"hours":"24/7"},'
              '"source":"osm","licence":"ODbL-1.0",'
              '"updatedAt":"2026-08-09T00:00:00.000Z"}',
        ]),
      );

      final row = await ServiceRepo(db).byId('osm:node/1');
      expect(row!.point.name, 'Aire de Périgueux');
      expect(row.point.services, {'greyDump', 'water'});
      expect(row.point.isFree, isTrue);
      expect(row.point.heightBarrierCm, 320);
      expect(row.attributes['hours'], '24/7');

      // A multi-service stop is found under each of its services, which is the
      // bug that made `kind` alone insufficient.
      expect(row.point.serves('water'), isTrue);
      expect(row.point.serves('grey'), isTrue);
    });

    test(
      'a refresh updates in place and never resets the community columns',
      () async {
        final bundle = ServiceBundleRepo(db);
        await bundle.load(
          Stream.fromIterable([_manifest, _record('First name')]),
        );

        // Someone confirms it.
        final confirmedAt = DateTime.utc(2026, 8, 1);
        await (db.update(
          db.servicePoints,
        )..where((t) => t.id.equals('osm:node/1'))).write(
          ServicePointsCompanion(
            lastConfirmedAt: Value(confirmedAt),
            confirmations: const Value(3),
          ),
        );

        // Next month's refresh renames it.
        final result = await bundle.load(
          Stream.fromIterable([_manifest, _record('Renamed')]),
        );

        expect(result.written, 1);
        final rows = await db.select(db.servicePoints).get();
        expect(
          rows,
          hasLength(1),
          reason: 'a refresh upserts, it does not append',
        );
        expect(rows.single.name, 'Renamed');
        // The half a bundle knows nothing about.
        // drift stores timestamps as unix seconds and reads them back in the
        // local zone, so the comparison has to be made in one of them.
        expect(rows.single.lastConfirmedAt!.toUtc(), confirmedAt);
        expect(rows.single.confirmations, 3);
      },
    );

    test('a bundle never deletes rows it does not mention', () async {
      final bundle = ServiceBundleRepo(db);
      await bundle.load(Stream.fromIterable([_manifest, _record('Kept')]));
      // An empty refresh — a timed-out Overpass response looks exactly like
      // this, and treating it as "everything closed down" would empty the map.
      await bundle.load(Stream.fromIterable([_manifest]));
      expect(await db.select(db.servicePoints).get(), hasLength(1));
    });
  });

  test('services encode so a LIKE cannot match a substring', () {
    expect(encodeServices({'water', 'greyDump'}), ',greyDump,water,');
    expect(encodeServices(const {}), '');
    expect(decodeServices(',greyDump,water,'), {'greyDump', 'water'});
    expect(decodeServices(''), isEmpty);
    // The reason for the leading and trailing commas.
    expect(',greyDump,water,'.contains(',water,'), isTrue);
    expect(',greyDumpster,'.contains(',greyDump,'), isFalse);
  });
}

const String _manifest =
    '{"format":1,"region":"test","builtAt":"2026-08-09T00:00:00.000Z",'
    '"count":1,"bbox":[44,-1.5,46,1.5],'
    '"attribution":{"ODbL-1.0":"© OpenStreetMap contributors"}}';

String _record(String name) =>
    '{"id":"osm:node/1","name":"$name","kind":"greyDump","lat":45.18,'
    '"lon":0.72,"services":["greyDump"],"source":"osm","licence":"ODbL-1.0",'
    '"updatedAt":"2026-08-09T00:00:00.000Z"}';

/// [count] points spread evenly over the region, in one transaction.
Future<void> _seed(AppDb db, int count) async {
  final now = DateTime.utc(2026, 8, 9);
  const kinds = ServiceKind.values;

  await db.batch((b) {
    for (var i = 0; i < count; i++) {
      // A deterministic scatter — a seeded RNG would do, but this needs no
      // seed to be reproducible and spreads more evenly than random does.
      final lat = _minLat + (_maxLat - _minLat) * ((i * 7919) % count) / count;
      final lon = _minLon + (_maxLon - _minLon) * ((i * 6271) % count) / count;

      b.insert(
        db.servicePoints,
        ServicePointsCompanion.insert(
          id: 'seed:$i',
          name: 'Stop $i',
          kind: kinds[i % kinds.length],
          lat: lat,
          lon: lon,
          services: Value(encodeServices({kinds[i % kinds.length].name})),
          isFree: Value(i.isEven),
          // A third have a measured barrier, a third are too low for a 3 m van,
          // and a third are unknown — which is roughly what OSM looks like.
          heightBarrierCm: Value(switch (i % 3) {
            0 => 400,
            1 => 210,
            _ => null,
          }),
          updatedAt: now,
        ),
      );
    }
  });
}
