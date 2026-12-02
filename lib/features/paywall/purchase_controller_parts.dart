part of 'purchase_controller.dart';

// P29 · funnel steps 4 and 7, fired where the store's answer is known —
// a purchase the store declined must not count, and this is the only
// place that can tell. `converted` was declared and never fired at all,
// so a paid (non-trial) conversion was invisible to the funnel.
//
// STRATEGY 5 · Day-0 win: `trialStarted` fires immediately on buy with
// `{plan, day: 0}` — the trial clock (`_startTrialClock` via `_apply`)
// starts in the same path, entitlement cached and route cleared first.
void _trackBuyOutcome(
  Ref ref, {
  required Entitlement entitlement,
  required String planId,
}) {
  final variant = ref.read(paywallVariantProvider).name;
  if (entitlement.state == EntitlementState.trial) {
    Analytics.instance.trackOnce(
      Event.trialStarted,
      params: {'variant': variant, 'plan': planId, 'day': 0},
    );
  } else {
    // `daysSinceInstall` is omitted rather than guessed when the install
    // predates the column — see `daysSinceInstallProvider`.
    final age = ref.read(daysSinceInstallProvider);
    Analytics.instance.trackOnce(
      Event.converted,
      params: {'variant': variant, 'plan': planId, 'daysSinceInstall': ?age},
    );
  }
}

// Funnel steps 4 and 7, as in [buy]: a restore that unlocks is a start
// or a conversion all the same, and `trackOnce` keeps it counted once.
void _trackRestoreOutcome(Ref ref, {required Entitlement entitlement}) {
  if (entitlement.unlocked(ref.read(nowProvider))) {
    final variant = ref.read(paywallVariantProvider).name;
    if (entitlement.state == EntitlementState.trial) {
      Analytics.instance.trackOnce(
        Event.trialStarted,
        params: {
          'variant': variant,
          'plan': entitlement.productId ?? 'restored',
          'day': 0,
        },
      );
    } else {
      final age = ref.read(daysSinceInstallProvider);
      Analytics.instance.trackOnce(
        Event.converted,
        params: {
          'variant': variant,
          'plan': entitlement.productId ?? 'restored',
          'daysSinceInstall': ?age,
        },
      );
    }
  }
}

// STRATEGY 7 · win-back conversion: a lapsed (expired) or cancelled (active
// but will-not-renew) install that just became paid again. Called from
// [_apply], which both [buy] and [restore] funnel through, so neither path
// can miss it; the refresh/push path reports through
// `EntitlementSync._maybeFireConverted` instead (mirrored condition there).
//
// `track`, not `trackOnce`: a second lapse-and-return is a second win-back,
// and collapsing it into the first would erase exactly the population this
// event exists to count.
void _trackReactivated(
  Ref ref, {
  required Entitlement before,
  required Entitlement after,
}) {
  if (after.state != EntitlementState.active) return;
  final wasLapsed =
      before.state == EntitlementState.expired ||
      ((before.state == EntitlementState.active ||
              before.state == EntitlementState.grace) &&
          !before.willRenew);
  if (!wasLapsed) return;
  Analytics.instance.track(
    Event.reactivated,
    params: {
      'variant': ref.read(paywallVariantProvider).name,
      'plan': after.productId ?? 'restored',
    },
  );
}

void _trackManageTap() {
  Analytics.instance.track(
    Event.gateTapped,
    params: {'feature': 'manageSubscription'},
  );
}

/// Opens the store's management URL. `launchUrl` reports failure by
/// returning false, not by throwing, so its result has to be read or an
/// unopenable URL looks identical to a successful one.
Future<bool> _openManagementUrl(Ref ref) async {
  try {
    final url = await ref.read(billingProvider).managementUrl();
    if (url == null) {
      Analytics.instance.track(
        Event.degraded,
        params: {'kind': 'manageUrlMissing'},
      );
    }
    return url != null &&
        await launchUrl(url, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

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
// Idempotent — `startTrial` keeps the first value, so a restore or a
// second purchase cannot move the date the notifications count from.
//
// Since ADR 0024 this is the *only* writer: the paywall and the summary
// screen used to call it speculatively to start the card-free free run,
// which meant the column recorded when the offer was seen rather than when
// a trial began.
Future<void> _startTrialClock(Ref ref, Entitlement entitlement) async {
  if (entitlement.state != EntitlementState.trial) return;
  final store = ref.read(notifyPrefsStoreProvider);
  if (store == null) {
    // No database (widget test): report, do not fail silently — a trial
    // without a clock fires lifecycle notifications against nothing.
    Reporter.instance.report(
      StateError('startTrialClock: no notify prefs store'),
    );
    return;
  }
  await markTrialStarted(store, at: ref.read(nowProvider));
}

/// Locked-intent return guard: only shell intents may resume after purchase.
/// Anything else (including absolute URLs) falls back to confirmed/home.
bool _isSafeReturn(String next) {
  final uri = Uri.tryParse(next);
  if (uri == null) return false;
  // Relative app paths only; reject absolute URLs and wildcards.
  if (uri.hasScheme || uri.hasAuthority) return false;
  return Routes.isKnownPath(uri.path) &&
      (uri.path == Routes.log ||
          uri.path == Routes.trial ||
          uri.path.startsWith('/service/'));
}
