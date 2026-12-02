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
import '../../onboarding/presentation/summary_screen.dart'
    show Guess, guessGap, guessProvider;
import 'reveal_parts.dart';
import 'reveal_timing.dart';

class RevealScreen extends ConsumerStatefulWidget {
  const RevealScreen({super.key});

  @override
  ConsumerState<RevealScreen> createState() => _RevealScreenState();
}

class _RevealScreenState extends ConsumerState<RevealScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _reveal = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: RevealTiming.total),
  );

  AppLifecycleListener? _lifecycle;

  /// The model as it was when the sequence started.
  ///
  /// Read once, never watched. A reveal whose hero number changes mid-count —
  /// because a log landed, or a forecast refreshed, or the user walked back
  /// from the summary and edited a tank — would count towards one number and
  /// arrive at another. Re-entering the screen builds a new State and takes a
  /// new snapshot, which is exactly the behaviour the summary edit path wants.
  late final Autonomy _autonomy = ref.read(autonomyProvider);

  /// Snapshotted alongside the model for the same reason: the eyebrow that
  /// says what they guessed must not change halfway through the count-up
  /// racing towards it.
  late final Guess? _guess = ref.read(guessProvider);

  /// The accent fires once per screen. `_reveal.value = 1` from a tap, a
  /// resume, and the natural end of the animation can all cross the landing
  /// point, and three haptics in a row is a fault report.
  bool _accented = false;

  @override
  void initState() {
    super.initState();

    // P29 · funnel step 2, in `initState` rather than in `build`: the reveal
    // rebuilds on every frame of a four-second animation, and an impression
    // counted per frame is not an impression.
    Analytics.instance.track(
      Event.revealShown,
      params: {
        'autonomyBucket': bucketHours(_autonomy.totalHours),
        // The prediction error, bucketed. This ships to everyone rather than
        // behind a flag, so these two are the only way to tell afterwards
        // whether the guess is doing anything — and `bucketDelta` is already
        // the signed variant, because "two days over" and "two days under" are
        // opposite findings.
        if (_guess case final g?) ...{
          'guessBucket': bucketHours(g.hours),
          'guessDeltaBucket': bucketDelta(g.hours - _autonomy.totalHours),
        },
        'skipped':
            WidgetsBinding.instance.accessibilityFeatures.disableAnimations,
      },
    );

    // Read the OS switch *before* the first frame rather than from a
    // post-frame callback. The old code painted one frame at t=0 and then
    // jumped, which is a flash of the empty state — precisely the layout jump
    // reduce-motion exists to prevent.
    //
    // `accessibilityFeatures` is the platform's own value: Android's
    // TRANSITION_ANIMATION_SCALE == 0 and iOS's UIAccessibilityIsReduceMotion-
    // Enabled. It is the same source MediaQuery.disableAnimations reads.
    if (WidgetsBinding.instance.accessibilityFeatures.disableAnimations) {
      _reveal.value = 1;
      _accent();
    } else {
      _reveal.addListener(_onTick);
      _reveal.forward();
      // Backgrounding mid-reveal: stop the ticker so a suspended app is not
      // burning frames, and on return skip to the answer. Resuming a
      // half-drawn choreography reads as a broken screen, and replaying it
      // makes someone who just switched apps wait 4 seconds twice.
      _lifecycle = AppLifecycleListener(
        onHide: _reveal.stop,
        onPause: _reveal.stop,
        onRestart: _finish,
        onShow: _finish,
      );
    }
  }

  /// Jump to the end. Used by the skip tap and by the return-from-background
  /// path; idempotent, so either can happen twice.
  void _finish() {
    if (!mounted || _reveal.value == 1) return;
    _reveal.value = 1;
    _accent();
  }

  void _accent() {
    if (_accented) return;
    _accented = true;
    playAccent();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _reveal
      ..removeListener(_onTick)
      ..dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = _autonomy;
    final f = ref.watch(formatsProvider);
    final outlook = ref.watch(forecastOutlookProvider);
    final l = L.of(context);

    return PopScope(
      // Reached with `go`, so there is nothing below to pop to — the system
      // back gesture used to drop the user out of the app from the emotional
      // centre of the flow. Back walks to the summary, the screen that led
      // here, which is also where the inputs can be edited.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.summary);
      },
      child: Scaffold(
        backgroundColor: C.revealBg,
        body: AnimatedBuilder(
          animation: _reveal,
          builder: (context, _) {
            final t = _reveal.value * RevealTiming.total;
            final done = t >= RevealTiming.total;

            final screen = GestureDetector(
              // Tap anywhere to skip the choreography — the number is the point.
              onTap: _finish,
              behavior: HitTestBehavior.opaque,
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
                              RevealHero(
                                autonomy: a,
                                t: t,
                                formats: f,
                                guess: _guess,
                              ),
                              const SizedBox(height: 22),
                              RevealVerdict(
                                autonomy: a,
                                t: t,
                                gap: guessGap(_guess, a.totalHours, f),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (done)
                        Column(
                          children: [
                            if (outlook.isNotEmpty) ...[
                              ForecastStrip(days: outlook, formats: f),
                              const SizedBox(height: 12),
                            ],
                            // The permission ask, moved here from onboarding
                            // step 4 of 4. This is the first moment it can be
                            // answered honestly: solar is the one input on
                            // screen still running on a fallback, and granting
                            // re-enters this route, which builds a fresh State,
                            // takes a fresh snapshot, and plays the whole
                            // sequence again against a number that has moved.
                            if (!ref.watch(vanStateProvider).hasLocation)
                              QuietButton(
                                l.revealSharpenSolar,
                                onTap: () => context.go(Routes.location),
                              ),
                            // One forward action, not two. "How we got this" was
                            // the primary here and is now a `QuietButton` on the
                            // tune screen: it justifies the number backwards,
                            // and the footer is pinned, so at accessibility XXL
                            // every button on it competes with the 88pt hero for
                            // the same fixed height. The arithmetic is one tap
                            // further on; the number is what this screen is for.
                            AccentButton(
                              l.revealWhatWouldFixIt,
                              semanticHint: l.revealWhatWouldFixItHint,
                              onTap: () => context.go(Routes.tune),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            );

            // While the choreography runs, the invisible tap-anywhere skip is
            // also a screen-reader button — without this a VoiceOver user
            // neither knows they can skip nor has any way to. Gone once the
            // number has landed, so it never shadows the real actions.
            return done
                ? screen
                : Semantics(
                    button: true,
                    label: l.revealSkip,
                    onTap: _finish,
                    child: screen,
                  );
          },
        ),
      ),
    );
  }
}

/// The reveal, frame by frame.
///
/// Separated from the widget because it is a timeline rather than a tree:
/// what happens at which tick, and what the haptics do. P8 measures this on
/// real hardware, and it reads better as one continuous sequence.
extension _RevealChoreography on _RevealScreenState {
  void _onTick() {
    if (_reveal.value * RevealTiming.total >= RevealTiming.countLands) {
      _accent();
    }
  }
}

/// C1–C3 · the four rings draw in, then dim and shrink behind the number.
// x
