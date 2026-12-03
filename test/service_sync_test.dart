/// The map's network half: `ServiceSync.refresh` asks the staging-shaped
/// backend for the area around the van and caches it through the normal app
/// flow (`ServiceRepo.onlineInBox` → `cacheOnline`), so the screens that read
/// the local table upgrade without changing what they read.
///
/// Nothing here reaches the network — the fake below replays the real Bremen
/// wire shape (two rows copied field-for-field off the staging response, not
/// the 5-row CI fixture) the way `test/contract_test.dart` does.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/service_tables.dart';
import 'package:vantera/features/map/service_sync.dart';
import 'package:vantera/repo/service_api.dart';
import 'package:vantera/repo/service_repo.dart';
import 'package:vantera/sync/api_client.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Two rows off the live staging answer for the Bremen bbox
/// (`52.9,8.0,53.7,9.1`), field-for-field: comma-encoded services, int
/// `is_free`, null barrier/confirmations timestamps, OSM source and licence.
const _bremenPage = '''
{"points":[
{"id":"osm:node/10047134679","name":"Water point","lat":53.084071,"lon":8.817172,"services":",water,","is_free":0,"height_barrier_cm":null,"last_confirmed_at":null,"confirmations":0,"blocked_at":null,"source":"osm","licence":"ODbL-1.0"},
{"id":"osm:node/10766920748","name":"Water point","lat":53.18156,"lon":8.572765,"services":",water,","is_free":1,"height_barrier_cm":null,"last_confirmed_at":null,"confirmations":0,"blocked_at":null,"source":"osm","licence":"ODbL-1.0"}
],"licence":"ODbL","attribution":"© OpenStreetMap contributors"}''';

void main() {
  late AppDb db;
  late _RecordingHttpClient http;
  late ProviderContainer container;

  ProviderContainer fresh({double? lat, double? lon}) {
    db = AppDb.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    http = _RecordingHttpClient();
    container = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        serviceApiProvider.overrideWithValue(
          ServiceApi(
            ApiClient(db, baseUrl: 'https://staging.test', http: http),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    if (lat != null && lon != null) {
      container
          .read(vanStateProvider.notifier)
          .update((s) => s.copyWith(latitude: lat, longitude: lon));
    }
    return container;
  }

  ServiceRepo repoOf(ProviderContainer c) => c.read(serviceRepoProvider);

  test('refresh hits the network and caches through the normal flow', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    http.respondWith(_bremenPage);

    final points = await c.read(serviceSyncProvider).refresh();

    // The online path was actually taken, with a bbox — not a silent
    // local-only answer.
    expect(http.requests, hasLength(1));
    final url = http.requests.single.url;
    expect(url.path, '/v1/service/points');
    expect(
      url.queryParameters.keys,
      containsAll(['south', 'west', 'north', 'east']),
    );
    expect(
      url.queryParameters.keys.where(
        (k) => const {'lat', 'lon', 'position'}.contains(k),
      ),
      isEmpty,
      reason:
          'the approved service-query path sends a bbox, never a position fix',
    );

    // Mapped into the existing Service model, real OSM shape and all.
    expect(points.map((p) => p.id), contains('osm:node/10047134679'));
    final first = points.firstWhere((p) => p.id == 'osm:node/10047134679');
    expect(first.name, 'Water point');
    expect(first.services, {'water'});
    expect(first.isFree, isFalse);
    expect(
      points.firstWhere((p) => p.id == 'osm:node/10766920748').isFree,
      isTrue,
    );

    // And the local repo now holds them: the offline path serves the same rows
    // with no network involved.
    final cached = await repoOf(
      c,
    ).inBox(minLat: 52.9, minLon: 8.0, maxLat: 53.7, maxLon: 9.1);
    expect(cached.map((p) => p.id), contains('osm:node/10047134679'));

    // Filtering and ranking still work over the real-shaped rows: the free-only
    // chip hides the paid water point and keeps the free one, ranked by detour.
    final ranked = rankByDetour(
      cached,
      lat: 53.3,
      lon: 8.8,
      resourceKey: 'water',
      filter: const ServiceFilter(freeOnly: true),
    );
    expect(ranked.map((r) => r.point.id), ['osm:node/10766920748']);
  });

  test('a cached area is served without a second request', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    http.respondWith(_bremenPage);

    final first = await c.read(serviceSyncProvider).refresh();
    final second = await c.read(serviceSyncProvider).refresh();

    expect(http.requests, hasLength(1));
    expect(second.map((p) => p.id), first.map((p) => p.id));
  });

  test('force refresh re-asks the network over a cached area', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    http.respondWith(_bremenPage);

    await c.read(serviceSyncProvider).refresh();
    await c.read(serviceSyncProvider).refresh(force: true);

    expect(http.requests, hasLength(2));
  });

  test('a dead network falls back to the cached rows', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    await db
        .into(db.servicePoints)
        .insert(
          ServicePointsCompanion.insert(
            id: 'osm:node/9',
            name: 'Cached aire',
            kind: ServiceKind.water,
            lat: 53.3,
            lon: 8.8,
            services: const Value(',water,'),
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        );
    http.respondWith('boom', status: 500);

    final points = await c.read(serviceSyncProvider).refresh(force: true);

    expect(points.map((p) => p.id), ['osm:node/9']);
  });

  test('no position makes no request', () async {
    final c = fresh();

    final points = await c.read(serviceSyncProvider).refresh();

    expect(points, isEmpty);
    expect(http.requests, isEmpty);
  });

  test('viewport fetch fills the cache the local stream reads', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    http.respondWith(_bremenPage);

    final points = await c
        .read(serviceSyncProvider)
        .refreshBox(minLat: 52.8, minLon: 7.96, maxLat: 53.8, maxLon: 9.64);

    expect(http.requests, hasLength(1));
    final url = http.requests.single.url;
    expect(
      url.queryParameters.keys.where(
        (k) => const {'lat', 'lon', 'position'}.contains(k),
      ),
      isEmpty,
      reason:
          'the approved service-query path sends a bbox, never a position fix',
    );
    expect(points.map((p) => p.id), contains('osm:node/10047134679'));

    // The existing local stream picks up the cached rows with no new request:
    // network filled the table, the stream is what the UI reads.
    final streamed = await repoOf(c).watchNear(lat: 53.3, lon: 8.8).first;
    expect(streamed.map((p) => p.id), contains('osm:node/10047134679'));
    expect(http.requests, hasLength(1));
  });

  test('a tiny pan makes no second request', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    http.respondWith(_bremenPage);

    await c
        .read(serviceSyncProvider)
        .refreshBox(minLat: 52.8, minLon: 7.96, maxLat: 53.8, maxLon: 9.64);
    await c
        .read(serviceSyncProvider)
        .refreshBox(minLat: 52.81, minLon: 7.97, maxLat: 53.81, maxLon: 9.65);

    expect(http.requests, hasLength(1));
  });

  test('a moved viewport fetches again', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    http.respondWith(_bremenPage);

    await c
        .read(serviceSyncProvider)
        .refreshBox(minLat: 52.8, minLon: 7.96, maxLat: 53.8, maxLon: 9.64);
    await c
        .read(serviceSyncProvider)
        .refreshBox(
          minLat: 47.0,
          minLon: 1.0,
          maxLat: 48.0,
          maxLon: 2.5,
          force: true,
        );

    expect(http.requests, hasLength(2));
  });

  test('an oversized viewport stays local-only', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    await db
        .into(db.servicePoints)
        .insert(
          ServicePointsCompanion.insert(
            id: 'osm:node/9',
            name: 'Cached aire',
            kind: ServiceKind.water,
            lat: 50.0,
            lon: 5.0,
            services: const Value(',water,'),
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        );
    http.respondWith(_bremenPage);

    final points = await c
        .read(serviceSyncProvider)
        .refreshBox(minLat: 40, minLon: -2, maxLat: 50, maxLon: 8);

    expect(http.requests, isEmpty);
    expect(points.map((p) => p.id), ['osm:node/9']);
  });

  test('a moved van refetches on the next refresh', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    http.respondWith(_bremenPage);

    await c.read(serviceSyncProvider).refresh();
    c
        .read(vanStateProvider.notifier)
        .update((s) => s.copyWith(latitude: 48.8, longitude: 2.3));
    await c.read(serviceSyncProvider).refresh();

    expect(http.requests, hasLength(2));
  });

  test('a dead viewport network falls back to the cached rows', () async {
    final c = fresh(lat: 53.3, lon: 8.8);
    await db
        .into(db.servicePoints)
        .insert(
          ServicePointsCompanion.insert(
            id: 'osm:node/9',
            name: 'Cached aire',
            kind: ServiceKind.water,
            lat: 53.3,
            lon: 8.8,
            services: const Value(',water,'),
            updatedAt: DateTime.utc(2026, 1, 1),
          ),
        );
    http.respondWith('boom', status: 500);

    final points = await c
        .read(serviceSyncProvider)
        .refreshBox(
          minLat: 52.8,
          minLon: 7.96,
          maxLat: 53.8,
          maxLon: 9.64,
          force: true,
        );

    expect(points.map((p) => p.id), ['osm:node/9']);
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
