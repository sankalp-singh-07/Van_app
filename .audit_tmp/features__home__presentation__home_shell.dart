import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/funnel.dart';
import '../../../app/account_providers.dart';
import '../../../app/data_providers.dart';
import '../../../app/notify_providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../../surface/intent_router.dart';
import '../../../surface/surface_providers.dart';
import '../../build/presentation/build_tab.dart';
import '../../forecast/weather_sync.dart';
import '../../log/presentation/log_actions.dart';
import '../../log/presentation/log_history_screen.dart';
import '../../log/presentation/log_sheet.dart';
import '../../map/presentation/map_tab.dart';
import '../../map/presentation/nearest_panel.dart';
import '../../observe/motion_sampler.dart';
import '../../paywall/presentation/pro_gate.dart';
import 'home_tab.dart';
import 'trial_sheet.dart';

/// What a route onto the shell is asking it to do beyond "be visible".
///
/// A value rather than four constructor flags, because the four routes now
/// share one page and one `State` — so the shell has to be able to tell "the
/// same intent, rebuilt" from "a new deep link arrived" and act only on the
/// second. Equality is what makes that comparison possible.
@immutable
class HomeIntent {
  const HomeIntent({
    this.openLog = false,
    this.openTrial = false,
    this.serviceId,
    this.logAction,
  });

  /// `vantera://log`.
  final bool openLog;

  /// P20. The action a Siri phrase, an app shortcut or a widget tap named, so
  /// the sheet opens past the picker. Null is the plain quick log.
  final LogAction? logAction;

  /// `/trial`, which is what a lifecycle notification opens.
  final bool openTrial;

  /// `vantera://service/<id>` — lands on the map tab with that point selected.
  final String? serviceId;

  @override
  bool operator ==(Object other) =>
      other is HomeIntent &&
      other.openLog == openLog &&
      other.openTrial == openTrial &&
      other.serviceId == serviceId &&
      other.logAction == logAction;

  @override
  int get hashCode => Object.hash(openLog, openTrial, serviceId, logAction);
}

/// The product surface: four tabs, all of them real.
///
/// [IndexedStack] rather than a swapped child, because "state preservation per
/// tab" is the requirement and this is the one-widget version of it — the log's
/// scroll offset, the map's selected filter and the build screen's what-if
/// sliders all survive a round trip through another tab, without any of them
/// having to persist anything.
///
/// The cost is that all four subtrees stay alive. That is the point, and at
/// four tabs it is cheap; the alternative is three screens that silently reset
/// and a bug report per tab.
///
/// Every route onto it shares one page key, so a deep link updates this
/// shell rather than replacing it — see [HomeIntent].
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({this.intent = const HomeIntent(), super.key});

  final HomeIntent intent;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  // One definition with the "nearest stop" panel's tab hand-off — see
  // `kMapTabIndex` beside `homeTabProvider`.
  static const _map = kMapTabIndex;

  @override
  void initState() {
    super.initState();
    // P12. Starts here rather than in `bootstrap` because this is the first
    // moment the app is past onboarding and genuinely in use — sampling a
    // position behind the location primer would be the exact bad behaviour the
    // primer promises we do not do.
    // Both of these reach `appDbProvider`, which throws by design rather than
    // silently opening a real file — so they are gated on there being one.
    // Every other subsystem below makes the same check inside its own `start`.
    if (ref.read(maybeAppDbProvider) != null) {
      // The outbox. Started here for the same reason as everything below it,
      // and conspicuously absent before: the worker had a full lifecycle — a
      // 30 s tick, a drain on resume, jittered backoff, a retry ceiling — and
      // nothing ever called `start()`, so all of it was dead code and the only
      // thing that moved a queued write was pull-to-refresh on one specific
      // screen. A user who logged a fill and closed the app had queued a row
      // that would sit there indefinitely.
      ref.read(outboxWorkerProvider).start();
      // The store, on resume. Without this a cancellation or a refund never
      // reached the app — see `EntitlementSync`.
      ref.read(entitlementSyncProvider).start();
    }
    ref.read(motionSamplerProvider).start();
    // P13, and for the same reason: this is the first moment the app is past
    // onboarding and in use, so it is the first moment there is a position
    // worth asking the weather about. Silent on every failure — the ladder
    // already renders a correct, labelled screen from what is on disk.
    ref.read(weatherSyncProvider).start();
    // P18, same reasoning again: nothing is planned or scheduled until the app
    // is past onboarding. It asks for nothing here — the permission prompt
    // belongs to the first logged fill, not to arriving on the dashboard.
    unawaited(ref.read(notificationSchedulerProvider).start());
    // P19/P20, same reasoning again. The widget shows the number, so there is
    // nothing to show until there is a number; pushing an empty snapshot from
    // `bootstrap` would put a dash on the home screen of a user who is three
    // taps from having a real one.
    unawaited(ref.read(surfaceSyncProvider).start());
    unawaited(ref.read(intentRouterProvider).start());
    // P29 · the funnel's two derived steps. Read here rather than watched in a
    // screen because the transition it is listening for can happen while the
    // user is on any tab, and a listener disposed with the dashboard would
    // miss it.
    ref.read(funnelProvider);

    _act(widget.intent);
  }

  /// A second deep link arriving at the shell that is already on screen.
  ///
  /// This is the case that did not exist before the four routes shared a page:
  /// each one built its own shell, so "arriving" and "being replaced" were the
  /// same event. Now the shell survives, and the new instruction has to be
  /// carried out without re-running the five `start()` calls above.
  @override
  void didUpdateWidget(HomeShell old) {
    super.didUpdateWidget(old);
    if (widget.intent != old.intent) _act(widget.intent);
  }

  void _act(HomeIntent intent) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // A `vantera://service/<id>` link is a request to look at the map, so it
      // lands there rather than on home with a toast.
      if (intent.serviceId != null) {
        ref.read(homeTabProvider.notifier).select(_map);
      }
      if (intent.openLog) {
        openLogSheet(context, ref, action: intent.logAction);
      }
      // E3, and only when `/trial` was asked for. The app no longer opens this
      // by itself near the end of the trial: an unrequested sheet about your
      // subscription ending is a churn prompt, whatever it says.
      if (intent.openTrial) {
        unawaited(showTrialSheet(context));
      }
      // Consume the instruction: an intent route is a command, not a place.
      // Resetting the location to `/home` is what lets the *same* link fire
      // again later — a second tap on the same widget used to arrive as an
      // equal `HomeIntent` at an unchanged location, so `didUpdateWidget`
      // (correctly) saw no change and the tap did nothing at all.
      if (intent.openLog || intent.openTrial || intent.serviceId != null) {
        context.go(Routes.home);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // The selected tab lives in a provider rather than in this State so that a
    // panel several levels down — "nearest grey dump" — can hand the user to
    // the map without an `onOpenMap` callback threaded through every widget
    // between here and there.
    final tab = ref.watch(homeTabProvider);
    final l = L.of(context);

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: tab,
                children: [
                  // Home is never gated. The frozen number and the soft-lock
                  // banner are the ask; a user who cannot see what they lost
                  // has nothing to buy back.
                  const HomeTab(),
                  ProGate(
                    feature: 'log',
                    title: l.gateLogTitle,
                    body: l.gateLogBody,
                    child: const LogTab(),
                  ),
                  ProGate(
                    feature: 'map',
                    title: l.gateMapTitle,
                    body: l.gateMapBody,
                    child: MapTab(focusId: widget.intent.serviceId),
                  ),
                  ProGate(
                    feature: 'build',
                    title: l.gateBuildTitle,
                    body: l.gateBuildBody,
                    child: const BuildTab(),
                  ),
                ],
              ),
            ),
            TabBarNav(
              activeIndex: tab,
              onTap: ref.read(homeTabProvider.notifier).select,
            ),
          ],
        ),
      ),
    );
  }
}
// x
