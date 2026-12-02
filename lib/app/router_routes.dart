// The route table, split out of `router.dart` purely for size.
//
// A `part`, not a separate library: `Routes` is imported from `app/router.dart`
// in dozens of places, and moving it to another file must not move the import.
part of 'router.dart';

abstract final class Routes {
  static const cold = '/';
  static const rig = '/rig';
  static const systems = '/systems';
  static const crew = '/crew';
  static const location = '/location';
  static const summary = '/summary';

  /// STRATEGY 2 · the "Building your intro map…" loader between the quiz and
  /// the number. Not a question (hence out of [onboarding]) and not value
  /// yet (hence out of the paywall aha set): the minimum ~1.2 s perceived
  /// build before the first real path lands.
  static const introMap = '/intro-map';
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
  /// silent: the link simply goes nowhere. All callers must use this helper;
  /// raw `/stop/` interpolation is a routeNotFound (logged as degraded).
  static String serviceDetailFor(String id) {
    assert(id.isNotEmpty, 'serviceDetailFor requires a raw id, not empty');
    assert(
      !id.startsWith('/'),
      'Pass the raw id to serviceDetailFor, not a path: $id',
    );
    assert(
      !id.contains('%'),
      'Pass the raw id to serviceDetailFor, not an encoded one: $id',
    );
    return '/stop/${Uri.encodeComponent(id)}';
  }

  /// Same hazard, same fix, for the `vantera://service/<id>` deep link.
  static String serviceFor(String id) {
    assert(id.isNotEmpty, 'serviceFor requires a raw id, not empty');
    assert(
      !id.startsWith('/'),
      'Pass the raw id to serviceFor, not a path: $id',
    );
    assert(
      !id.contains('%'),
      'Pass the raw id to serviceFor, not an encoded one: $id',
    );
    return '/service/${Uri.encodeComponent(id)}';
  }

  /// Known app paths for system-surface validation (see `IntentRouter`).
  /// Prefix entries cover parameterized routes; everything else is exact.
  static bool isKnownPath(String path) {
    const exact = {
      cold,
      rig,
      systems,
      crew,
      location,
      summary,
      introMap,
      reveal,
      tune,
      explain,
      paywall,
      confirmed,
      home,
      log,
      trial,
      forecast,
      regions,
      diagnostics,
      account,
    };
    if (exact.contains(path)) return true;
    return path.startsWith('/service/') ||
        path.startsWith('/stop/') ||
        path.startsWith('/resource/');
  }

  /// G1 · what is downloaded and what it costs.
  static const regions = '/regions';

  /// P27 · what the app knows about its own health, and the support bundle.
  static const diagnostics = '/diagnostics';

  /// Export, account link and erasure. **Never gated** — see ADR 0024. It has
  /// its own route rather than living only inside the build tab precisely so
  /// that gating the tab cannot take it away.
  static const account = '/account';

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
  /// [onboarding] stays the single definition of the flow for progress UI,
  /// back button and edit links. [funnelResume] is resume-only: the
  /// post-complete positions a kill can land back on.
  ///
  /// A step value we no longer recognise — a downgrade, or a step deleted in a
  /// later release — falls back to the start of onboarding on a first run,
  /// and to the paywall once a profile exists (never cold: stranding a
  /// paying user on a route that does not exist is worse than asking again).
  ///
  /// STRATEGY 2 order: quiz → intro-map loader → reveal (first real path) →
  /// tune → explain → paywall. [introMap] resumes onto itself (never skipped:
  /// the perceived build is the handoff), and it is deliberately absent from
  /// the paywall interstitial's aha set — reaching the loader is not value,
  /// staying for the number is.
  static const funnelResume = [
    introMap,
    reveal,
    tune,
    explain,
    paywall,
    location,
  ];

  /// The whole arc in walk order: onboarding questions, then funnel beats.
  /// Back-edits walk it backwards, Continue walks it forwards one step.
  static const flow = [...onboarding, ...funnelResume];

  /// Whether an arrival at [arrival] is consistent with a stored [step]:
  /// anywhere behind it (back-edits, system-back revisits) or exactly one
  /// step ahead (the Continue button). Anything further ahead is a stale
  /// deep link or a restored route jumping past unanswered steps.
  static bool isForwardStep(String? stored, String arrival) {
    if (stored == null) return false;
    final storedIdx = flow.indexOf(stored);
    final arrivalIdx = flow.indexOf(arrival);
    if (storedIdx < 0 || arrivalIdx < 0) return false;
    return arrivalIdx <= storedIdx + 1;
  }

  static String resumeTarget(String? step, {bool hasProfile = false}) {
    if (step != null) {
      if (onboarding.contains(step)) return step;
      if (funnelResume.contains(step)) return step;
      return hasProfile ? paywall : cold;
    }
    return hasProfile ? home : cold;
  }

  /// The step before [step], or null at the front of the flow.
  static String? previous(String step) {
    final i = onboarding.indexOf(step);
    return i <= 0 ? null : onboarding[i - 1];
  }

  /// The step after [step]. [introMap] follows the last one — onboarding ends
  /// by building the intro map, which hands over to the number, which is the
  /// whole point of it.
  static String next(String step) {
    final i = onboarding.indexOf(step);
    return i < 0 || i == onboarding.length - 1 ? introMap : onboarding[i + 1];
  }
}
