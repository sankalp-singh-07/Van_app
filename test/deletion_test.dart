import 'dart:convert';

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
import 'package:vantera_domain/vantera_domain.dart';

/// GDPR Art. 17 and Art. 20, and Apple's in-app deletion requirement.
///
/// The retention policy this asserts against — including what happens to
/// backups, which no test can reach — is written down in
/// `docs/adr/0018-accounts-and-anonymous-first.md`. A deletion test that only
/// checks the live tables is how "deleted" quietly comes to mean "hidden".
void main() {
  late FakeServer server;
  late AppDb db;
  late IdentityRepo identity;
  late FakeAuthApi auth;

  setUp(() async {
    server = FakeServer();
    db = AppDb.forTesting(NativeDatabase.memory());
    auth = FakeAuthApi(server: server);
    identity = IdentityRepo(db, auth: auth);

    final sync = FakeSyncApi(server: server);
    final me = await identity.ensure();
    sync.owner = me.anonymousId;

    await ProfileRepo(db).save(
      const VanState(
        rigIdx: 1,
        freshLitres: 90,
        greyLitres: 60,
        greyType: 'cassette',
        batteryAh: 200,
        chem: 'lifepo4',
        solarW: 300,
        bottleKg: 6,
        bottles: 1,
        crew: 'solo',
      ),
    );
    for (var i = 0; i < 5; i++) {
      await LogRepo(db).add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 30,
        occurredAt: DateTime.utc(2026, 6, i + 1),
      );
    }
    await OutboxWorker(db, sync).drain();
    await identity.link(method: AuthMethod.email, credential: 'nina@x.test');
  });

  tearDown(() => db.close());

  test(
    'deletion removes every row in every store, and the account with it',
    () async {
      final accountId = (await identity.read())!.accountId;
      expect(server.records, isNotEmpty);

      await identity.deleteAccount();

      // Local: every table, not a curated list of the ones somebody
      // remembered.
      //
      // Two tables are re-seeded rather than left empty, and neither carries
      // anything about the user. `resource_levels` is the derived table
      // `onCreate` seeds with a zero per resource — the dashboard reads those
      // six rows instead of folding the log, so leaving it empty is a
      // dashboard with no gauges. `identities` gets a fresh anonymous id,
      // because every row this install writes from here on has to be owned by
      // somebody and the running app is still holding the old one.
      const reseeded = {'resource_levels', 'identities'};

      for (final table in db.allTables) {
        final name = table.actualTableName;
        final rows = await db
            .customSelect('SELECT count(*) AS n FROM $name')
            .getSingle();
        expect(
          rows.read<int>('n'),
          reseeded.contains(name) ? isNonZero : 0,
          reason: '$name is wrong after deletion',
        );
      }

      // The re-seeded rows hold nothing of the person who was deleted.
      final levels = await db
          .customSelect('SELECT level FROM resource_levels')
          .get();
      expect(
        levels.every((r) => r.read<double>('level') == 0),
        isTrue,
        reason: 'a re-seeded level carried a value over',
      );
      final fresh = await identity.read();
      expect(fresh!.accountId, isNull, reason: 'the account survived');
      expect(fresh.anonymousId, isNot(accountId));

      // Server: rows, tokens and the credential mapping. A credential left
      // behind would resurrect the account on the next sign-in.
      expect(server.records.values.where((r) => r.owner == accountId), isEmpty);
      expect(server.tokens.values.where((a) => a == accountId), isEmpty);
      expect(server.accountsByCredential.values, isNot(contains(accountId)));
      expect(server.deletedAccounts, contains(accountId));
    },
  );

  test('an unreachable server deletes nothing at all', () async {
    auth.online = false;

    await expectLater(
      identity.deleteAccount(),
      throwsA(isA<AuthUnavailable>()),
    );

    // A half-deletion that wipes the phone and leaves the account is the worst
    // of both outcomes: the user loses their data *and* keeps a record they
    // asked to be rid of.
    expect(await LogRepo(db).countEntries(), 5);
    expect((await identity.read())!.accountId, isNotNull);
    expect(server.records, isNotEmpty);
  });

  test(
    'export is available before deletion and holds what deletion removes',
    () async {
      // Art. 20 is not satisfied by an app that deletes what it will not hand
      // over, so the export is asserted against the same rows the wipe destroys.
      final exported =
          jsonDecode(await identity.export()) as Map<String, Object?>;
      final tables = exported['tables']! as Map<String, Object?>;
      expect((tables['log_entries']! as List), hasLength(5));

      await identity.deleteAccount();

      expect(await LogRepo(db).countEntries(), 0);
      // And the export taken beforehand still reads — it is a plain string the
      // user already holds, not a view over a database that no longer exists.
      expect((tables['log_entries']! as List), hasLength(5));
    },
  );

  test('deleting an anonymous install needs no server at all', () async {
    final anonymous = AppDb.forTesting(NativeDatabase.memory());
    addTearDown(anonymous.close);

    final repo = IdentityRepo(anonymous);
    await repo.ensure();
    await LogRepo(
      anonymous,
    ).add(type: LogType.fillFresh, resource: ResourceKind.fresh, amount: 30);

    final before = (await repo.read())?.anonymousId;

    // No AuthApi, no account, no network. The user who never signed up must
    // still be able to erase themselves.
    await repo.deleteAccount();
    expect(await LogRepo(anonymous).countEntries(), 0);

    // A fresh anonymous identity, not an absent one: the app must always have
    // an owner for the rows it is about to write, and the alternative is a
    // running app holding an id the database no longer knows.
    final after = await repo.read();
    expect(after, isNotNull);
    expect(after!.accountId, isNull);
    expect(after.anonymousId, isNot(before));
  });
}
