import '../data/account_tables.dart' show AuthMethod;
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
class HttpAuthApi implements AuthApi {
  const HttpAuthApi(this._client);

  final ApiClient _client;

  @override
  Future<void> requestEmailLink(String email) => _run(
    () => _client.send(
      'POST',
      '/auth/email',
      body: {'email': email},
      authenticated: false,
    ),
  );

  @override
  Future<AccountSession> signIn({
    required AuthMethod method,
    required String credential,
    required String anonymousId,
    required String deviceId,
  }) async {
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
  Future<void> deleteAccount({required String token}) => _run(
    () => _client.send(
      'DELETE',
      '/account',
      authenticated: false,
      headers: {'authorization': 'Bearer $token'},
    ),
  );

  /// The API client speaks in sync failures because that is what the outbox
  /// needs. Auth callers need to tell "try again in a second" from "that link
  /// is dead", which is the same split under different names.
  Future<T> _run<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on SyncTransientFailure catch (e) {
      throw AuthUnavailable(e.reason);
    } on SyncPermanentFailure catch (e) {
      throw AuthFailure(e.reason);
    }
  }
}
// x
