// The paywall's sections, split out of `paywall_screen.dart` purely for size:
// the screen is a long sales page and `tool/check_sizes.dart` is right that 650
// lines in one file is unreadable.
//
// A `part`, not a separate library, because every widget here is private to the
// paywall and none of it is reusable. `reveal_parts.dart` is a plain import
// because its widgets are genuinely shared; making these public just to move
// them to another file would be paying for the split in API surface.
part of 'paywall_screen.dart';

class _Proof extends ConsumerWidget {
  const _Proof();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final formats = ref.watch(formatsProvider);

    final found = ref.watch(tuneDiscoveryProvider);
    if (found != null) {
      return _ProofPanel(
        title: l.tuneDiscoveryTitle,
        body: l.tuneDiscovery(
          found.label,
          found.display,
          formats.duration(found.totalHours),
        ),
      );
    }

    final guess = ref.watch(guessProvider);
    final autonomy = ref.watch(autonomyProvider);
    final gap = guessGap(guess, autonomy.totalHours, formats);
    if (gap != null && guess != null) {
      return _ProofPanel(
        title: l.guessGapTitle(gap.delta),
        body: l.guessGap(guess.display, formats.duration(autonomy.totalHours)),
      );
    }

    // No discovery and no gap to quote back — the slot that used to render
    // nothing. Names the binding constraint and the runner-up payoff, which
    // is the same wall the reveal's second beat showed; the mechanism stays
    // behind the price.
    final wallTitle = paywallWallTitleText(l, autonomy);
    final wallBody = wallTitle == null
        ? null
        : paywallWallBodyText(
            l,
            formats,
            autonomy,
            now: ref.read(nowProvider).toLocal(),
            realForecastDays: ref.read(realForecastDaysProvider),
          );
    if (wallTitle == null || wallBody == null) {
      return const SizedBox.shrink();
    }
    return _ProofPanel(title: wallTitle, body: wallBody);
  }
}

class _ProofPanel extends StatelessWidget {
  const _ProofPanel({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 18),
    child: Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: sans(size: 14, weight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(body, style: sans(size: 14, color: C.muted, height: 1.5)),
        ],
      ),
    ),
  );
}

/// What happens, and when, between tapping the button and being charged.
///
/// The single most common reason someone does not start a free trial is not
/// knowing when the money leaves — so this answers it before it is asked,
/// which lifts trial starts *and* is the opposite of a dark pattern. Both
/// stores want the same facts disclosed; putting them in a shape people
/// actually read is the only part that is a conversion decision.
///
/// Every row is checkable. There is no "we'll remind you" row: the app sends no
/// trial or renewal notification at all, and a promised reminder that never
/// arrives is exactly the pattern the rest of this screen refuses.
///
/// No countdown, no "offer ends soon", no red. Nothing here is time-boxed by
/// us, so nothing here pretends to be.
class _TrialTimeline extends ConsumerWidget {
  const _TrialTimeline();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    // The store's own words for the length, never a hardcoded "7 days": trial
    // length is configured per product and is routinely 3, 14 or 30. With no
    // offer string there is no trial to draw a timeline of.
    final intro = ref
        .watch(plansProvider)
        .asData
        ?.value
        .where(
          (p) =>
              p.period ==
              (ref.watch(planProvider) == 'annual' ? 'year' : 'month'),
        )
        .firstOrNull
        ?.introOffer;
    if (intro == null) return const SizedBox.shrink();

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(l.trialTimelineEyebrow, style: mono(size: 11, spacing: 3)),
          const SizedBox(height: 12),
          _TimelineRow(when: l.trialTodayWhen, what: l.trialTodayWhat(intro)),
          _TimelineRow(
            when: l.trialEndsWhen,
            what: l.trialEndsWhat,
            last: true,
          ),
        ],
      ),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.when,
    required this.what,
    this.last = false,
  });

  final String when;
  final String what;
  final bool last;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: last ? 0 : 10),
    // A `Wrap`, not a `Row` with a fixed-width first column: at accessibility
    // text sizes "Two days before" is wider than any column that leaves room
    // for the sentence beside it. Same trade `_PlanCard`'s badge makes.
    child: Wrap(
      spacing: 10,
      runSpacing: 2,
      children: [
        Text(
          when,
          style: mono(size: 12, weight: FontWeight.w600, color: C.accent),
        ),
        Text(what, style: sans(size: 13, color: C.muted, height: 1.45)),
      ],
    ),
  );
}

class _Benefits extends StatelessWidget {
  const _Benefits();

  // Order matters, and it is not a feature list sorted by size.
  //
  // **Everything that works on day one comes first, and "it learns your van"
  // comes last.** It used to lead, on the reasoning that the reveal had just
  // primed it — but it is the one row whose payoff is not immediate, and
  // leading a seven-day trial with the benefit that compounds over weeks tells
  // the reader the good part arrives after the bill. Rows one to four are all
  // true the moment the subscription starts, parked on the drive, with no trip
  // and nothing logged. That is a trial's worth of value inside day one.
  //
  // **Five rows, and five is the ceiling.** It was seven, then six; the what-if
  // and the history became clauses inside "change the van" and "the week
  // ahead", and "told two days out" went entirely — a notification is how the
  // week's forecast reaches you, not a second thing to buy, and it was the one
  // row already covered by the row above it. A list long enough to skim past
  // argues for nothing, so a sixth row has to displace one of these rather than
  // join them.
  //
  // Every line is a thing this app does, checkable on a screen the user can
  // reach. Nothing claims a saving, a statistic or an outcome in the world —
  // see the note where the invented testimonial used to be.
  static List<(String, String)> _itemsFor(L l) => [
    (l.benefitLiveTitle, l.benefitLiveBody),
    (l.benefitPlanTitle, l.benefitPlanBody),
    (l.benefitWaterTitle, l.benefitWaterBody),
    (l.benefitOfflineTitle, l.benefitOfflineBody),
    (l.benefitLearnsTitle, l.benefitLearnsBody),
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
