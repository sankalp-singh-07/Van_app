import '../data/account_tables.dart' show AuthMethod;

/// A signed-in session. The token is a bearer for this device only — see
/// ADR 0018 on why the server never accepts a client-supplied account id.
typedef AccountSession = ({
  String accountId,
  String token,
  AuthMethod method,

  /// True when this sign-in created the account rather than joining one that
  /// already had devices. It changes nothing about the merge — which is
  /// identical either way, and that is the point — but the confirmation copy
  /// says "welcome" or "welcome back" and the link test asserts both paths.
  bool isNewAccount,
});

/// What account creation and sign-in need from a server.
///
/// Four methods and no password field anywhere: passkeys first, Apple and
/// Google as alternates, email magic link as the fallback for a user with
/// neither. A password column is a breach waiting for a reason, and every
/// support hour it generates is spent on resets.
abstract interface class AuthApi {
  /// Ask for a magic link. Always resolves — the server must not reveal
  /// whether an address is registered, so "sent" is the only answer.
  Future<void> requestEmailLink(String email);

  /// Exchange a platform credential for a session.
  ///
  /// [credential] is whatever the method produced: a WebAuthn assertion, an
  /// Apple/Google identity token, or the token from a magic link. The server
  /// validates it against the provider — this is the only place an account id
  /// is ever decided, and it is decided there, not here.
  ///
  /// [anonymousId] travels with the request so the server can claim the rows
  /// this device already pushed anonymously. Sending it is what makes the
  /// merge a server-side rename rather than a client-side re-upload of
  /// everything, and it is safe precisely because the anonymous id is a secret
  /// UUIDv7 the device has never published.
  Future<AccountSession> signIn({
    required AuthMethod method,
    required String credential,
    required String anonymousId,
    required String deviceId,
  });

  /// Drop this device's session. Local data stays — signing out is not
  /// deleting, and conflating the two is how users lose years of logs.
  Future<void> signOut({required String token});

  /// GDPR Art. 17. The server has [deletionWindow] to remove everything; the
  /// call returns once deletion is *scheduled and the account is unusable*,
  /// which is the honest thing to report to a user standing in a field with
  /// one bar of signal.
  Future<void> deleteAccount({required String token});

  /// What the deletion screen promises, and what
  /// `docs/adr/0018-accounts-and-anonymous-first.md` documents against the
  /// backup retention policy.
  static const deletionWindow = Duration(days: 30);
}

/// The credential was rejected, the link expired, the token is no longer
/// valid. Retrying the same input will not help; the user has to try again.
class AuthFailure implements Exception {
  const AuthFailure(this.reason);

  final String reason;

  @override
  String toString() => 'AuthFailure($reason)';
}

/// The server could not be reached, or answered 5xx. Worth retrying, and worth
/// saying "we'll try again" rather than "that didn't work".
class AuthUnavailable implements Exception {
  const AuthUnavailable(this.reason);

  final String reason;

  @override
  String toString() => 'AuthUnavailable($reason)';
}

/// The session died (401 mid-sync, or an auth call carrying a dead token).
///
/// A subtype of [AuthFailure] so existing handlers keep working; the
/// specialization matters because this one has an automatic answer —
/// [SessionRestoringAuthApi.restoreSession] mints a fresh session from the
/// stored anonymous identity without the user. UI copy may say "reconnecting"
/// rather than "signed out".
class AuthExpired extends AuthFailure {
  const AuthExpired(super.reason);
}

/// Email sign-in cannot send mail: the backend has no mailer wired (Workers
/// free tier carries no email service), and it now says so with a typed 501
/// instead of pretending `{sent: true}`.
///
/// A subtype of [AuthUnavailable] for handler compatibility, but distinct so
/// the UI can message honestly: not "check your connection" but "email
/// sign-in isn't available yet".
class EmailUnavailable extends AuthUnavailable {
  const EmailUnavailable(super.reason);
}

/// A session minted by [SessionRestoringAuthApi.restoreSession] — everything
/// linking produces except the method, which did not change: the account is
/// the one already stored on this device's identity row.
typedef RestoredSession = ({String accountId, String token});

/// Silent re-authentication for a device that already linked once.
///
/// Separate interface rather than a method on [AuthApi] on purpose: adding to
/// [AuthApi] would force every implementation — including fakes in tests — to
/// grow a method they may have no honest answer for. Implementations opt in;
/// callers feature-test (`auth is SessionRestoringAuthApi`).
abstract interface class SessionRestoringAuthApi {
  /// Exchange the stored anonymous identity for a fresh session.
  ///
  /// [deviceId]/[anonymousId] are the UUIDs the device minted offline and only
  /// ever revealed to the server — the same trust `x-anonymous-id` sync rests
  /// on. The server answers only when that exact device previously linked the
  /// account and the account still exists. Throws [AuthFailure] if it does not.
  Future<RestoredSession> restoreSession({
    required String deviceId,
    required String anonymousId,
  });
}
