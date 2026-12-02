import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vantera_domain/vantera_domain.dart'
    show Entitlement, EntitlementState;
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/account_providers.dart';
import '../../../app/brand.dart';
import '../../../app/clock.dart';
import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../billing/billing_api.dart';
import '../../../diagnostics/reporter.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_bridges.dart';
import '../../onboarding/presentation/summary_screen.dart'
    show guessGap, guessProvider;
import '../../reveal/presentation/tune_screen.dart' show tuneDiscoveryProvider;
import '../paywall_variant.dart';
import '../purchase_controller.dart';
import 'offer.dart';

part 'paywall_parts.dart';
part 'paywall_chrome.dart';

/// 08 · paywall (`D1`–`D4`). Since ADR 0024 dismissing it lands on a gated
/// home rather than a dimmed one — see `lockedProvider`, still the only thing
/// in the app that decides access.
class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({this.trialEligible, super.key});

  /// Forces the trial-ineligible (`D4`) rendering. Null — the normal case —
  /// means "ask the store", which is the only party that actually knows: it
  /// decides eligibility per Apple ID / Google account across every app this
  /// developer ships, so a locally computed guess offers a free week the store
  /// then refuses at the till.
  final bool? trialEligible;

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  /// STRATEGY 4 · multi-page paywall (value map → trial-anxiety → purchase).
  /// PageController + index. PageView allows swipe; Continue CTA also pages
  /// forward. Analytics `paywallPageViewed` uses 1-based index.
  final _pages = PageController();
  int _page = 0;

  void _trackPageViewed(int index) {
    Analytics.instance.track(
      Event.paywallPageViewed,
      params: {
        'index': index + 1,
        'variant': ref.read(paywallVariantProvider).name,
      },
    );
  }

  void _onPageChanged(int index) {
    setState(() => _page = index);
    _trackPageViewed(index);
    // Sticky bar only matters on the purchase page (index 2), where the
    // Offer sits at the foot of a scroll view — same measurement as before.
    if (index == 2) _onScroll();
  }

  void _goNext() {
    final from = _page;
    if (from >= 2) return;
    Analytics.instance.track(
      Event.paywallPageContinued,
      params: {
        'fromIndex': from + 1,
        'variant': ref.read(paywallVariantProvider).name,
      },
    );
    _pages.animateToPage(
      from + 1,
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOut,
    );
  }

  @override
  void initState() {
    super.initState();
    trackFunnelRoute(Routes.paywall);

    // P29 · funnel step 3. Fired here rather than from `build`: a side effect
    // in build runs on discarded frames and in every widget test that pumps
    // this screen, and `trackOnce` would then quietly mark the event consumed
    // for reasons that have nothing to do with a user seeing anything.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // The offer is at the foot of the page, so on arrival it is off screen
      // and the sticky bar has to be up before the first scroll — otherwise
      // the price is invisible and unreachable until the user happens to drag.
      _measureOffer();
      _trackPageViewed(0);
      Analytics.instance.trackOnce(
        Event.paywallShown,
        params: {
          'variant': ref.read(paywallVariantProvider).name,
          'trialEligible': _eligible,
          'wallShown': wallAvailable(ref.read(autonomyProvider)),
        },
      );
      // STRATEGY 2 · the gate's own verdict: true when the funnel reached the
      // number first (live step or stored draft in the post-reveal beats). A
      // false here is a bug report — the paywall fired before first value.
      const postReveal = {
        Routes.reveal,
        Routes.tune,
        Routes.explain,
        Routes.location,
      };
      final liveStep = ref.read(vanStateProvider.notifier).step;
      final storedStep = ref.read(resumedProfileProvider)?.step;
      Analytics.instance.track(
        Event.paywallTriggeredAfterValue,
        params: {
          'variant': ref.read(paywallVariantProvider).name,
          'afterReveal':
              (liveStep != null && postReveal.contains(liveStep)) ||
              (storedStep != null && postReveal.contains(storedStep)),
        },
      );
    });
  }

  /// Whether the store will actually honour an introductory offer. One rule,
  /// used by the analytics snapshot in `initState` and the live `build` — the
  /// two used to be separate copies that could disagree.
  ///
  /// STRATEGY 5 · annual-only trial (7-day on Annual, none on Monthly).
  /// Only an annual plan (`period == 'year'`) with an `introOffer` counts —
  /// a monthly `introOffer` from a misconfigured store never makes the
  /// paywall eligible and never surfaces trial language.
  bool _eligibleFrom(List<Plan> plans) {
    final forced = widget.trialEligible;
    if (forced != null) return forced;
    if (plans.isNotEmpty) {
      return plans.any((p) => p.period == 'year' && p.introOffer != null);
    }
    return !(ref.read(entitlementProvider).asData?.value.trialConsumed ??
        false);
  }

  bool get _eligible =>
      _eligibleFrom(ref.read(plansProvider).asData?.value ?? const []);

  /// STRATEGY 7 · win-back surface rule. Expired outright, or active/grace
  /// with renewal switched off (cancelled: paid through the period, will not
  /// renew). iOS 18+ StoreKit win-back offers need no client branch — see
  /// `RevenueCatBilling.refresh`.
  bool _isWinback(Entitlement? e) =>
      e != null &&
      (e.state == EntitlementState.expired ||
          ((e.state == EntitlementState.active ||
                  e.state == EntitlementState.grace) &&
              !e.willRenew));

  /// Tracks the real [Offer] so the sticky bar can know when it has left the
  /// screen, rather than guessing from a pixel threshold. A threshold works at
  /// the default text size and at no other: the same scroll offset is halfway
  /// down the offer at 1× and three sections past it at 3×.
  final _offerKey = GlobalKey();
  final _scroll = ScrollController();

  /// Whether the buy button is currently off screen. True until measured
  /// on-screen: the offer sits at the foot, so off-screen is the safe
  /// initial (sticky bar visible from the first frame, no flash).
  bool _offerGone = true;

  /// Whether a measurement is already queued for the next frame — see
  /// [_StickyCtaBehaviour._onScroll].
  bool _measureQueued = false;

  /// Funnel step 3b guard: [Event.paywallReady] fires once per screen session
  /// via `track` (not `trackOnce`, which persists per install). Set on the
  /// first non-loading plans build — the loading → priced|empty transition
  /// observed as a rebuild — and never reset, so rebuilds (plan select,
  /// purchase spinner) cannot double-count.
  bool _paywallReadyFired = false;

  /// STRATEGY 5 guard: `trialEligibleSuppressed` fires once per screen
  /// session when monthly carries an `introOffer` the UI suppresses.
  bool _suppressedFired = false;

  /// STRATEGY 7 guard: `winbackShown` fires once per screen session when the
  /// win-back surface (welcome-back copy + manage link) renders.
  bool _winbackFired = false;

  /// Pinned post-load variant: the experiment arm must not switch mid-read
  /// if Flags hydrate late. Set on the first settled plans build.
  PaywallVariant? _pinnedVariant;

  /// `setState` is protected and an extension is not a subclass of `State`, so
  /// the one line that actually mutates has to live in the class.
  void _setOfferGone(bool gone) {
    if (gone != _offerGone) setState(() => _offerGone = gone);
  }

  @override
  void dispose() {
    _pages.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(vanStateProvider);
    final a = ref.watch(autonomyProvider);
    final logs = ref.watch(logCountProvider);
    final f = ref.watch(formatsProvider);
    // Pinned post-load: the arm must not switch mid-read if Flags hydrate
    // late. Always watched (rebuild signal) but displayed pinned.
    final liveVariant = ref.watch(paywallVariantProvider);
    final variant = _pinnedVariant ??= liveVariant;
    final plansAsync = ref.watch(plansProvider);
    final plans = plansAsync.asData?.value ?? const [];
    final l = L.of(context);

    // Skeleton until settled: eligible guesses from trialConsumed before the
    // store answers, flashing D4 vs trial copy. While loading, neither gated
    // row renders; Offer already shows checkingPrices.
    ref.watch(entitlementProvider);
    final settled = !plansAsync.isLoading;
    final eligible = settled ? _eligibleFrom(plans) : false;

    // STRATEGY 7 · win-back: expired, or still paid-through but cancelled
    // (`willRenew == false` — cf. `StoreEvents.cancel`). The condition does
    // not assume ineligibility: a lapsed install the store still calls
    // eligible gets the welcome back all the same.
    final winback =
        settled &&
        _isWinback(ref.read(entitlementProvider).asData?.value);
    if (winback && !_winbackFired) {
      _winbackFired = true;
      final variantName = variant.name;
      // Post-frame: no side effect inside build. No identity retry (cf.
      // paywallReady): plans only settle after `billingConfigured`, which
      // needs identity, so the install id — and hence `variant` — is set.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        Analytics.instance.track(
          Event.winbackShown,
          params: {'variant': variantName},
        );
      });
    }

    // STRATEGY 5 · monthly trial suppression signal. The store should never
    // return `introOffer` on monthly; if it does, the UI suppresses it and
    // this records the misconfig once per screen session.
    if (settled && !_suppressedFired) {
      final monthlyTrial = plans.any(
        (p) => p.period == 'month' && p.introOffer != null,
      );
      if (monthlyTrial) {
        _suppressedFired = true;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          Analytics.instance.track(
            Event.trialEligibleSuppressed,
            params: {'plan': 'monthly', 'reason': 'annual_only'},
          );
        });
      }
    }

    // P29 · funnel step 3b. The opener (`paywallShown`) fired pre-plans from
    // `initState`, which stays untouched; this is the resolution, on the first
    // non-loading plans build — the loading → priced|empty transition observed
    // as a rebuild. Deferred post-frame so no side effect runs inside build,
    // and the `_paywallReadyFired` guard keeps it to once per screen session.
    if (!plansAsync.isLoading && !_paywallReadyFired) {
      _paywallReadyFired = true;
      final storeState = plans.isNotEmpty ? 'priced' : 'empty';
      final variantName = variant.name;
      void sendReady() => Analytics.instance.track(
        Event.paywallReady,
        params: {'storeState': storeState, 'variant': variantName},
      );
      if ((Analytics.installIdProvider?.call() ?? '').isEmpty) {
        // Variant-suppressed at first render: retry once when identity
        // arrives instead of dropping. Armed here in build (`ref.listen`
        // only works during build); the send stays post-frame so the
        // variant provider's rebuild sets installId first.
        var done = false;
        ref.listen(identityProvider, (_, next) {
          if (!mounted || done) return;
          if ((next.asData?.value?.anonymousId ?? '').isEmpty) return;
          done = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (!mounted) return;
            sendReady();
          });
        });
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          sendReady();
        });
      }
    }

    // STRATEGY 4 · quiz injection: VanState has no `goal` field — the
    // closest quiz answers are the picked rig + crew. `rigShort` falls back
    // to 'Sprinter', so only personalize when a rig was actually chosen
    // (`v.rig != null`, same guard as `_SetUpChip`); otherwise generic.
    final personalizedHeadline = v.rig != null
        ? 'Your off-grid estimate for your ${v.rigShort} is ready — ${l.paywallHeadline(f.duration(a.totalHours))}'
        : l.paywallHeadline(f.duration(a.totalHours));

    Widget pageConstrain(Widget child) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: child,
        ),
      ),
    );

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(
          children: [
            const _PaywallTopBar(),
            _PaywallDots(index: _page),
            Expanded(
              child: PageView(
                controller: _pages,
                onPageChanged: _onPageChanged,
                children: [
                  // Page 1 · Value map: personalized headline + variant
                  // subhead + the one revealed-path summary (_Proof).
                  ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      pageConstrain(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Only when a rig was actually chosen: `rigShort` falls back
                            // to 'Sprinter', and "✓ Sprinter — set up" for a van the
                            // user never picked is an invented fact on a purchase
                            // screen.
                            if (v.rig != null) ...[
                              _SetUpChip(rig: v.rigShort),
                              const SizedBox(height: 14),
                            ],
                            if (settled && (!eligible || winback)) ...[
                              Text(
                                l.paywallWelcomeBack(logs),
                                style: sans(size: 13, color: C.muted),
                              ),
                              // STRATEGY 7 · win-back: the lapsed reader's
                              // fastest way back is the store's own
                              // subscription page (re-enable without picking
                              // a plan again). Existing copy, existing
                              // `manage()` path — no new strings.
                              if (winback)
                                _Link(
                                  l.managePlan,
                                  onTap: () {
                                    unawaited(
                                      ref
                                          .read(
                                            purchaseControllerProvider
                                                .notifier,
                                          )
                                          .manage(context: context),
                                    );
                                  },
                                ),
                              const SizedBox(height: 10),
                            ],
                            ..._paywallIntro(
                              headline: personalizedHeadline,
                              verdict: verdictText(l, a).$1,
                              subhead: variantSubhead(l, variant),
                              promise: l.paywallPromise,
                            ),
                            const SizedBox(height: 18),
                            // One proof, not two stacked panels — see [_Proof].
                            const _Proof(),
                            const _Benefits(),
                          ],
                        ),
                      ),
                    ],
                  ),
                  // Page 2 · Trial-anxiety reducer: 3 honest bullets reusing
                  // existing l10n (no new strings — l10n read-only).
                  // NOTE: no "reminder before charge" bullet: the app sends
                  // no trial/renewal notification (see _TrialTimeline +
                  // noChargeText), and promising one it never sends is the
                  // dark pattern this screen refuses. trialEndsWhat names
                  // the store's own renewal mail path via cancel-in-Settings.
                  ListView(
                    padding: EdgeInsets.zero,
                    children: [
                      pageConstrain(
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              l.trialTimelineEyebrow,
                              style: mono(size: 11, spacing: 3),
                            ),
                            const SizedBox(height: 12),
                            if (eligible) ...[
                              const _TrialTimeline(),
                              const SizedBox(height: 18),
                            ],
                            _AnxietyBullet(text: l.noChargeToday),
                            _AnxietyBullet(text: l.trialEndsWhat),
                            _AnxietyBullet(text: l.gateKeepsYourData),
                          ],
                        ),
                      ),
                    ],
                  ),
                  // Page 3 · Purchase = existing Offer (2-plan toggle only:
                  // annual + monthly cards, disclosure, single buy button)
                  // + offline way out + legal links.
                  NotificationListener<ScrollNotification>(
                    onNotification: (_) {
                      _onScroll();
                      return false;
                    },
                    child: ListView(
                      controller: _scroll,
                      padding: EdgeInsets.zero,
                      children: [
                        pageConstrain(
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Offer(key: _offerKey, eligible: eligible),
                              if (settled && plans.isEmpty)
                                const _OfflineBack(),
                              const SizedBox(height: 18),
                              const _LegalLinks(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Pages 1-2: single Continue paging forward. Last page: the
            // sticky scroll-to-plans bar whenever the real offer is off
            // screen (preserved _StickyCtaBehaviour); the Offer's own buy
            // button stays the single purchase control — the bar never buys.
            if (_page < 2)
              _ContinueBar(onTap: _goNext)
            else if (_offerGone)
              _StickyCta(onTap: _scrollToOffer),
          ],
        ),
      ),
    );
  }
}

/// Where the sticky bar comes from and where it goes.
///
/// An extension for the same reason `_RevealChoreography` is one: this is a
/// self-contained mechanism rather than part of the screen's shape, and the
/// build method above is long enough already.
extension _StickyCtaBehaviour on _PaywallScreenState {
  /// **Measured after the frame, never inside the notification.**
  ///
  /// A `ScrollNotification` is not always dispatched from a safe moment: a
  /// viewport whose content extent changes corrects its offset *during*
  /// layout, and the scroll-start notification that follows arrives with
  /// `RenderBox.size` still off limits — so `localToGlobal` throws. That is
  /// not a hypothetical, it is what moving the offer to the foot of the page
  /// did. One queued measurement per frame, coalesced, which is also cheaper
  /// than measuring per notification.
  void _onScroll() {
    if (_measureQueued) return;
    _measureQueued = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measureQueued = false;
      if (mounted) _measureOffer();
    });
  }

  /// One `RenderBox` lookup and a comparison, no layout. Guarded on a change
  /// so it does not call `setState` sixty times a second while the value stays
  /// the same.
  ///
  /// Off screen in *either* direction, because the offer is at the foot of the
  /// page now rather than near the top: not built at all (a `ListView` only
  /// lays out what is near the viewport, so this is the normal state on
  /// arrival), or below the fold, or scrolled off the top on the way back up.
  void _measureOffer() {
    if (!mounted) return;
    try {
      final ctx = _offerKey.currentContext;
      final box = ctx?.findRenderObject() as RenderBox?;
      if (box == null || !box.attached) return _setOfferGone(true);
      final top = box.localToGlobal(Offset.zero).dy;
      _setOfferGone(
        top + box.size.height < 0 || top > MediaQuery.sizeOf(ctx!).height,
      );
    } catch (e, s) {
      // A measurement must never crash the paywall: `localToGlobal` throws
      // when layout is mid-correction (see [_onScroll]), and the sticky bar's
      // fallback is to show the scroll-to-plans affordance.
      Reporter.instance.report(e, stack: s);
      if (mounted) _setOfferGone(true);
    }
  }

  /// Back to the plans, animated, so the jump is legible as movement rather
  /// than as the screen changing underneath.
  void _scrollToOffer() {
    final ctx = _offerKey.currentContext;
    if (ctx == null) return;
    unawaited(
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOut,
        alignment: 0.1,
      ),
    );
  }
}

/// STRATEGY 4 · progress dots (1-3) + Continue paging forward.
/// Dots are display-only; Continue is the single paging control on pages
/// 1-2, reusing `onboardingContinue` (no new l10n).
class _PaywallDots extends StatelessWidget {
  const _PaywallDots({required this.index});

  final int index;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 8),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < 3; i++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i == index ? C.accent : C.border,
            ),
          ),
      ],
    ),
  );
}

/// STRATEGY 4 · Continue bar: same chrome as [_StickyCta], paging forward.
class _ContinueBar extends StatelessWidget {
  const _ContinueBar({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
    decoration: const BoxDecoration(
      color: C.bg,
      border: Border(top: BorderSide(color: C.border)),
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: AccentButton(L.of(context).onboardingContinue, onTap: onTap),
      ),
    ),
  );
}

/// STRATEGY 4 · one trial-anxiety bullet. Plain text reusing existing l10n.
class _AnxietyBullet extends StatelessWidget {
  const _AnxietyBullet({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('—', style: sans(size: 13, color: C.accent, height: 1.7)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(text, style: sans(size: 14, color: C.muted, height: 1.45)),
        ),
      ],
    ),
  );
}

/// The pinned bar that takes you back to the price.
class _StickyCta extends StatelessWidget {
  const _StickyCta({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
    decoration: const BoxDecoration(
      color: C.bg,
      border: Border(top: BorderSide(color: C.border)),
    ),
    child: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: AccentButton(L.of(context).paywallSeePlans, onTap: onTap),
      ),
    ),
  );
}

class _SetUpChip extends StatelessWidget {
  const _SetUpChip({required this.rig});

  final String rig;

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: C.panel,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: C.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('✓ ', style: mono(size: 11, color: C.ok)),
          // Flexible, not fixed: at accessibility text sizes "Mercedes
          // Sprinter L2H2 — set up" is wider than the screen, and a chip that
          // overflows loses the tick as well as the name.
          Flexible(
            child: Text(
              L.of(context).paywallSetUp(rig),
              style: mono(size: 11, color: C.muted),
            ),
          ),
        ],
      ),
    ),
  );
}

/// What the user found on the tune screen, quoted back.
///
/// Every other line on this screen is a claim about what the app will do
/// later. This one is arithmetic the user performed themselves two screens
/// ago, run by the same `computeAutonomy` as the hero number — so it cannot
/// overstate the product, and it is the only proof here that does not require
/// taking our word for anything.
///
/// **One** piece of proof, quoted back from something the user actually did.
///
/// This used to be two stacked panels — the guess gap and the what-if
/// discovery — and both do the same job. Two of them is two paragraphs of
/// personalisation between the headline and the price, on a screen that gets
/// about five seconds before the thumb decides. The second panel was not
/// adding a second argument, it was delaying the first one.
///
/// The what-if wins when there is one. Both are the user's own arithmetic, but
/// the guess is something they *said* and the discovery is something they
/// *did*, one screen ago, by dragging a slider and watching the number answer.
/// Neither can overstate the product: both come out of the same
/// `computeAutonomy` as the hero number.
///
/// Renders nothing when there is neither — they moved no slider and either
/// never guessed or guessed right. The verdict line above already carries the
/// surprise, and "you were 4 hours out" to somebody who was essentially correct
/// argues against this panel rather than for it.
