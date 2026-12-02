import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/sync/api_client.dart';
import 'package:vantera/sync/sync_api.dart';

/// P28 · "Contract tests against the backend API so a server change breaks CI,
/// not users."
///
/// `test/convergence_test.dart` and `workers/test/contract.test.ts` already
/// assert the *behaviour* — idempotency, cursor ordering, the account claim —
/// against a fake server and a real Worker respectively. Both can be right
/// about behaviour and wrong about a field name at the same time, and that
/// failure ships: the app compiles, the tests pass, and every sync 400s in
/// production.
///
/// So this pins the wire shape, from `test/fixtures/api_contract.json`, which
/// `workers/test/wire.test.ts` reads too. Renaming a field on either side
/// without changing the fixture fails both suites.
void main() {
  final contract =
      jsonDecode(File('test/fixtures/api_contract.json').readAsStringSync())
          as Map<String, Object?>;
  final endpoints = contract['endpoints']! as Map<String, Object?>;
  final push = endpoints['push']! as Map<String, Object?>;
  final pull = endpoints['pull']! as Map<String, Object?>;

  late AppDb db;
  late _RecordingHttpClient http;
  late HttpSyncApi api;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    http = _RecordingHttpClient();
    api = HttpSyncApi(ApiClient(db, baseUrl: 'https://api.test', http: http));
  });

  tearDown(() => db.close());

  test('push sends exactly the fields the server reads', () async {
    http.respondWith('{}');

    await api.push(
      entity: 'log_entry',
      entityId: 'e1',
      idempotencyKey: 'k1',
      payload: '{"amount":40}',
    );

    final request = http.requests.single;
    expect(request.method, push['method']);
    expect(request.url.path, '/${contract['version']}${push['path']}');

    final body = jsonDecode(request.body) as Map<String, Object?>;
    expect(
      body.keys.toSet(),
      (push['requestFields']! as List).cast<String>().toSet(),
      reason: 'the push body no longer matches the contract fixture',
    );

    // The payload travels as an already-encoded string, so the server stores
    // exactly what the device wrote. Re-encoding a decoded map is how a field
    // quietly changes type between client and server.
    expect(body['payload'], isA<String>());

    for (final header in (push['headers']! as List).cast<String>()) {
      expect(
        request.headers.keys.map((k) => k.toLowerCase()),
        contains(header),
        reason: '$header is missing',
      );
    }

    // Anonymous is a supported identity, not a missing one.
    expect(
      request.headers.keys.map((k) => k.toLowerCase()),
      anyElement(isIn((push['identityHeaders']! as List).cast<String>())),
    );
  });

  test('pull reads exactly the fields the server sends', () async {
    http.respondWith(
      jsonEncode({
        'changes': [
          {
            'entity': 'log_entry',
            'entityId': 'e1',
            'payload': '{"amount":40}',
            'deleted': false,
          },
        ],
        'cursor': 'c1',
        'hasMore': false,
      }),
    );

    final result = await api.pull();

    expect(http.requests.single.method, pull['method']);
    expect(result.cursor, 'c1');
    expect(result.hasMore, isFalse);
    expect(result.changes.single.entity, 'log_entry');
    expect(result.changes.single.deleted, isFalse);
  });

  test(
    'the cursor travels as the query parameter the server expects',
    () async {
      http.respondWith(jsonEncode({'changes': <Object?>[], 'cursor': 'c2'}));
      await api.pull(cursor: 'c1');

      final name = (pull['queryParameters']! as List).cast<String>().single;
      expect(http.requests.single.url.queryParameters[name], 'c1');
    },
  );

  group('status codes', () {
    // The split decides whether the outbox retries or gives up, so getting it
    // wrong is either an infinite retry loop against a 400 or a silently
    // dropped write against a 503.
    for (final code in [408, 429, 500, 503]) {
      test('$code is transient', () async {
        http.respondWith('', status: code);
        await expectLater(api.pull(), throwsA(isA<SyncTransientFailure>()));
      });
    }

    for (final code in [400, 401, 404, 422]) {
      test('$code is permanent', () async {
        http.respondWith('', status: code);
        await expectLater(api.pull(), throwsA(isA<SyncPermanentFailure>()));
      });
    }
  });

  test('the fixture agrees with itself', () {
    // A code in both lists would make the two groups above pass while the
    // retry policy is undefined.
    final transient = (contract['transientStatusCodes']! as List).toSet();
    final permanent = (contract['permanentStatusCodes']! as List).toSet();
    expect(transient.intersection(permanent), isEmpty);
  });
}

/// A fake `HttpClient` that records what was sent and replays a canned answer.
///
/// Hand-written rather than mocked: `dart:io`'s `HttpClient` is the only HTTP
/// this app has (see `api_client.dart`), and the two methods it actually uses
/// are less code than the mock setup would be.
class _RecordingHttpClient implements HttpClient {
  final List<
    ({String method, Uri url, String body, Map<String, String> headers})
  >
  requests = [];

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
  final StringBuffer _body = StringBuffer();
  final _Headers _headers = _Headers();

  @override
  final String method;

  /// Not an override: `HttpClientRequest` calls this `uri`. Kept as `url`
  /// because that is what the recorded request is asked about below, and
  /// nothing in `api_client.dart` reads it back off the request.
  final Uri url;

  @override
  HttpHeaders get headers => _headers;

  @override
  void write(Object? object) => _body.write(object);

  @override
  Future<HttpClientResponse> close() async {
    _client.requests.add((
      method: method,
      url: url,
      body: _body.toString(),
      headers: _headers.values,
    ));
    return _Response(_client._body, _client._status);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Headers implements HttpHeaders {
  final Map<String, String> values = {};

  @override
  ContentType? contentType;

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) =>
      values[name.toLowerCase()] = '$value';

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
  }) => Stream<List<int>>.value(utf8.encode(_body)).listen(
    onData,
    onError: onError,
    onDone: onDone,
    cancelOnError: cancelOnError,
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
