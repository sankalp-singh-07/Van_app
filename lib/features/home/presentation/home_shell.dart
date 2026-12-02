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
import '../../../l10n/l10n_bridges.dart';
import '../../../surface/intent_router.dart';
import '../../../surface/surface_providers.dart';
import '../../build/presentation/build_tab.dart';
import '../../forecast/weather_sync.dart';
import '../../log/presentation/log_actions.dart';
import '../../log/presentation/log_history_screen.dart';
import '../../log/presentation/log_sheet.dart';
import '../../map/presentation/map_tab.dart';
import '../../map/presentation/nearest_panel.dart';
import '../../map/service_sync.dart';
import '../../observe/motion_sampler.dart';
import '../../paywall/presentation/pro_gate.dart';
import '../hero_delta.dart';
import 'home_tab.dart';
import 'trial_sheet.dart';

part 'home_shell_parts.dart';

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

class _HomeShellState extends ConsumerState<HomeShell> with RestorationMixin {
  // One definition with the "nearest stop" panel's tab hand-off — see
  // `kMapTabIndex` beside `homeTabProvider`.
  static const _map = kMapTabIndex;

  /// The selected tab, mirrored to the OS restoration bucket. The provider
  /// stays the source of truth in-session (panels several levels down drive
  /// it); this mirror is what survives process death: `restorationScopeId`
  /// restores the *location* (including `/service/:id`, which [_act] maps to
  /// the map tab) but not provider state, so a plain `/home` relaunch would
  /// otherwise always reopen on tab 0. No new dependency and no data-layer
  /// column — the bucket is OS-managed alongside the router's own.
  final _restorableTab = RestorableInt(0);

  @override
  String? get restorationId => 'home-shell';

  @override
  void restoreState(RestorationBucket? oldBucket, bool initialRestore) {
    registerForRestoration(_restorableTab, 'tab');
  }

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
    // The service points around the van, fetched into the same local table
    // the map already reads. Silent on every failure — offline is the normal
    // state this app is designed around, and the cached rows keep showing.
    ref.read(serviceSyncProvider).start();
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
    // miss it. Skipped with no database (widget tests, database-less runs):
    // every rung it watches is db- or store-backed, and `plansProvider`'s
    // bounded store timeouts would otherwise outlive the test teardown.
    if (ref.read(maybeAppDbProvider) != null) ref.read(funnelProvider);
    // The day-over-day comparison, made once and then re-baselined. It has to
    // happen here rather than in the card: recording today's figure is what
    // makes tomorrow's comparison possible, and a card that both read and wrote
    // the baseline would compute itself to zero the moment it rendered.
    unawaited(ref.read(heroDeltaProvider.notifier).capture());

    _act(widget.intent);
    // Rehydrate the tab the OS bucket remembered. Post-frame: selecting
    // during initState would write the provider mid-build. Skipped whenever
    // the arrival carries its own instructions (service/log/trial intent
    // owns the tab via [_act]) — the bucket only answers a plain `/home`.
    // No-op on fresh installs and in tests (bucket empty → 0 == default).
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (widget.intent != const HomeIntent()) return;
      if (_restorableTab.value != ref.read(homeTabProvider)) {
        ref.read(homeTabProvider.notifier).select(_restorableTab.value);
      }
    });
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

  @override
  Widget build(BuildContext context) {
    // The selected tab lives in a provider rather than in this State so that a
    // panel several levels down — "nearest grey dump" — can hand the user to
    // the map without an `onOpenMap` callback threaded through every widget
    // between here and there.
    final tab = ref.watch(homeTabProvider);
    // Mirror to the restoration bucket (see [_restorableTab]). One-way per
    // frame at most: writing the same value is a no-op.
    if (_restorableTab.value != tab) _restorableTab.value = tab;
    final l = L.of(context);

    // The four destination names come from the ARB. They were a `static const`
    // English list inside the design system, which put the product's primary
    // navigation outside localisation entirely.
    final labels = tabLabels(l);
    final select = ref.read(homeTabProvider.notifier).select;
    final tabs = IndexedStack(
      index: tab,
      children: _gatedTabs(l, widget.intent.serviceId),
    );

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        // **Where the navigation lives is a function of width, and nothing
        // else.** Below [kSideNavWidth] it is a tab bar under the thumb; above
        // it, a sidebar down the leading edge. Both drive the same provider
        // with the same indices, so no tab, panel or deep link knows which one
        // it is running under — see [SideNav].
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Phone (<900): pixel-identical, early return.
            if (constraints.maxWidth < kSideNavWidth) {
              return Column(
                children: [
                  Expanded(child: tabs),
                  TabBarNav(activeIndex: tab, labels: labels, onTap: select),
                ],
              );
            }
            // Phone landscape (e.g. 932x430): wide but short — keep thumb
            // nav. iPads (shortestSide >= 768) still get SideNav; Duo
            // unfolded (shortestSide ~540) stays on TabBarNav.
            if (MediaQuery.sizeOf(context).shortestSide < 600) {
              return Column(
                children: [
                  Expanded(child: tabs),
                  TabBarNav(activeIndex: tab, labels: labels, onTap: select),
                ],
              );
            }
            // Duo unfolded: keep nav/content off the hinge. 12 base gap
            // preserves the pre-existing no-hinge visual; hinge width
            // replaces it when present (same as before, now via hingeGap()).
            final hinge = hingeGap(context);
            return Row(
              children: [
                SideNav(activeIndex: tab, labels: labels, onTap: select),
                SizedBox(width: hinge > 0 ? hinge : duoGutter),
                Expanded(child: tabs),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// **All four tabs, all gated**, in `TabBarNav`'s order.
///
/// Home joined the list with ADR 0024, and the old argument for leaving it open
/// survives the change: `ProGate` blurs the real dashboard rather than replacing
/// it, so the ask is still their own number.
///
/// One table rather than four inline `ProGate`s, and top-level rather than a
/// method, because it is a list of facts about the product and not part of the
/// shell's behaviour. Four near-identical blocks is where a tag ends up pasted
/// twice and two gates quietly report as one.
/// Each tab now says how wide it wants to be, because `Readable` came out of
/// `MaterialApp.builder` — see the note on `_route`. Home lays out in two
/// columns and takes the width; the map wanted the whole iPad all along, and
/// `readable.dart` said so; Log widens to 720 on tablets and Build flows in
/// two — both manage it themselves, so neither stays wrapped here.
List<Widget> _gatedTabs(L l, String? serviceId) => [
  ProGate(
    feature: 'home',
    title: l.gateHomeTitle,
    body: l.gateHomeBody,
    child: const HomeTab(),
  ),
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
    child: MapTab(focusId: serviceId),
  ),
  ProGate(
    feature: 'build',
    title: l.gateBuildTitle,
    body: l.gateBuildBody,
    child: const BuildTab(),
  ),
];
