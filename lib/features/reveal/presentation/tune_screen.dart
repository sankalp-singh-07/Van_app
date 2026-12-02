import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../build/presentation/what_if.dart';

part 'tune_parts.dart';

/// What the user found out here, carried to the paywall.
///
/// The paywall's problem is that everything on it is a claim about what the
/// app will do later. This is the one line on it that is a fact about
/// something the user already did, computed by the same `computeAutonomy` as
/// the hero number — so it cannot overstate the product, because the user
/// performed the arithmetic themselves.
typedef TuneDiscovery = ({
  /// The control they moved, e.g. "Battery".
  String label,

  /// Where they left it, already formatted and unit-correct, e.g. "600 Ah".
  String display,

  /// Against the real build. Signed: leaving a slider *below* the real value
  /// is a finding too, and pretending otherwise would mean the paywall only
  /// ever quotes good news.
  int deltaHours,

  /// What the draft comes to, for the "takes you to" half of the sentence.
  int totalHours,
});

/// Session-scoped and deliberately not persisted: it describes one sitting
/// with the sliders, and a discovery quoted back three weeks later is a claim
/// about a build the user no longer remembers making up.
class TuneDiscoveryNotifier extends Notifier<TuneDiscovery?> {
  @override
  TuneDiscovery? build() => null;

  void record(TuneDiscovery? discovery) => state = discovery;
}

final tuneDiscoveryProvider =
    NotifierProvider<TuneDiscoveryNotifier, TuneDiscovery?>(
      TuneDiscoveryNotifier.new,
    );

/// The what-if, before the paywall instead of behind it.
///
/// The reveal is a number and the explainer is a table; both are the app
/// talking. This is the first screen where the user does something and the
/// number answers, and it is the only version of `Event.modelBecameMeasured`'s
/// aha — *the number moved because of me* — that is reachable inside the first
/// session rather than a fortnight of logging later.
///
/// It is a demonstration, not an editor. `BuildTab` owns the same three
/// sliders with a Save button under them; here the draft dies with the route.
/// Someone who has not decided whether to pay for the app has not decided to
/// let it rewrite their build either.
class TuneScreen extends ConsumerStatefulWidget {
  const TuneScreen({super.key});

  @override
  ConsumerState<TuneScreen> createState() => _TuneScreenState();
}

class _TuneScreenState extends ConsumerState<TuneScreen> {
  /// Null means "still showing the real build". Set on the first drag.
  VanState? _draft;

  /// The last control touched, for the analytics parameter and for the line
  /// the paywall quotes. Deliberately last rather than largest: it is where
  /// the user chose to stop, which is the configuration they were actually
  /// interested in, not a value that swept past under their thumb.
  ({String label, String display})? _touched;

  @override
  void initState() {
    super.initState();
    trackFunnelRoute(Routes.tune);
  }

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(vanStateProvider);
    final draft = _draft ?? saved;
    final f = ref.watch(formatsProvider);
    final l = L.of(context);

    // The same function the hero number uses, against the draft — not an
    // approximation of it and not a second formula, which is the only reason
    // the delta below can be trusted at all.
    final what = computeAutonomy(
      draft,
      conditions: ref.watch(conditionsProvider),
      learned: ref.watch(learnedRatesProvider),
      formats: f,
    );
    final now = ref.watch(autonomyProvider);
    final deltaHours = what.totalHours - now.totalHours;
    final dirty = _draft != null && _draft != saved;

    void edit(
      String label,
      String display,
      VanState Function(VanState) change,
    ) {
      final next = change(draft);
      final nextWhat = computeAutonomy(
        next,
        conditions: ref.read(conditionsProvider),
        learned: ref.read(learnedRatesProvider),
        formats: f,
      );
      setState(() {
        _draft = next;
        _touched = (label: label, display: display);
      });
      // Persist on change, not just on exit: the system back gesture leaves
      // via PopScope (not `leaveFor`), and a kill mid-sitting must keep the
      // discovery the paywall quotes. Cheap (one provider write per tick,
      // no DB); `leaveFor` re-records the settled value on exit.
      ref.read(tuneDiscoveryProvider.notifier).record((
        label: label,
        display: display,
        deltaHours: nextWhat.totalHours - now.totalHours,
        totalHours: nextWhat.totalHours,
      ));
    }

    /// Hand the sitting on to whatever comes next. Recorded on the way out
    /// rather than on every drag tick: one write with the value the user
    /// settled on, no provider mutation mid-build, and no per-frame callback
    /// hanging off a slider.
    ///
    /// Called from **both** exits. The paywall is the one that reads it, but
    /// the explainer leads to the paywall too, and a discovery that survives
    /// one route out and not the other is a bug nobody would find.
    void leaveFor(String route) {
      if (dirty && _touched != null) {
        ref.read(tuneDiscoveryProvider.notifier).record((
          label: _touched!.label,
          display: _touched!.display,
          deltaHours: deltaHours,
          totalHours: what.totalHours,
        ));
        Analytics.instance.track(
          Event.tuneEngaged,
          params: {
            'resource': now.binding.key,
            'deltaBucket': bucketDelta(deltaHours),
          },
        );
      }
      context.go(route);
    }

    return PopScope(
      // Branched like Explain: pop when pushed, else return to the reveal.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) popOr(context, Routes.reveal);
      },
      child: Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _TuneBackButton(
                label: l.onboardingBack,
                onBack: () => context.go(Routes.reveal),
              ),
              // Only the footer is pinned. The title, and the live number with
              // it, scroll: at accessibility XXL a fixed header plus five
              // sliders plus two buttons does not fit any phone, and of those
              // three the title is the one nobody needs on screen while they
              // drag. Same trade `OnboardingScaffold` makes, for the same
              // reason.
              Expanded(
                // The sliders are independent controls read against one
                // number, so they flow; everything that is *about* the number
                // spans, or the what-if header stops being the thing the
                // sliders are moving.
                child: CardFlow(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  spacing: 8,
                  header: _TuneHeader(
                    autonomy: what,
                    deltaHours: deltaHours,
                    dirty: dirty,
                    formats: f,
                    title: l.tuneTitle,
                    subtitle: l.tuneSubtitle,
                  ),
                  footer: LayoutBuilder(
                    builder: (context, c) {
                      final body = Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            l.tuneDisclaimer,
                            style: mono(size: 11, height: 1.4),
                          ),
                          const SizedBox(height: 18),
                          const _WhatThisBuys(),
                        ],
                      );
                      if (c.maxWidth <= 560) return body;
                      return Center(child: SizedBox(width: 560, child: body));
                    },
                  ),
                  children: [
                    for (final key in _sliderKeys(now.binding.key))
                      _sliderFor(
                        key,
                        draft: draft,
                        formats: f,
                        edit: edit,
                        l: l,
                      ),
                  ],
                ),
              ),
              _TuneActions(
                keepLabel: l.keepMyNumberLive,
                howLabel: l.tuneHowWeGotThis,
                onPaywall: () => leaveFor(Routes.paywall),
                onExplain: () => leaveFor(Routes.explain),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
