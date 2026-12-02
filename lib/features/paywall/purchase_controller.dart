import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;

import '../../analytics/analytics.dart';
import '../../analytics/events.dart';
import '../../app/account_providers.dart';
import '../../app/clock.dart';
import '../../app/providers.dart';
import '../../app/router.dart';
import '../../app/toast.dart';
import '../../billing/billing_api.dart';
import '../../billing/revenuecat_billing.dart' show BillingPending;
import '../../diagnostics/reporter.dart';
import '../../l10n/app_localizations.dart';
import 'paywall_variant.dart';

part 'purchase_controller_parts.dart';

/// The store's plans, priced and localised.
///
/// Fails soft to an empty list: a paywall that cannot reach the store still
/// renders, with the design's figures as placeholders and the buy button
/// reporting honestly when it cannot complete. A spinner that never resolves
/// is the worse failure — it is the one users screenshot.
///
/// Soft-failing pins the empty list for the session — this provider is
/// keep-alive, so nothing refetches on its own. [Offer] therefore invalidates
/// it whenever it mounts with no priced plans, which is both "the paywall just
/// opened" and its Retry button; a one-shot failure must not cost the user
/// every price for the rest of the session.
///
/// Fail-open on *anything* the store can throw — [BillingUnavailable],
/// [BillingFailure], [TimeoutException], or anything else the SDK invents —
/// so a store failure can never surface as an [AsyncError] the paywall does
/// not render. Both awaits are bounded (8 s each) so a hung store resolves to
/// the honest empty state instead of loading forever; `funnel.dart` reports
/// that terminal empty as `storeUnreachable`.
///
/// No stale-while-revalidate cache yet: persisting last-priced plans needs a
/// new DB table or prefs keys plus staleness and currency rules, which is a
/// follow-up (see notes). Never hardcode prices instead — a figure the user
/// will not be charged is a false promise both stores reject.
final plansProvider = FutureProvider<List<Plan>>((ref) async {
  // The store has to know who is asking before it can answer: eligibility for
  // an introductory offer is per store account, and that is what `D4` renders.
  try {
    await ref
        .watch(billingConfiguredProvider.future)
        .timeout(const Duration(seconds: 8));
    return await ref
        .watch(billingProvider)
        .plans()
        .timeout(const Duration(seconds: 8));
  } on BillingUnavailable {
    return const [];
  } on BillingFailure {
    return const [];
  } on TimeoutException {
    return const [];
  } catch (_) {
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
      // The charge went through; only the local write can still fail, and
      // that is a different failure with a different fix, so it gets its own
      // toast rather than the generic "nothing was charged".
      try {
        await _apply(entitlement);
      } catch (e, s) {
        Reporter.instance.report(e, stack: s);
        if (context.mounted) {
          showToast(
            context,
            L.of(context).storePurchaseSucceededButNotSaved,
            critical: true,
          );
        }
      }

      _trackBuyOutcome(ref, entitlement: entitlement, planId: planId);

      // STRATEGY 7 · the store's eligibility answer may have changed (trial
      // consumed by this purchase): the cached plans would show a stale intro.
      // Re-fetch so `_eligibleFrom` reads the store, not the last session.
      ref.invalidate(plansProvider);

      if (!context.mounted) return;
      // Honor a locked-intent return (`?next=`) when unlocked; else trial →
      // confirmed, paid → home. Hard paywall preserved: locked stays put.
      final next = GoRouterState.of(context).uri.queryParameters['next'];
      if (entitlement.unlocked(ref.read(nowProvider)) &&
          next != null &&
          _isSafeReturn(next)) {
        GoRouter.of(context).go(next);
        return;
      }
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
        showToast(
          context,
          L.of(context).storeNoConnectionPurchase,
          critical: true,
        );
      }
    } on BillingPending {
      // Ask-to-Buy: the store has the order and is waiting for approval.
      // Saying "failed" here lied to a user whose card was about to be
      // charged. Nothing is granted yet — the gate stays as it is — and when
      // the store approves, the entitlement lands through the customer-info
      // push (`EntitlementSync` writes it to the same row a refresh does).
      if (context.mounted) {
        showToast(context, L.of(context).storePurchasePending);
      }
    } catch (e, s) {
      // `BillingFailure` and everything else. The user cannot act on the
      // difference between "the store said no" and "the entitlement would not
      // write", and both mean the same thing to them: it did not complete.
      Reporter.instance.report(e, stack: s);
      if (context.mounted) {
        showToast(context, L.of(context).storeFailedPurchase, critical: true);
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
      // As in [buy]: restored from the store, but the local write can still
      // fail on its own, with its own fix.
      try {
        await _apply(entitlement);
      } catch (e, s) {
        Reporter.instance.report(e, stack: s);
        if (context.mounted) {
          showToast(
            context,
            L.of(context).storePurchaseSucceededButNotSaved,
            critical: true,
          );
        }
      }

      _trackRestoreOutcome(ref, entitlement: entitlement);

      // STRATEGY 7 · restore path re-checks eligibility: a restored account
      // may have consumed its trial elsewhere, so the cached plans (and their
      // intro offers) are stale the moment this returns. Same re-fetch as buy.
      ref.invalidate(plansProvider);

      if (!context.mounted) return;
      showToast(
        context,
        entitlement.unlocked(ref.read(nowProvider))
            ? L.of(context).restored
            : L.of(context).nothingToRestore,
      );
    } on BillingCancelled {
      // As in [buy]: backing out is not an error.
    } on BillingUnavailable {
      if (context.mounted) {
        showToast(
          context,
          L.of(context).storeNoConnectionRestore,
          critical: true,
        );
      }
    } on BillingPending {
      // Unified with [buy]: Ask-to-Buy approval pending. Nothing granted yet;
      // the entitlement lands via EntitlementSync push when approved.
      if (context.mounted) {
        showToast(context, L.of(context).storePurchasePending);
      }
    } catch (e, s) {
      Reporter.instance.report(e, stack: s);
      if (context.mounted) {
        showToast(context, L.of(context).storeFailedRestore, critical: true);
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
    _trackManageTap();
    final opened = await _openManagementUrl(ref);
    if (opened || !context.mounted) return;
    showToast(context, L.of(context).storeManageUnavailable);
  }

  /// Cache the entitlement, clear any "not now", and start the trial clock.
  ///
  /// STRATEGY 5 · Day-0 win: entitlement cached + route cleared first (first
  /// value nudge), then the trial clock starts and `trialStarted {day: 0}`
  /// fires from [_trackBuyOutcome] in the same buy path. Day-0 reminder copy
  /// source is the lifecycle channel (`NotifyCategory.lifecycle` — trial
  /// start/end derived from `trialStartedAt` + store `expiresAt`).
  Future<void> _apply(Entitlement entitlement) async {
    final repo = ref.read(entitlementRepoProvider);
    // `read` never throws (missing row → `Entitlement.unknown`), so this is
    // the pre-write state for the win-back comparison below.
    final before = repo == null ? null : await repo.read();
    await repo?.save(entitlement);
    ref.read(paywallDismissedProvider.notifier).set(false);
    await ref.read(vanStateProvider.notifier).clearRoute();
    await _startTrialClock(ref, entitlement);
    // STRATEGY 7 · win-back conversion on the buy/restore path. The
    // refresh/push path reports through
    // `EntitlementSync._maybeFireConverted` instead.
    if (before != null) {
      _trackReactivated(ref, before: before, after: entitlement);
    }
  }
}

final purchaseControllerProvider =
    AsyncNotifierProvider<PurchaseController, void>(PurchaseController.new);
