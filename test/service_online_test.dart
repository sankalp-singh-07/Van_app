/// Online service lookup: ApiClient → staging Worker → ServiceRepo.
///
/// Covers the eight cases in the service-search brief: success, empty,
/// malformed row, oversized bbox, network failure, offline fallback, domain
/// mapping, and cache/merge. Nothing here reaches the network — the fake
/// below replays canned answers the way `test/contract_test.dart` does.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/service_tables.dart';
import 'package:vantera/repo/service_api.dart';
import 'package:vantera/repo/service_repo.dart';
import 'package:vantera/sync/api_client.dart';

Map<String, Object?> row({
  required String id,
  required String name,
  required Object? lat,
  required Object? lon,
  String services = ',water,greyDump,',
  int isFree = 1,
  int? heightBarrierCm = 210,
  String lastConfirmedAt = '2026-08-01T10:00:00.000Z',
  int confirmations = 3,
}) => {
  'id': id,
  'name': name,
  'lat': lat,
  'lon': lon,
  'services': services,
  'is_free': isFree,
  'height_barrier_cm': heightBarrierCm,
  'last_confirmed_at': lastConfirmedAt,
  'confirmations': confirmations,
  'blocked_at': null,
  'source': 'osm',
  'licence': 'ODbL',
};

String page(List<Map<String, Object?>> points) => jsonEncode({
  'points': points,
  'licence': 'ODbL',
  'attribution': '© OpenStreetMap contributors',
});

Future<void> seedLocal(
  AppDb db, {
  String id = 'osm:node/9',
  String name = 'Cached aire',
  int confirmations = 9,
}) => db
    .into(db.servicePoints)
    .insert(
      ServicePointsCompanion.insert(
        id: id,
        name: name,
        kind: ServiceKind.water,
        lat: 48.5,
        lon: 2.5,
        services: const Value(',water,'),
        confirmations: Value(confirmations),
        updatedAt: DateTime.utc(2026, 1, 1),
      ),
    );

void main() {
  late AppDb db;
  late _RecordingHttpClient http;
  late ServiceRepo repo;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    http = _RecordingHttpClient();
    repo = ServiceRepo(
      db,
      serviceApi: ServiceApi(
        ApiClient(db, baseUrl: 'https://staging.test', http: http),
      ),
    );
  });

  tearDown(() => db.close());

  test('successful lookup returns mapped points with licence', () async {
    http.respondWith(
      page([
        row(id: 'osm:node/1', name: 'Aire de Paris', lat: 48.8566, lon: 2.3522),
        row(id: 'osm:node/2', name: 'Aire de Lyon', lat: 45.764, lon: 4.8357),
      ]),
    );

    final points = await repo.onlineInBox(
      minLat: 44,
      minLon: 1,
      maxLat: 46.9,
      maxLon: 3.9,
    );

    expect(points, hasLength(2));
    expect(points.first.name, 'Aire de Paris');
    expect(http.requests.single.url.queryParameters['south'], '44.0');
    expect(http.requests.single.url.path, '/v1/service/points');
  });

  test('empty result is a valid answer, not a fallback trigger', () async {
    await seedLocal(db);
    http.respondWith(page([]));

    final points = await repo.onlineInBox(
      minLat: 47,
      minLon: 1,
      maxLat: 49,
      maxLon: 3,
    );

    expect(points, isEmpty);
  });

  test('malformed rows are skipped, good rows survive', () async {
    http.respondWith(
      page([
        row(id: 'osm:node/1', name: 'Good aire', lat: 48.8, lon: 2.3),
        row(id: 'osm:node/bad', name: 'No coordinate', lat: null, lon: 2.3),
        row(id: 'osm:node/bad2', name: 'Bad type', lat: 'north', lon: 2.3),
        {'id': '', 'name': 'Empty id', 'lat': 48.8, 'lon': 2.3},
      ]),
    );

    final points = await repo.onlineInBox(
      minLat: 47,
      minLon: 1,
      maxLat: 49,
      maxLon: 3,
    );

    expect(points.map((p) => p.id), ['osm:node/1']);
  });

  test('bbox over 3 degrees fails before any request', () async {
    expect(
      () => repo.onlineInBox(minLat: 40, minLon: -2, maxLat: 45, maxLon: 3),
      throwsA(isA<ServiceBboxTooLarge>()),
    );
    expect(http.requests, isEmpty);
  });

  test('network failure falls back to the local table', () async {
    await seedLocal(db);
    http.respondWith('boom', status: 500);

    final points = await repo.onlineInBox(
      minLat: 47,
      minLon: 1,
      maxLat: 49,
      maxLon: 3,
    );

    expect(points.map((p) => p.id), ['osm:node/9']);
  });

  test('no backend configured reads local-only', () async {
    await seedLocal(db);
    final offline = ServiceRepo(db);

    final points = await offline.onlineInBox(
      minLat: 47,
      minLon: 1,
      maxLat: 49,
      maxLon: 3,
    );

    expect(points.map((p) => p.id), ['osm:node/9']);
  });

  test('server rows map into the Service domain model', () async {
    http.respondWith(
      page([
        row(id: 'osm:node/1', name: 'Aire de Paris', lat: 48.8566, lon: 2.3522),
      ]),
    );

    final points = await repo.onlineInBox(
      minLat: 47,
      minLon: 1,
      maxLat: 49,
      maxLon: 3,
    );

    final p = points.single;
    expect(p.id, 'osm:node/1');
    expect(p.services, {'water', 'greyDump'});
    expect(p.isFree, isTrue);
    expect(p.heightBarrierCm, 210);
    expect(p.confirmations, 3);
    expect(p.lastConfirmedAt, DateTime.utc(2026, 8, 1, 10));
    expect(p.blockedAt, null);
  });

  test('online results are cached; community columns survive', () async {
    await seedLocal(db, id: 'osm:node/1', name: 'Stale name');
    http.respondWith(
      page([row(id: 'osm:node/1', name: 'Fresh name', lat: 48.8, lon: 2.3)]),
    );

    await repo.onlineInBox(minLat: 47, minLon: 1, maxLat: 49, maxLon: 3);

    final cached = await repo.inBox(
      minLat: 47,
      minLon: 1,
      maxLat: 49,
      maxLon: 3,
    );
    expect(cached.map((p) => p.id), contains('osm:node/1'));
    final detail = await repo.byId('osm:node/1');
    // OSM columns refresh, the community's confirmations do not reset.
    expect(detail!.point.name, 'Fresh name');
    expect(detail.point.confirmations, 9);
  });
}

/// Same shape as the contract test's fake: `dart:io`'s client minus the
/// seventy methods `ApiClient` never calls.
class _RecordingHttpClient implements HttpClient {
  final requests = <({String method, Uri url})>[];

  String _body = '{}';
  int _status = 200;

  void respondWith(String body, {int status = 200}) {
    _body = body;
    _status = status;
  }

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _Request(this, method, url);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Request implements HttpClientRequest {
  _Request(this._client, this.method, this.url);

  final _RecordingHttpClient _client;
  final _Headers _headers = _Headers();

  @override
  final String method;
  final Uri url;

  @override
  HttpHeaders get headers => _headers;

  @override
  Future<HttpClientResponse> close() async {
    _client.requests.add((method: method, url: url));
    return _Response(_client._body, _client._status);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Headers implements HttpHeaders {
  @override
  ContentType? contentType;

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Response extends Stream<List<int>> implements HttpClientResponse {
  _Response(this._body, this.statusCode);

  final String _body;

  @override
  final int statusCode;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) => Stream.value(utf8.encode(_body)).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
