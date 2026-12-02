import '../data/account_tables.dart' show AuthMethod;
import '../sync/fake_server.dart';
import 'auth_api.dart';

/// Sign-in against a [FakeServer]. Shares the server with [FakeSyncApi], which
/// is the only way a link test can assert what happened to the rows.
class FakeAuthApi implements AuthApi {
  FakeAuthApi({FakeServer? server}) : server = server ?? FakeServer();

  final FakeServer server;

  /// Magic links that have been requested but not yet consumed.
  final List<String> sentLinks = [];

  bool online = true;

  /// Reject the next credential, for the "that link expired" path.
  String? rejectWith;

  @override
  Future<void> requestEmailLink(String email) async {
    if (!online) throw const AuthUnavailable('offline');
    sentLinks.add(email);
  }

  @override
  Future<AccountSession> signIn({
    required AuthMethod method,
    required String credential,
    required String anonymousId,
    required String deviceId,
  }) async {
    if (!online) throw const AuthUnavailable('offline');
    if (rejectWith case final reason?) throw AuthFailure(reason);

    final result = server.signIn(
      credential: credential,
      anonymousId: anonymousId,
    );
    return (
      accountId: result.accountId,
      token: server.issueToken(result.accountId),
      method: method,
      isNewAccount: result.isNew,
    );
  }

  @override
  Future<void> signOut({required String token}) async {
    server.tokens.remove(token);
  }

  @override
  Future<void> deleteAccount({required String token}) async {
    if (!online) throw const AuthUnavailable('offline');
    server.deleteAccount(server.accountFor(token));
  }
}
// x
