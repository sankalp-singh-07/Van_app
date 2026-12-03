import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

/// The frame every onboarding step sits in.
///
/// It exists because five screens had five copies of the same header, none of
/// which knew about each other, and because three P7 requirements are the same
/// requirement seen from different angles:
///
/// * **Resume.** Arriving here registers the step with [VanNotifier], which is
///   what a relaunch reads back. A screen cannot forget to do it.
/// * **Back.** Both the on-screen chevron and the Android system back gesture
///   walk [Routes.onboarding] backwards. `go_router`'s history is not used —
///   the flow is linear and deep-linkable, and a resumed session has no stack.
/// * **Dynamic type.** The body is a sliver list, so the title scrolls away
///   instead of squeezing the content. At accessibility XXL the header is the
///   only fixed-height thing on screen, and it holds one line of 11 pt mono.
///
/// It also announces the step change, which a screen reader otherwise misses
/// entirely: a route swap with no focus change is silent.
class OnboardingScaffold extends ConsumerStatefulWidget {
  const OnboardingScaffold({
    required this.step,
    required this.title,
    required this.subtitle,
    required this.slivers,
    required this.footer,
    super.key,
  });

  /// This screen's route, and its position in [Routes.onboarding].
  final String step;

  final String title;
  final String subtitle;

  /// The body, below the title block. Slivers rather than widgets so that the
  /// rig picker's 90-entry list stays lazy inside the same scroll view that
  /// the title lives in.
  final List<Widget> slivers;

  /// Pinned above the home indicator. The primary action lives here so it is
  /// reachable one-handed without scrolling, at every text size.
  final Widget footer;

  @override
  ConsumerState<OnboardingScaffold> createState() => _OnboardingScaffoldState();
}

class _OnboardingScaffoldState extends ConsumerState<OnboardingScaffold> {
  /// Flushes the draft when the app is backgrounded — the last moment before
  /// the OS may kill the process, and the one the debounce cannot cover.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();

    final notifier = ref.read(vanStateProvider.notifier);
    _lifecycle = AppLifecycleListener(onPause: notifier.flush);

    // After the first frame: `enterStep` writes to the database, and a
    // provider write during `initState` would fire inside the build phase.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      notifier.enterStep(widget.step);

      // P29 · the drop-off funnel. Keyed once per step rather than once per
      // event, and once rather than every arrival: back walks `Routes.previous`
      // and a resumed session re-enters, so counting arrivals would report more
      // people reaching step 2 than step 1.
      Analytics.instance.trackOnce(
        Event.onboardingStep,
        key: widget.step,
        params: {'step': widget.step},
      );
      // STRATEGY 2 · forward motion per quiz completion, beside the
      // once-per-arrival drop-off above: quiz_step_completed counts finishing
      // the step (Continue tapped, answers recorded), not landing on it.
      Analytics.instance.track(
        Event.quizStepCompleted,
        params: {'step': widget.step},
      );
      // A route swap with no focus change is silent to a screen reader: the
      // user is told nothing about having moved from step 2 to step 3.
      SemanticsService.sendAnnouncement(
        View.of(context),
        L.of(context).onboardingAnnouncement(_spokenStep(), widget.title),
        Directionality.of(context),
      );
    });
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  int get _stepNumber => Routes.numberedSteps.indexOf(widget.step) + 1;

  /// "STEP 2 / 4", or "REVIEW" for the summary, which is not one of the four
  /// questions the cold open promised.
  String get _eyebrow => _stepNumber == 0
      ? L.of(context).onboardingReviewEyebrow
      : L
            .of(context)
            .onboardingStepEyebrow(_stepNumber, Routes.numberedSteps.length);

  String _spokenStep() => _stepNumber == 0
      ? L.of(context).onboardingReviewSpoken
      : L
            .of(context)
            .onboardingStepSpoken(_stepNumber, Routes.numberedSteps.length);

  /// Fraction of onboarding behind the user. The summary counts as complete —
  /// there is nothing left to answer.
  double get _progress =>
      _stepNumber == 0 ? 1 : _stepNumber / Routes.numberedSteps.length;

  void _back() {
    // Null means this is the first step; falling back to the cold open keeps
    // "back" meaning something rather than silently doing nothing.
    context.go(Routes.previous(widget.step) ?? Routes.cold);
  }

  @override
  Widget build(BuildContext context) {
    // First step allows OS exit (canPop true); later steps walk the flow.
    // Trapping the system back gesture on step 1 strands a cold-started user
    // with no way out except the CTA.
    final isFirst = Routes.previous(widget.step) == null;
    return PopScope(
      canPop: isFirst,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _Header(
                    stepLabel: _eyebrow,
                    spokenStep: _spokenStep(),
                    progress: _progress,
                    onBack: _back,
                  ),
                  Expanded(
                    child: CustomScrollView(
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    widget.title,
                                    style: sans(
                                      size: 24,
                                      weight: FontWeight.w600,
                                      spacing: -0.5,
                                      height: 1.2,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  widget.subtitle,
                                  style: sans(color: C.muted, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                        ),
                        ...widget.slivers,
                        // Keeps the last row clear of the pinned footer's shadow.
                        const SliverToBoxAdapter(child: SizedBox(height: 12)),
                      ],
                    ),
                  ),
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      20,
                      0,
                      20,
                      12 + MediaQuery.viewInsetsOf(context).bottom,
                    ),
                    child: widget.footer,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.stepLabel,
    required this.spokenStep,
    required this.progress,
    required this.onBack,
  });

  final String stepLabel;
  final String spokenStep;
  final double progress;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
    // Navigation chrome, not content. At accessibility XXL a full-scale
    // "STEP 3 / 4" is wider than the progress bar it labels, and the same
    // information is spoken to a screen reader at whatever size that user
    // reads at — so capping the *visual* scale here costs nobody anything and
    // keeps the bar from being squeezed to nothing. Everything below this row
    // scales without limit.
    maxScaleFactor: 1.6,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
      child: Row(
        children: [
          // 48 via Pressable (not 44 IconButton): WCAG 2.2 AA floor.
          // arrow_back flips in RTL; chevron_left does not.
          // Tooltip kept: hover/long-press names the control like the old
          // IconButton did (and widget tests find the back control by it).
          Tooltip(
            message: L.of(context).onboardingBack,
            child: Pressable(
              onTap: onBack,
              label: L.of(context).onboardingBack,
              focusRadius: 12,
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Icon(Icons.arrow_back, size: 20, color: C.muted),
              ),
            ),
          ),
          Expanded(
            child: Semantics(
              // The bar is decorative; the eyebrow beside it carries the same
              // information as text, so announcing both is just noise.
              excludeSemantics: true,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 3,
                  backgroundColor: C.border,
                  valueColor: const AlwaysStoppedAnimation(C.accent),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            label: spokenStep,
            excludeSemantics: true,
            child: eyebrow(stepLabel),
          ),
        ],
      ),
    ),
  );
}
