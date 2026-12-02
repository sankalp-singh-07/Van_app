import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

/// STRATEGY 2 · the "Working out how long you last off-grid…" loader between
/// the quiz and the number.
///
/// Quiz (rig → systems → crew → summary) hands over here, and this hands over
/// to the reveal — never to the paywall. The minimum ~1.2 s perceived build is
/// the handoff: long enough to read as work being done on *their* answers
/// (the subtitle names the picked rig), short enough to never feel like a
/// wait. Then it auto-advances; there is nothing to tap and nothing to sell.
///
/// No new l10n: the title is the one English sentence this funnel owns (like
/// the reveal's eyebrow copy it is product voice, not chrome), and the
/// subtitle reuses the rig name already on screen in the summary.
class IntroMapScreen extends ConsumerStatefulWidget {
  const IntroMapScreen({super.key});

  /// The minimum perceived build, in milliseconds. The progress bar and the
  /// auto-advance share it, so the handoff lands exactly when the bar fills.
  static const buildMs = 1400;

  @override
  ConsumerState<IntroMapScreen> createState() => _IntroMapScreenState();
}

class _IntroMapScreenState extends ConsumerState<IntroMapScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _build = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: IntroMapScreen.buildMs),
  );

  Timer? _advance;
  bool _sent = false;

  @override
  void initState() {
    super.initState();
    trackFunnelRoute(Routes.introMap);
    if (WidgetsBinding.instance.accessibilityFeatures.disableAnimations) {
      _build.value = 1;
    } else {
      _build.forward();
    }
    // The build is perceived work, not animation: reduce-motion still waits
    // the minimum, it just skips the moving bar.
    _advance = Timer(
      const Duration(milliseconds: IntroMapScreen.buildMs),
      _finish,
    );
  }

  void _finish() {
    if (_sent || !mounted) return;
    _sent = true;
    Analytics.instance.track(
      Event.introMapBuilt,
      params: {'rigSet': ref.read(vanStateProvider).rig != null},
    );
    context.go(Routes.reveal);
  }

  @override
  void dispose() {
    _advance?.cancel();
    _build.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(vanStateProvider);
    final l = L.of(context);
    return PopScope(
      // Back re-opens the answers, never forward: the loader is a handoff,
      // not a step, so it sits outside Routes.onboarding and walks back
      // explicitly like the reveal does.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) popOr(context, Routes.summary);
      },
      child: Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Working out how long you last off-grid…',
                      style: sans(
                        size: 24,
                        weight: FontWeight.w600,
                        spacing: -0.5,
                        height: 1.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      v.rig == null
                          ? l.summarySubtitle
                          : l.systemsSubtitle(v.rigShort),
                      style: sans(color: C.muted, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    AnimatedBuilder(
                      animation: _build,
                      builder: (context, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: _build.value,
                          minHeight: 3,
                          backgroundColor: C.border,
                          valueColor:
                              const AlwaysStoppedAnimation(C.accent),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
