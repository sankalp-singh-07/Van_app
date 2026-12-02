import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/clock.dart';
import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_bridges.dart';
import '../../onboarding/presentation/summary_screen.dart'
    show Guess, guessGap, guessProvider;
import 'reveal_parts.dart';
import 'reveal_timing.dart';

part 'reveal_payoff.dart';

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

  /// Guards `_accent`, which fires once per screen. See the extension below.
  bool _accented = false;

  /// Session flag: granting location in the reveal footer re-enters this
  /// route with a fresh State and a fresh snapshot. That re-entry lands
  /// straight on the answer instead of replaying the 4.6 s choreography —
  /// the number may have moved, but the aha already landed on the first.
  /// Scoped to the grant path via `hasLocation` so a first visit with no
  /// location still plays, and so repeated mounts without a grant (tests,
  /// back-navigation) replay as before.
  static bool _sessionSeen = false;

  @override
  void initState() {
    super.initState();
    trackFunnelRoute(Routes.reveal);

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
    //
    // A second visit this session (location grant re-entry) skips the
    // choreography the same way: fresh snapshot, no replay. Gated on
    // `hasLocation` so this is the grant path only — a first visit, or a
    // re-entry without a grant, still plays.
    final grantedReentry =
        _sessionSeen && ref.read(vanStateProvider).hasLocation;
    _sessionSeen = true;
    if (WidgetsBinding.instance.accessibilityFeatures.disableAnimations ||
        grantedReentry) {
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

  /// True once the choreography actually ticked its way to the landing beat.
  ///
  /// The distinction `skipped` needs is "did this person watch the number
  /// climb, or was it simply there" — which covers a skip tap, a return from
  /// the background, and reduce motion alike. Only `_onTick` can set it,
  /// because only `_onTick` runs while the animation is playing.
  bool _countedUp = false;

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
    return PopScope(
      // Branched like Explain: pop when there is a stack (pushed entrance),
      // else walk to the summary (funnel entrance with `go`). canPop stays
      // false on the funnel path so the gesture is caught, not an OS exit
      // from the emotional centre of the flow.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) popOr(context, Routes.summary);
      },
      child: Scaffold(
        backgroundColor: C.revealBg,
        body: AnimatedBuilder(
          animation: _reveal,
          builder: (context, _) {
            final t = _reveal.value * RevealTiming.total;
            return _RevealFrame(
              t: t,
              done: t >= RevealTiming.total,
              autonomy: _autonomy,
              guess: _guess,
              horizon: _horizon,
              onSkip: _finish,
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
  /// Jump to the end. Used by the skip tap and by the return-from-background
  /// path; idempotent, so either can happen twice.
  void _finish() {
    if (!mounted || _reveal.value == 1) return;
    _reveal.value = 1;
    _accent();
  }

  void _onTick() {
    if (_reveal.value * RevealTiming.total >= RevealTiming.countLands) {
      _countedUp = true;
      _accent();
    }
  }

  /// The beat where the number lands: haptic, system sound, and the one
  /// analytics event that means "they stayed for the payoff".
  ///
  /// Fires exactly once per screen. `_reveal.value = 1` can be reached from a
  /// skip tap, a return from the background and the natural end of the
  /// animation, and three haptics in a row is a fault report.
  void _accent() {
    if (_accented) return;
    _accented = true;
    if (!WidgetsBinding.instance.accessibilityFeatures.disableAnimations) {
      playAccent();
    }

    // Tracked here rather than in `build`, for the same reason `revealShown`
    // is: this widget rebuilds every frame of a four-second animation, and an
    // event counted per frame is not an event.
    Analytics.instance.track(
      Event.revealCompleted,
      params: {
        'horizonBand': _horizon.band.name,
        'skipped': !_countedUp,
        'wallShown': _wallShown,
      },
    );
    // STRATEGY 2 · the first real path landed (snapshotted model, binding
    // constraint named from their own answers) — before any paywall trigger.
    // Fires on the same once-per-screen beat as `revealCompleted`, so the two
    // populations stay comparable.
    Analytics.instance.track(
      Event.firstPathRevealed,
      params: {
        'horizonBand': _horizon.band.name,
        'binding': _autonomy.binding.key,
      },
    );
  }

  /// Whether the wall beat has anything honest to say for the snapshotted
  /// model. Pure domain via `wallAvailable` — no `BuildContext` — so the
  /// analytics snapshot below can ask the same question the tree asks.
  bool get _wallShown => wallAvailable(_autonomy);

  /// When this van runs dry, computed against the **snapshotted** model.
  ///
  /// Not a provider watching `autonomyProvider`, for the reason ADR 0008 gives
  /// for snapshotting the hero: a forecast landing mid-sequence would leave the
  /// date naming a different number from the one on screen above it, and a
  /// payoff line that contradicts the payoff is worse than none.
  ({HorizonBand band, DateTime at, PartOfDay part}) get _horizon =>
      autonomyHorizon(
        totalHours: _autonomy.totalHours,
        now: ref.read(nowProvider).toLocal(),
        realForecastDays: ref.read(realForecastDaysProvider),
      );
}

/// C1–C3 · the four rings draw in, then dim and shrink behind the number.
