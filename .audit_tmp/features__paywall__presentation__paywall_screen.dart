import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/account_providers.dart';
import '../../../app/brand.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../billing/billing_api.dart';
import '../../../l10n/app_localizations.dart';
import '../../onboarding/presentation/summary_screen.dart'
    show guessGap, guessProvider;
import '../../reveal/presentation/tune_screen.dart' show tuneDiscoveryProvider;
import '../paywall_variant.dart';
import '../purchase_controller.dart';
import 'offer.dart';

/// 08 · paywall (`D1`–`D4`). Dismissing it soft-locks home rather than walling
/// it — see `lockedProvider`, which is the only thing that dims the number.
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
  @override
  void initState() {
    super.initState();

    // **The free run starts when the offer is made, not when it is accepted.**
    //
    // The clock used to start only on a successful purchase, which meant it
    // never started for anyone who did not buy — and since the only other lock
    // input is a "not now" that is deliberately forgotten on relaunch, the soft
    // lock never engaged for them either. Dismiss, use, force-quit, repeat:
    // the product was free forever for anyone who declined it once.
    //
    // Idempotent, so the several routes onto this screen cannot move the end
    // date, and offline, because it is a local write.
    unawaited(beginFreeRun(ref.read(notifyPrefsStoreProvider)));

    // P29 · funnel step 3. Fired here rather than from `build`: a side effect
    // in build runs on discarded frames and in every widget test that pumps
    // this screen, and `trackOnce` would then quietly mark the event consumed
    // for reasons that have nothing to do with a user seeing anything.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Analytics.instance.trackOnce(
        Event.paywallShown,
        params: {
          'variant': ref.read(paywallVariantProvider).name,
          'trialEligible': _eligible,
        },
      );
    });
  }

  /// Whether the store will actually honour an introductory offer. One rule,
  /// used by the analytics snapshot in `initState` and the live `build` — the
  /// two used to be separate copies that could disagree.
  bool _eligibleFrom(List<Plan> plans) {
    final forced = widget.trialEligible;
    if (forced != null) return forced;
    if (plans.isNotEmpty) return plans.any((p) => p.introOffer != null);
    return !(ref.read(entitlementProvider).asData?.value.trialConsumed ??
        false);
  }

  bool get _eligible =>
      _eligibleFrom(ref.read(plansProvider).asData?.value ?? const []);

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(vanStateProvider);
    final a = ref.watch(autonomyProvider);
    final logs = ref.watch(logCountProvider);
    final f = ref.watch(formatsProvider);
    final variant = ref.watch(paywallVariantProvider);
    final plans = ref.watch(plansProvider).asData?.value ?? const [];
    final l = L.of(context);

    // Watches (not reads) the same inputs `_eligibleFrom` uses, so the value
    // stays live as the store answers.
    ref.watch(entitlementProvider);
    final eligible = _eligibleFrom(plans);

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                // P25 · an icon with no label is a button that announces
                // itself as "button" and nothing else. This one dismisses the
                // paywall into the soft lock, which is the least guessable
                // outcome on the screen, so the hint says so.
                icon: const Icon(Icons.close, color: C.dim, size: 20),
                tooltip: l.paywallClose,
                onPressed: () {
                  Analytics.instance.track(
                    Event.paywallDismissed,
                    params: {'variant': variant.name},
                  );
                  ref.read(paywallDismissedProvider.notifier).set(true);
                  context.go(Routes.home);
                },
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
                children: [
                  // Only when a rig was actually chosen: `rigShort` falls back
                  // to 'Sprinter', and "✓ Sprinter — set up" for a van the
                  // user never picked is an invented fact on a purchase
                  // screen.
                  if (v.rig != null) ...[
                    _SetUpChip(rig: v.rigShort),
                    const SizedBox(height: 14),
                  ],
                  if (!eligible) ...[
                    Text(
                      l.paywallWelcomeBack(logs),
                      style: sans(size: 13, color: C.muted),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text(
                    l.paywallHeadline(f.duration(a.totalHours)),
                    style: sans(
                      size: 28,
                      weight: FontWeight.w600,
                      height: 1.15,
                      spacing: -0.6,
                    ),
                  ),
                  const SizedBox(height: 6),
                  // The constraint, carried through from the reveal. It is the
                  // product's whole thesis — the binding resource is rarely
                  // the one people expect — and until now the purchase screen
                  // was the only place in the arc that did not say it. Derived
                  // by `Autonomy.verdict`, not written here, so it stays true
                  // for every van rather than for the one in the mock.
                  Text(
                    a.verdict.$1,
                    style: sans(size: 17, weight: FontWeight.w500),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    variantSubhead(l, variant),
                    style: sans(size: 17, color: C.muted),
                  ),
                  const SizedBox(height: 18),
                  const _Guess(),
                  const _Discovery(),
                  // The offer sits *above* the benefit list, not below it.
                  // The list is seven items long and reads as reinforcement;
                  // burying the price and the button under all of it means the
                  // one person who arrived already decided has to scroll past
                  // an argument they have finished having.
                  Offer(eligible: eligible),
                  const SizedBox(height: 22),
                  const _Benefits(),
                  const SizedBox(height: 4),
                  // Deliberately empty. There was a testimonial here —
                  // a written quote attributed to a "Sprinter full-timer · 14
                  // months on the road" — and no such person exists, because
                  // the app has never shipped. Inventing an endorsement on the
                  // purchase screen is misleading content under both stores'
                  // review guidelines and an FTC endorsement problem in the US.
                  //
                  // Everything else in this codebase refuses to show a number
                  // it cannot derive; `TrialSheet` drops one of its designed
                  // stats for exactly that reason. This screen holds the same
                  // line now. Put a real quote here when there is one, with
                  // permission to use it.
                  const _WhatItActuallyDoes(),
                  const SizedBox(height: 18),
                  const _LegalLinks(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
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
/// Absent when they moved nothing, which is the common case and must not leave
/// a gap. See `tuneDiscoveryProvider` — session-scoped, never persisted.
/// The gap between what they guessed before the reveal and what the model
/// returned — the same prediction error the reveal already showed them once,
/// held up again at the moment it has to be worth paying to close.
///
/// Sits above [_Discovery] because it is the older and deeper commitment: the
/// guess was made before they had seen anything, the what-if a screen ago.
///
/// Absent when [guessGap] returns null — they either never guessed, or guessed
/// right. Showing "you were 4 hours out" to someone who was essentially correct
/// argues the opposite of what this panel is for.
class _Guess extends ConsumerWidget {
  const _Guess();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final guess = ref.watch(guessProvider);
    final formats = ref.watch(formatsProvider);
    final total = ref.watch(autonomyProvider).totalHours;

    final gap = guessGap(guess, total, formats);
    if (gap == null || guess == null) return const SizedBox.shrink();

    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.guessGapTitle(gap.delta),
              style: sans(size: 14, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              l.guessGap(guess.display, formats.duration(total)),
              style: sans(size: 14, color: C.muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _Discovery extends ConsumerWidget {
  const _Discovery();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final found = ref.watch(tuneDiscoveryProvider);
    if (found == null) return const SizedBox.shrink();

    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l.tuneDiscoveryTitle,
              style: sans(size: 14, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              l.tuneDiscovery(
                found.label,
                found.display,
                ref.watch(formatsProvider).duration(found.totalHours),
              ),
              style: sans(size: 14, color: C.muted, height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  // Order matters, and it is not a feature list sorted by size.
  //
  // "It learns your van" leads because it is what the reveal and the explainer
  // both just primed — log your fills and this gets specific to you — and
  // because it is the one benefit the honesty of the hero number actually
  // depends on. Then the number staying true, then the week, then the map:
  // roughly the order in which a real trip makes each one matter.
  //
  // Every line here is a thing this app does, checkable on a screen the user
  // can reach. Nothing claims a saving, a statistic or an outcome in the
  // world — see the note where the invented testimonial used to be.
  static List<(String, String)> _itemsFor(L l) => [
    (l.benefitLearnsTitle, l.benefitLearnsBody),
    (l.benefitLiveTitle, l.benefitLiveBody),
    (l.benefitPlanTitle, l.benefitPlanBody),
    (l.benefitWaterTitle, l.benefitWaterBody),
    (l.benefitAheadTitle, l.benefitAheadBody),
    (l.benefitElectricsTitle, l.benefitElectricsBody),
    (l.benefitOfflineTitle, l.benefitOfflineBody),
  ];

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(
          L.of(context).benefitsEyebrow,
          style: mono(size: 11, spacing: 3),
        ),
      ),
      for (final (t, d) in _itemsFor(L.of(context)))
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('—', style: sans(size: 13, color: C.accent, height: 1.7)),
              const SizedBox(width: 10),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    style: sans(size: 14, color: C.muted, height: 1.45),
                    children: [
                      TextSpan(
                        text: t,
                        style: sans(size: 14, weight: FontWeight.w600),
                      ),
                      TextSpan(text: ' · $d'),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

/// What replaced the invented testimonial: a statement about this app that is
/// true by construction and checkable on the next screen.
class _WhatItActuallyDoes extends ConsumerWidget {
  const _WhatItActuallyDoes();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(logCountProvider);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            L.of(context).everythingStaysYoursTitle,
            style: sans(size: 14, weight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          Text(
            logs == 0
                ? L.of(context).everythingStaysYoursEmpty
                : L.of(context).everythingStaysYours(logs),
            style: sans(size: 14, color: C.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _LegalLinks extends ConsumerWidget {
  const _LegalLinks();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    // Restore shares the purchase controller, so this also covers "restore
    // while a purchase is in flight". N taps used to be N concurrent
    // `restore()` calls, each racing to write the entitlement and each firing
    // its own toast.
    final busy = ref.watch(purchaseControllerProvider).isLoading;

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 18,
      runSpacing: 8,
      children: [
        // Restore is a real call, not a label. A user reinstalling on a new
        // phone with no signal gets told so rather than silently nothing —
        // which is the review-rejection version of this button.
        _Link(
          busy ? l.restoring : l.restorePurchases,
          onTap: () {
            if (ref.read(purchaseControllerProvider).isLoading) return;
            unawaited(
              ref
                  .read(purchaseControllerProvider.notifier)
                  .restore(context: context),
            );
          },
        ),
        _Link(l.terms, onTap: () => unawaited(_open(context, termsUrl))),
        _Link(l.privacy, onTap: () => unawaited(_open(context, privacyUrl))),
      ],
    );
  }

  /// Both stores require these to be reachable, so a link that silently does
  /// nothing is a review note as well as a dead end. `launchUrl` returns false
  /// when nothing on the device can handle the URL — a locked-down work
  /// profile, a device with no browser — and the user is told rather than left
  /// tapping.
  static Future<void> _open(BuildContext context, Uri url) async {
    final opened = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      showToast(context, L.of(context).couldNotOpen('$url'));
    }
  }
}

/// A text link with a real target.
///
/// The bare `GestureDetector` around bare `Text` this replaces gave "Restore
/// purchases" — a control both stores require to be present and usable — a hit
/// area the height of its own x-height, about 12 px. `QuietButton` in the
/// design system already solved this; this is the same 14 dp of padding, and
/// the same `FocusableActionDetector` underneath, so the link is reachable by
/// keyboard and by Switch Control too.
class _Link extends StatelessWidget {
  const _Link(this.label, {required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => TextLink(
    label,
    onTap: onTap,
    style: sans(size: 12, color: C.dim),
  );
}
// x
