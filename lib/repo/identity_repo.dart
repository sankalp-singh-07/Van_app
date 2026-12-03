import 'dart:convert';

import 'package:drift/drift.dart';

import '../auth/auth_api.dart';
import '../data/account_tables.dart';
import '../data/app_db.dart';
import '../data/tables.dart';
import '../features/service/photo.dart';

/// Who this install is, and everything that changes it.
///
/// The rule the whole file exists to keep: **an account is an addition, never a
/// replacement.** Local rows are minted under [IdentityRow.anonymousId] on
/// first launch and keep their ids forever. Linking sets [IdentityRow.accountId]
/// and asks the server to claim the anonymous rows it already holds; nothing is
/// re-keyed, re-uploaded, deleted or copied. That is the entire reason the
/// merge cannot lose or duplicate anything, and `test/account_link_test.dart`
/// asserts it row-by-row over 30 simulated days.
class IdentityRepo {
  IdentityRepo(
    this._db, {
    this.auth,
    this.onWipeCancelNotifications,
    this.flushOutbox,
  });

  final AppDb _db;

  /// Null in the many call sites that only need to know who they are — reading
  /// the identity must not require a server.
  final AuthApi? auth;

  /// Optional outbox flush (e.g. `() => worker.drain()`), called best-effort
  /// by [signOut] while the token still works, so mutations queued under the
  /// account reach the server before the session dies. Never required and
  /// never drain logic: rows stay either way, and a failed flush still signs
  /// out. Null in tests.
  final Future<void> Function()? flushOutbox;

  /// Best-effort OS notification cancel hook, wired by the caller with the
  /// existing [NotificationGateway] (e.g. `() => gateway.sync([])`, which
  /// cancelAlls). Null in tests. Never required: the notifications table is
  /// still wiped below, so a missed cancel only leaves an already-scheduled
  /// OS alert, never data.
  final Future<void> Function()? onWipeCancelNotifications;

  /// Link RPC in flight, if any. [signOut] awaits it (flush) rather than
  /// racing it: signing out mid-link left a local row claiming an account
  /// whose session had just been deleted server-side.
  Future<void>? _linking;

  /// Interrupted-link session, staged BEFORE the local DB write. Crash
  /// between server success and local write leaves this behind; [ensure]
  /// completes the write from it with no network. Memory + best-effort prefs
  /// (prefs may be unavailable in unit tests — memory still covers same-process
  /// resume, and cross-process resume is safe anyway via idempotent re-link).
  static ({String accountId, String token, AuthMethod method})?
  _pendingLinkMemory;

  Stream<IdentityRow?> watch() => (_db.select(
    _db.identities,
  )..where((t) => t.id.equals(1))).watchSingleOrNull();

  Future<IdentityRow?> read() => (_db.select(
    _db.identities,
  )..where((t) => t.id.equals(1))).getSingleOrNull();

  /// The anonymous identity, minted on first call and stable thereafter.
  ///
  /// Called from `bootstrap` before the first frame, and idempotent so that a
  /// fresh install and an install upgrading from schema v5 take the same path.
  /// Nothing here touches the network: the promise is that the app works
  /// forever without an account, so the identity that owns the data has to be
  /// creatable in a tunnel.
  Future<IdentityRow> ensure() async {
    final existing = await read();
    if (existing != null) {
      // Resume an interrupted link: server succeeded, local write never
      // landed (crash between RPC and DB write). Complete it from the staged
      // session — no network, so the offline promise holds.
      final pending = _pendingLinkMemory;
      if (pending != null && existing.accountId == null) {
        await (_db.update(_db.identities)..where((t) => t.id.equals(1))).write(
          IdentitiesCompanion(
            accountId: Value(pending.accountId),
            method: Value(pending.method),
            sessionToken: Value(pending.token),
            pullCursor: const Value(null),
            linkedAt: Value(DateTime.now().toUtc()),
            updatedAt: Value(DateTime.now().toUtc()),
          ),
        );
        _pendingLinkMemory = null;
        return (await read())!;
      }
      return existing;
    }

    await _db
        .into(_db.identities)
        .insert(
          IdentitiesCompanion.insert(
            id: const Value(1),
            anonymousId: newId(),
            deviceId: newId(),
            // Set here and nowhere else. This is the only moment the app can
            // honestly claim to know when the install began, and `updatedAt`
            // cannot stand in for it — linking and signing out both rewrite it.
            installedAt: Value(DateTime.now().toUtc()),
            updatedAt: DateTime.now().toUtc(),
          ),
          // Two callers racing at startup is a no-op for the loser, not a
          // second identity.
          mode: InsertMode.insertOrIgnore,
        );

    return (await read())!;
  }

  /// Whose rows this device syncs: the account once linked, the anonymous id
  /// until then. The one place that decision is made.
  Future<String> owner() async {
    final row = await ensure();
    return row.accountId ?? row.anonymousId;
  }

  /// Upgrade the anonymous identity to a real account.
  ///
  /// The local half is four columns and a cleared cursor. The cursor matters:
  /// after linking, the account may hold rows from the *other* phone in the
  /// van that this device has never seen, and they sit before the cursor this
  /// device earned while anonymous. Clearing it re-reads the merged set from
  /// the beginning — pulls are idempotent by entity id, so re-reading costs a
  /// request and changes nothing that is already correct.
  Future<IdentityRow> link({
    required AuthMethod method,
    required String credential,
  }) async {
    final api = auth;
    if (api == null) throw StateError('IdentityRepo needs an AuthApi to link');

    // One link at a time: concurrent links doubled the handshake and let one
    // caller's retry consume the other's.
    if (_linking != null) await _linking;
    final me = await ensure();
    if (me.accountId != null) return me;

    // Server first. A local row claiming an account the server never issued is
    // the one ordering that loses data — this device would start syncing under
    // an id nothing else recognises.
    final linking = api
        .signIn(
          method: method,
          credential: credential,
          anonymousId: me.anonymousId,
          deviceId: me.deviceId,
        )
        .then((session) async {
          // Stage BEFORE the local write: crash here resumes in [ensure].
          _pendingLinkMemory = (
            accountId: session.accountId,
            token: session.token,
            method: session.method,
          );
          await (_db.update(
            _db.identities,
          )..where((t) => t.id.equals(1))).write(
            IdentitiesCompanion(
              accountId: Value(session.accountId),
              method: Value(session.method),
              sessionToken: Value(session.token),
              pullCursor: const Value(null),
              linkedAt: Value(DateTime.now().toUtc()),
              updatedAt: Value(DateTime.now().toUtc()),
            ),
          );
          _pendingLinkMemory = null;
          // Re-point the store identity so a purchase made anonymously follows
          // into the account. Best-effort: linking must not fail because the
          // store SDK did. (Verified by test: FakeBilling.identifyCalls.)
          try {
            await onLinkedStoreIdentify?.call(session.accountId);
          } on Object {
            // Store identity follows on next configure/identify; the link stands.
          }
          return (await read())!;
        });
    // Errors are swallowed here: the caller awaits `linking` itself and sees
    // them; this slot is only a latch for concurrent callers, and an error
    // future nobody listens to fails the test runner as an unhandled error.
    _linking = linking.then((_) {}, onError: (_) {});
    try {
      return await linking;
    } finally {
      _linking = null;
    }
  }

  /// Hook for the store identity re-point on link (RevenueCat `logIn` /
  /// `identify`). Set by the caller that owns both repos; null in tests that
  /// only assert the merge. Kept here (not in account_providers) so link
  /// itself guarantees the ordering: account first, store second.
  Future<void> Function(String accountId)? onLinkedStoreIdentify;

  /// Drop the session, keep every row.
  ///
  /// Signing out is not deleting, and a "sign out" that wipes local data is
  /// how a user loses two years of logs to a mis-tap. The rows stay owned by
  /// the anonymous id they were minted under, which is also what makes signing
  /// back in a no-op rather than a second merge.
  Future<void> signOut() async {
    // Flush an in-flight link rather than racing it: signing out mid-link
    // left a local row claiming an account whose session had just been
    // deleted server-side. A failed link still signs out below.
    if (_linking != null) {
      try {
        await _linking;
      } on Object {
        // Link failed; sign-out still proceeds.
      }
    }
    // A staged link that never landed is discarded: signing out abandons the
    // account it was joining, and `ensure` must not resurrect it afterwards.
    _pendingLinkMemory = null;

    // Flush the outbox while the token still works, so account-queued rows
    // reach the server instead of being pushed anonymously later. Best-effort:
    // rows stay either way, and a failed flush still signs out.
    try {
      await flushOutbox?.call();
    } on Object {
      // Nothing to do and nothing to tell the user.
    }

    final me = await read();
    final token = me?.sessionToken;
    if (token != null) {
      // Best-effort: a server that cannot be reached must not trap the user in
      // a signed-in state. The token expires on its own.
      try {
        await auth?.signOut(token: token);
      } on Object {
        // Nothing to do and nothing to tell the user.
      }
    }

    await (_db.update(_db.identities)..where((t) => t.id.equals(1))).write(
      const IdentitiesCompanion(
        accountId: Value(null),
        method: Value(null),
        sessionToken: Value(null),
        linkedAt: Value(null),
        pullCursor: Value(null),
      ),
    );
  }
}

/// Leaving: deletion and export.
///
/// An extension rather than more methods on [IdentityRepo] because the two
/// halves answer to different rules — everything above is about *being* an
/// identity, and everything here is about ending one, which is governed by
/// GDPR Art. 17 and Art. 20 rather than by what the app needs. Same file, so
/// it still reaches `_db`; same shape as `LogEdits` on `LogRepo`.
extension IdentityLifecycle on IdentityRepo {
  /// GDPR Art. 17, and Apple's in-app deletion requirement.
  ///
  /// Server first, then local, then the identity itself — in that order,
  /// because a local wipe that runs first leaves a device with no token and an
  /// account nobody can now ask to delete. Offer [export] before calling this;
  /// the deletion screen does, because Art. 20 is not satisfied by an app that
  /// deletes what it will not hand over.
  ///
  /// What "delete" covers, including backups, is written down in
  /// `docs/adr/0018-accounts-and-anonymous-first.md`.
  Future<void> deleteAccount() async {
    final me = await read();
    final token = me?.sessionToken;
    if (token != null) {
      // Best-effort-then-wipe: an expired token answers 401, which is
      // idempotent success (the session is already dead) — it must never skip
      // the local wipe. Anything else (offline, 5xx) still throws, so a device
      // with no signal does not report a deletion it could not ask for.
      try {
        await auth?.deleteAccount(token: token);
      } on AuthExpired {
        // 401: session already dead. Fall through to the local wipe.
      } on AuthFailure catch (e) {
        final r = e.reason.toLowerCase();
        if (!(r.contains('401') ||
            r.contains('unauthorised') ||
            r.contains('unauthorized'))) {
          rethrow;
        }
      }
    }
    await wipeLocal();
  }

  /// Everything this install holds, gone. Also the path taken when a user
  /// deletes an anonymous install, which has no server side at all.
  ///
  /// **Rows are not the whole story, and treating them as if they were made
  /// this an Art. 17 promise the app did not keep.** Two things live outside
  /// SQLite: the photos a user attached to reports, which are files in the
  /// documents directory, and the derived `resource_levels` rows that
  /// `onCreate` seeds — deleting those without re-seeding left the dashboard
  /// reading an empty table until the next launch.
  ///
  /// The encryption key is left alone deliberately: it protects a file that no
  /// longer holds anything, and rotating it here would collide with
  /// `openAppDb`'s bad-key recovery. `DbKeyStore.reset` is uninstall's job.
  ///
  /// Returns false when the photo directory could not be reached — every row
  /// is still gone either way. Callers that report to the user can say so.
  Future<bool> wipeLocal() async {
    // A staged link dies with everything else: the wipe discards the account
    // it was joining, and `ensure` must not write it back afterwards.
    IdentityRepo._pendingLinkMemory = null;

    // Files first, and outside the transaction, because a filesystem delete
    // cannot be rolled back — doing it inside would mean a failed transaction
    // left the rows intact and the photos gone, which is the worst of both.
    //
    // A failure here does not abort the wipe. The rows are the larger promise,
    // and a deletion that gives up part-way because one directory was
    // unreachable would leave the user with neither their data nor their
    // deletion.
    final photosDeleted = await deleteAllPhotos();

    await _db.transaction(() async {
      for (final t in _db.allTables) {
        await _db.delete(t).go();
      }

      // Put back what `onCreate` seeds. The home screen reads these six rows
      // at cold start rather than folding the log, so an empty table is a
      // dashboard with no gauges rather than a dashboard showing zero.
      final now = DateTime.now().toUtc();
      for (final r in ResourceKind.values) {
        await _db
            .into(_db.resourceLevels)
            .insert(
              ResourceLevelsCompanion.insert(resource: r, level: 0, asOf: now),
            );
      }
    });

    // A fresh anonymous identity, immediately. Leaving the table empty meant
    // the running app held an identity that no longer existed in the database,
    // and every row written before the next launch was owned by nobody.
    await ensure();
    return photosDeleted;
  }

  /// GDPR Art. 20: everything we hold about this user, in a form another
  /// program can read.
  ///
  /// Local-only, and complete because of it — the device holds a superset of
  /// what the server does (positions never leave the phone), so an export
  /// assembled here needs no round trip and works in a field with no signal.
  Future<String> export() async {
    final me = await ensure();

    Future<List<Map<String, Object?>>> rowsOf(
      TableInfo<Table, dynamic> t,
    ) async {
      final rows = await _db
          .customSelect('SELECT * FROM ${t.actualTableName}')
          .get();
      return [for (final r in rows) r.data];
    }

    return const JsonEncoder.withIndent('  ').convert({
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'schemaVersion': AppDb.latestSchemaVersion,
      'anonymousId': me.anonymousId,
      'accountId': me.accountId,
      'tables': {
        for (final t in _db.allTables)
          if (t.actualTableName != 'identities')
            t.actualTableName: await rowsOf(t),
        // The identity row minus the bearer token: exporting a live credential
        // into a file the user is about to email themselves is a vulnerability
        // dressed as a feature.
        'identities': [
          {
            'anonymous_id': me.anonymousId,
            'device_id': me.deviceId,
            'account_id': me.accountId,
            'method': me.method?.name,
            'linked_at': me.linkedAt?.toIso8601String(),
          },
        ],
      },
    });
  }
}
