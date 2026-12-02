import '../data/account_tables.dart' show AuthMethod;
import '../sync/fake_server.dart';
import 'auth_api.dart';

/// Sign-in against a [FakeServer]. Shares the server with [FakeSyncApi], which
/// is the only way a link test can assert what happened to the rows.
class FakeAuthApi implements AuthApi, SessionRestoringAuthApi {
  FakeAuthApi({FakeServer? server}) : server = server ?? FakeServer();

  final FakeServer server;

  /// Magic links that have been requested but not yet consumed.
  final List<String> sentLinks = [];

  bool online = true;

  /// Reject the next credential, for the "that link expired" path.
  String? rejectWith;

  /// deviceId -> accountId, mirroring workers `devices`. Removed on signOut
  /// so restore after sign-out 401s instead of resurrecting the session.
  final Map<String, String> _devices = {};

  /// deviceId -> anonymousId at link time, for restore verification.
  final Map<String, String> _deviceAnon = {};

  /// token -> deviceId, so signOut can close the restore door too.
  final Map<String, String> _tokenDevice = {};

  @override
  Future<void> requestEmailLink(String email) async {
    // Matching taxonomy: email has no mailer server-side, disabled early.
    throw const EmailUnavailable('email sign-in is not available yet');
  }

  @override
  Future<AccountSession> signIn({
    required AuthMethod method,
    required String credential,
    required String anonymousId,
    required String deviceId,
  }) async {
    if (!online) throw const AuthUnavailable('offline');
    if (rejectWith case final reason?) {
      rejectWith = null;
      // Match HttpAuthApi taxonomy: expired credential is AuthFailure; tests
      // assert isA<AuthFailure>.
      throw AuthFailure(reason);
    }

    final result = server.signIn(
      credential: credential,
      anonymousId: anonymousId,
    );
    final token = server.issueToken(result.accountId);
    // Mirror workers `devices`: restore needs the (deviceId, anonymousId)
    // pair this device linked with.
    _devices[deviceId] = result.accountId;
    _deviceAnon[deviceId] = anonymousId;
    _tokenDevice[token] = deviceId;
    return (
      accountId: result.accountId,
      token: token,
      method: method,
      isNewAccount: result.isNew,
    );
  }

  @override
  Future<RestoredSession> restoreSession({
    required String deviceId,
    required String anonymousId,
  }) async {
    if (!online) throw const AuthUnavailable('offline');
    final accountId = _devices[deviceId];
    final boundAnon = _deviceAnon[deviceId];
    if (accountId == null ||
        boundAnon != anonymousId ||
        server.deletedAccounts.contains(accountId)) {
      // Matching taxonomy: Http maps restore 401 to AuthExpired (a subtype
      // of AuthFailure so existing handlers keep working).
      throw const AuthExpired('unauthorised');
    }
    final token = server.issueToken(accountId);
    _tokenDevice[token] = deviceId;
    return (accountId: accountId, token: token);
  }

  @override
  Future<void> signOut({required String token}) async {
    // Idempotent success like the server: unknown token is already signed
    // out. Close the restore door too by dropping the device row.
    final deviceId = _tokenDevice.remove(token);
    server.tokens.remove(token);
    if (deviceId != null) {
      // Only drop the device if no other live token still points at it.
      if (!_tokenDevice.containsValue(deviceId)) {
        _devices.remove(deviceId);
        _deviceAnon.remove(deviceId);
      }
    }
  }

  @override
  Future<void> deleteAccount({required String token}) async {
    if (!online) throw const AuthUnavailable('offline');
    // 401 as idempotent success: unknown/deleted token means the account is
    // already gone from this device's point of view.
    String? accountId;
    try {
      accountId = server.accountFor(token);
    } on StateError {
      return;
    }
    if (server.deletedAccounts.contains(accountId)) return;
    server.deleteAccount(accountId);
    // Drop restore state for all devices of this account.
    final deadDevices = [
      for (final e in _devices.entries)
        if (e.value == accountId) e.key,
    ];
    for (final d in deadDevices) {
      _devices.remove(d);
      _deviceAnon.remove(d);
    }
    _tokenDevice.removeWhere((_, d) => deadDevices.contains(d));
    _tokenDevice.remove(token);
  }
}
