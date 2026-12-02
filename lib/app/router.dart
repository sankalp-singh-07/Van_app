import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../analytics/analytics.dart';
import '../analytics/events.dart';
import '../features/build/presentation/account_screen.dart';
import '../features/diagnostics/presentation/diagnostics_screen.dart';
import '../features/forecast/presentation/forecast_screen.dart';
import '../features/home/presentation/home_shell.dart';
import '../features/log/presentation/log_actions.dart';
import '../features/map/presentation/regions_screen.dart';
import '../features/onboarding/presentation/cold_screen.dart';
import '../features/onboarding/presentation/crew_screen.dart';
import '../features/onboarding/presentation/location_screen.dart';
import '../features/onboarding/presentation/rig_screen.dart';
import '../features/onboarding/presentation/summary_screen.dart';
import '../features/onboarding/presentation/systems_screen.dart';
import '../features/paywall/presentation/confirmed_screen.dart';
import '../features/paywall/presentation/paywall_screen.dart';
import '../features/paywall/presentation/pro_gate.dart';
import '../features/resource/presentation/resource_screen.dart';
import '../features/reveal/presentation/explain_screen.dart';
import '../features/reveal/presentation/intro_map_screen.dart';
import '../features/reveal/presentation/reveal_screen.dart';
import '../features/reveal/presentation/tune_screen.dart';
import '../features/service/presentation/service_detail_screen.dart';
import '../l10n/app_localizations.dart';
import '../repo/profile_repo.dart';
import 'account_providers.dart';
import 'providers.dart';

part 'router_routes.dart';

/// Whether this screen was pushed onto something.
///
/// `context.canPop()` is not safe to call unconditionally: it reaches for
/// `GoRouter.of`, which **throws** when there is no router above it. That is
/// not a hypothetical — the widget tests pump single screens directly, with no
/// router at all, and a screen that asks about its own stack during `build`
/// takes the whole test down with it.
///
/// False with no router is also the right answer on the merits: a screen with
/// no navigator has nothing to go back to.
bool canGoBack(BuildContext context) =>
    GoRouter.maybeOf(context) != null && context.canPop();

/// Pop if there is anything to pop; otherwise go to [fallback].
///
/// The pushed-over-shell routes (`/resource/:key`, `/forecast`, `/stop/:id`,
/// `/diagnostics`, `/regions`) normally sit on a stack, but a restored session
/// or a cold deep link can start life directly on one, where a bare `pop`
/// throws `GoError` and strands the user.
///
/// [Routes.explain] needs a fallback that is not home: it is reachable both by
/// `push` from the resource screen and by `go` from the tune screen, and the
/// second has no stack at all.
void popOr(BuildContext context, String fallback) =>
    canGoBack(context) ? context.pop() : context.go(fallback);

/// [popOr] with the answer that is right for every pushed-over-shell screen.
void popOrHome(BuildContext context) => popOr(context, Routes.home);

/// Matches the old AnimatedSwitcher: a 240 ms fade with a 12‰ upward slide.
///
/// P25 · the durations are read from the platform rather than from a
/// `MediaQuery`, because a page's transition duration is fixed when the page is
/// built and there is no context in the tree yet. It is the same flag —
/// `MediaQuery.disableAnimations` is populated from `accessibilityFeatures`.
/// Zero here means the new screen is simply *there*, which is what someone who
/// asked the OS for no motion is asking for.
CustomTransitionPage<void> _fade(LocalKey key, Widget child) {
  final duration = reduceMotion
      ? Duration.zero
      : const Duration(milliseconds: 240);

  return CustomTransitionPage<void>(
    key: key,
    child: child,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, anim, _, child) => FadeTransition(
      opacity: CurvedAnimation(parent: anim, curve: Curves.easeOut),
      child: SlideTransition(
        position: Tween(
          begin: const Offset(0, 0.012),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOut)),
        child: child,
      ),
    ),
  );
}

/// [wide] opts a route out of the readable column.
///
/// `Readable` used to sit in `MaterialApp.builder`, above every route at once.
/// That was right while the product was one column at every size, and it is
/// what made the app a 560 dp strip in the middle of an iPad with two thirds of
/// the screen black — the shape of a phone app that has been stretched, because
/// it was one. Its own note said the move was to hoist it down to the routes
/// rather than add a knob to it, and this is that: single-column screens keep
/// the column, and the screens that lay out in two ([CardFlow]) take the width
/// and manage it themselves.
///
/// The default is the old behaviour, so a route that says nothing is unchanged.
GoRoute _route(
  String path,
  Widget Function(GoRouterState) build, {
  bool wide = false,
}) => GoRoute(
  path: path,
  pageBuilder: (context, state) =>
      _fade(state.pageKey, wide ? build(state) : Readable(child: build(state))),
);

/// A route that is withheld without an entitlement.
///
/// The `Builder` exists because the gate's copy is localised and
/// `pageBuilder`'s context sits above `Localizations`. Wrapping it once here
/// makes adding a gated route one line rather than six, and a gate that is
/// tedious to add is a gate somebody forgets.
///
/// [feature] is the analytics tag — keep them distinct, see `Event.gateTapped`.
GoRoute _gated(
  String path,
  String feature,
  ({String title, String body}) Function(L) copy,
  Widget Function(GoRouterState) build, {
  bool wide = false,
}) => _route(
  path,
  wide: wide,
  (state) => Builder(
    builder: (context) {
      final c = copy(L.of(context));
      return ProGate(
        feature: feature,
        title: c.title,
        body: c.body,
        child: build(state),
      );
    },
  ),
);

/// The key every route onto the tab shell shares.
///
/// Constant, so GoRouter sees one page across `/home`, `/log`, `/service/:id`
/// and `/trial` and updates the live shell instead of replacing it. That is
/// what preserves per-tab state across a deep link.
const _shellKey = ValueKey<String>('home-shell');

CustomTransitionPage<void> _shellPage(HomeIntent intent) =>
    _fade(_shellKey, HomeShell(intent: intent));

/// Bounces an arrival on a later onboarding step back to where the saved draft
/// says to resume.
///
/// Fail-closed to [Routes.resumeTarget] for stored drafts: an incomplete
/// draft (stored step != null) always redirects a guarded arrival elsewhere
/// to its resume target. Completeness is the stored step ordering, not one
/// in-memory field.
///
/// First run (`resumed == null`) keeps the onboarding steps walkable and
/// cold-guards the funnel: location, reveal, tune, explain and paywall need
/// an in-flow signal (a picked rig) and otherwise redirect to [Routes.cold],
/// so a cold deep link cannot bypass onboarding straight to the number.
String? _onboardingRedirect(BuildContext context, GoRouterState state) {
  const guarded = {
    Routes.rig,
    Routes.systems,
    Routes.crew,
    Routes.summary,
    Routes.introMap,
    Routes.reveal,
    Routes.tune,
    Routes.explain,
    Routes.paywall,
    Routes.location,
  };
  if (!guarded.contains(state.matchedLocation)) return null;
  ProfileDraft? resumed;
  try {
    final container = ProviderScope.containerOf(context);
    resumed = container.read(resumedProfileProvider);
    final van = container.read(vanStateProvider);
    if (resumed == null) {
      // First run (no profile row): the onboarding steps are always
      // walkable; funnel arrivals need an in-flow signal (a picked rig),
      // else a cold deep link bypasses onboarding straight to the number.
      if (Routes.onboarding.contains(state.matchedLocation)) return null;
      if (state.matchedLocation == Routes.cold) return null;
      if (van.rig != null) return null;
      // Locked-intent funnel, not a bypass: `_lockedIntentRedirect` sends a
      // locked `/log`, `/trial` or `/service/:id` to the paywall carrying
      // `?next=`, and bouncing that to cold strands a locked user (expired,
      // reinstalled, pre-onboarding deep link) with no way to the offer.
      // A bare first-run `/paywall` with no `?next=` still falls to cold.
      if (state.matchedLocation == Routes.paywall &&
          state.uri.queryParameters.containsKey('next')) {
        return null;
      }
      return Routes.cold;
    }
  } catch (_) {
    // No provider scope above the router, or a read raced a teardown: fail
    // open rather than strand the user.
    return null;
  }
  if (resumed.step == null) return null;
  final target = Routes.resumeTarget(resumed.step, hasProfile: true);
  if (target == state.matchedLocation) return null;
  // Step ordering, not one field: back-edits and the immediate Continue
  // step stay; jumps past unanswered steps bounce to the resume target.
  if (Routes.isForwardStep(resumed.step, state.matchedLocation)) return null;
  return target;
}

/// Locked deep-link intents funnel to the offer, never to a gated shell.
///
/// Unified: `/log`, `/trial` and `/service/:id` all redirect when locked —
/// no intent splits. Plain `/home` stays on the (blurred) dashboard, and
/// every `_gated` route keeps rendering `ProGate` rather than redirecting.
/// The hard paywall is preserved: this never unlocks, only funnels.
///
/// The original location (including `?action=` and the encoded service id)
/// is preserved as `?next=` so the paywall can return after purchase. The
/// intent is not auto-replayed today — a sheet opening unrequested
/// post-purchase reads as a surprise — but the return arg is the contract
/// for that later step.
///
/// Same fail-open shape as [_onboardingRedirect]: no scope, no decision.
String? _lockedIntentRedirect(BuildContext context, GoRouterState state) {
  final path = state.uri.path;
  final isIntent =
      path == Routes.log ||
      path == Routes.trial ||
      path.startsWith('/service/');
  if (!isIntent) return null;
  bool locked = false;
  try {
    locked = ProviderScope.containerOf(context).read(lockedProvider);
  } catch (_) {
    return null;
  }
  if (!locked) return null;
  final next = state.uri.toString();
  if (next == Routes.paywall || next.startsWith('${Routes.paywall}?')) {
    return null;
  }
  return Uri(path: Routes.paywall, queryParameters: {'next': next}).toString();
}

/// Post-aha paywall interstitial: one showing of the offer on the way home.
///
/// Fires only on a plain `/home` arrival (never `/log`, `/trial`,
/// `/service/:id`, never between summary → reveal or reveal → tune) when
/// onboarding is finished, the session funnel reached the number (reveal
/// seen via `enterRoute`), and the offer has not been shown yet
/// ([hasSeenPaywall]). Redirects to the paywall carrying `?next=` so
/// dismiss lands back on home; the dismiss cap ([kMaxPaywallDismissals])
/// stays downstream on the paywall itself.
///
/// Never unconditional: plain `/home` otherwise keeps rendering the blurred
/// `ProGate`, so a dismiss never loops. Diagnostics and account are ungated
/// and untouched; locked intents stay unified in [_lockedIntentRedirect].
String? _paywallInterstitialRedirect(BuildContext context, GoRouterState state) {
  if (state.matchedLocation != Routes.home) return null;
  if (state.uri.path != Routes.home) return null;
  late ProfileDraft? resumed;
  late String? liveStep;
  late bool locked;
  try {
    final container = ProviderScope.containerOf(context);
    resumed = container.read(resumedProfileProvider);
    liveStep = container.read(vanStateProvider.notifier).step;
    locked = container.read(lockedProvider);
    if (!locked) return null;
    // Finished onboarding: a profile row exists. First run (null) never fires.
    if (resumed == null) return null;
    // Post-aha: the funnel reached the number this session or on disk.
    // STRATEGY 2 · [Routes.introMap] is deliberately absent: reaching the
    // loader is not value, staying for the number is. A kill mid-loader
    // resumes onto the loader itself (via funnelResume), never the paywall.
    const aha = {
      Routes.reveal,
      Routes.tune,
      Routes.explain,
      Routes.location,
    };
    final revealSeen =
        (liveStep != null && aha.contains(liveStep)) ||
        (resumed.step != null && aha.contains(resumed.step));
    if (!revealSeen) return null;
    // Once per install: never after the offer has been shown.
    if (hasSeenPaywall(container)) return null;
  } catch (_) {
    return null;
  }
  final next = state.uri.toString();
  if (next == Routes.paywall || next.startsWith('${Routes.paywall}?')) {
    return null;
  }
  return Uri(path: Routes.paywall, queryParameters: {'next': next}).toString();
}

String? _appRedirect(BuildContext context, GoRouterState state) =>
    _onboardingRedirect(context, state) ??
    _lockedIntentRedirect(context, state) ??
    _paywallInterstitialRedirect(context, state);

/// [initialLocation] is how a resumed session starts on the step it died on.
/// `bootstrap` reads it off the profile row before the first frame, so there
/// is no flash of the cold open on the way to step 3.
GoRouter createRouter({
  bool? trialEligible,
  String initialLocation = Routes.cold,
}) => appRouter = GoRouter(
  initialLocation: initialLocation,
  restorationScopeId: 'vantera_router',
  // A link that matches nothing — an old widget pointing at a renamed route, a
  // truncated `vantera://` URL, a path parameter that survived encoding but not
  // parsing — used to land on GoRouter's built-in error page: light-theme
  // Material under a dark app, a raw exception, and on a cold start no back
  // gesture to leave with, because it *is* the bottom of the stack. The only
  // way out was to kill the app.
  errorBuilder: (context, state) => _RouteNotFound(state.uri.toString()),
  redirect: _appRedirect,
  routes: [
    _route(Routes.cold, (_) => const ColdScreen()),
    _route(Routes.rig, (_) => const RigScreen()),
    _route(Routes.systems, (_) => const SystemsScreen()),
    _route(Routes.crew, (_) => const CrewScreen()),
    _route(Routes.location, (_) => const LocationScreen()),
    _route(Routes.summary, (_) => const SummaryScreen()),
    _route(Routes.introMap, (_) => const IntroMapScreen()),
    _route(Routes.reveal, (_) => const RevealScreen()),
    _route(Routes.tune, wide: true, (_) => const TuneScreen()),
    _route(Routes.explain, wide: true, (_) => const ExplainScreen()),
    _route(Routes.paywall, (_) => PaywallScreen(trialEligible: trialEligible)),
    _route(Routes.confirmed, (_) => const ConfirmedScreen()),
    // **One shell, four entrances.**
    //
    // `/home`, `/log`, `/service/:id` and `/trial` are the same screen with
    // different opening instructions, and each used to build its own
    // `HomeShell`. Four routes meant four `_HomeShellState`s: a widget tap or a
    // Siri phrase replaced the running shell, so the log's scroll offset, the
    // map's camera and the build tab's what-if sliders — the whole reason the
    // shell is an `IndexedStack` — were discarded on every deep link, and five
    // `start()` calls ran again on a fresh state.
    //
    // Sharing a `pageKey` is what makes GoRouter treat them as one page and
    // *update* the existing shell rather than mounting a second one. The intent
    // travels as a widget field, which the shell reads once per change.
    GoRoute(
      path: Routes.home,
      pageBuilder: (context, state) => _shellPage(const HomeIntent()),
    ),
    // `vantera://log` lands on home and opens the quick-log sheet; the sheet is
    // a modal over home, never a screen of its own. `?action=` is P20's
    // contribution: a system surface that names the action ("log a grey dump")
    // hands it through here so the sheet opens on the amount rather than on the
    // picker. An unknown or absent value is the plain quick-log.
    GoRoute(
      path: Routes.log,
      pageBuilder: (context, state) => _shellPage(
        HomeIntent(
          openLog: true,
          logAction: logActionFor(state.uri.queryParameters['action']),
        ),
      ),
    ),
    GoRoute(
      path: Routes.service,
      pageBuilder: (context, state) =>
          _shellPage(HomeIntent(serviceId: state.pathParameters['id'])),
    ),
    GoRoute(
      path: Routes.trial,
      pageBuilder: (context, state) =>
          _shellPage(const HomeIntent(openTrial: true)),
    ),

    _gated(
      Routes.resource,
      'resource',
      (l) => (title: l.gateResourceTitle, body: l.gateResourceBody),
      (s) => ResourceScreen(resourceKey: s.pathParameters['key'] ?? 'water'),
      wide: true,
    ),
    // The seven-day plan is the single most valuable thing the model produces
    // and the one screen that is pure foresight.
    _gated(
      Routes.forecast,
      'forecast',
      (l) => (title: l.gateForecastTitle, body: l.gateForecastBody),
      (_) => const ForecastScreen(),
      wide: true,
    ),
    // Reachable only through the gated map today, but a `vantera://stop/...`
    // link and a notification tap both land here directly. A gate that four of
    // five entrances honour is a bypass on the fifth.
    _gated(
      Routes.serviceDetail,
      'service',
      (l) => (title: l.gateServiceTitle, body: l.gateServiceBody),
      (s) => ServiceDetailScreen(servicePointId: s.pathParameters['id'] ?? ''),
    ),
    _gated(
      Routes.regions,
      'regions',
      (l) => (title: l.gateRegionsTitle, body: l.gateRegionsBody),
      (_) => const RegionsScreen(),
      wide: true,
    ),
    // **Deliberately ungated**, and it must stay that way: this is how a
    // locked-out user produces a support bundle, and gating your own support
    // channel converts churn into one-star reviews.
    _route(Routes.diagnostics, (_) => const DiagnosticsScreen()),
    // **Deliberately ungated for a harder reason.** Export and erasure are a
    // right, not a feature, and a paywall in front of them is a GDPR problem
    // however the rest of the app is priced. `ProGate`'s footer links here.
    _route(Routes.account, (_) => const AccountScreen()),
  ],
);

/// Where an unmatched link lands.
///
/// Deliberately not an error report: the user did not do anything wrong and
/// cannot act on a stack trace. It says the link did not work, shows what was
/// asked for so a support message can quote it, and offers the one action that
/// is always correct — resume, not always home. First run falls back to cold,
/// incomplete onboarding to its resume target, finished to home.
class _RouteNotFound extends ConsumerWidget {
  const _RouteNotFound(this.location);

  final String location;

  String _fallback(WidgetRef ref) {
    try {
      final resumed = ref.watch(resumedProfileProvider);
      return Routes.resumeTarget(
        resumed?.step,
        hasProfile: resumed != null,
      );
    } catch (_) {
      return Routes.home;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    // Operational log: unknown link asked for, with the raw location bucketed
    // out — the exact id is PII-adjacent, the fact of a miss is not.
    Analytics.instance.track(
      Event.degraded,
      params: {'kind': 'routeNotFound'},
    );
    final fallback = _fallback(ref);
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.routeNotFoundTitle,
                  textAlign: TextAlign.center,
                  style: sans(size: 20, weight: FontWeight.w600),
                ),
                const SizedBox(height: 10),
                Text(
                  l.routeNotFoundBody,
                  textAlign: TextAlign.center,
                  style: sans(size: 14, color: C.muted, height: 1.5),
                ),
                const SizedBox(height: 14),
                Text(
                  location,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: mono(size: 12, color: C.dim),
                ),
                const SizedBox(height: 24),
                AccentButton(
                  l.routeNotFoundAction,
                  // `go`, not `pop`: on a cold-started deep link there is
                  // nothing underneath to pop back to.
                  onTap: () => GoRouter.of(context).go(fallback),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The live router, for the one caller that has no `BuildContext` and cannot
/// be given one: a notification tap, which arrives from the platform channel
/// rather than from the widget tree.
///
/// ponytail: a global rather than a `navigatorKey` threaded through the app.
/// One writer (`createRouter`), one reader (the gateway callback); make it a
/// provider the day a second reader appears.
GoRouter? appRouter;
