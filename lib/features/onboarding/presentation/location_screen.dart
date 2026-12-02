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
import '../location.dart';

part 'location_screen_parts.dart';

/// Location primer — the honest reason, before the system dialog.
///
/// **No longer an onboarding step.** It is asked from the reveal instead, and
/// only when the permission is not already granted, because the reason to say
/// yes is the number on that screen: solar is the one input still running on a
/// shoulder-season fallback, and granting sharpens it visibly. Asked as step
/// 4 of 4 it was a system dialog standing between the user and the payoff,
/// with nothing on screen yet to justify it.
///
/// The screen never *requires* a location. Every path out of it reaches the
/// reveal, and the model has a documented fallback. What it does require is
/// that each refusal gets its own sentence: the difference between "you tapped
/// Don't Allow just now" and "location services have been off device-wide
/// since you got the phone" is the difference between a fixable state and a
/// pointless button.
class LocationScreen extends ConsumerStatefulWidget {
  const LocationScreen({super.key});

  @override
  ConsumerState<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends ConsumerState<LocationScreen> {
  /// Null until the user has asked us to try. Not a `FutureProvider`: the
  /// request has a side effect (a system dialog) and must fire exactly once
  /// per tap, never on a rebuild.
  LocationOutcome? _outcome;
  bool _busy = false;

  /// Watches for the return from Settings.
  ///
  /// **Only armed once the user has been to Settings**, and only ever re-runs a
  /// request that has already been asked for once. That is the whole reason
  /// there was no re-check here before: polling lifecycle for a permission
  /// change fires dialogs at the wrong moment, and the comment saying so was
  /// right. What it missed is that this screen has no other way forward — with
  /// a hard denial the retry button is not rendered at all (it lives in the
  /// `else` of the settings branch), so a user who granted the permission in
  /// Settings and came back found a screen that would never notice.
  ///
  /// Re-requesting after `deniedForever` shows no system dialog: the platform
  /// returns the stored answer. So this is silent when nothing changed and
  /// lands on the reveal when something did.
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    // The funnel marker is for resuming an unfinished flow. A finished
    // onboarding (stored profile, no step) revisiting the primer must not
    // re-mark itself: the next launch would resume onto the primer instead
    // of home, and the grant would persist as a draft rather than the profile.
    final resumed = ref.read(resumedProfileProvider);
    if (resumed == null || resumed.step != null) {
      trackFunnelRoute(Routes.location);
    }
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    _lifecycle = null;
    super.dispose();
  }

  Future<void> _request() async {
    if (_busy) return;
    setState(() => _busy = true);

    final result = await requestLocation(ref.read(geolocatorProvider));
    if (!mounted) return;

    if (result.latitude case final lat?) {
      await ref
          .read(vanStateProvider.notifier)
          .persistPosition(latitude: lat, longitude: result.longitude!);
      if (!mounted) return;
    }
    setState(() {
      _outcome = result.outcome;
      _busy = false;
    });

    Analytics.instance.track(
      Event.locationAsked,
      params: {'outcome': result.outcome.name},
    );

    // A granted, working permission has nothing left to say. Anything else
    // stays on the screen so the explanation can be read.
    if (result.latitude != null && mounted) _backToNumber();
  }

  /// Whether this outcome is one Settings can actually fix. One name for the
  /// condition, because the buttons below and [_openSettings] have to agree
  /// about it — `_openSettings` force-unwraps `_outcome`.
  bool get _showsSettings => _outcome != null && settingsFor(_outcome!) != null;

  /// Back to the number. A fresh `RevealScreen` state re-snapshots
  /// `autonomyProvider`, so a grant is not merely recorded — it is watched
  /// landing on the hero number. Pushed from outside the funnel (the map's
  /// empty state), back pops to where the user came from instead.
  void _backToNumber() {
    if (canGoBack(context)) {
      context.pop();
    } else {
      context.go(Routes.reveal);
    }
  }

  /// Forward to the what-if. Deny paths have their copy to read first (the
  /// screen stays); the footer skip then continues to tune, never back.
  void _forward() => context.go(Routes.tune);

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final copy = _copy(l, _outcome);

    return PopScope(
      // Deny gets an explicit quiet skip (footer NotNow/ContinueWithout →
      // `_forward`); system back and the chevron return to the number.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToNumber();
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
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Pressable(
                      onTap: _backToNumber,
                      label: l.locationBackTooltip,
                  focusRadius: 12,
                  child: const Padding(
                    padding: EdgeInsets.all(14),
                    child: Icon(
                      Icons.arrow_back,
                      size: 20,
                      color: C.muted,
                    ),
                  ),
                ),
              ),
              _LocationBody(copy: copy, outcome: _outcome),
              _LocationFooter(
                outcome: _outcome,
                busy: _busy,
                showsSettings: _showsSettings,
                onRequest: _request,
                onOpenSettings: _openSettings,
                onContinue: _forward,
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

typedef _Copy = ({
  String title,
  String body,
  String detail,
  IconData icon,
  Color tint,
});

/// One place where every outcome gets its sentence. A `switch` on an enum with
/// no default, so a new [LocationOutcome] cannot ship without copy.
_Copy _copy(L l, LocationOutcome? outcome) => switch (outcome) {
  null => (
    title: l.locationAskTitle,
    body: l.locationAskBody,
    detail: '',
    icon: Icons.wb_sunny_outlined,
    tint: C.accent,
  ),

  LocationOutcome.granted || LocationOutcome.approximate => (
    title: l.locationGrantedTitle,
    body: l.locationGrantedBody,
    detail: outcome == LocationOutcome.approximate
        ? l.locationApproximateDetail
        : '',
    icon: Icons.check_circle_outline,
    tint: C.accent,
  ),

  LocationOutcome.denied => (
    title: l.locationDeniedTitle,
    body: l.locationDeniedBody,
    detail: l.locationDeniedDetail,
    icon: Icons.wb_cloudy_outlined,
    tint: C.muted,
  ),

  LocationOutcome.deniedForever => (
    title: l.locationBlockedTitle,
    body: l.locationBlockedBody,
    detail: l.locationBlockedDetail,
    icon: Icons.lock_outline,
    tint: C.muted,
  ),

  LocationOutcome.serviceDisabled => (
    title: l.locationServiceOffTitle,
    body: l.locationServiceOffBody,
    detail: l.locationServiceOffDetail,
    icon: Icons.location_disabled_outlined,
    tint: C.muted,
  ),

  LocationOutcome.unavailable => (
    title: l.locationNoFixTitle,
    body: l.locationNoFixBody,
    detail: l.locationNoFixDetail,
    icon: Icons.satellite_alt_outlined,
    tint: C.muted,
  ),
};
