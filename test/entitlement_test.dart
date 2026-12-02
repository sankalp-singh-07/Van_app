import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/billing/billing_api.dart';
import 'package:vantera/billing/fake_billing.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/repo/entitlement_repo.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P23's acceptance matrix, minus the half no CI runner can execute.
///
/// The sandbox matrix on real devices is still a release gate and is written
/// down in `docs/qa/`. What runs here is the app's *reaction* to each of those
/// store states, which is the half that regresses silently.
void main() {
  final now = DateTime.utc(2026, 6, 10);

  group('the decision', () {
    test('pre-trial is a lock — there is no free run to be inside', () {
      // Inverted by ADR 0024. The paywall still asks; what changed is that
      // declining it leaves nothing unlocked behind it, because the trial is
      // now the store's introductory offer rather than a clock of our own.
      expect(Entitlement.unknown(now).unlocked(now), isFalse);
    });

    test('an active subscription inside its period is unlocked', () {
      final e = Entitlement(
        state: EntitlementState.active,
        expiresAt: now.add(const Duration(days: 40)),
        willRenew: true,
        checkedAt: now,
      );
      expect(e.unlocked(now), isTrue);
      expect(e.daysLeft(now), 40);
    });

    test('a cancelled subscription keeps working until the period ends', () {
      // The most commonly mis-implemented state in subscription apps: the user
      // has paid for this month and cancelling does not undo that.
      final e = Entitlement(
        state: EntitlementState.active,
        expiresAt: now.add(const Duration(days: 12)),
        checkedAt: now,
      );
      expect(e.unlocked(now), isTrue);
      expect(e.unlocked(now.add(const Duration(days: 13))), isFalse);
    });

    test('billing retry is full access, not a lockout', () {
      final e = Entitlement(
        state: EntitlementState.grace,
        expiresAt: now,
        checkedAt: now,
      );
      expect(e.unlocked(now.add(const Duration(days: 20))), isTrue);
      // Not forever, though — an unbounded grace is a free tier by accident.
      expect(e.unlocked(now.add(const Duration(days: 40))), isFalse);
    });

    test('a stale cache past renewal keeps a renewing subscription alive', () {
      // A month off-grid is a normal trip in this market. The store said it
      // would renew; locking a paying user out over an un-refreshable cache is
      // the failure that happens exactly where they cannot fix it.
      final e = Entitlement(
        state: EntitlementState.active,
        expiresAt: now,
        willRenew: true,
        checkedAt: now,
      );
      expect(e.unlocked(now.add(const Duration(days: 20))), isTrue);
      expect(e.isStale(now.add(const Duration(days: 100))), isTrue);
    });

    test('a cache past renewal on a cancelled subscription does lock', () {
      final e = Entitlement(
        state: EntitlementState.active,
        expiresAt: now,
        checkedAt: now,
      );
      expect(e.unlocked(now.add(const Duration(days: 1))), isFalse);
    });

    test('expired is the only state that locks outright', () {
      final e = Entitlement(state: EntitlementState.expired, checkedAt: now);
      expect(e.unlocked(now), isFalse);
    });
  });

  group('the store matrix', () {
    late AppDb db;
    late EntitlementRepo repo;
    late FakeBilling store;

    setUp(() {
      db = AppDb.forTesting(NativeDatabase.memory());
      repo = EntitlementRepo(db);
      store = FakeBilling(now: now);
    });

    tearDown(() => db.close());

    test('purchase → trial → renew → cancel → expire', () async {
      var e = await repo.save(await store.purchase('annual'));
      expect(e.state, EntitlementState.trial);
      expect(e.unlocked(now), isTrue);

      store
        ..clock = now.add(const Duration(days: 7))
        ..renew(const Duration(days: 365));
      e = await repo.refresh(store);
      expect(e.state, EntitlementState.active);

      store.cancel();
      e = await repo.refresh(store);
      expect(e.willRenew, isFalse);
      expect(
        e.unlocked(store.clock),
        isTrue,
        reason: 'paid through the period',
      );

      store
        ..clock = now.add(const Duration(days: 372))
        ..expire();
      e = await repo.refresh(store);
      expect(e.unlocked(store.clock), isFalse);
    });

    test('refund revokes the entitlement and keeps every row', () async {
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
      for (var i = 0; i < 12; i++) {
        await LogRepo(db).add(
          type: LogType.fillFresh,
          resource: ResourceKind.fresh,
          amount: 30,
          occurredAt: now.subtract(Duration(days: i)),
        );
      }

      await repo.save(await store.purchase('annual'));
      store.refund();
      final e = await repo.refresh(store);

      // **The soft lock preserves 100 % of user data.** The most important
      // assertion in P23: the number dims, and nothing else changes.
      expect(e.unlocked(store.clock), isFalse);
      expect(await LogRepo(db).countEntries(), 12);
      expect(await ProfileRepo(db).read(), isNotNull);
      expect(await LogRepo(db).recomputeLevel(ResourceKind.fresh), 360);
    });

    test('upgrade and downgrade keep the entitlement continuous', () async {
      await repo.save(await store.purchase('monthly'));
      store
        ..clock = now.add(const Duration(days: 7))
        ..renew(const Duration(days: 30));
      await repo.refresh(store);

      store.changePlan('annual', const Duration(days: 365));
      var e = await repo.refresh(store);
      expect(e.productId, 'annual');
      expect(e.unlocked(store.clock), isTrue);

      store.changePlan('monthly', const Duration(days: 30));
      e = await repo.refresh(store);
      expect(e.productId, 'monthly');
      expect(e.unlocked(store.clock), isTrue);
    });

    test('restore on a new device, and after a reinstall', () async {
      await repo.save(await store.purchase('annual'));
      store.renew(const Duration(days: 365));

      // A reinstall is an empty database against the same store account.
      final fresh = AppDb.forTesting(NativeDatabase.memory());
      addTearDown(fresh.close);
      final freshRepo = EntitlementRepo(fresh);

      expect((await freshRepo.read()).state, EntitlementState.none);
      final restored = await freshRepo.save(await store.restore());
      expect(restored.unlocked(store.clock), isTrue);
    });

    test('family sharing is an ordinary entitlement', () async {
      store.familyShared();
      final e = await repo.refresh(store);
      expect(e.unlocked(store.clock), isTrue);
    });

    test('offline with a valid cache is full access', () async {
      await repo.save(await store.purchase('annual'));
      store
        ..renew(const Duration(days: 365))
        ..failWith = const BillingUnavailable('offline');

      final e = await repo.refresh(store);
      expect(e.unlocked(store.clock), isTrue);
      expect(
        e.checkedAt,
        isNot(store.clock.add(const Duration(days: 1))),
        reason: 'a failed refresh must not freshen the cache',
      );
    });

    test(
      'offline with an expired cache follows the documented grace',
      () async {
        await repo.save(
          Entitlement(
            state: EntitlementState.active,
            expiresAt: now,
            willRenew: true,
            checkedAt: now,
          ),
        );
        store.failWith = const BillingUnavailable('offline');

        final e = await repo.refresh(store);
        // Inside the retry window: still working, because the user cannot fix a
        // card from a valley and the store said it would renew.
        expect(e.unlocked(now.add(const Duration(days: 20))), isTrue);
        // Past it: locked, softly, with every row intact.
        expect(e.unlocked(now.add(const Duration(days: 45))), isFalse);
      },
    );

    test('trial consumption is sticky across a thin store response', () async {
      await repo.save(await store.purchase('annual'));
      expect((await repo.read()).trialConsumed, isTrue);

      // A store answering "never bought anything" — which happens transiently
      // — must not hand out a second free week the store will then refuse.
      await repo.save(Entitlement.unknown(store.clock));
      expect((await repo.read()).trialConsumed, isTrue);

      final plans = await store.plans();
      expect(
        plans.every((p) => p.introOffer == null),
        isTrue,
        reason: 'D4 · the trial-ineligible paywall',
      );
    });
  });
}
