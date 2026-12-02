import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

import 'billing_api.dart';

/// RevenueCat, mapped down to the five states the app actually reasons about.
///
/// Everything RevenueCat knows that is not one of those five is deliberately
/// thrown away here rather than plumbed through: the app has exactly one
/// entitlement, one soft lock, and one decision to make, and every extra field
/// that reaches the UI is a field that can put a paying user behind a wall.
class RevenueCatBilling implements BillingApi {
  RevenueCatBilling({required this.apiKeys});

  /// Per-platform public SDK keys. Public by design — the secret half lives in
  /// the Worker, which is what validates receipts and answers webhooks.
  final ({String ios, String android}) apiKeys;

  /// The single entitlement identifier configured in the RevenueCat dashboard.
  static const entitlementId = 'pro';

  /// Guarded like everything else. This was the one method that was not, so a
  /// `PlatformException` here — a malformed key, a missing entitlement in the
  /// dashboard — escaped as an untyped throw out of `billingConfiguredProvider`
  /// during the first frame, where nothing catches it.
  @override
  Future<void> configure({required String appUserId}) => _guard(() async {
    final key = Platform.isIOS ? apiKeys.ios : apiKeys.android;
    await Purchases.configure(
      PurchasesConfiguration(key)..appUserID = appUserId,
    );
  });

  @override
  Future<Entitlement> identify(String appUserId) => _guard(() async {
    final result = await Purchases.logIn(appUserId);
    return _map(result.customerInfo);
  });

  @override
  Future<Entitlement> refresh() =>
      _guard(() async => _map(await Purchases.getCustomerInfo()));

  @override
  Future<List<Plan>> plans() => _guard(() async {
    final offering = (await Purchases.getOfferings()).current;
    if (offering == null) return const [];

    return [
      for (final package in offering.availablePackages)
        (
          id: package.identifier,
          title: package.storeProduct.title,
          // The store's own localised string, not a formatted number.
          price: package.storeProduct.priceString,
          period: switch (package.packageType) {
            PackageType.annual => 'year',
            PackageType.monthly => 'month',
            _ => package.storeProduct.subscriptionPeriod ?? '',
          },
          perMonth: package.packageType == PackageType.annual
              ? package.storeProduct.pricePerMonthString
              : null,
          // Eligibility is the store's answer, not ours: StoreKit and Play
          // both decide it per Apple ID / Google account, across every app
          // this developer ships, and a locally computed guess is how a user
          // gets offered a trial the store then refuses.
          introOffer: package.storeProduct.introductoryPrice?.priceString,
        ),
    ];
  });

  @override
  Future<Entitlement> purchase(String planId) => _guard(() async {
    final offering = (await Purchases.getOfferings()).current;
    final package = offering?.availablePackages.firstWhere(
      (p) => p.identifier == planId,
      orElse: () => throw BillingFailure('unknown plan $planId'),
    );
    if (package == null) throw const BillingFailure('no current offering');

    final result = await Purchases.purchase(PurchaseParams.package(package));
    return _map(result.customerInfo);
  });

  @override
  Future<Entitlement> restore() =>
      _guard(() async => _map(await Purchases.restorePurchases()));

  @override
  Future<Uri?> managementUrl() => _guard(() async {
    final url = (await Purchases.getCustomerInfo()).managementURL;
    return url == null ? null : Uri.tryParse(url);
  });
}

/// Turning what RevenueCat says into what this app reasons about.
///
/// Separate from the calls above because it is the part with an opinion:
/// five states, one grace policy, and a deliberate discarding of everything
/// else the SDK knows.
extension RevenueCatMapping on RevenueCatBilling {
  /// CustomerInfo → the five states.
  ///
  /// Read in order of how much the store is telling us, most specific first.
  Entitlement _map(CustomerInfo info) {
    final now = DateTime.now().toUtc();
    final pro = info.entitlements.all[RevenueCatBilling.entitlementId];

    // Family sharing lands here like any other active entitlement, which is
    // correct: a shared subscription is a real one, and `ownershipType` only
    // matters to a screen that wants to say "shared with you".
    if (pro == null) {
      return Entitlement(
        state: EntitlementState.none,
        checkedAt: now,
        // Never bought anything through *this* entitlement, but may still
        // have burned a trial in a previous install — the store remembers even
        // when we do not.
        //
        // Restricted to subscription products: `allPurchasedProductIdentifiers`
        // includes one-off purchases and consumables, and counting those as a
        // consumed trial would show `D4`'s full price to a user the store would
        // happily have given a free week.
        trialConsumed: info.allPurchasedProductIdentifiers.any(
          (id) => id.contains('annual') || id.contains('monthly'),
        ),
      );
    }

    final expires = DateTime.tryParse(pro.expirationDate ?? '');
    final state = switch (pro) {
      // Billing retry, as reported rather than as guessed from a date.
      _ when pro.billingIssueDetectedAt != null => EntitlementState.grace,
      _ when pro.isActive && pro.periodType == PeriodType.trial =>
        EntitlementState.trial,
      _ when pro.isActive => EntitlementState.active,
      _ => EntitlementState.expired,
    };

    return Entitlement(
      state: state,
      productId: pro.productIdentifier,
      expiresAt: expires,
      willRenew: pro.willRenew,
      // Having ever held the entitlement is the only trial-consumption signal
      // that survives a reinstall, and it errs towards showing `D4` — which
      // shows the honest price rather than a trial the store would refuse.
      trialConsumed: true,
      checkedAt: now,
    );
  }

  Future<T> _guard<T>(Future<T> Function() body) async {
    try {
      return await body();
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        throw const BillingCancelled();
      }
      // Anything the network could be responsible for keeps the cached
      // entitlement rather than downgrading it.
      if (code == PurchasesErrorCode.networkError ||
          code == PurchasesErrorCode.offlineConnectionError ||
          code == PurchasesErrorCode.unknownBackendError) {
        throw BillingUnavailable('$code');
      }
      throw BillingFailure('$code: ${e.message}');
    }
  }
}
// x
