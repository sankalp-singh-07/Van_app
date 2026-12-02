/// What the outbox worker needs from a server.
///
/// This is the one interface-with-a-single-implementation in the codebase that
/// earns its place: the acceptance test for offline sync is unwritable without
/// being able to inject failures, and there are now two real implementations
/// anyway — `HttpSyncApi` against the P22 Workers backend and `FakeSyncApi`
/// against an in-process server that enforces the same contract.
abstract interface class SyncApi {
  /// Push one mutation.
  ///
  /// [idempotencyKey] is the outbox row id (UUIDv7). The server must dedupe on
  /// it, and *also* on the client-generated entity id inside [payload] — two
  /// independent layers, which is what makes replaying an outbox safe.
  ///
  /// Throws [SyncTransientFailure] for anything worth retrying and
  /// [SyncPermanentFailure] for anything that never will be.
  Future<void> push({
    required String entity,
    required String entityId,
    required String idempotencyKey,
    required String payload,
  });

  /// Everything this identity has that the caller has not seen.
  ///
  /// Cursored rather than timestamped: two devices in one van have two clocks,
  /// and a pull window computed from a phone's idea of "now" drops whatever the
  /// other phone wrote during the skew. The cursor is opaque and server-issued.
  ///
  /// Same failure contract as [push].
  Future<PullResult> pull({String? cursor});
}

/// One server-side row the client has not applied yet.
typedef RemoteChange = ({
  /// 'van_profile' | 'log_entry'
  String entity,
  String entityId,

  /// The JSON the owning device pushed, verbatim.
  String payload,

  /// Tombstone. The row still travels — a delete the client never hears about
  /// is a row that reappears at the next full sync.
  bool deleted,
});

typedef PullResult = ({
  List<RemoteChange> changes,

  /// Persist this *after* the changes are applied, in the same transaction.
  /// Storing it first turns a crash mid-apply into permanent data loss.
  String cursor,

  /// More pages waiting. Callers loop until false.
  bool hasMore,
});

/// Network blip, 5xx, 408, 429. Retry with backoff.
class SyncTransientFailure implements Exception {
  const SyncTransientFailure(this.reason);

  final String reason;

  @override
  String toString() => 'SyncTransientFailure($reason)';
}

/// A 4xx that is not 408/429 — malformed payload, rejected schema. Retrying
/// forever would be a busy loop against a server that will never accept it.
class SyncPermanentFailure implements Exception {
  const SyncPermanentFailure(this.reason);

  final String reason;

  @override
  String toString() => 'SyncPermanentFailure($reason)';
}

/// The session token was rejected with a 401.
///
/// A subclass of [SyncPermanentFailure], so every handler that catches the
/// base class keeps working — but this one is recoverable by a silent
/// re-handshake rather than terminal: the device still holds its anonymous and
/// device ids (`IdentityRepo`), and `POST /v1/auth/session` accepts them as a
/// `device` method to mint a fresh session for the account that device linked.
///
/// Thrown today by `SelfRenewingSyncApi` when it detects a 401 in a wrapped
/// failure's reason string. When `api_client.dart` grows status-aware error
/// construction, it should throw this directly and the string sniffing dies.
class SyncAuthExpired extends SyncPermanentFailure {
  const SyncAuthExpired(super.reason);
}
