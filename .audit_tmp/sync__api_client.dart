import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../data/app_db.dart';
import '../flavor.dart';
import '../repo/identity_repo.dart';
import 'sync_api.dart';

/// The one HTTP client the app has, pointed at the P22 backend.
///
/// No HTTP package, for the reason `weather_api.dart` gives: `dart:io`'s
/// `HttpClient` makes a request and parses a JSON object, which is what a
/// package would do with four hundred more lines of it.
///
/// The bearer token is read from the database on every request rather than
/// cached in a field. It is a single-row read off an open, already-warm
/// database — well under a millisecond — and it removes the entire class of
/// bug where a client keeps sending the token of an account the user signed
/// out of three screens ago.
class ApiClient {
  /// [http] is injected by tests. Its `connectionTimeout` is deliberately not
  /// set here — a client the caller supplied is the caller's to configure, and
  /// the per-request `.timeout()` calls below bound it either way.
  ApiClient(this._db, {String? baseUrl, HttpClient? http})
    : baseUrl = baseUrl ?? defaultBaseUrl(appFlavor),
      _http = http ?? (HttpClient()..connectionTimeout = connectTimeout);

  /// Versioned in the path, because old app versions will exist in the wild
  /// for years — see the deprecation policy in `workers/README.md`.
  static const version = 'v1';

  /// **Every request is bounded, and this is not optional.**
  ///
  /// A captive portal is the normal condition at the campsites this app is
  /// for: it completes the TCP handshake and then answers nothing, forever.
  /// `HttpClient` has no default timeout, so a single such request leaves
  /// `OutboxWorker.drain` awaiting a future that never settles — and because
  /// the `_running` latch is only cleared in that future's `finally`, sync
  /// stops for the rest of the process. One hung socket, no more syncing until
  /// the user force-quits.
  ///
  /// Three separate bounds, because a request can stall at three points: the
  /// connect, the response headers, and the body.
  static const connectTimeout = Duration(seconds: 10);
  static const responseTimeout = Duration(seconds: 20);
  static const bodyTimeout = Duration(seconds: 30);

  final AppDb _db;
  final HttpClient _http;
  final String baseUrl;

  /// The backend URL, passed explicitly per build. On dev a physical device
  /// needs a LAN address; on prod and staging it is the deployed
  /// `vantera-api` Worker's URL:
  ///
  ///     flutter run --flavor dev --dart-define=VANTERA_API_URL=http://192.168.1.5:8787
  ///
  /// It cannot be derived from the web domain (`vantera-vs.vercel.app`):
  /// `vercel.app` is a public-suffix domain, so `api.vantera-vs.vercel.app` has
  /// no DNS and no certificate — the old `api.$appDomain` derivation pointed
  /// prod at a hostname that cannot exist.
  static const configuredBaseUrl = String.fromEnvironment('VANTERA_API_URL');

  static String defaultBaseUrl(Flavor flavor) {
    if (configuredBaseUrl.isNotEmpty) return configuredBaseUrl;
    // Empty, not a guess, for every flavor. On dev a fresh clone with no
    // `wrangler dev` running would otherwise spend every sync attempt on a
    // connection that cannot succeed and fill the outbox with backoff;
    // `syncApiProvider` reads the empty string as "no backend" and uses the
    // in-process fake instead — and asserts that a prod build never gets
    // that fallback.
    return '';
  }

  Future<Map<String, Object?>> send(
    String method,
    String path, {
    Map<String, Object?>? body,
    Map<String, String> headers = const {},
    bool authenticated = true,
  }) async {
    final url = Uri.parse('$baseUrl/$version$path');

    try {
      final request = await _http.openUrl(method, url).timeout(connectTimeout);
      request.headers.contentType = ContentType.json;

      if (authenticated) {
        final identity = IdentityRepo(_db);
        final token = (await identity.read())?.sessionToken;
        // Anonymous is a supported state, not an error: the server accepts an
        // unauthenticated push under the anonymous id carried in the body.
        if (token != null) {
          request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        } else {
          request.headers.set('x-anonymous-id', await identity.owner());
        }
      }
      headers.forEach(request.headers.set);
      if (body != null) request.write(jsonEncode(body));

      final response = await request.close().timeout(responseTimeout);
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(bodyTimeout);

      if (response.statusCode >= 500 ||
          response.statusCode == 408 ||
          response.statusCode == 429) {
        throw SyncTransientFailure('HTTP ${response.statusCode}');
      }
      if (response.statusCode >= 400) {
        throw SyncPermanentFailure('HTTP ${response.statusCode}: $text');
      }

      return text.isEmpty ? const {} : jsonDecode(text) as Map<String, Object?>;
    } on TimeoutException catch (e) {
      // The portal accepted the connection and said nothing. Transient by
      // definition — the next campsite has real wifi.
      throw SyncTransientFailure('timed out: $e');
    } on SocketException catch (e) {
      throw SyncTransientFailure('$e');
    } on HttpException catch (e) {
      throw SyncTransientFailure('$e');
    } on FormatException catch (e) {
      // The server answered something that is not JSON. Retrying will not fix
      // a response body, and it is usually a captive portal.
      throw SyncPermanentFailure('$e');
    }
  }
}

/// The real sync target.
class HttpSyncApi implements SyncApi {
  HttpSyncApi(this._client);

  final ApiClient _client;

  @override
  Future<void> push({
    required String entity,
    required String entityId,
    required String idempotencyKey,
    required String payload,
  }) async {
    await _client.send(
      'POST',
      '/sync/push',
      headers: {'idempotency-key': idempotencyKey},
      body: {
        'entity': entity,
        'entityId': entityId,
        // Sent as an already-encoded string so the server stores exactly what
        // the device wrote — re-encoding a decoded map is how a field quietly
        // changes type between client and server.
        'payload': payload,
      },
    );
  }

  @override
  Future<PullResult> pull({String? cursor}) async {
    // The cursor is documented as opaque and server-issued, so it has to be
    // encoded: the first one containing `&`, `+`, `=` or a space would
    // otherwise read the wrong page or none, silently, and sync would appear
    // to converge while dropping every change after it.
    final json = await _client.send(
      'GET',
      cursor == null
          ? '/sync/pull'
          : '/sync/pull?cursor=${Uri.encodeQueryComponent(cursor)}',
    );

    final changes = (json['changes'] as List? ?? const [])
        .cast<Map<String, Object?>>();

    return (
      changes: [
        for (final c in changes)
          (
            entity: c['entity']! as String,
            entityId: c['entityId']! as String,
            payload: c['payload']! as String,
            deleted: c['deleted'] as bool? ?? false,
          ),
      ],
      cursor: json['cursor']! as String,
      hasMore: json['hasMore'] as bool? ?? false,
    );
  }
}
// x
