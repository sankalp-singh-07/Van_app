import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P28 · `Entitlement` is pure, it is the money path, and it was the largest
/// uncovered block in the package.
///
/// Every case here is a real support ticket in the making. The rule the class
/// documents — "conservative means in the user's favour" — is only true if the
/// branches that implement it are exercised, and the cost of getting it wrong
/// is a person in a field who paid and cannot see their water level.
///
/// `test/entitlement_test.dart` in the app package covers the *repository*:
/// what is persisted, and what the store's answers do to it. This covers the
/// decision itself.
void main() {
  final now = DateTime.utc(2026, 8, 9, 12);
  Entitlement at(
    EntitlementState state, {
    DateTime? expires,
    bool willRenew = false,
    DateTime? checked,
  }) => Entitlement(
    state: state,
    checkedAt: checked ?? now,
    expiresAt: expires,
    willRenew: willRenew,
  );

  group('unlocked', () {
    test('a pre-trial install is locked', () {
      // Inverted by ADR 0024. There is no card-free free run to be inside any
      // more: the trial is the store's introductory offer, which reports
      // `trial`, so `none` means nobody has ever paid for anything.
      //
      // The screens in front of the paywall stay reachable because they are
      // not gated — not because this returns true.
      expect(at(EntitlementState.none).unlocked(now), isFalse);
      expect(Entitlement.unknown(now).unlocked(now), isFalse);
    });

    test('a live trial or subscription is unlocked', () {
      for (final state in [EntitlementState.trial, EntitlementState.active]) {
        expect(
          at(state, expires: now.add(const Duration(days: 3))).unlocked(now),
          isTrue,
          reason: state.name,
        );
      }
    });

    test('no expiry date at all is unlocked', () {
      // A store that told us the state but not the date. Denying access on
      // missing information is the opposite of the rule.
      expect(at(EntitlementState.active).unlocked(now), isTrue);
    });

    test('a renewing subscription survives the billing-retry window', () {
      final ended = now.subtract(const Duration(days: 10));

      // The store said it would renew and we have not been able to refresh.
      // Believing it is cheaper than locking out a paying customer.
      expect(
        at(
          EntitlementState.active,
          expires: ended,
          willRenew: true,
        ).unlocked(now),
        isTrue,
      );

      // Past the window, the cache is no longer evidence of anything.
      expect(
        at(
          EntitlementState.active,
          expires: now
              .subtract(Entitlement.billingGrace)
              .subtract(const Duration(days: 1)),
          willRenew: true,
        ).unlocked(now),
        isFalse,
      );
    });

    test('a cancelled subscription locks the day it ends', () {
      // `willRenew: false` is the user having cancelled. There is no billing
      // retry to wait for.
      expect(
        at(
          EntitlementState.active,
          expires: now.subtract(const Duration(minutes: 1)),
        ).unlocked(now),
        isFalse,
      );
    });

    test('grace is a billing problem, not a reason to take the app away', () {
      expect(
        at(
          EntitlementState.grace,
          expires: now.subtract(const Duration(days: 5)),
        ).unlocked(now),
        isTrue,
      );

      // With no expiry the window runs from when the store last spoke to us.
      expect(
        at(
          EntitlementState.grace,
          checked: now.subtract(const Duration(days: 5)),
        ).unlocked(now),
        isTrue,
      );

      expect(
        at(
          EntitlementState.grace,
          expires: now
              .subtract(Entitlement.billingGrace)
              .subtract(const Duration(days: 1)),
        ).unlocked(now),
        isFalse,
      );
    });

    test(
      'expired and none are locked, and they are the only states that are',
      () {
        expect(at(EntitlementState.expired).unlocked(now), isFalse);

        // Pinned as a list rather than two `expect`s so that adding a state to
        // the enum without deciding which side of the wall it falls on fails
        // here, which is the one place that decision is allowed to be made.
        final locked = [
          for (final state in EntitlementState.values)
            if (!at(state).unlocked(now)) state,
        ];
        expect(locked, [EntitlementState.none, EntitlementState.expired]);
      },
    );
  });

  group('isStale', () {
    test('a month off-grid is not stale', () {
      // Normal in this market. Anything shorter soft-locks exactly the user
      // who is furthest from being able to fix it.
      expect(
        at(
          EntitlementState.active,
          checked: now.subtract(const Duration(days: 30)),
        ).isStale(now),
        isFalse,
      );
    });

    test('past the cache grace it is stale', () {
      expect(
        at(
          EntitlementState.active,
          checked: now
              .subtract(Entitlement.cacheGrace)
              .subtract(const Duration(days: 1)),
        ).isStale(now),
        isTrue,
      );
    });

    test('stale is not the same as locked', () {
      // "We do not know" is answered by asking the store, not by taking the
      // number away.
      final e = at(
        EntitlementState.active,
        expires: now.add(const Duration(days: 300)),
        checked: now.subtract(const Duration(days: 200)),
      );
      expect(e.isStale(now), isTrue);
      expect(e.unlocked(now), isTrue);
    });
  });

  group('daysLeft', () {
    test('rounds up, so a part-day still reads as a day', () {
      expect(
        at(
          EntitlementState.trial,
          expires: now.add(const Duration(hours: 25)),
        ).daysLeft(now),
        2,
      );
      expect(
        at(
          EntitlementState.trial,
          expires: now.add(const Duration(hours: 1)),
        ).daysLeft(now),
        1,
      );
    });

    test('never goes negative', () {
      expect(
        at(
          EntitlementState.expired,
          expires: now.subtract(const Duration(days: 9)),
        ).daysLeft(now),
        0,
      );
      expect(at(EntitlementState.none).daysLeft(now), 0);
    });
  });

  group('copyWith', () {
    test('changes one field and keeps the rest', () {
      final before = Entitlement(
        state: EntitlementState.trial,
        checkedAt: now,
        productId: 'annual',
        expiresAt: now.add(const Duration(days: 7)),
        willRenew: true,
        trialConsumed: true,
      );

      final after = before.copyWith(state: EntitlementState.active);

      expect(after.state, EntitlementState.active);
      expect(after.productId, 'annual');
      expect(after.expiresAt, before.expiresAt);
      expect(after.willRenew, isTrue);
      expect(after.trialConsumed, isTrue);
      expect(after.checkedAt, now);
    });

    test('every field can be changed', () {
      final later = now.add(const Duration(days: 1));
      final after = Entitlement.unknown(now).copyWith(
        state: EntitlementState.grace,
        productId: 'monthly',
        expiresAt: later,
        willRenew: true,
        trialConsumed: true,
        checkedAt: later,
      );

      expect(after.state, EntitlementState.grace);
      expect(after.productId, 'monthly');
      expect(after.expiresAt, later);
      expect(after.willRenew, isTrue);
      expect(after.trialConsumed, isTrue);
      expect(after.checkedAt, later);
    });

    test('with no arguments it preserves everything', () {
      // The mirror of the tests above: every `??` fallback in copyWith must
      // hand back the receiver's own value, or an untouched field silently
      // resets whenever any other field is written.
      final before = Entitlement(
        state: EntitlementState.trial,
        checkedAt: now,
        productId: 'annual',
        expiresAt: now.add(const Duration(days: 7)),
        willRenew: true,
        trialConsumed: true,
      );

      final after = before.copyWith();

      expect(after.state, EntitlementState.trial);
      expect(after.productId, 'annual');
      expect(after.expiresAt, before.expiresAt);
      expect(after.willRenew, isTrue);
      expect(after.trialConsumed, isTrue);
      expect(after.checkedAt, now);
    });
  });

  test('an unknown install has not consumed its trial', () {
    // Drives the `D4` paywall variant. Getting this backwards offers a free
    // week the store then refuses at the till.
    expect(Entitlement.unknown(now).trialConsumed, isFalse);
    expect(Entitlement.unknown(now).state, EntitlementState.none);
    expect(Entitlement.unknown(now).expiresAt, isNull);
  });
}
