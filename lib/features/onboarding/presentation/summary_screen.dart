import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import 'onboarding_scaffold.dart';

/// What the user thinks the answer is, taken before they are told.
///
/// [display] is lowercase because it is only ever used mid-sentence ("You
/// guessed a week."); the chip labels are written separately.
///
/// [isFloor] marks "Longer", which is a lower bound rather than a point: we
/// know they said *at least* a week, so any gap we quote against it is a floor
/// on the gap too, and the copy has to say "at least".
typedef Guess = ({String display, int hours, bool isFloor});

/// The four buckets, in chip order. Coarse on purpose — this is an instinct,
/// and a slider would invite the arithmetic the reveal is about to do for them.
List<Guess> _guesses(L l) => [
  (display: l.summaryGuessTwoDays, hours: 48, isFloor: false),
  (display: l.summaryGuessFourDays, hours: 96, isFloor: false),
  (display: l.summaryGuessWeek, hours: 168, isFloor: false),
  (display: l.summaryGuessWeekOrMore, hours: 168, isFloor: true),
];

List<String> _guessLabels(L l) => [
  l.summaryGuessTwoDays,
  l.summaryGuessFourDays,
  l.summaryGuessWeekLabel,
  l.summaryGuessLongerLabel,
];

/// Session-scoped and deliberately not persisted, for the same reason
/// `tuneDiscoveryProvider` isn't: it describes one sitting. A guess quoted back
/// three weeks later is a claim about an instinct the user no longer has.
class GuessNotifier extends Notifier<Guess?> {
  @override
  Guess? build() => null;

  void record(Guess guess) => state = guess;
}

final guessProvider = NotifierProvider<GuessNotifier, Guess?>(
  GuessNotifier.new,
);

/// How far out the guess was, or null when it was close enough that correcting
/// it would be noise rather than insight.
///
/// Returns the parts rather than a sentence: the reveal and the paywall each
/// need the same gap in different grammar, and one of them is localised.
typedef GuessGap = ({String delta, bool over, bool atLeast});

GuessGap? guessGap(Guess? guess, int actualHours, Formats formats) {
  if (guess == null) return null;
  final diff = guess.hours - actualHours;

  // "A week or more" against an answer of nine days is not a wrong guess, it
  // is a correct one, and there is no over-estimate to report.
  if (guess.isFloor && diff <= 0) return null;

  // Half a day either way is inside the model's own honesty about itself —
  // `explain_screen` quotes a band, not a point. Telling someone they were
  // three hours out would be claiming a precision we do not have.
  if (diff.abs() < 12) return null;

  return (
    delta: formats.duration(diff.abs()),
    over: diff > 0,
    atLeast: guess.isFloor,
  );
}

/// 06 · summary — everything we are about to compute from, in one screen, each
/// line a link back to the step that set it.
///
/// The reveal makes a confident claim about the next four days. A user who has
/// not seen the inputs cannot tell a good number from a typo, and the first
/// time they notice is when the number is wrong and their trust in it is gone.
/// One screen of review is cheap; a wrong hero number is not.
class SummaryScreen extends ConsumerStatefulWidget {
  const SummaryScreen({super.key});

  @override
  ConsumerState<SummaryScreen> createState() => _SummaryScreenState();
}

class _SummaryScreenState extends ConsumerState<SummaryScreen> {
  /// True while `complete()` is writing. A double-tap used to enqueue two
  /// profile writes, and a throw stranded the user on a button that looked
  /// like it had worked.
  bool _busy = false;

  void _complete() async {
    if (_busy) return;
    setState(() => _busy = true);
    // Await save before leaving: optimistic `go` before `complete()` let the
    // reveal guard run with resumedProfile still set, bouncing back to summary
    // on slow disks. Retry once on failure; the reveal guard also blocks until
    // resumedProfile clears, so a kill here resumes one tap away.
    try {
      await ref.read(vanStateProvider.notifier).complete();
    } catch (_) {
      try {
        await ref.read(vanStateProvider.notifier).complete();
      } catch (_) {
        if (mounted) {
          showToast(
            context,
            L.of(context).summaryCompleteFailed,
            critical: true,
          );
          setState(() => _busy = false);
        }
        return;
      }
    }
    // No clock starts here any more. Finishing onboarding used to begin the
    // card-free free run, which ADR 0024 removed: the trial is now the store's
    // introductory offer and starts when it is purchased. The reveal that
    // follows is free because it is ungated, not because a run is open.
    //
    // STRATEGY 2 · via the intro-map loader, never straight to the number:
    // the ~1.2 s perceived build is the handoff from their answers to the
    // first real path.
    if (mounted) context.go(Routes.introMap);
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(vanStateProvider);
    final f = ref.watch(formatsProvider);
    final payload = ref.watch(payloadProvider);
    final l = L.of(context);

    return OnboardingScaffold(
      step: Routes.summary,
      title: l.summaryTitle,
      subtitle: l.summarySubtitle,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.list(
            children: [
              _Row(
                label: l.summaryVan,
                value: v.rig?.name ?? l.summaryNotChosen,
                detail: v.rig?.sub,
                step: Routes.rig,
              ),
              _Row(
                label: l.systemsFreshWater,
                value: f.measure(v.freshWater),
                step: Routes.systems,
              ),
              _Row(
                label: l.grey,
                // The stored key ('cassette'/'black'/'none') is not copy; the
                // systems screen's own labels are, so the same words appear in
                // both places.
                value: l.summaryGreyValue(
                  f.measure(v.greyWater),
                  _greyLabel(l, v.greyType),
                ),
                step: Routes.systems,
              ),
              _Row(
                label: l.summaryBattery,
                value: l.summaryBatteryValue(
                  '${v.batteryAh}',
                  _chemLabel(l, v.chem),
                ),
                step: Routes.systems,
              ),
              _Row(
                label: l.summarySolar,
                value: l.systemsSolarW('${v.solarW}'),
                step: Routes.systems,
              ),
              _Row(
                label: l.propane,
                value: l.summaryPropaneValue(
                  '${v.bottles}',
                  f.measure(Measure.kilograms(v.bottleKg.toDouble())),
                ),
                step: Routes.systems,
              ),
              _Row(
                label: l.summaryCrew,
                // Not `v.peopleLabel` — that is the domain package's English.
                // The crew screen's own chip labels are what this row reviews.
                value: _crewLabel(l, v.crew),
                step: Routes.crew,
              ),
              // No location row. It is not one of the answers this screen
              // reviews any more — it is asked from the reveal, where the
              // number on screen is the reason to grant it. A row here would
              // always read "Not shared" and its edit link would put the
              // permission dialog back in front of the number.
              if (payload.warnings.isNotEmpty) ...[
                const SizedBox(height: 6),
                _PayloadNote(check: payload),
              ],
              // Last thing before the button, and in the *scrolling* half of
              // the screen rather than the pinned footer. It went in the footer
              // first and overflowed accessibility XXL by 130 px, which is the
              // same fixed-height problem the reveal's own footer comment
              // describes: four lines and a chip row do not fit next to a
              // primary action at 3× text. Here it reflows with the rows above
              // it and the footer stays one button tall.
              const SizedBox(height: 18),
              const _GuessPrompt(),
            ],
          ),
        ),
      ],
      footer: AccentButton(
        // The guess is optional: a user who skips it still gets the number,
        // and everything downstream already handles a null guess — `guessGap`
        // returns null and the reveal falls back to the _Proof line.
        l.summaryCta,
        enabled: !_busy,
        onTap: _complete,
      ),
    );
  }
}

/// The commitment device. Everything downstream of the reveal — the ghost
/// eyebrow, the delta line, the paywall panel — is spending what this collects.
class _GuessPrompt extends ConsumerWidget {
  const _GuessPrompt();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(guessProvider);
    final l = L.of(context);
    final guesses = _guesses(l);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.summaryGuessEyebrow, style: mono(size: 11, spacing: 3)),
        const SizedBox(height: 8),
        Text(
          l.summaryGuessQuestion,
          style: sans(size: 16, weight: FontWeight.w600),
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, constraints) {
            final labels = _guessLabels(l);
            final selected = guesses.indexWhere((g) => g == picked);
            void pick(int i) =>
                ref.read(guessProvider.notifier).record(guesses[i]);
            // Duo cover (400pt) + narrow phones: 4-up Row squeezes chips.
            // Wrap 2x2 below 420, Row at/above. Phone content width (~350)
            // takes the Wrap branch by design.
            if (constraints.maxWidth < 420) {
              return Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var i = 0; i < labels.length; i++)
                    SizedBox(
                      width: (constraints.maxWidth - 6) / 2,
                      child: SegOption(
                        labels[i],
                        selected: i == selected,
                        onTap: () => pick(i),
                      ),
                    ),
                ],
              );
            }
            return SegRow(
              labels: labels,
              // -1 until they pick: no chip matches, so nothing reads as selected
              // and nothing is chosen for them by a default.
              selectedIndex: selected,
              onPick: pick,
            );
          },
        ),
        const SizedBox(height: 8),
        Text(l.summaryGuessNote, style: mono(size: 11, height: 1.4)),
      ],
    );
  }
}

String _chemLabel(L l, String chem) => switch (chem) {
  'lifepo4' => l.systemsChemLifepo4,
  'agm' => l.systemsChemAgm,
  _ => l.systemsChemLead,
};

String _greyLabel(L l, String greyType) => switch (greyType) {
  'black' => l.systemsGreyBlack,
  'none' => l.systemsGreyNone,
  _ => l.systemsGreyCassette,
};

String _crewLabel(L l, String crew) => switch (crew) {
  'duo' => l.crewDuo,
  'kids' => l.crewKids,
  _ => l.crewSolo,
};

/// One reviewable answer. The whole row is the tap target — a small "edit"
/// link beside eight rows is eight 24 pt targets in a moving vehicle.
class _Row extends StatelessWidget {
  const _Row({
    required this.label,
    required this.value,
    required this.step,
    this.detail,
  });

  final String label;
  final String value;
  final String? detail;
  final String step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    // [Pressable], not a bare `GestureDetector`: these are the edit rows, and
    // a control with no focus node cannot be reached by keyboard or Switch
    // Control at all.
    child: Pressable(
      onTap: () => context.go(step),
      label: detail == null
          ? L.of(context).summaryRowSemantic(label, value)
          : L.of(context).summaryRowSemanticDetail(label, value, detail!),
      hint: L.of(context).summaryEdit,
      focusRadius: 14,
      child: Container(
        constraints: const BoxConstraints(minHeight: 56),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: C.panel,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.borderFaint),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 96,
              child: Text(label, style: mono(size: 12, color: C.muted)),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: sans(size: 15)),
                  if (detail case final d?) ...[
                    const SizedBox(height: 2),
                    Text(d, style: mono(size: 11)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Flips in RTL: forward is left there.
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left
                  : Icons.chevron_right,
              size: 18,
              color: C.dim,
            ),
          ],
        ),
      ),
    ),
  );
}

/// The payload warning follows the user here, because the systems screen is
/// where it is *fixable* and this is where it is last *visible*.
class _PayloadNote extends StatelessWidget {
  const _PayloadNote({required this.check});

  final PayloadCheck check;

  @override
  Widget build(BuildContext context) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final w in check.warnings)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              w.message,
              style: sans(
                size: 13,
                height: 1.45,
                color: w.severity == PayloadSeverity.warn ? C.lpg : C.muted,
              ),
            ),
          ),
        Text(
          L.of(context).summaryWeightNote,
          style: mono(size: 11, height: 1.4),
        ),
      ],
    ),
  );
}
