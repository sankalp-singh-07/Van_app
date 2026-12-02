/// Regression cover for the audit findings whose fixes changed *behaviour*
/// rather than structure — each one was a bug that no existing test could see,
/// because each was an absence.
///
///  * **B-05** the free run never ended, so the lock never engaged for anyone
///    who declined the offer once. ADR 0024 removed the free run outright;
///    the case now asserts the rule that replaced it.
///  * **C-01** undo lifted the tombstone locally and told the server nothing,
///    so the next pull deleted the entry again.
///  * **C-09** "delete everything" left the derived table empty and the
///    running app holding an identity the database no longer had.
///
/// Plus two from the follow-up audit, both silent dead ends:
///
///  * a locked quick-log link was cancelled by the shell's own consume-reset
///    in the same tick, so the paywall never appeared;
///  * a van with no grey tank still rendered the resource screen, whose
///    fallback resurrected a dump action against capacity zero.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/account_providers.dart';
import 'package:vantera/app/clock.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/entitlement_repo.dart';
import 'package:vantera/repo/identity_repo.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

void main() {
  late AppDb db;
  late ProviderContainer c;

  setUp(() async {
    db = AppDb.forTesting(NativeDatabase.memory());
    await ProfileRepo(db).save(const VanState());
    c = ProviderContainer(
      overrides: [maybeAppDbProvider.overrideWithValue(db)],
    );
  });
  tearDown(() {
    c.dispose();
    return db.close();
  });

  Future<void> settle() async {
    c.listen(lockedProvider, (_, _) {}, fireImmediately: true);
    for (var i = 0; i < 4; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('B-05: nothing is unlocked without an entitlement', () async {
    // Inverted by ADR 0024. This used to assert the card-free free run — an
    // install was unlocked until seven days after the offer was first shown.
    // There is no such run now: the trial is the store's introductory offer,
    // so an install that has never purchased is locked from the first frame
    // and stays that way however long it waits.
    await settle();
    expect(c.read(lockedProvider), isTrue, reason: 'never purchased anything');

    // Time passing changes nothing in either direction — the old bug was a
    // clock deciding access, and the fix is that there is no clock to reach.
    c
        .read(nowProvider.notifier)
        .setForTesting(DateTime.now().toUtc().add(const Duration(days: 8)));
    await settle();
    expect(c.read(lockedProvider), isTrue, reason: 'still never purchased');

    // A trial from the store is what opens it, and its own expiry closes it
    // again — the grace windows in `Entitlement` are asserted in the domain
    // package; what matters here is that the provider follows the cache.
    final now = DateTime.now().toUtc();
    await EntitlementRepo(db).save(
      Entitlement(
        state: EntitlementState.trial,
        expiresAt: now.add(const Duration(days: 7)),
        checkedAt: now,
      ),
    );
    c.read(nowProvider.notifier).setForTesting(now);
    await settle();
    expect(c.read(lockedProvider), isFalse, reason: 'trial running');
  });

  test('C-01: undo enqueues an un-delete, so the server is told', () async {
    final logs = LogRepo(db);
    final id = await logs.add(
      type: LogType.fillFresh,
      resource: ResourceKind.fresh,
      amount: 50,
    );
    await logs.softDelete(id);
    await logs.restore(id);

    final rows = await db.select(db.outbox).get();
    final payloads = rows.where((r) => r.entityId == id).map((r) => r.payload);
    expect(
      payloads.any((p) => p.contains('"deletedAt":null')),
      isTrue,
      reason: 'restore must tell the server the entry is back',
    );
  });

  test('C-09: a wipe re-seeds levels and mints a fresh identity', () async {
    final repo = IdentityRepo(db);
    await repo.ensure();
    await LogRepo(
      db,
    ).add(type: LogType.fillFresh, resource: ResourceKind.fresh, amount: 50);
    await repo.wipeLocal();

    expect(await LogRepo(db).countEntries(), 0);
    expect(
      (await db.select(db.resourceLevels).get()).length,
      ResourceKind.values.length,
    );
    expect((await repo.read())?.accountId, isNull);
    expect(await repo.read(), isNotNull);
  });

  testWidgets('a locked quick-log link lands on the offer and stays there', (
    tester,
  ) async {
    final router = createRouter(initialLocation: Routes.log);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [lockedProvider.overrideWithValue(true)],
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: router,
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // requirePro inside `openLogSheet` went to the offer; the shell's
    // consume-reset ran in the same tick and last-go-wins cancelled it.
    // Locked intents funnel to the offer carrying `?next=` for the
    // post-purchase return — the offer (with the return arg), not the bare
    // path, is the assertion.
    final uri = router.routerDelegate.currentConfiguration.uri;
    expect(uri.path, Routes.paywall);
    expect(uri.queryParameters['next'], Routes.log);
  });

  testWidgets('a van with no grey tank gets an honest empty state', (
    tester,
  ) async {
    // The shell's van comes from the pre-first-frame draft, not from a db
    // read — see `VanNotifier.build`.
    final open = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        lockedProvider.overrideWithValue(false),
        resumedProfileProvider.overrideWithValue((
          van: const VanState(greyType: 'none'),
          step: null,
        )),
      ],
    );
    addTearDown(open.dispose);
    final router = createRouter(initialLocation: Routes.resourceFor('grey'));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: open,
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: router,
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The model still emits the grey entry (unbounded), which used to reach
    // this screen with a "dump grey" action against capacity zero.
    final l = await L.delegate.load(const Locale('en'));
    expect(find.text(l.resourceMissingTitle), findsOneWidget);
  });
}
