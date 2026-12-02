import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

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
import '../features/reveal/presentation/reveal_screen.dart';
import '../features/reveal/presentation/tune_screen.dart';
import '../features/service/presentation/service_detail_screen.dart';
import '../l10n/app_localizations.dart';

abstract final class Routes {
  static const cold = '/';
  static const rig = '/rig';
  static const systems = '/systems';
  static const crew = '/crew';
  static const location = '/location';
  static const summary = '/summary';
  static const reveal = '/reveal';

  /// The what-if, before the paywall rather than behind it. Moving a slider and
  /// watching the number respond is the same demonstration `BuildTab` makes —
  /// the difference is that here it is the first thing the user does with the
  /// number rather than the first thing they lose.
  static const tune = '/tune';

  static const explain = '/explain';
  static const paywall = '/paywall';
  static const confirmed = '/confirmed';
  static const home = '/home';

  /// F2 · one resource, in detail. Pushed over the tab shell, so it keeps the
  /// back gesture and the shell keeps its per-tab state.
  static const resource = '/resource/:key';

  static String resourceFor(String key) => '/resource/$key';

  /// F4 · the seven-day plan. Pushed over the shell for the same reason F2 is.
  static const forecast = '/forecast';

  /// Deep-link targets: `vantera://log`, `vantera://service/<id>`.
  static const log = '/log';
  static const service = '/service/:id';

  /// G3 · one stop, in full, with the contribution actions. Pushed over the
  /// shell so the map keeps its camera and its selection underneath.
  static const serviceDetail = '/stop/:id';

  /// **The id must be encoded.** A service point id is `osm:node/123456` — it
  /// contains a slash, so interpolating it raw produces `/stop/osm:node/123456`,
  /// which is three path segments and matches no route at all. The failure is
  /// silent: the link simply goes nowhere.
  static String serviceDetailFor(String id) =>
      '/stop/${Uri.encodeComponent(id)}';

  /// Same hazard, same fix, for the `vantera://service/<id>` deep link.
  static String serviceFor(String id) => '/service/${Uri.encodeComponent(id)}';

  /// G1 · what is downloaded and what it costs.
  static const regions = '/regions';

  /// P27 · what the app knows about its own health, and the support bundle.
  static const diagnostics = '/diagnostics';

  /// E3 · the trial status sheet, as a modal over home. What a lifecycle
  /// notification opens.
  static const trial = '/trial';

  /// The resumable part of onboarding, **in order**.
  ///
  /// This list is the single definition of the flow: the progress indicator,
  /// the back button, the resume-after-process-death target and the summary's
  /// edit links all read it. Inserting a step here inserts it everywhere, and
  /// nothing else needs to know how many steps there are.
  ///
  /// [cold] is not in it on purpose — resuming onto the cold open is not
  /// resuming, and there is nothing on it to save.
  ///
  /// [location] is not in it either, and that is the conversion decision this
  /// flow turns on. It is the only optional answer in onboarding — the solar
  /// model has a documented shoulder-season fallback — and asking for it here
  /// put a system permission dialog between the user and the number, at the
  /// last step before the payoff, when nothing on screen had yet given them a
  /// reason to say yes. It is now asked from the reveal, where the reason is
  /// the number they are looking at.
  static const onboarding = [rig, systems, crew, summary];

  /// The steps that carry a "STEP n / 3" eyebrow. [summary] is a review, not a
  /// question, so it is counted out of the denominator rather than being a
  /// fourth step the cold open never promised.
  static const numberedSteps = [rig, systems, crew];

  /// Where a launch should land, given the stored draft.
  ///
  /// A null [step] means two opposite things depending on [hasProfile]: no
  /// profile row is a first run (cold open), but a profile row with no step is
  /// a *finished* onboarding — sending that user back through rig → systems →
  /// crew on every launch was the bug this parameter exists to prevent.
  ///
  /// A step value we no longer recognise — a downgrade, or a step deleted in a
  /// later release — falls back to the start of onboarding rather than
  /// stranding the user on a route that does not exist.
  static String resumeTarget(String? step, {bool hasProfile = false}) {
    if (step != null) return onboarding.contains(step) ? step : cold;
    return hasProfile ? home : cold;
  }

  /// The step before [step], or null at the front of the flow.
  static String? previous(String step) {
    final i = onboarding.indexOf(step);
    return i <= 0 ? null : onboarding[i - 1];
  }

  /// The step after [step]. [reveal] follows the last one — onboarding ends by
  /// handing over to the number, which is the whole point of it.
  static String next(String step) {
    final i = onboarding.indexOf(step);
    return i < 0 || i == onboarding.length - 1 ? reveal : onboarding[i + 1];
  }
}

/// Pop if there is anything to pop; otherwise land on home.
///
/// The pushed-over-shell routes (`/resource/:key`, `/forecast`, `/stop/:id`,
/// `/diagnostics`) normally sit on a stack, but a restored session or a cold
/// deep link can start life directly on one, where a bare `pop` throws
/// `GoError` and strands the user.
void popOrHome(BuildContext context) =>
    context.canPop() ? context.pop() : context.go(Routes.home);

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

GoRoute _route(String path, Widget Function(GoRouterState) build) => GoRoute(
  path: path,
  pageBuilder: (context, state) => _fade(state.pageKey, build(state)),
);

/// The key every route onto the tab shell shares.
///
/// Constant, so GoRouter sees one page across `/home`, `/log`, `/service/:id`
/// and `/trial` and updates the live shell instead of replacing it. That is
/// what preserves per-tab state across a deep link.
const _shellKey = ValueKey<String>('home-shell');

CustomTransitionPage<void> _shellPage(HomeIntent intent) =>
    _fade(_shellKey, HomeShell(intent: intent));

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
  routes: [
    _route(Routes.cold, (_) => const ColdScreen()),
    _route(Routes.rig, (_) => const RigScreen()),
    _route(Routes.systems, (_) => const SystemsScreen()),
    _route(Routes.crew, (_) => const CrewScreen()),
    _route(Routes.location, (_) => const LocationScreen()),
    _route(Routes.summary, (_) => const SummaryScreen()),
    _route(Routes.reveal, (_) => const RevealScreen()),
    _route(Routes.tune, (_) => const TuneScreen()),
    _route(Routes.explain, (_) => const ExplainScreen()),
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

    _route(
      Routes.resource,
      (s) => ResourceScreen(resourceKey: s.pathParameters['key'] ?? 'water'),
    ),
    // The seven-day plan is the single most valuable thing the model produces
    // and the one screen that is pure foresight, so it is gated at the route
    // rather than inside the screen: the strip on home still shows the shape
    // of the week, and the day it names is what is behind the gate.
    _route(
      Routes.forecast,
      (_) => Builder(
        builder: (context) => ProGate(
          feature: 'forecast',
          title: L.of(context).gateForecastTitle,
          body: L.of(context).gateForecastBody,
          child: const ForecastScreen(),
        ),
      ),
    ),
    _route(
      Routes.serviceDetail,
      (s) => ServiceDetailScreen(servicePointId: s.pathParameters['id'] ?? ''),
    ),
    _route(Routes.regions, (_) => const RegionsScreen()),
    _route(Routes.diagnostics, (_) => const DiagnosticsScreen()),
  ],
);

/// Where an unmatched link lands.
///
/// Deliberately not an error report: the user did not do anything wrong and
/// cannot act on a stack trace. It says the link did not work, shows what was
/// asked for so a support message can quote it, and offers the one action that
/// is always correct — go home.
class _RouteNotFound extends StatelessWidget {
  const _RouteNotFound(this.location);

  final String location;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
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
                  onTap: () => GoRouter.of(context).go(Routes.home),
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
// x
