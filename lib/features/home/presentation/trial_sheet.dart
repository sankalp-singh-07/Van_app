import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_bridges.dart';
import '../../paywall/presentation/pro_gate.dart';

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
    // The entitlement itself, not just its date: `trialEndsAtProvider` is null
    // both while the store's answer is in flight and when there is no running
    // trial at all, and those are different screens — a spinner versus an
    // expired state with a way back to the paywall.
    final entitlementAsync = ref.watch(entitlementProvider);
    final isTrial =
        entitlementAsync.asData?.value.state == EntitlementState.trial;
    final expired = !isTrial && entitlementAsync.hasValue;
    final logs = ref.watch(logCountProvider);
    final binding = a.binding;
    final learned = ref.watch(learnedRatesProvider);
    final rate = learned.byResource[binding.key];
    final l = L.of(context);

    // P25 · the sheet is `isScrollControlled`, so it may grow to the full
    // height of the screen — but not past it. At accessibility text sizes this
    // content is taller than any phone, and without the scroll view the stats
    // and both buttons are simply cut off the bottom.
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          physics: const ClampingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            20,
            18,
            20,
            24 + MediaQuery.viewPaddingOf(context).bottom,
          ),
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
              // A running trial with the store's date, an expired (or never
              // started) trial with a way back, and a loading row for every
              // "the answer is not in yet" in between. A trial claiming to run
              // with no date beyond 8 s falls back to expired rather than
              // spinning forever (store date missing, not pending).
              _EndsLine(ends: ends, isTrial: isTrial, expired: expired),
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
                    f.measure(
                      canonicalMeasure(binding.key, binding.ratePerDay),
                    ),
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
                ends != null
                    ? l.planStartsOn(f.date(ends))
                    : expired
                    ? l.trialExpiredBody
                    : l.checkingPrices,
                style: sans(size: 14, color: C.muted, height: 1.5),
              ),
              const SizedBox(height: 18),
              if (expired)
                AccentButton(
                  l.gateUnlock,
                  onTap: () {
                    Navigator.of(context).pop();
                    openOffer(context, from: 'trialSheet');
                  },
                )
              else
                AccentButton(
                  l.soundsGood,
                  onTap: () => Navigator.of(context).pop(),
                ),
              // Absent when expired: the primary button above already goes to
              // the paywall, and a second route there is noise, not choice.
              if (!expired)
                QuietButton(
                  l.managePlan,
                  onTap: () {
                    Navigator.of(context).pop();
                    openOffer(context, from: 'trialSheet');
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EndsLine extends ConsumerStatefulWidget {
  const _EndsLine({
    required this.ends,
    required this.isTrial,
    required this.expired,
  });

  final DateTime? ends;
  final bool isTrial;
  final bool expired;

  @override
  ConsumerState<_EndsLine> createState() => _EndsLineState();
}

class _EndsLineState extends ConsumerState<_EndsLine> {
  /// Expired fallback when a running trial names no date beyond N sec.
  static const _timeout = Duration(seconds: 8);
  bool _timedOut = false;

  @override
  void initState() {
    super.initState();
    if (widget.ends == null && widget.isTrial && !widget.expired) {
      Future.delayed(_timeout, () {
        if (mounted) setState(() => _timedOut = true);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final f = ref.watch(formatsProvider);
    if (widget.ends != null) {
      return Text(
        l.trialEndsOn(f.date(widget.ends!)),
        style: sans(size: 16, weight: FontWeight.w600),
      );
    }
    if (widget.expired || (_timedOut && widget.isTrial)) {
      return Text(
        l.trialExpiredTitle,
        style: sans(size: 16, weight: FontWeight.w600),
      );
    }
    return Row(
      children: [
        const SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(l.checkingPrices, style: sans(size: 14, color: C.muted)),
        ),
      ],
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

/// Single-flight guard: double `/trial` taps must not stack two sheets.
bool _trialShowing = false;

Future<void> showTrialSheet(BuildContext context) async {
  if (_trialShowing) return;
  // Only from the current route: a stale `/trial` intent arriving under a
  // sheet or dialog must not pile on top.
  final route = ModalRoute.of(context);
  if (route != null && !route.isCurrent) return;
  _trialShowing = true;
  try {
    await showModalBottomSheet<void>(
      context: context,
      // A bottom sheet is full-bleed by definition, and `Readable` no longer sits
      // above the navigator to catch it — see the note on `_route`. Without this
      // the sheet spans a whole iPad.
      constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
      backgroundColor: C.panel,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        side: BorderSide(color: C.borderLit),
      ),
      builder: (_) => const TrialSheet(),
    );
  } finally {
    _trialShowing = false;
  }
}
