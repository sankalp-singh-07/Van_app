import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_bridges.dart';
import '../../log/presentation/log_actions.dart';
import '../../log/presentation/log_sheet.dart';

part 'resource_parts.dart';

/// F2 · resource detail.
///
/// The screen that has to earn "we show our work". Everything on it is derived
/// from the same `computeAutonomy` output the hero number came from, plus the
/// same intervals the estimator learned from — there is no second model here
/// and no rounded-for-display copy of one.
class ResourceScreen extends ConsumerWidget {
  const ResourceScreen({required this.resourceKey, super.key});

  final String resourceKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final autonomy = ref.watch(autonomyProvider);
    final f = ref.watch(formatsProvider);

    // A key we do not recognise — a stale deep link, a typo — falls back to the
    // binding constraint rather than throwing on `firstWhere`.
    final r = autonomy.res.any((x) => x.key == resourceKey)
        ? autonomy.byKey(resourceKey)
        : autonomy.binding;

    // A system that was never fitted has no capacity and no story, yet
    // `computeAutonomy` still emits its entry (unbounded), and the fallback in
    // the `firstWhere` below used to resurrect "dump grey" against capacity 0.
    // Say so instead of rendering an impossible screen.
    if ((resourceCapacities(ref.watch(vanStateProvider))[r.key] ?? 0) <= 0) {
      final l = L.of(context);
      return Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(label: r.label, onBack: () => popOrHome(context)),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          l.resourceMissingTitle,
                          textAlign: TextAlign.center,
                          style: sans(size: 20, weight: FontWeight.w600),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          l.resourceMissingBody(resourceWord(l, r.key)),
                          textAlign: TextAlign.center,
                          style: sans(size: 14, color: C.muted, height: 1.5),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final series = ref.watch(dailySeriesProvider(r.key));
    final estimate = ref.watch(priorAutonomyProvider).byKey(r.key).ratePerDay;
    final delta = deltaVsEstimate(series, estimate);
    // The van's own list, so a black-cassette user's "Log grey water" button
    // says black and writes `dumpBlack`. `logActionsFor` can be empty of waste
    // actions (no tank fitted), so the fallback still has to be the full table.
    final offered = logActionsFor(ref.watch(vanStateProvider));
    final action =
        offered.where((a) => a.resourceKey == r.key).firstOrNull ??
        kLogActions.firstWhere(
          (a) => a.resourceKey == r.key,
          orElse: () => kLogActions.first,
        );

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(label: r.label, onBack: () => popOrHome(context)),
            Expanded(
              // The chart and the facts are two readings of the same tank and
              // belong side by side where there is room. The history is not in
              // the flow: a date on the far left and a litre count on the far
              // right of a 1000 dp row is unreadable, so it stays a column.
              child: CardFlow(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                header: _BigFigure(r: r, formats: f),
                footer: LayoutBuilder(
                  builder: (context, c) {
                    final body = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          L.of(context).recent,
                          style: mono(size: 11, spacing: 2),
                        ),
                        const SizedBox(height: 8),
                        _RecentLog(
                          resourceKey: r.key,
                          action: action,
                          formats: f,
                        ),
                        const SizedBox(height: 20),
                        // **Log it from here.** This screen already resolves the
                        // right `LogAction` — it uses it to format the history below
                        // — and then offered no way to act on it: the one place a
                        // user is looking at how fast their water is going was also a
                        // place they had to back out of twice to log a fill.
                        //
                        // Pre-picked, so the sheet opens on the amount rather than on
                        // the four-way picker. Same `openLogSheet` as every other
                        // entrance, so the pro gate and the position prefetch cannot
                        // be bypassed here.
                        AccentButton(
                          L
                              .of(context)
                              .resourceLogCta(
                                resourceWord(L.of(context), r.key),
                              ),
                          onTap: () =>
                              openLogSheet(context, ref, action: action),
                        ),
                        const SizedBox(height: 4),
                        // **The explainer, reachable again.** `/explain` is the
                        // screen that shows the model's working, and its only
                        // entrance was the tune screen — which sits on the one-time
                        // onboarding path. Every user saw it once, before they had
                        // any reason to check it, and could never get back.
                        //
                        // Here rather than on the dashboard because this is the
                        // screen where somebody is already interrogating a number.
                        QuietButton(
                          L.of(context).tuneHowWeGotThis,
                          onTap: () => context.push(Routes.explain),
                        ),
                      ],
                    );
                    if (c.maxWidth <= 560) return body;
                    return Center(child: SizedBox(width: 560, child: body));
                  },
                ),
                children: [
                  _ChartPanel(
                    r: r,
                    series: series,
                    estimate: estimate,
                    delta: delta,
                    action: action,
                    formats: f,
                  ),
                  _FactsPanel(r: r, formats: f),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
