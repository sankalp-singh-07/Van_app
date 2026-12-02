import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

import '../../analytics/analytics.dart';
import '../../analytics/events.dart';
import '../../app/account_providers.dart';
import '../../app/router.dart';
import '../../app/toast.dart';
import '../../billing/billing_api.dart';
import '../../l10n/app_localizations.dart';
import 'paywall_variant.dart';

/// The store's plans, priced and localised.
///
/// Fails soft to an empty list: a paywall that cannot reach the store still
/// renders, with the design's figures as placeholders and the buy button
/// reporting honestly when it cannot complete. A spinner that never resolves
/// is the worse failure — it is the one users screenshot.
final plansProvider = FutureProvider<List<Plan>>((ref) async {
  // The store has to know who is asking before it can answer: eligibility for
  // an introductory offer is per store account, and that is what `D4` renders.
  await ref.watch(billingConfiguredProvider.future);
  try {
    return await ref.watch(billingProvider).plans();
  } on BillingUnavailable {
    return const [];
  }
});

/// Buying, restoring, and managing. The only place a store result is turned
/// into app state, so there is exactly one path from "the store said yes" to
/// "the number is live again".
class PurchaseController extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  /// Every exit from [buy] and [restore] has to clear the loading state.
  ///
  /// Both used to catch only the three billing failures by name and set
  /// `AsyncData` in each handler. Anything else — a disk-full write in
  /// [_apply], a store plugin throwing something outside the sealed set — left
  /// `state` at `AsyncLoading` forever, and `Offer` reads `.isLoading`
  /// directly. The user's card had been charged and the button said "Buying…"
  /// until they killed the app. The reset belongs in a `finally`, once.
  Future<void> buy(String planId, {required BuildContext context}) async {
    state = const AsyncLoading();
    try {
      final entitlement = await ref.read(billingProvider).purchase(planId);
      await _apply(entitlement);

      // P29 · funnel steps 4 and 7, fired where the store's answer is known —
      // a purchase the store declined must not count, and this is the only
      // place that can tell. `converted` was declared and never fired at all,
      // so a paid (non-trial) conversion was invisible to the funnel.
      final variant = ref.read(paywallVariantProvider).name;
      if (entitlement.state == EntitlementState.trial) {
        Analytics.instance.trackOnce(
          Event.trialStarted,
          params: {'variant': variant},
        );
      } else {
        Analytics.instance.trackOnce(
          Event.converted,
          params: {'variant': variant, 'plan': planId},
        );
      }

      if (!context.mounted) return;
      GoRouter.of(context).go(
        entitlement.state == EntitlementState.trial
            ? Routes.confirmed
            : Routes.home,
      );
    } on BillingCancelled {
      // Backing out of the store sheet is not an error and must not look like
      // one. No toast, no log, no state change.
    } on BillingUnavailable {
      if (context.mounted) {
        showToast(context, L.of(context).storeNoConnectionPurchase);
      }
    } catch (_) {
      // `BillingFailure` and everything else. The user cannot act on the
      // difference between "the store said no" and "the entitlement would not
      // write", and both mean the same thing to them: it did not complete.
      if (context.mounted) {
        showToast(context, L.of(context).storeFailedPurchase);
      }
    } finally {
      state = const AsyncData(null);
    }
  }

  /// A new phone, or a reinstall. Both stores require this to be reachable
  /// without an account, and it is the only way a user who never linked one
  /// gets their subscription back.
  Future<void> restore({required BuildContext context}) async {
    state = const AsyncLoading();
    try {
      final entitlement = await ref.read(billingProvider).restore();
      await _apply(entitlement);

      if (!context.mounted) return;
      showToast(
        context,
        entitlement.unlocked(DateTime.now().toUtc())
            ? L.of(context).restored
            : L.of(context).nothingToRestore,
      );
    } on BillingUnavailable {
      if (context.mounted) {
        showToast(context, L.of(context).storeNoConnectionRestore);
      }
    } catch (_) {
      if (context.mounted) {
        showToast(context, L.of(context).storeFailedRestore);
      }
    } finally {
      state = const AsyncData(null);
    }
  }

  /// The store's own subscription page. Policy requires it to be reachable
  /// from inside the app, and it is the only honest answer to "how do I
  /// cancel" — this app cannot cancel on the user's behalf.
  ///
  /// It used to return silently when the store had no URL to give — no toast,
  /// no spinner, nothing — which on the one screen a user reaches when they
  /// are trying to cancel is the worst possible answer. Every path out of here
  /// now says something.
  Future<void> manage({required BuildContext context}) async {
    bool opened = false;
    try {
      final url = await ref.read(billingProvider).managementUrl();
      // `launchUrl` reports failure by returning false, not by throwing, so
      // its result has to be read or an unopenable URL looks identical to a
      // successful one.
      opened =
          url != null &&
          await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      opened = false;
    }
    if (opened || !context.mounted) return;
    showToast(context, L.of(context).storeManageUnavailable);
  }

  /// Cache the entitlement, clear any "not now", and start the trial clock.
  Future<void> _apply(Entitlement entitlement) async {
    await ref.read(entitlementRepoProvider)?.save(entitlement);
    ref.read(paywallDismissedProvider.notifier).set(false);

    // P18's lifecycle notifications need a trial start that survives a
    // relaunch. The *start* is now — a trial begins when it is bought, which
    // is a fact this code is entitled to assert — and the *end* comes from the
    // store's own `expiresAt` via `trialEndsAtProvider`.
    //
    // It used to subtract a hardcoded seven days from `expiresAt` to
    // reconstruct the start. Trial length is configured per product and is
    // routinely 3, 14 or 30 days, so on any offer that was not exactly a week
    // every lifecycle notification and the day-5 sheet fired against a date
    // the user was not going to be charged on.
    //
    // Idempotent — `startTrial` keeps the first value, which is usually the
    // moment the paywall was first shown, and the end date never moves.
    if (entitlement.state == EntitlementState.trial) {
      await beginFreeRun(ref.read(notifyPrefsStoreProvider));
    }
  }
}

final purchaseControllerProvider =
    AsyncNotifierProvider<PurchaseController, void>(PurchaseController.new);
// x
