import 'package:drift/drift.dart';

import '../data/account_tables.dart' show AuthMethod;
import '../data/app_db.dart';
import '../sync/api_client.dart';
import '../sync/sync_api.dart';
import 'auth_api.dart';

/// Sign-in against the P22 backend.
///
/// What this file deliberately does *not* do is acquire the credential. A
/// WebAuthn assertion, an Apple identity token and a Google id_token each come
/// from a platform API with its own plugin, entitlement and review checklist,
/// and none of them can be exercised in a test or in CI. They are the caller's
/// job; this takes the resulting string and gives it to the only party that
/// can actually verify it, which is the server.
// ponytail: no credential-acquisition plugins yet — add `sign_in_with_apple`,
// `google_sign_in` and a WebAuthn plugin when there is a signed build to test
// them against. `credential` is the seam and it does not change when they land.
class HttpAuthApi implements AuthApi, SessionRestoringAuthApi {
  const HttpAuthApi(this._client);

  final ApiClient _client;

  /// Silent re-authentication: the (deviceId, anonymousId) pair this device
  /// minted offline is the same class of secret `x-anonymous-id` sync rests
  /// on, and the server mints a fresh session for the account this exact
  /// device linked — or refuses with a 401.
  @override
  Future<RestoredSession> restoreSession({
    required String deviceId,
    required String anonymousId,
  }) async {
    final json = await _run(
      () => _client.send(
        'POST',
        '/auth/session',
        authenticated: false,
        body: {
          'method': 'device',
          'deviceId': deviceId,
          'anonymousId': anonymousId,
        },
      ),
    );
    return (
      accountId: json['accountId']! as String,
      token: json['token']! as String,
    );
  }

  @override
  Future<void> requestEmailLink(String email) {
    // Client-side early disable: the backend has no mailer (Workers free tier),
    // so a network round-trip would only return 501 email_unavailable. Fail
    // fast with the typed error the UI already handles.
    throw const EmailUnavailable('email sign-in is not available yet');
  }

  @override
  Future<AccountSession> signIn({
    required AuthMethod method,
    required String credential,
    required String anonymousId,
    required String deviceId,
  }) async {
    // Email is disabled client-side early: no mailer exists server-side, so
    // requestEmailLink can never mint a credential and every email sign-in
    // would 401. Fail fast with the typed error instead of a network round
    // trip that can only say the same thing.
    if (method == AuthMethod.email) {
      throw const EmailUnavailable('email sign-in is not available yet');
    }
    final json = await _run(
      () => _client.send(
        'POST',
        '/auth/session',
        authenticated: false,
        body: {
          'method': method.name,
          'credential': credential,
          // The server verifies the credential and decides the account id. It
          // never reads one from this body — the anonymous id is a claim
          // request, not an identity assertion.
          'anonymousId': anonymousId,
          'deviceId': deviceId,
        },
      ),
    );

    return (
      accountId: json['accountId']! as String,
      token: json['token']! as String,
      method: method,
      isNewAccount: json['isNewAccount'] as bool? ?? false,
    );
  }

  /// The token is sent explicitly rather than left to `ApiClient` to read off
  /// the identity row.
  ///
  /// For sign-out the difference is cosmetic. For deletion it is not: if the
  /// row has already been cleared — a retry after a partial failure, a second
  /// tap — the client would fall back to the anonymous header, the server
  /// would see an unauthenticated request, and the account would quietly not
  /// be deleted while the app reported that it had been. An Art. 17 request
  /// that silently does nothing is the worst possible outcome here.
  @override
  Future<void> signOut({required String token}) => _run(
    () => _client.send(
      'POST',
      '/auth/signout',
      authenticated: false,
      headers: {'authorization': 'Bearer $token'},
    ),
  );

  @override
  Future<void> deleteAccount({required String token}) async {
    // 401 is idempotent success: the session is already dead (expired,
    // deleted, or signed out elsewhere), so the account is already unusable
    // from this device. Swallow it; anything else still throws.
    try {
      await _run(
        () => _client.send(
          'DELETE',
          '/account',
          authenticated: false,
          headers: {'authorization': 'Bearer $token'},
        ),
      );
    } on AuthExpired {
      return;
    } on AuthFailure catch (e) {
      final r = e.reason.toLowerCase();
      if (r.contains('401') ||
          r.contains('unauthorised') ||
          r.contains('unauthorized')) {
        return;
      }
      rethrow;
    }
  }

  /// The API client speaks in sync failures because that is what the outbox
  /// needs. Auth callers need to tell "try again in a second" from "that link
  /// is dead", which is the same split under different names — plus the two
  /// special cases below, which the status code alone identifies.
  Future<T> _run<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on SyncTransientFailure catch (e) {
      // 501 email_unavailable: the backend has no mailer. Distinct kind so the
      // UI says "email sign-in isn't available yet" rather than "try again".
      if (e.reason.contains('501')) throw EmailUnavailable(e.reason);
      throw AuthUnavailable(e.reason);
    } on SyncAuthExpired catch (e) {
      // The session died mid-call — recoverable by re-handshake, not terminal.
      throw AuthExpired(e.reason);
    } on SyncPermanentFailure catch (e) {
      throw AuthFailure(e.reason);
    }
  }
}

/// A [SyncApi] that refuses to let an expired session brick sync.
///
/// One automatic re-handshake per process, then replay; if either half fails
/// the failure surfaces as [SyncTransientFailure], so the outbox retries with
/// backoff instead of terminally failing rows the user wrote offline.
///
/// Wire once where the real [SyncApi] is built:
///
///     final renew = () async {
///       final me = await IdentityRepo(db).read();
///       return HttpAuthApi(client).restoreSession(
///         deviceId: me!.deviceId, anonymousId: me.anonymousId);
///     };
///     SelfRenewingSyncApi(HttpSyncApi(client), db, renew)
class SelfRenewingSyncApi implements SyncApi {
  SelfRenewingSyncApi(this._inner, this._db, this._renew);

  final SyncApi _inner;
  final AppDb _db;
  final Future<RestoredSession> Function() _renew;

  /// The in-flight renewal, if one push/pull is already re-handshaking.
  ///
  /// A single bool (`_attempted`) raced when push and pull expired together:
  /// both saw false, both renewed, both replayed — doubling the handshake and
  /// letting one caller's retry consume the other's. Concurrent callers now
  /// join the same future and each retries once after it; the slot is cleared
  /// on both success and failure, so a failed renewal never blocks later ones
  /// (no livelock: at most one renewal and one replay per call).
  Future<void>? _renewal;

  @override
  Future<void> push({
    required String entity,
    required String entityId,
    required String idempotencyKey,
    required String payload,
  }) => _guard(
    () => _inner.push(
      entity: entity,
      entityId: entityId,
      idempotencyKey: idempotencyKey,
      payload: payload,
    ),
  );

  @override
  Future<PullResult> pull({String? cursor}) =>
      _guard(() => _inner.pull(cursor: cursor));

  Future<T> _guard<T>(Future<T> Function() call) async {
    try {
      return await call();
    } on SyncAuthExpired catch (e) {
      final pending = _renewal;
      if (pending != null) {
        // A peer is already renewing: wait for it, then retry once.
        try {
          await pending;
        } on Object {
          throw SyncTransientFailure('auth expired (${e.reason}); will retry');
        }
      } else {
        final fut = _performRenew();
        _renewal = fut;
        try {
          await fut;
        } on AuthFailure catch (renewTerminal) {
          // Restore 401 after renew: the device row is gone (signed out,
          // deleted) or the account is gone. No retry will ever succeed —
          // surface terminal so the outbox marks the row terminal and the
          // app signs out locally instead of retrying forever.
          _renewal = null;
          throw SyncPermanentFailure(
            'auth expired and restore rejected (${renewTerminal.reason})',
          );
        } on Object {
          _renewal = null;
          throw SyncTransientFailure(
            'auth expired and re-handshake failed (${e.reason})',
          );
        }
        _renewal = null;
      }

      try {
        return await call();
      } on SyncAuthExpired catch (e2) {
        // Renewed but still 401: the new session is already dead (account
        // deleted between renew and replay). Terminal, not transient.
        throw SyncPermanentFailure('auth expired after renew (${e2.reason})');
      } on SyncPermanentFailure catch (e2) {
        throw SyncPermanentFailure('auth expired (${e2.reason})');
      }
    }
  }

  Future<void> _performRenew() async {
    final session = await _renew();
    await (_db.update(_db.identities)..where((t) => t.id.equals(1))).write(
      IdentitiesCompanion(
        sessionToken: Value(session.token),
        updatedAt: Value(DateTime.now().toUtc()),
      ),
    );
  }
}
