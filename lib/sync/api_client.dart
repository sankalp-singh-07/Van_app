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
  /// It cannot be derived from the web domain (`vantera-van.vercel.app`):
  /// `vercel.app` is a public-suffix domain, so `api.vantera-van.vercel.app` has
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
    final base = baseUrl.endsWith('/')
        ? baseUrl.substring(0, baseUrl.length - 1)
        : baseUrl;
    final url = Uri.parse('$base/$version$path');

    try {
      final request = await _http.openUrl(method, url).timeout(connectTimeout);
      request.headers.contentType = ContentType.json;
      // Caller headers first, auth last: auth is the trust decision and must
      // win over anything a call site passed in, never the reverse.
      headers.forEach(request.headers.set);

      if (authenticated) {
        final identity = IdentityRepo(_db);
        // Read per request, not cached: a sign-out or re-link between two
        // requests must not send the previous account's token. The residual
        // TOCTOU (token rotates after this read, before the server checks)
        // is benign — the server answers 401, the renew wrapper mints a
        // fresh session, and the outbox retries with backoff. It is never
        // terminal: see the `SyncAuthExpired` handler in `OutboxWorker`.
        final token = (await identity.read())?.sessionToken;
        // Anonymous is a supported state, not an error: the server accepts an
        // unauthenticated push under the anonymous id carried in the body.
        if (token != null) {
          request.headers.set(HttpHeaders.authorizationHeader, 'Bearer $token');
        } else {
          request.headers.set('x-anonymous-id', await identity.owner());
        }
      }
      if (body != null) request.write(jsonEncode(body));

      final response = await request.close().timeout(responseTimeout);
      final text = await response
          .transform(utf8.decoder)
          .join()
          .timeout(bodyTimeout);

      // Success is a 2xx, nothing else. A 302 used to fall through to the
      // parser, decode `{}` out of whatever it was redirected to, and delete
      // the outbox row — a push that "succeeded" and lost the mutation.
      final code = response.statusCode;
      if (code >= 200 && code < 300) {
        return text.isEmpty
            ? const {}
            : jsonDecode(text) as Map<String, Object?>;
      }

      if (code >= 500 || code == 408 || code == 429) {
        throw SyncTransientFailure('HTTP $code');
      }
      // A redirect is never followed: the only thing in the wild that
      // redirects an API call here is a captive portal's login page, which
      // goes away on its own once the user signs in. (<200 is provisional —
      // dart:io normally answers those itself, so reaching this line means
      // something unusual; worth a retry, never a terminal row.)
      if ((code >= 300 && code < 400) || code < 200) {
        throw SyncTransientFailure('HTTP $code');
      }
      // 401 is permanent-shaped but recoverable: the device still holds the
      // ids to mint a fresh session (`SelfRenewingSyncApi`), so it rides in
      // its own type rather than in the generic 4xx that means *this row will
      // never be accepted*.
      if (code == 401) throw SyncAuthExpired('HTTP $code');
      // Do not include response body — may contain stack traces / ids
      throw SyncPermanentFailure('HTTP $code');
    } on TimeoutException catch (e) {
      // The portal accepted the connection and said nothing. Transient by
      // definition — the next campsite has real wifi.
      throw SyncTransientFailure('timed out: $e');
    } on SocketException catch (e) {
      throw SyncTransientFailure('$e');
    } on HttpException catch (e) {
      throw SyncTransientFailure('$e');
    } on FormatException catch (e) {
      // A 2xx whose body is not JSON is the same captive portal as the
      // redirect above, arriving with a 200. It used to be classified
      // permanent, which made sync terminal on the first attempt behind any
      // such portal; retrying until maxAttempts is the right stubbornness.
      throw SyncTransientFailure('$e');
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
