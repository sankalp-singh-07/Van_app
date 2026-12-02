import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

import 'billing_api.dart';
import 'revenuecat_billing.dart' show BillingPending;

/// A store that does what the test tells it to.
///
/// This exists because the P23 acceptance matrix — purchase, cancel, expire,
/// refund, upgrade, downgrade, billing retry, restore on a new device, restore
/// after reinstall, family sharing — has to run in CI, and no CI runner can
/// drive an App Store sandbox. The sandbox matrix still has to be run by hand
/// on both platforms before release; what this gives is the guarantee that the
/// *app's* reaction to each of those states is asserted on every commit.
class FakeBilling implements BillingApi {
  FakeBilling({DateTime? now, this.trialLength = const Duration(days: 7)})
    : clock = now ?? DateTime.now().toUtc();

  /// Test-controlled clock. Everything here reads it rather than
  /// `DateTime.now()`, so "day 5 of the trial" is a variable assignment.
  ///
  /// **Defaults to the real clock, not a fixed date.** It used to default to
  /// `DateTime.utc(2026)`, which meant a purchase made through the fake was
  /// born with `expiresAt` in January 2026 — already expired against any real
  /// clock, and therefore locked the moment it completed. The soft lock hid
  /// that (a dimmed number still renders), and ADR 0024's gate does not.
  ///
  /// Every test that needs a deterministic clock passes `now:` explicitly,
  /// which is the case the field exists for. A dev build with no store keys
  /// gets a purchase that actually grants what it says it granted.
  DateTime clock;

  final Duration trialLength;

  /// Per-plan trial lengths. Falls back to [trialLength] when a plan has no
  /// entry — trial length is configured per product (3/7/14/30 days), and a
  /// single duration made every plan look like the annual offer.
  final Map<String, Duration> trialLengths = {};

  /// Settable restore fixture: when non-null, [restore] returns and caches
  /// this instead of [current]. Models "restore on a new device finds the
  /// store account's entitlement" without having to drive purchase first.
  Entitlement? restoreFixture;

  /// When true, the next [purchase] throws [BillingPending] (Ask-to-Buy
  /// awaiting approval) instead of granting. Set via `pendingApproval()`.
  bool _pendingApprovalNext = false;

  String? appUserId;
  int identifyCalls = 0;

  /// Throw this on the next call, for the offline and refused paths.
  Object? failWith;

  /// Set in the initialiser list rather than as a field default so it agrees
  /// with [clock] — an entitlement checked in 2026 against a clock reading now
  /// is stale by construction, which is not what any test meant to set up.
  late Entitlement current = Entitlement.unknown(clock);

  /// STRATEGY 5 · 7-day trial on Annual only, none on Monthly. The monthly
  /// entry carries no `introOffer` by store config; the UI layer still
  /// suppresses a monthly trial if one ever arrives (misconfig guard).
  ///
  /// STRATEGY 7 · charm pricing + decoy. Both prices are store-dashboard
  /// values rendered verbatim (`priceString`), never rounded or formatted
  /// here: $59.99/yr annual (default-selected) against a $9.99/mo decoy, so
  /// twelve months cost ~2× the year and the saving claim stays honest.
  /// Monthly carries no trial (see above) — the other half of the decoy.
  ///
  /// Do NOT raise annual to $79.99 without an experiment: ~1000 paywall views
  /// per variant guard. Adapty order when tuning: localisation > trial >
  /// duration > #plans > price > visual.
  List<Plan> catalogue = const [
    (
      id: 'annual',
      title: 'Vantera, annual',
      price: r'$59.99',
      period: 'year',
      perMonth: r'$5.00',
      introOffer: '7 days free',
      amount: 59.99,
      currencyCode: 'USD',
    ),
    (
      id: 'monthly',
      title: 'Vantera, monthly',
      price: r'$9.99',
      period: 'month',
      perMonth: null,
      introOffer: null,
      amount: 9.99,
      currencyCode: 'USD',
    ),
  ];

  @override
  Future<void> configure({required String appUserId}) async {
    this.appUserId = appUserId;
  }

  @override
  Future<Entitlement> identify(String appUserId) async {
    _maybeFail();
    identifyCalls++;
    this.appUserId = appUserId;
    return current;
  }

  @override
  Future<Entitlement> refresh() async {
    _maybeFail();
    return current = current.copyWith(checkedAt: clock);
  }

  @override
  Future<List<Plan>> plans() async {
    _maybeFail();
    // The store's own answer to eligibility, which is what `D4` renders.
    return current.trialConsumed
        ? [
            for (final p in catalogue)
              (
                id: p.id,
                title: p.title,
                price: p.price,
                period: p.period,
                perMonth: p.perMonth,
                introOffer: null,
                amount: p.amount,
                currencyCode: p.currencyCode,
              ),
          ]
        : catalogue;
  }

  @override
  Future<Entitlement> purchase(String planId) async {
    _maybeFail();
    if (_pendingApprovalNext) {
      _pendingApprovalNext = false;
      throw const BillingPending('ask-to-buy pending approval');
    }
    return current = Entitlement(
      state: current.trialConsumed
          ? EntitlementState.active
          : EntitlementState.trial,
      productId: planId,
      expiresAt: clock.add(
        current.trialConsumed
            ? (planId == 'annual'
                  ? const Duration(days: 365)
                  : const Duration(days: 30))
            : (trialLengths[planId] ?? trialLength),
      ),
      willRenew: true,
      trialConsumed: true,
      checkedAt: clock,
    );
  }

  @override
  Future<Entitlement> restore() async {
    _maybeFail();
    final fixture = restoreFixture;
    if (fixture != null) {
      return current = fixture.copyWith(checkedAt: clock);
    }
    return current = current.copyWith(checkedAt: clock);
  }

  @override
  Future<Uri?> managementUrl() async =>
      Uri.parse('https://apps.apple.com/account/subscriptions');

  void _maybeFail() {
    final failure = failWith;
    if (failure != null) {
      failWith = null;
      throw failure;
    }
  }
}

/// The store events a test needs to cause, one method each.
///
/// An extension because these are not part of [BillingApi] and must never be
/// mistaken for it — nothing in `lib/` can call them, and a real store offers
/// no such API. They are the sandbox matrix, expressed as code that runs in CI.
extension StoreEvents on FakeBilling {
  /// The user cancelled. Still entitled until the period ends — the single
  /// most commonly mis-implemented state in subscription apps.
  void cancel() => current = current.copyWith(willRenew: false);

  /// The period ended.
  void expire() => current = Entitlement(
    state: EntitlementState.expired,
    productId: current.productId,
    expiresAt: clock,
    trialConsumed: true,
    checkedAt: clock,
  );

  /// Refunded. Entitlement revoked immediately; the soft lock must still
  /// preserve every row.
  void refund() => expire();

  /// The card failed and the store is retrying.
  void billingRetry() => current = current.copyWith(
    state: EntitlementState.grace,
    checkedAt: clock,
  );

  void renew(Duration period) => current = current.copyWith(
    state: EntitlementState.active,
    expiresAt: clock.add(period),
    willRenew: true,
    checkedAt: clock,
  );

  /// Plan change. Proration is the store's problem; the app's only job is to
  /// keep the entitlement continuous across it.
  void changePlan(String planId, Duration period) => current = current.copyWith(
    state: EntitlementState.active,
    productId: planId,
    expiresAt: clock.add(period),
    willRenew: true,
    checkedAt: clock,
  );

  /// A subscription shared by a family member. Indistinguishable from an owned
  /// one as far as access goes, and that is the correct behaviour.
  void familyShared() => current = Entitlement(
    state: EntitlementState.active,
    productId: 'annual',
    expiresAt: clock.add(const Duration(days: 365)),
    willRenew: true,
    trialConsumed: true,
    checkedAt: clock,
  );

  /// Next purchase stays pending (Ask-to-Buy): throws BillingPending once.
  void pendingApproval() => _pendingApprovalNext = true;
}
