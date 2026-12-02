import 'dart:convert';
import 'dart:math' as math;

import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/auth/auth_api.dart';
import 'package:vantera/auth/fake_auth_api.dart';
import 'package:vantera/data/account_tables.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/repo/identity_repo.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera/sync/fake_server.dart';
import 'package:vantera/sync/fake_sync_api.dart';
import 'package:vantera/sync/outbox_worker.dart';
import 'package:vantera/sync/pull_worker.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// **The data-loss test.** P21 says this gets its own suite, and it does,
/// because "create an account and lose a month of logs" is the single most
/// common way an anonymous-first app breaks its promise — and it breaks it
/// silently, for the user who liked the app enough to sign up.
void main() {
  late FakeServer server;
  late AppDb db;
  late LogRepo logs;
  late IdentityRepo identity;
  late FakeSyncApi sync;
  late OutboxWorker outbox;

  setUp(() async {
    server = FakeServer();
    db = AppDb.forTesting(NativeDatabase.memory());
    logs = LogRepo(db);
    sync = FakeSyncApi(server: server);
    outbox = OutboxWorker(db, sync, random: math.Random(1));

    identity = IdentityRepo(db, auth: FakeAuthApi(server: server));
    final me = await identity.ensure();
    // The client acts as its anonymous self until it links. The real
    // `HttpSyncApi` reads this from the identity row on every request; the
    // fake is handed it here.
    sync.owner = me.anonymousId;
  });

  tearDown(() => db.close());

  /// Thirty days of ordinary use: a fill or a dump most days, a profile saved
  /// on day one, some of it synced and some of it still queued when the user
  /// finally signs up — which is the realistic state, not a tidy one.
  Future<void> useAnonymouslyFor30Days() async {
    await ProfileRepo(db).save(
      const VanState(
        rigIdx: 2,
        freshLitres: 100,
        greyLitres: 70,
        greyType: 'cassette',
        batteryAh: 200,
        chem: 'lifepo4',
        solarW: 400,
        bottleKg: 6,
        bottles: 2,
        crew: 'duo',
      ),
    );

    final start = DateTime.utc(2026, 5);
    for (var day = 0; day < 30; day++) {
      // Two entries every third day, one otherwise — 40 entries in total.
      final perDay = day % 3 == 0 ? 2 : 1;
      for (var i = 0; i < perDay; i++) {
        await logs.add(
          type: i.isEven ? LogType.fillFresh : LogType.dumpGrey,
          resource: i.isEven ? ResourceKind.fresh : ResourceKind.grey,
          amount: i.isEven ? 40 : -12,
          occurredAt: start.add(Duration(days: day, hours: 8 + i * 6)),
        );
      }
      // The phone syncs on most days and is out of signal on the rest.
      if (day % 5 != 4) await outbox.drain();
    }
  }

  Future<List<LogEntryRow>> allEntries() => (db.select(
    db.logEntries,
  )..orderBy([(t) => OrderingTerm(expression: t.id)])).get();

  test(
    '30 anonymous days → create account → zero loss, zero duplicates',
    () async {
      await useAnonymouslyFor30Days();

      final before = await allEntries();
      final profileBefore = await ProfileRepo(db).read();
      final pendingBefore = await db.pendingCount();

      expect(
        before,
        hasLength(40),
        reason: 'the fixture itself must be intact',
      );
      expect(
        pendingBefore,
        greaterThan(0),
        reason: 'the realistic case is a partly-drained outbox',
      );

      // --- the moment everything hinges on ---------------------------------
      final linked = await identity.link(
        method: AuthMethod.email,
        credential: 'nina@example.test',
      );
      sync.owner = linked.accountId!;

      // Whatever was still queued goes up under the account, and the pull brings
      // back the merged set.
      await outbox.drain();
      await PullWorker(db, sync).pull();

      // --- row by row, as the acceptance criterion demands -------------------
      final after = await allEntries();
      expect(after, hasLength(before.length), reason: 'no row gained or lost');

      for (var i = 0; i < before.length; i++) {
        expect(after[i].id, before[i].id);
        expect(after[i].type, before[i].type);
        expect(after[i].resource, before[i].resource);
        expect(after[i].amount, before[i].amount);
        expect(after[i].occurredAt, before[i].occurredAt);
        expect(after[i].deletedAt, before[i].deletedAt);
      }

      expect(await ProfileRepo(db).read(), profileBefore);

      // The server holds exactly one copy of each, owned by the account and by
      // nothing else. This is the assertion a re-upload-based merge fails.
      final owners = server.records.values.map((r) => r.owner).toSet();
      expect(owners, {linked.accountId});
      expect(
        server.records.values.where((r) => r.entity == 'log_entry').length,
        40,
      );
      expect(
        server.records.values.where((r) => r.entity == 'van_profile').length,
        1,
      );

      // And every local row is now marked synced — the passive "to sync"
      // indicator must not be left lying.
      await outbox.drain();
      expect(await db.pendingCount(), 0);
      expect(await db.terminalFailureCount(), 0);
    },
  );

  test(
    'linking twice with the same credential is the same account, not two',
    () async {
      await useAnonymouslyFor30Days();
      await outbox.drain();

      final first = await identity.link(
        method: AuthMethod.email,
        credential: 'nina@example.test',
      );
      // A second call is a no-op: the row already has an account, and re-running
      // the claim against an emptied anonymous owner must not be able to drop
      // anything.
      final second = await identity.link(
        method: AuthMethod.email,
        credential: 'nina@example.test',
      );

      expect(second.accountId, first.accountId);
      expect(second.anonymousId, first.anonymousId);
      expect(
        server.records.values.where((r) => r.entity == 'log_entry').length,
        40,
      );
    },
  );

  test(
    'signing out keeps every row, and signing back in re-claims nothing new',
    () async {
      await useAnonymouslyFor30Days();
      await outbox.drain();
      final linked = await identity.link(
        method: AuthMethod.email,
        credential: 'nina@example.test',
      );
      sync.owner = linked.accountId!;

      await identity.signOut();

      // The point of the whole method: sign-out is not deletion.
      expect(await allEntries(), hasLength(40));
      final me = await identity.read();
      expect(me!.accountId, isNull);
      expect(me.sessionToken, isNull);
      expect(
        me.anonymousId,
        linked.anonymousId,
        reason: 'the anonymous id is permanent',
      );

      final again = await identity.link(
        method: AuthMethod.email,
        credential: 'nina@example.test',
      );
      expect(again.accountId, linked.accountId);
      expect(
        server.records.values.where((r) => r.entity == 'log_entry').length,
        40,
      );
    },
  );

  test('a failed sign-in leaves the identity exactly as it was', () async {
    final auth = FakeAuthApi(server: server)..rejectWith = 'link expired';
    final repo = IdentityRepo(db, auth: auth);
    final before = await repo.ensure();

    await expectLater(
      repo.link(method: AuthMethod.email, credential: 'nina@example.test'),
      throwsA(isA<AuthFailure>()),
    );

    final after = await repo.read();
    expect(after!.accountId, isNull);
    expect(after.sessionToken, isNull);
    expect(after.anonymousId, before.anonymousId);
  });

  test('export carries every table and no bearer token', () async {
    await useAnonymouslyFor30Days();
    final linked = await identity.link(
      method: AuthMethod.email,
      credential: 'nina@example.test',
    );

    final json = jsonDecode(await identity.export()) as Map<String, Object?>;
    final tables = json['tables']! as Map<String, Object?>;

    expect((tables['log_entries']! as List), hasLength(40));
    expect((tables['van_profiles']! as List), hasLength(1));
    expect(json['accountId'], linked.accountId);

    // GDPR Art. 20 says machine-readable, not "hand over your credentials".
    final exported =
        (tables['identities']! as List).single as Map<String, Object?>;
    expect(exported.containsKey('session_token'), isFalse);
    expect(await identity.export(), isNot(contains(linked.sessionToken)));
  });
}
