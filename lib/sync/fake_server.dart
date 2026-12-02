import 'dart:convert';

/// An in-process stand-in for the P22 backend, enforcing the same contract.
///
/// Deliberately a real implementation rather than a mock. Three acceptance
/// tests are unwritable against a stub, because what they assert is server
/// behaviour and not client behaviour:
///
///  * replaying an outbox three times must leave identical server state,
///  * linking an account must claim the anonymous rows without duplicating or
///    dropping one,
///  * two devices editing the same profile must converge.
///
/// `workers/test/contract.test.ts` runs the same three assertions against the
/// real Worker. If the two ever disagree, one of them is wrong and the Dart
/// suite is the one that will notice first.
class FakeServer {
  /// Keyed `owner|entity|entityId`.
  final Map<String, ServerRecord> records = {};

  /// Idempotency keys already seen — the dedupe on the *request*.
  final Set<String> seenKeys = {};

  /// token → account id. The server decides who a token is; a client-supplied
  /// account id is never trusted, here or in the Worker.
  final Map<String, String> tokens = {};

  /// credential → account id, so signing in twice with the same credential
  /// lands on the same account instead of forking one per sign-in.
  final Map<String, String> accountsByCredential = {};

  final Set<String> deletedAccounts = {};

  int _seq = 0;

  int get seq => _seq;

  String _key(String owner, String entity, String entityId) =>
      '$owner|$entity|$entityId';

  /// Accept a mutation from [owner].
  ///
  /// Payloads are *merged*, not replaced. A tombstone push carries only
  /// `{id, deletedAt}`, and a device that has never seen the entry needs the
  /// original fields too — replace-semantics would hand it a row it cannot
  /// materialise. Field-level last-writer-wins falls out of the merge for free.
  void push({
    required String owner,
    required String entity,
    required String entityId,
    required String idempotencyKey,
    required String payload,
  }) {
    // Either dedupe layer alone is enough to make a replay a no-op.
    if (seenKeys.contains(idempotencyKey)) return;
    seenKeys.add(idempotencyKey);

    final incoming = jsonDecode(payload) as Map<String, Object?>;
    final key = _key(owner, entity, entityId);
    final existing = records[key];

    if (existing != null && !_isNewer(incoming, existing.fields)) {
      // A stale write from a device that was offline while the other one
      // edited. Accepted (so it is not retried forever) and discarded.
      return;
    }

    records[key] = ServerRecord(
      owner: owner,
      entity: entity,
      entityId: entityId,
      fields: {...?existing?.fields, ...incoming},
      seq: ++_seq,
    );
  }

  /// Changes for [owner] after [cursor], oldest first.
  List<ServerRecord> since({
    required String owner,
    required int cursor,
    int limit = 200,
  }) =>
      (records.values.where((r) => r.owner == owner && r.seq > cursor).toList()
            ..sort((a, b) => a.seq.compareTo(b.seq)))
          .take(limit)
          .toList();

  /// Sign in, and claim [anonymousId]'s rows for the account.
  ///
  /// **This is the merge.** It is a change of owner on rows that are already
  /// on the server, not a re-upload of anything — which is why it cannot
  /// duplicate a row: the entity ids do not change, so a log entry that
  /// travelled up anonymously and the same entry pushed again after linking
  /// land on the same key.
  ({String accountId, bool isNew}) signIn({
    required String credential,
    required String anonymousId,
  }) {
    final existing = accountsByCredential[credential];
    final accountId = existing ?? 'acct_${accountsByCredential.length + 1}';
    accountsByCredential[credential] = accountId;
    _claim(anonymousId: anonymousId, accountId: accountId);
    return (accountId: accountId, isNew: existing == null);
  }

  String issueToken(String accountId) {
    final token = 'tok_${tokens.length + 1}';
    tokens[token] = accountId;
    return token;
  }

  String accountFor(String token) {
    final account = tokens[token];
    if (account == null || deletedAccounts.contains(account)) {
      throw StateError('unauthorised');
    }
    return account;
  }

  /// GDPR Art. 17. Every record, every token, every credential mapping.
  void deleteAccount(String accountId) {
    records.removeWhere((_, r) => r.owner == accountId);
    tokens.removeWhere((_, a) => a == accountId);
    accountsByCredential.removeWhere((_, a) => a == accountId);
    deletedAccounts.add(accountId);
  }

  void _claim({required String anonymousId, required String accountId}) {
    // Materialised before the loop: the body writes new keys into `records`,
    // and iterating a map you are inserting into throws.
    final mine = records.values.where((r) => r.owner == anonymousId).toList();

    for (final r in mine) {
      final key = _key(accountId, r.entity, r.entityId);
      final target = records[key];

      // The one genuine collision: both devices have a `van_profile/1`. Every
      // other entity is keyed by a client-minted UUID and cannot collide.
      if (target != null && !_isNewer(r.fields, target.fields)) continue;

      records[key] = ServerRecord(
        owner: accountId,
        entity: r.entity,
        entityId: r.entityId,
        fields: {...?target?.fields, ...r.fields},
        seq: ++_seq,
      );
    }
    records.removeWhere((_, r) => r.owner == anonymousId);
  }

  /// Last-writer-wins on the payload's own `updatedAt`, which is stamped by
  /// the device that made the edit. Falls back to `occurredAt`/`createdAt`
  /// for payloads that predate the stamp (creates and tombstones now carry
  /// `updatedAt`; old rows may not). Never defaults to true: with no clock
  /// on either side the existing row wins, so a timeless replay cannot
  /// clobber a timestamped write.
  bool _isNewer(Map<String, Object?> incoming, Map<String, Object?> existing) {
    final a = _instant(incoming);
    final b = _instant(existing);
    if (a == null && b == null) return false;
    if (a == null) return false;
    if (b == null) return true;
    return !a.isBefore(b);
  }

  /// First timestamp available, newest semantic first.
  static DateTime? _instant(Map<String, Object?> f) {
    for (final k in const ['updatedAt', 'occurredAt', 'createdAt']) {
      final t = DateTime.tryParse(f[k] as String? ?? '');
      if (t != null) return t;
    }
    return null;
  }
}

class ServerRecord {
  ServerRecord({
    required this.owner,
    required this.entity,
    required this.entityId,
    required this.fields,
    required this.seq,
  });

  final String owner;
  final String entity;
  final String entityId;
  final Map<String, Object?> fields;
  final int seq;

  bool get deleted => fields['deletedAt'] != null;

  String get payload => jsonEncode(fields);
}
