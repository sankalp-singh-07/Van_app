import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_bridges.dart';

/// **E3 · the day-5 in-app sheet.** A status card, not a save attempt.
///
/// The design board is explicit about what this is *not*: there is no discount,
/// no countdown, no "are you sure", and the primary button just closes it. Its
/// whole job is to state where the trial is up to and what the app has actually
/// learned, so the decision on the 15th is made with the facts rather than with
/// a feeling manufactured on the 13th.
///
/// **What is deliberately missing.** The design's third stat is "2 unplanned
/// drives avoided". Nothing in the model can produce that number honestly —
/// the app knows what it predicted, not what the user would have done without
/// it — so it is not shown. Inventing it would break the one rule this screen
/// exists to demonstrate.
class TrialSheet extends ConsumerWidget {
  const TrialSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(formatsProvider);
    final a = ref.watch(autonomyProvider);
    final ends = ref.watch(trialEndsAtProvider);
    final logs = ref.watch(logCountProvider);
    final binding = a.binding;
    final learned = ref.watch(learnedRatesProvider);
    final rate = learned.byResource[binding.key];
    final l = L.of(context);

    // P25 · the sheet is `isScrollControlled`, so it may grow to the full
    // height of the screen — but not past it. At accessibility text sizes this
    // content is taller than any phone, and without the scroll view the stats
    // and both buttons are simply cut off the bottom.
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l.autonomyEyebrow, style: mono(size: 11, spacing: 3)),
            Text(
              f.duration(a.totalHours),
              style: mono(size: 44, color: C.accent, spacing: -1.5),
            ),
            const SizedBox(height: 12),
            if (ends != null)
              Text(
                l.trialEndsOn(f.date(ends)),
                style: sans(size: 16, weight: FontWeight.w600),
              ),
            const SizedBox(height: 16),
            Text(l.sinceYouStarted, style: mono(size: 11, spacing: 2)),
            const SizedBox(height: 8),
            _Stat(value: f.integer(logs), label: l.fillsLogged(logs)),
            // Only once the estimator is off the prior. Before that there is no
            // "your real use" to report and the row is absent rather than
            // hedged — see `Confidence`.
            if (rate != null && rate.confidence != Confidence.estimated)
              _Stat(
                value: l.perDay(
                  f.measure(canonicalMeasure(binding.key, binding.ratePerDay)),
                ),
                // The label as-is, not lowercased: it is localised, and
                // lowercasing a localised string is wrong in half the locales
                // that capitalise nouns. The ARB sentence leads with it.
                label: l.yourRealUse(
                  binding.label,
                  confidenceText(l, rate.confidence),
                ),
              ),
            if (binding.accuracy != null)
              _Stat(
                value: l.percentAccurate(binding.accuracy!.round()),
                label: l.modelAccuracy,
              ),
            const SizedBox(height: 16),
            Text(
              ends == null ? l.nothingToDo : l.planStartsOn(f.date(ends)),
              style: sans(size: 14, color: C.muted, height: 1.5),
            ),
            const SizedBox(height: 18),
            AccentButton(
              l.soundsGood,
              onTap: () => Navigator.of(context).pop(),
            ),
            QuietButton(
              l.managePlan,
              onTap: () {
                Navigator.of(context).pop();
                context.go(Routes.paywall);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(value, style: mono(size: 17, color: C.accent)),
        const SizedBox(width: 10),
        Expanded(
          child: Text(label, style: sans(size: 13, color: C.muted)),
        ),
      ],
    ),
  );
}

// There is no auto-show. This sheet used to open itself on day 5 of the trial;
// an unrequested "your trial ends soon" is a churn prompt however honestly it
// is worded, so it now only opens when the user navigates to `/trial`.

Future<void> showTrialSheet(BuildContext context) => showModalBottomSheet<void>(
  context: context,
  backgroundColor: C.panel,
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    side: BorderSide(color: C.borderLit),
  ),
  builder: (_) => const TrialSheet(),
);
// x
