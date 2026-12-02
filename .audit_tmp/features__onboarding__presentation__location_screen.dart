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

  Future<void> _request() async {
    if (_busy) return;
    setState(() => _busy = true);

    final result = await requestLocation(ref.read(geolocatorProvider));
    if (!mounted) return;

    if (result.latitude case final lat?) {
      ref
          .read(vanStateProvider.notifier)
          .update(
            (s) => s.copyWith(latitude: lat, longitude: result.longitude),
          );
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
    if (result.latitude != null && mounted) _continue();
  }

  Future<void> _openSettings() async {
    final open = settingsFor(_outcome!);
    if (open == null) return;
    await open(ref.read(geolocatorProvider));
    // Deliberately no re-check on return. The user may take a minute in
    // Settings, or never come back; re-requesting when they do is a tap away,
    // and polling app lifecycle for a permission change is a well-known source
    // of dialogs firing at the wrong moment.
  }

  /// Back to the number. A fresh `RevealScreen` state re-snapshots
  /// `autonomyProvider`, so a grant is not merely recorded — it is watched
  /// landing on the hero number.
  void _continue() => context.go(Routes.reveal);

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final copy = _copy(l, _outcome);

    return PopScope(
      // There is no route below this one — the reveal was reached with `go`,
      // like every other screen in the flow — so the system back gesture would
      // otherwise drop the user out of the app.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _continue();
      },
      child: Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  onPressed: _continue,
                  icon: const Icon(Icons.arrow_back, size: 20, color: C.muted),
                  constraints: const BoxConstraints(
                    minWidth: 44,
                    minHeight: 44,
                  ),
                  tooltip: l.locationBackTooltip,
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          copy.title,
                          style: sans(
                            size: 24,
                            weight: FontWeight.w600,
                            spacing: -0.5,
                            height: 1.2,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(copy.body, style: sans(color: C.muted, height: 1.4)),
                      const SizedBox(height: 20),
                      Icon(copy.icon, size: 56, color: copy.tint),
                      const SizedBox(height: 16),
                      Text(
                        l.locationPrivacy,
                        style: sans(size: 14, color: C.dim, height: 1.5),
                      ),
                      if (_outcome != null) ...[
                        const SizedBox(height: 16),
                        // Live so the outcome is spoken the moment it changes —
                        // the system dialog steals focus, and a silent swap
                        // back would leave a screen-reader user with no idea
                        // what happened.
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            copy.detail,
                            style: sans(size: 14, color: C.muted, height: 1.5),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (settingsFor(_outcome ?? LocationOutcome.denied) !=
                            null &&
                        _outcome != null)
                      AccentButton(
                        _outcome == LocationOutcome.serviceDisabled
                            ? l.locationOpenDeviceSettings
                            : l.locationOpenAppSettings,
                        onTap: _openSettings,
                      )
                    else
                      AccentButton(
                        _busy
                            ? l.locationFinding
                            : _outcome == null
                            ? l.locationAllow
                            : l.locationTryAgain,
                        enabled: !_busy,
                        onTap: _request,
                      ),
                    QuietButton(
                      _outcome == null
                          ? l.locationNotNow
                          : l.locationContinueWithout,
                      onTap: _continue,
                    ),
                  ],
                ),
              ),
            ],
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
// x
