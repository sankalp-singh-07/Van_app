import 'fake_server.dart';
import 'sync_api.dart';

/// One device's view of a [FakeServer].
///
/// Two devices in one van are two of these over one server — which is exactly
/// what `test/convergence_test.dart` builds, and the reason the server state
/// lives in its own object rather than in this one.
class FakeSyncApi implements SyncApi {
  FakeSyncApi({
    FakeServer? server,
    this.owner = 'anon',
    this.online = true,
    this.latency = Duration.zero,
  }) : server = server ?? FakeServer();

  final FakeServer server;

  /// Whose rows this client reads and writes: the anonymous id until the user
  /// links an account, the account id afterwards. `IdentityRepo.link` moves it,
  /// and moving it is all the client has to do — the server does the claim.
  String owner;

  /// Flip to false to simulate airplane mode.
  bool online;

  Duration latency;

  /// Set to fail every push permanently, for terminal-failure tests.
  String? permanentFailure;

  int pushAttempts = 0;

  /// This owner's accepted mutations, keyed `entity/entityId`.
  Map<String, String> get stored => {
    for (final r in server.records.values.where((r) => r.owner == owner))
      '${r.entity}/${r.entityId}': r.payload,
  };

  Set<String> get seenKeys => server.seenKeys;

  int get storedCount => stored.length;

  @override
  Future<void> push({
    required String entity,
    required String entityId,
    required String idempotencyKey,
    required String payload,
  }) async {
    pushAttempts++;
    await _gate();

    server.push(
      owner: owner,
      entity: entity,
      entityId: entityId,
      idempotencyKey: idempotencyKey,
      payload: payload,
    );
  }

  @override
  Future<PullResult> pull({String? cursor}) async {
    await _gate();

    const pageSize = 200;
    final from = int.tryParse(cursor ?? '') ?? 0;
    final page = server.since(owner: owner, cursor: from, limit: pageSize);

    return (
      changes: [
        for (final r in page)
          (
            entity: r.entity,
            entityId: r.entityId,
            payload: r.payload,
            deleted: r.deleted,
          ),
      ],
      cursor: '${page.isEmpty ? from : page.last.seq}',
      hasMore: page.length == pageSize,
    );
  }

  Future<void> _gate() async {
    if (latency > Duration.zero) await Future<void>.delayed(latency);
    if (permanentFailure case final reason?) {
      throw SyncPermanentFailure(reason);
    }
    if (!online) throw const SyncTransientFailure('offline');
  }
}
// x
