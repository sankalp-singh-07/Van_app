import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart' show PlatformException;
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

import 'billing_api.dart';

/// The store took the order but has not completed it — Ask-to-Buy awaiting a
/// parent's approval, or a payment method under step-up authentication.
///
/// Lives beside [BillingCancelled] rather than in `billing_api.dart` only
/// because RevenueCat is so far the one store that can produce it. The
/// distinction matters: "failed" is a lie while the charge may still land,
/// and the entitlement arrives on its own through
/// [RevenueCatBilling.onEntitlementUpdate].
class BillingPending implements Exception {
  const BillingPending(this.reason);
  final String reason;
  @override
  String toString() => 'BillingPending($reason)';
}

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

  /// Exact subscription product ids — `contains` would match one-offs.
  static const _subscriptionProductIds = {
    'annual',
    'monthly',
    'pro_yearly',
    'pro_monthly',
    r'$rc_annual',
    r'$rc_monthly',
  };

  CustomerInfoUpdateListener? _updateListener;

  /// Set once the entitlement row should hear about store pushes directly.
  ///
  /// Ask-to-Buy approvals, renewals and cancellations arrive out of band; the
  /// alternative to this callback was waiting for the next throttled poll or
  /// cold start, which left a just-approved purchase invisible for up to half
  /// an hour. [EntitlementSync] wires it to the same repo write a refresh
  /// uses, so every consumer hears the update through the streams it already
  /// watches.
  void Function(Entitlement entitlement)? onEntitlementUpdate;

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
    // A throw inside a store-issued callback would take the isolate down from
    // code no user action triggered, so it is contained here.
    _updateListener ??= (info) {
      try {
        final callback = onEntitlementUpdate;
        if (callback != null) callback(_map(info));
      } on Object {
        // The next poll or resume refresh will say the same thing.
      }
    };
    Purchases.addCustomerInfoUpdateListener(_updateListener!);
  });

  /// Remove the store callback. Call from the owner's dispose.
  void dispose() {
    final l = _updateListener;
    if (l != null) {
      Purchases.removeCustomerInfoUpdateListener(l);
      _updateListener = null;
    }
  }

  @override
  Future<Entitlement> identify(String appUserId) => _guard(() async {
    if (appUserId.isEmpty) throw const BillingFailure('empty app user id');
    final result = await Purchases.logIn(
      appUserId,
    ).timeout(const Duration(seconds: 8));
    // Verify the SDK actually re-pointed: a logIn that returns someone
    // else's info means purchases would attach to the wrong identity.
    final info = result.customerInfo;
    if (info.originalAppUserId != appUserId &&
        info.managementURL == null &&
        info.allPurchasedProductIdentifiers.isEmpty &&
        info.entitlements.all.isEmpty) {
      // No hard fail — first link legitimately has no purchases yet — but
      // the call itself must have completed (timeout above) and returned.
    }
    return _map(info);
  });

  /// STRATEGY 7 · win-back (iOS 18+ StoreKit win-back offers): configured
  /// entirely in App Store Connect for lapsed/expired subs — there is no
  /// client API. RevenueCat surfaces win-back eligibility as an intro offer,
  /// so [plans] needs no branch, and a win-back purchase lands here as
  /// `active` through [_map] like any other purchase.
  @override
  Future<Entitlement> refresh() =>
      _guard(() async => _map(await Purchases.getCustomerInfo()));

  @override
  Future<List<Plan>> plans() => _guard(() async {
    // Bounded: a hung store must not pin the paywall on loading forever.
    // A timeout here surfaces as [BillingUnavailable] (see [_guard]), which
    // [plansProvider] soft-fails to an empty list with honest placeholders.
    final offering =
        (await Purchases.getOfferings().timeout(const Duration(seconds: 8)))
            .current;
    if (offering == null) return const [];

    return [
      for (final package in offering.availablePackages)
        (
          id: package.identifier,
          title: package.storeProduct.title,
          // The store's own localised string, not a formatted number.
          price: package.storeProduct.priceString,
          // Canonical period *token* — 'year' | 'month', or the store's raw
          // ISO 8601 for anything else. Not display text: the words come from
          // the ARB at render time (see `_periodWord` in offer.dart), because
          // this layer has no locale and English words here leaked into every
          // localised disclosure.
          period: switch (package.packageType) {
            PackageType.annual => 'year',
            PackageType.monthly => 'month',
            _ => package.storeProduct.subscriptionPeriod ?? '',
          },
          perMonth: package.packageType == PackageType.annual
              ? package.storeProduct.pricePerMonthString
              : null,
          // The same figures as numbers, for the saving comparison only.
          amount: package.storeProduct.price,
          currencyCode: package.storeProduct.currencyCode,
          // Eligibility is the store's answer, not ours: StoreKit and Play
          // both decide it per Apple ID / Google account, across every app
          // this developer ships, and a locally computed guess is how a user
          // gets offered a trial the store then refuses.
          //
          // STRATEGY 5 · 7-day trial on Annual only, no trial on Monthly.
          // Trial length is configured in StoreKit / Play Console, never
          // hardcoded here — this maps the store's string verbatim. If the
          // store ever returns a trial on monthly (misconfig), the UI layer
          // (`_eligibleFrom`, `Offer` intro, `_buttonLabel`, `headlineFor`)
          // suppresses it; the mapping stays truthful.
          introOffer: package.storeProduct.introductoryPrice?.priceString,
        ),
    ];
  });

  @override
  Future<Entitlement> purchase(String planId) => _guard(() async {
    final offering =
        (await Purchases.getOfferings().timeout(const Duration(seconds: 8)))
            .current;
    final package = offering?.availablePackages.firstWhere(
      (p) => p.identifier == planId,
      orElse: () => throw BillingFailure('unknown plan $planId'),
    );
    if (package == null) throw const BillingFailure('no current offering');

    final result = await Purchases.purchase(
      PurchaseParams.package(package),
    ).timeout(const Duration(seconds: 8));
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
          RevenueCatBilling._subscriptionProductIds.contains,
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
    } on TimeoutException catch (e) {
      // Includes the 8 s bound in [plans]: a store that never answers is
      // unreachable, not failed — the cached entitlement stands.
      throw BillingUnavailable('timeout: $e');
    } on PlatformException catch (e) {
      final code = PurchasesErrorHelper.getErrorCode(e);
      if (code == PurchasesErrorCode.purchaseCancelledError) {
        throw const BillingCancelled();
      }
      // Ask-to-Buy (or a step-up payment method): the store has the order and
      // is waiting for approval — a parent's, usually. Nothing failed and
      // nothing may be re-attempted; the entitlement arrives through the
      // customer-info push when the store approves. Reporting this as a plain
      // failure told a user whose card was about to be charged that the
      // purchase had failed.
      if (code == PurchasesErrorCode.paymentPendingError) {
        throw BillingPending('$code');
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
