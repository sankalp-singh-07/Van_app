part of 'location_screen.dart';

/// Settings jumps, out of [_LocationScreenState] for the P2 size gate.
///
/// Only the parts that never touch `setState` live here — an extension is not
/// a [State] subclass, so `setState` from one is an analyzer warning.
/// [_request] stays in the main file for that reason.
extension _LocationScreenSettings on _LocationScreenState {
  Future<void> _openSettings() async {
    final open = settingsFor(_outcome!);
    if (open == null) return;
    // Armed *before* the jump, so the resume that brings the user back is the
    // one that re-checks. See [_lifecycle] for why this is safe here and would
    // not be on a screen that had not already asked.
    _lifecycle ??= AppLifecycleListener(onResume: _recheck);
    await open(ref.read(geolocatorProvider));
  }

  /// Back from Settings. Asks again only if the answer could have changed.
  void _recheck() {
    if (!mounted || _busy || _outcome == null) return;
    // A granted permission is a finished screen; nothing to re-ask.
    if (_outcome == LocationOutcome.granted ||
        _outcome == LocationOutcome.approximate) {
      return;
    }
    unawaited(_request());
  }
}

/// The scrollable copy section of the primer screen.
class _LocationBody extends StatelessWidget {
  const _LocationBody({required this.copy, required this.outcome});

  final _Copy copy;
  final LocationOutcome? outcome;

  @override
  Widget build(BuildContext context) {
    return Expanded(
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
              L.of(context).locationPrivacy,
              style: sans(size: 14, color: C.dim, height: 1.5),
            ),
            if (outcome != null) ...[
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
    );
  }
}

/// The action buttons of the primer screen.
class _LocationFooter extends StatelessWidget {
  const _LocationFooter({
    required this.outcome,
    required this.busy,
    required this.showsSettings,
    required this.onRequest,
    required this.onOpenSettings,
    required this.onContinue,
  });

  final LocationOutcome? outcome;
  final bool busy;
  final bool showsSettings;
  final VoidCallback onRequest;
  final VoidCallback onOpenSettings;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // **Both, when a settings jump is on offer.** This used to
          // be an either/or: on `deniedForever` or `serviceDisabled`
          // the retry lived in the `else` branch and so was never
          // built at all. Combined with there being no re-check on
          // return, the screen was a dead end — the user could open
          // Settings, grant the permission, come back, and find
          // nothing that would make the app look again.
          //
          // `_recheck` covers the ordinary path; this covers the user
          // who fixed it some other way, or who backgrounded the app
          // long enough for the listener to be the wrong signal.
          if (showsSettings) ...[
            AccentButton(
              outcome == LocationOutcome.serviceDisabled
                  ? l.locationOpenDeviceSettings
                  : l.locationOpenAppSettings,
              onTap: onOpenSettings,
            ),
            // `QuietButton` has no `enabled` knob like `AccentButton`
            // does above: while busy the tap target is removed
            // instead of dimmed. `_request` guards `_busy` itself;
            // this keeps the press from registering at all.
            IgnorePointer(
              ignoring: busy,
              child: QuietButton(
                busy ? l.locationFinding : l.locationTryAgain,
                onTap: onRequest,
              ),
            ),
          ] else
            AccentButton(
              busy
                  ? l.locationFinding
                  : outcome == null
                  ? l.locationAllow
                  : l.locationTryAgain,
              enabled: !busy,
              onTap: onRequest,
            ),
          QuietButton(
            outcome == null ? l.locationNotNow : l.locationContinueWithout,
            onTap: onContinue,
          ),
        ],
      ),
    );
  }
}
