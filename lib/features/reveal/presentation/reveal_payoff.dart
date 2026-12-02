// The two sentences the reveal gained with ADR 0024's payoff line, split out of
// `reveal_screen.dart` for size. A `part` rather than a library because both are
// private to this screen — `reveal_parts.dart` next door is a plain import
// because its widgets are shared with the golden tests.
part of 'reveal_screen.dart';

/// The hero number, said as a date.
///
/// Three sentences and a silence, chosen by [autonomyHorizon]:
///
///  * under 36 h — a part of the day, because "Saturday" on a Saturday morning
///    reads as broken, and a clock time would claim a precision the resource's
///    uncertainty band does not have;
///  * inside real forecast — the weekday, which is the whole point;
///  * beyond it — nothing but an honest hedge, because a weekday derived from
///    climatology is an invented number.
class _HorizonLine extends ConsumerWidget {
  const _HorizonLine({required this.horizon});

  /// Passed in rather than watched — see `_RevealScreenState._horizon`.
  final ({HorizonBand band, DateTime at, PartOfDay part}) horizon;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final h = horizon;
    final l = L.of(context);
    final f = ref.watch(formatsProvider);

    final text = switch (h.band) {
      HorizonBand.today => switch (h.part) {
        PartOfDay.morning => l.horizonTodayMorning,
        PartOfDay.afternoon => l.horizonTodayAfternoon,
        PartOfDay.evening => l.horizonTodayEvening,
        PartOfDay.night => l.horizonTodayNight,
      },
      HorizonBand.tomorrow => switch (h.part) {
        PartOfDay.morning => l.horizonTomorrowMorning,
        PartOfDay.afternoon => l.horizonTomorrowAfternoon,
        PartOfDay.evening => l.horizonTomorrowEvening,
        PartOfDay.night => l.horizonTomorrowNight,
      },
      HorizonBand.dated => l.horizonUntil(f.weekday(h.at)),
      HorizonBand.beyond => l.horizonBeyond,
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: sans(size: 15, weight: FontWeight.w500),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// What the week actually asks of you, in one sentence.
///
/// This is `planSentence` — "Dump grey Tuesday at Aire de Périgueux, fill fresh
/// at the same stop." — which is the moment the app stops reading as a
/// calculator and starts reading as something watching the week for you, and
/// the best argument for the subscription that can be made before a price is
/// mentioned.
///
/// Deliberately the existing sentence rather than a new "Wednesday's cloud
/// costs you half a day" line. That phrasing needs a counterfactual — the same
/// week simulated against flat weather, differenced — which is a second
/// simulation and a new domain concept, to say something less actionable than
/// what is already computed. It is also already honest by construction: the
/// place name can only come from the local service-point table, and it returns
/// null when the week asks nothing, which is the materiality threshold.
class _WeatherLine extends ConsumerWidget {
  const _WeatherLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sentence = ref.watch(planSentenceProvider);
    if (sentence == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        sentence,
        style: sans(size: 13, color: C.muted, height: 1.4),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// STRATEGY 2 · the first real path, in one line: whose van, whose crew,
/// which single constraint binds — all from their own answers, snapshotted
/// with the model rather than watched, so it cannot change mid-count. This
/// is the value the paywall later restates; nothing downstream may fire
/// before it lands.
///
/// No new l10n: the crew words are the crew screen's own chip labels (the
/// same ones the summary reviews), and the rig/constraint names are the
/// model's own labels.
class _FirstPathLine extends ConsumerWidget {
  const _FirstPathLine({required this.autonomy});

  /// Passed in rather than watched — see `_RevealScreenState._horizon`.
  final Autonomy autonomy;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(vanStateProvider);
    final l = L.of(context);
    final crew = switch (v.crew) {
      'duo' => l.crewDuo,
      'kids' => l.crewKids,
      _ => l.crewSolo,
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        '${v.rigShort} · $crew · ${autonomy.binding.label} runs out first',
        style: sans(size: 13, color: C.muted, height: 1.4),
        textAlign: TextAlign.center,
      ),
    );
  }
}

/// The frame the choreography ticks, split out of `reveal_screen.dart` for size.
///
/// Takes the snapshotted model and the current tick; everything else it reads
/// itself, so the State keeps only the snapshot and the controller.
class _RevealFrame extends ConsumerWidget {
  const _RevealFrame({
    required this.t,
    required this.done,
    required this.autonomy,
    required this.guess,
    required this.horizon,
    required this.onSkip,
  });

  final double t;
  final bool done;
  final Autonomy autonomy;
  final Guess? guess;
  final ({HorizonBand band, DateTime at, PartOfDay part}) horizon;
  final VoidCallback onSkip;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = autonomy;
    final f = ref.watch(formatsProvider);
    final outlook = ref.watch(forecastOutlookProvider);
    final l = L.of(context);

    final gap = guessGap(guess, a.totalHours, f);
    // The wall beat, pre-rendered: null when no honest wall exists, in
    // which case RevealWall is a shrink. Read, never watched — the same
    // snapshot discipline as `horizon` above.
    final wallLine = !wallAvailable(a)
        ? null
        : revealWallLine(
            l,
            f,
            a,
            closeGuess: guess != null && gap == null,
            now: ref.read(nowProvider).toLocal(),
            realForecastDays: ref.read(realForecastDaysProvider),
          );

    final screen = GestureDetector(
      // Tap anywhere to skip the choreography — the number is the point.
      onTap: done ? null : onSkip,
      behavior: HitTestBehavior.translucent,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            children: [
              RevealRings(autonomy: a, t: t),
              // Scrolls only on short devices — the 88pt hero must never clip.
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 18),
                      RevealHero(autonomy: a, t: t, formats: f, guess: guess),
                      const SizedBox(height: 22),
                      RevealVerdict(autonomy: a, t: t, gap: gap),
                      RevealWall(line: wallLine, t: t),
                      // **The number, as a date.** "3d 14h" is a
                      // quantity; "you're fine until Thursday" is the
                      // thing somebody repeats to the person in the
                      // passenger seat. Below the verdict, because
                      // what runs out comes before when.
                      //
                      // Says nothing at either edge of the range
                      // rather than saying it badly — `autonomyHorizon`
                      // decides which.
                      //
                      // **In the scrolling half, not the pinned
                      // footer.** The footer is a fixed box that the
                      // 88 pt hero already competes with at
                      // accessibility text sizes; two more lines in it
                      // overflowed a 393×852 screen by 107 px at the
                      // *default* size. These are content, and content
                      // scrolls here.
                      if (done) ...[
                        const SizedBox(height: 18),
                        // The first real path, before the date: one line of
                        // their own answers naming the binding constraint.
                        _FirstPathLine(autonomy: a),
                        _HorizonLine(horizon: horizon),
                        // What the week actually asks of you, when it
                        // asks anything worth saying.
                        const _WeatherLine(),
                      ],
                    ],
                  ),
                ),
              ),
              if (!done) QuietButton(l.revealSkip, onTap: onSkip),
              if (done)
                _RevealFooter(
                  forecast: outlook.isNotEmpty
                      ? ForecastStrip(
                          days: outlook,
                          formats: f,
                          strings: forecastStripStrings(l),
                        )
                      : null,
                  hasLocation: ref.watch(vanStateProvider).hasLocation,
                  sharpenLabel: l.revealSharpenSolar,
                  fixItLabel: l.revealWhatWouldFixIt,
                  fixItHint: l.revealWhatWouldFixItHint,
                  onSharpen: () => context.go(Routes.location),
                  onFixIt: () => context.go(Routes.tune),
                ),
            ],
          ),
        ),
      ),
    );

    // While the choreography runs, the skip is a visible `QuietButton`
    // above (sighted users never found tap-anywhere) and the invisible
    // tap-anywhere area below is also a screen-reader button — without
    // this a VoiceOver user neither knows they can skip nor has any way
    // to. Both gone once the number has landed, so neither shadows the
    // real actions.
    return done
        ? screen
        : Semantics(
            button: true,
            label: l.revealSkip,
            onTap: onSkip,
            child: screen,
          );
  }
}

/// The pinned actions, split out of [_RevealFrame] for size.
class _RevealFooter extends StatelessWidget {
  const _RevealFooter({
    required this.forecast,
    required this.hasLocation,
    required this.sharpenLabel,
    required this.fixItLabel,
    required this.fixItHint,
    required this.onSharpen,
    required this.onFixIt,
  });

  final Widget? forecast;
  final bool hasLocation;
  final String sharpenLabel;
  final String fixItLabel;
  final String fixItHint;
  final VoidCallback onSharpen;
  final VoidCallback onFixIt;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        if (forecast case final fc?) ...[fc, const SizedBox(height: 12)],
        // The permission ask, moved here from onboarding
        // step 4 of 4. This is the first moment it can be
        // answered honestly: solar is the one input on
        // screen still running on a fallback, and granting
        // re-enters this route, which builds a fresh State,
        // takes a fresh snapshot, and lands straight on the
        // answer against a number that has moved (the replay
        // is skipped on grant re-entry — see `_sessionSeen`).
        if (!hasLocation) QuietButton(sharpenLabel, onTap: onSharpen),
        // One forward action, not two. "How we got this" was
        // the primary here and is now a `QuietButton` on the
        // tune screen: it justifies the number backwards,
        // and the footer is pinned, so at accessibility XXL
        // every button on it competes with the 88pt hero for
        // the same fixed height. The arithmetic is one tap
        // further on; the number is what this screen is for.
        AccentButton(fixItLabel, semanticHint: fixItHint, onTap: onFixIt),
        // Quiet exit forwards through value->paywall, not around it: routes
        // to tune (where explain/paywall follow) instead of home, which
        // skipped tune/explain/paywall entirely. Reuses the not-found
        // action copy (no new l10n in Stream B).
        QuietButton(
          L.of(context).routeNotFoundAction,
          onTap: () => context.go(Routes.tune),
        ),
      ],
    );
  }
}
