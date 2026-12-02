part of 'home_shell.dart';

/// Deep-link intents, carried out without re-running `initState`'s starts.
///
/// Lives here (rather than in [_HomeShellState]) for one reason: the P2
/// size gate counts class lines, and this method's comments are load-bearing.
/// Same library, so private access is unchanged.
extension _HomeShellIntents on _HomeShellState {
  void _act(HomeIntent intent) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      // Double-stack guard: a stale intent arriving under a sheet/dialog
      // must not pile on top (`/trial` + `/log`). Sheets check
      // `isCurrent` themselves; the locked funnel pops first instead.
      final isCurrent = ModalRoute.of(context)?.isCurrent ?? true;

      // Locked intents funnel to the offer first — log behaviour preserved,
      // extended to service/trial/home-with-payload. View counted via
      // `openOffer`'s gateTapped; intent itself is not replayed post-paywall.
      // Hard gate preserved: never unlocked here. Trial sheet never opens
      // while locked (early return).
      if (ref.read(lockedProvider) && intent != const HomeIntent()) {
        if (!isCurrent) Navigator.of(context).pop();
        openOffer(context, from: _intentSource(intent));
        return;
      }

      // A `vantera://service/<id>` link is a request to look at the map, so it
      // lands there rather than on home with a toast.
      if (intent.serviceId != null) {
        ref.read(homeTabProvider.notifier).select(_HomeShellState._map);
      }
      // requirePro, inside `openLogSheet`, sends a locked user to the offer
      // instead of opening a sheet. Reading the same provider here lets the
      // consume-reset below stand aside: a reset to `/home` in the same tick
      // was last-go-wins, which cancelled the paywall before it rendered.
      var gated = false;
      if (intent.openLog && isCurrent) {
        gated = ref.read(lockedProvider);
        openLogSheet(context, ref, action: intent.logAction);
      }
      // E3, and only when `/trial` was asked for. The app no longer opens this
      // by itself near the end of the trial: an unrequested sheet about your
      // subscription ending is a churn prompt, whatever it says. Never while
      // locked (funnelled above); `showTrialSheet` single-flights.
      if (intent.openTrial && isCurrent && !ref.read(lockedProvider)) {
        unawaited(showTrialSheet(context));
      }
      // Consume the instruction: an intent route is a command, not a place.
      // Resetting the location to `/home` is what lets the *same* link fire
      // again later — a second tap on the same widget used to arrive as an
      // equal `HomeIntent` at an unchanged location, so `didUpdateWidget`
      // (correctly) saw no change and the tap did nothing at all.
      if (!gated &&
          (intent.openLog || intent.openTrial || intent.serviceId != null)) {
        context.go(Routes.home);
      }
    });
  }
}

/// Analytics source for a locked intent funnelled to the offer.
/// Matches `ProGate` tags where one exists (`log`, `service`); `trial` and
/// `home` are counted as-is via `Event.gateTapped`.
String _intentSource(HomeIntent intent) {
  if (intent.openLog) return 'log';
  if (intent.serviceId != null) return 'service';
  if (intent.openTrial) return 'trial';
  return 'home';
}
