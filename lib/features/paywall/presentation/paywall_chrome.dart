// The paywall's chrome: the top bar, the argument above the price, and the
// tail below the offer. Split out of `paywall_screen.dart` next to
// `paywall_parts.dart` for the same reason — file size — and a `part` for the
// same reason as those: everything here is private to this screen.
//
// The intro and the tail are list functions rather than widgets so the
// render tree is untouched: wrapping the inlined `Text`s in a `Column`
// would change their horizontal constraints, while spreading the same list
// into the parent's `children` changes nothing but where the lines live.
part of 'paywall_screen.dart';

/// Debug skip on the left, close on the right.
class _PaywallTopBar extends ConsumerWidget {
  const _PaywallTopBar();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final variant = ref.watch(paywallVariantProvider);
    return Row(
      children: [
        // **Debug builds only**, and absent from a release binary —
        // `kDebugMode` is a const, so this whole subtree folds away.
        // Deliberately ugly and unlocalised: an English literal in a
        // warning colour cannot be mistaken for shipped UI, and adding
        // it to the ARB would put the string in the release bundle
        // that the widget itself is compiled out of.
        if (kDebugMode)
          // Unscaled: at accessibility XXL the label is wider than the
          // row and pushes the close button off the screen. Dev chrome
          // does not owe dynamic type anything, and the alternative —
          // giving it a flex — makes the release layout depend on a
          // widget that is not in the release build.
          MediaQuery.withNoTextScaling(
            child: TextButton(
              onPressed: () {
                ref.read(debugSkipPaywallProvider.notifier).set(true);
                // Otherwise a previous "not now" keeps the gates shut
                // and the skip looks broken.
                ref.read(paywallDismissedProvider.notifier).set(false);
                context.go(Routes.home);
              },
              child: Text(
                'SKIP PAYWALL · DEBUG',
                style: mono(size: 11, color: C.lpg),
              ),
            ),
          ),
        const Spacer(),
        // P25 · an icon with no label is a button that announces
        // itself as "button" and nothing else. This one dismisses the
        // paywall onto a gated home, which is the least guessable
        // outcome on the screen, so the hint says so —
        // `paywallCloseHint` was written for exactly this and was
        // reaching nobody: the tooltip carries the label, and there
        // was no hint at all.
        Semantics(
          hint: l.paywallCloseHint,
          child: IconButton(
            icon: const Icon(Icons.close, color: C.dim, size: 20),
            tooltip: l.paywallClose,
            onPressed: () {
              // Dismiss loop cap: max 2/session, then the close stops
              // dismissing (hard paywall preserved). No new copy: l10n is
              // read-only in Stream B; staying put is the signal.
              if (ref.read(paywallDismissCountProvider) >=
                  kMaxPaywallDismissals) {
                Analytics.instance.track(
                  Event.paywallDismissed,
                  params: {'variant': variant.name},
                );
                // The hard gate held: the X stayed on the offer.
                Analytics.instance.track(
                  Event.hardGateHit,
                  params: {'source': 'cap'},
                );
                return;
              }
              Analytics.instance.track(
                Event.paywallDismissed,
                params: {'variant': variant.name},
              );
              ref.read(paywallDismissCountProvider.notifier).increment();
              ref.read(paywallDismissedProvider.notifier).set(true);
              ref
                  .read(paywallLastDismissedAtProvider.notifier)
                  .set(ref.read(nowProvider));
              unawaited(ref.read(vanStateProvider.notifier).clearRoute());
              context.go(Routes.home);
            },
          ),
        ),
      ],
    );
  }
}

/// The argument: the user's own number, the constraint behind it, why it
/// matters, and what a subscription does. Headline first, price nowhere.
List<Widget> _paywallIntro({
  required String headline,
  required String verdict,
  required String subhead,
  required String promise,
}) => [
  Text(
    headline,
    style: sans(size: 28, weight: FontWeight.w600, height: 1.15, spacing: -0.6),
  ),
  const SizedBox(height: 6),
  // The constraint, carried through from the reveal. It is the
  // product's whole thesis — the binding resource is rarely
  // the one people expect — and until now the purchase screen
  // was the only place in the arc that did not say it. Derived
  // by `Autonomy.verdict`, not written here, so it stays true
  // for every van rather than for the one in the mock.
  Text(verdict, style: sans(size: 17, weight: FontWeight.w500)),
  const SizedBox(height: 4),
  Text(subhead, style: sans(size: 17, color: C.muted)),
  const SizedBox(height: 10),
  // **What is actually for sale**, said once, above the
  // price. Everything above this line is the user's own
  // number restated; everything below it is the offer — and
  // until now the two met with nothing in between, so the
  // first plain statement of what a subscription does sat
  // under "WHAT YOU GET", below the buy button, in the half
  // of the screen a decided reader never reaches.
  //
  // Not a variant: the A/B arms above are three ways of
  // saying *why*, and this is the *what*. Rotating it would
  // make the experiment unreadable.
  Text(promise, style: sans(size: 15, color: C.muted, height: 1.45)),
];

/// Proof, benefits, trial timeline, offer, legal links — everything below
/// the argument, in page order.
// ignore: unused_element
List<Widget> _paywallTail({
  required bool eligible,
  required Key offerKey,
  required bool showOfflineBack,
}) => [
  // One proof, not two stacked panels — see [_Proof].
  const _Proof(),
  // **Argument first, price last.** The offer used to sit
  // here, above the benefit list, on the theory that somebody
  // arriving already decided should not have to scroll past
  // an argument they had finished having. That reader is
  // served better by the sticky bar below, which is on screen
  // from the first frame and puts the price one tap away —
  // and it cost every *undecided* reader the normal order of
  // a purchase page: what it is, what you get, what it costs,
  // buy. Being asked for money before being told what for is
  // the thing this screen most needed to stop doing.
  const _Benefits(),
  const SizedBox(height: 22),
  // Only when there is actually a trial to describe. A
  // timeline with no free days on it is three rows saying
  // "you are charged today" at length.
  //
  // Directly above the offer, because it is the answer to the
  // question the price is about to raise.
  if (eligible) ...[const _TrialTimeline(), const SizedBox(height: 22)],
  Offer(key: offerKey, eligible: eligible),
  // Offline fallback: when the store never priced the offer (!priced &&
  // !loading at the screen = settled && empty), the buy stays disabled and
  // priceUnreachable+Retry sits inside Offer. This is the way out alongside
  // it — back to the number — reusing existing l10n, no new strings.
  if (showOfflineBack) const _OfflineBack(),
  // Deliberately empty, twice over.
  //
  // A testimonial used to sit here — a quote attributed to a
  // "Sprinter full-timer · 14 months on the road", and no such
  // person exists, because the app has never shipped. An
  // invented endorsement on the purchase screen is misleading
  // content under both stores' review guidelines and an FTC
  // problem in the US. Put a real quote here when there is
  // one, with permission to use it.
  //
  // Then "Everything stays yours" sat here — the paragraph
  // describing what a *lapsed* user keeps. True, and still
  // true: the export route stays outside the gate and
  // `lockedProvider` withholds features without touching a
  // row. But it is the last thing before the legal links, and
  // it answers a question nobody has yet asked at the moment
  // they are deciding to pay. It belongs where lapsing
  // actually happens, not above the buy button.
  const SizedBox(height: 18),
  const _LegalLinks(),
];

/// Offline fallback: back to the number when the store never priced.
///
/// Shown only when plans settled empty, alongside priceUnreachable+Retry
/// inside [Offer]. Reuses `onboardingBack` (funnel back label, no new
/// strings) and goes to [Routes.reveal]. Buy stays disabled-until-priced;
/// hard paywall preserved (no unlock, just funnel back-edit).
class _OfflineBack extends ConsumerWidget {
  const _OfflineBack();

  @override
  Widget build(BuildContext context, WidgetRef ref) => QuietButton(
    L.of(context).onboardingBack,
    onTap: () => context.go(Routes.reveal),
  );
}
