import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

import 'billing_api.dart';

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
    : clock = now ?? DateTime.utc(2026);

  /// Test-controlled clock. Everything here reads it rather than
  /// `DateTime.now()`, so "day 5 of the trial" is a variable assignment.
  DateTime clock;

  final Duration trialLength;

  String? appUserId;
  int identifyCalls = 0;

  /// Throw this on the next call, for the offline and refused paths.
  Object? failWith;

  Entitlement current = Entitlement.unknown(DateTime.utc(2026));

  List<Plan> catalogue = const [
    (
      id: 'annual',
      title: 'Vantera, annual',
      price: r'$59.99',
      period: 'year',
      perMonth: r'$5.00',
      introOffer: '7 days free',
    ),
    (
      id: 'monthly',
      title: 'Vantera, monthly',
      price: r'$7.99',
      period: 'month',
      perMonth: null,
      introOffer: '7 days free',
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
              ),
          ]
        : catalogue;
  }

  @override
  Future<Entitlement> purchase(String planId) async {
    _maybeFail();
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
            : trialLength,
      ),
      willRenew: true,
      trialConsumed: true,
      checkedAt: clock,
    );
  }

  @override
  Future<Entitlement> restore() async {
    _maybeFail();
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
}
// x
