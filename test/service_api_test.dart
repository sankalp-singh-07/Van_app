/// The network/service boundary: what the client sends to
/// `GET /v1/service/points`, what it accepts back, and what it refuses.
///
/// No socket, no database. The fake `send` captures the request for the
/// URL-encoding assertions and replays canned responses for the parsing ones —
/// the same seam `PostingCrashSink`'s injected `post` gives the diagnostics
/// tests.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/sync/service_api.dart';
import 'package:vantera/sync/sync_api.dart';

void main() {
  test('bbox is encoded as south/west/north/east, identified', () async {
    String? method;
    String? path;
    bool? wasAuthenticated;
    final api = HttpServiceApi(
      send: (m, p, {authenticated = true}) async {
        method = m;
        path = p;
        wasAuthenticated = authenticated;
        return const {'points': []};
      },
    );

    await api.pointsInBox(south: 44, west: -1, north: 46, east: 1);

    expect(method, 'GET');
    expect(path, '/service/points?south=44.0&west=-1.0&north=46.0&east=1.0');
    expect(wasAuthenticated, isTrue);
  });

  test('full and minimal rows parse; kind derives from services', () async {
    final api = HttpServiceApi(
      send: (m, p, {authenticated = true}) async => const {
        'licence': 'ODbL',
        'attribution': '© OpenStreetMap contributors',
        'points': [
          {
            'id': 'osm:node/1',
            'name': 'Aire de Test',
            'lat': 45.1,
            'lon': 0.2,
            'services': ',blackDump,greyDump,water,',
            'is_free': 1,
            'height_barrier_cm': 280,
            'last_confirmed_at': '2026-08-01T00:00:00.000Z',
            'confirmations': 3,
            'source': 'osm',
            'licence': 'ODbL-1.0',
          },
          {
            'id': 'osm:node/2',
            'name': 'Water point',
            'lat': 45.2,
            'lon': 0.3,
            'services': ',water,',
          },
        ],
      },
    );

    final page = await api.pointsInBox(south: 44, west: -1, north: 46, east: 1);

    expect(page.skipped, 0);
    expect(page.licence, 'ODbL');
    expect(page.attribution, '© OpenStreetMap contributors');
    final full = page.points[0];
    expect(full.kind, 'blackDump');
    expect(full.isFree, isTrue);
    expect(full.heightBarrierCm, 280);
    expect(full.confirmations, 3);
    expect(full.lastConfirmedAt?.year, 2026);
    expect(full.blockedAt, isNull);
    final minimal = page.points[1];
    expect(minimal.kind, 'water');
    expect(minimal.isFree, isNull);
    expect(minimal.confirmations, 0);
  });

  test('bad rows are skipped and counted, never fatal', () async {
    final api = HttpServiceApi(
      send: (m, p, {authenticated = true}) async => const {
        'points': [
          {'id': 'osm:node/9', 'name': 'No coords', 'lat': 45.0},
          {'id': 'osm:node/10', 'lat': 45.0, 'lon': 0.0},
          {
            'id': 'osm:node/11',
            'name': 'Serviceless',
            'lat': 45.0,
            'lon': 0.0,
            'services': '',
          },
          {
            'id': 'osm:node/12',
            'name': 'Good',
            'lat': 45.0,
            'lon': 0.0,
            'services': ',water,',
          },
        ],
      },
    );

    final page = await api.pointsInBox(south: 44, west: -1, north: 46, east: 1);

    expect(page.points.map((p) => p.id), ['osm:node/12']);
    expect(page.skipped, 3);
  });

  test('oversized or inverted bbox fails before any request', () async {
    var called = false;
    final api = HttpServiceApi(
      send: (m, p, {authenticated = true}) async {
        called = true;
        return const {'points': []};
      },
    );

    await expectLater(
      api.pointsInBox(south: 40, west: -5, north: 46, east: 5),
      throwsArgumentError,
    );
    await expectLater(
      api.pointsInBox(south: 46, west: -1, north: 44, east: 1),
      throwsArgumentError,
    );
    expect(called, isFalse);
  });

  test('transport failures propagate for the caller to retry', () async {
    const failure = SyncTransientFailure('HTTP 429');
    final api = HttpServiceApi(
      send: (m, p, {authenticated = true}) async => throw failure,
    );

    await expectLater(
      api.pointsInBox(south: 44, west: -1, north: 46, east: 1),
      throwsA(same(failure)),
    );
  });
}
