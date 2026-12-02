/// P29 · the event schema, designed first and defined once.
///
/// The rule this file exists to enforce: **an event is a declaration, not a
/// string**. Instrumenting ad hoc produces `paywall_shown`, `Paywall Shown` and
/// `paywall-view` in three places, a dashboard that silently under-counts, and
/// a decision made on it. There is no `track(String)` in this codebase — the
/// only way to record something is to add it here, and adding it here means
/// writing down the question it answers.
///
/// The events are the funnel P29 names — cold open → reveal → paywall → trial →
/// first log → D4 aha → conversion — plus the few operational events needed to
/// tell "the user did not convert" from "the paywall never rendered".
library;

/// Every event the app may emit.
///
/// [question] is not documentation. An event nobody can name a question for is
/// an event nobody will read, and it will still be collected from every user
/// forever. If the question cannot be written, the event does not go in.
enum Event {
  /// Funnel step 1.
  coldOpen(question: 'How many installs get as far as opening the app?'),

  onboardingStep(
    question: 'Which onboarding step do people abandon?',
    params: {'step'},
  ),

  /// STRATEGY 2 · one quiz answer finished (Continue tapped, step recorded).
  ///
  /// Complements [onboardingStep] (once-per-step arrival): this fires per
  /// completion so quiz_step_completed counts forward motion through the
  /// 3-question quiz (rig → systems → crew) rather than arrivals.
  quizStepCompleted(
    question: 'How many finish each quiz step?',
    params: {'step'},
  ),

  /// STRATEGY 2 · the "Building your intro map…" loader finished its minimum
  /// perceived build (~1.2 s) and handed over to the reveal.
  ///
  /// `rigSet` is whether a rig was actually picked (never the 'Sprinter'
  /// fallback as an invented fact) — the loader personalises its subtitle
  /// off it, so this tells "saw a personalised build" from "saw a spinner".
  introMapBuilt(
    question: 'Does everyone who finishes the quiz see their intro map build?',
    params: {'rigSet'},
  ),

  /// Funnel step 2 — the moment the product makes its case.
  ///
  /// The guess params are the prediction error, bucketed — the only way to
  /// tell afterwards whether the summary's guess step is doing anything.
  /// Absent when the user declined to guess.
  revealShown(
    question: 'Does everyone who finishes onboarding see the number?',
    params: {'autonomyBucket', 'skipped', 'guessBucket', 'guessDeltaBucket'},
  ),

  /// The reveal, once the number has actually landed.
  ///
  /// Separate from [revealShown] because the interesting population is not
  /// "arrived" but "stayed for the payoff", and because `horizonBand` is only
  /// decidable at the end: it records which of the three sentences the app was
  /// entitled to say. A user told "you're good until Thursday" and one told
  /// "over a week out" have seen materially different products, and if the
  /// dated band does not convert better than the others then the whole date
  /// line was not worth its complexity.
  ///
  /// `wallShown` is whether the second beat named a binding constraint and
  /// its runner-up payoff — the population whose paywall restates a future
  /// they watched improve, against everyone else.
  revealCompleted(
    question: 'Does naming the day convert better than naming the hours?',
    params: {'horizonBand', 'skipped', 'wallShown'},
  ),

  /// STRATEGY 2 · the first real personalised path landed (the payoff beat
  /// fired with the snapshotted model): one binding constraint named from
  /// the user's own answers, before any paywall trigger.
  ///
  /// `binding` is the resource key (same vocabulary as `tuneEngaged`'s
  /// `resource`) so first-path populations compare against what-if ones.
  firstPathRevealed(
    question: 'Does everyone who waits for the number see their first path?',
    params: {'horizonBand', 'binding'},
  ),

  /// The post-reveal permission ask. It used to be onboarding step 4 of 4,
  /// asked before the user had seen anything; it is now asked from the reveal,
  /// against the number it would sharpen.
  locationAsked(
    question: 'How many grant location once they can see what it buys them?',
    params: {'outcome'},
  ),

  /// The what-if, between the reveal and the paywall.
  ///
  /// The hypothesis is the same one [modelBecameMeasured] states, compressed
  /// into a single session: the thing that converts is watching the number
  /// move because of something you did. This is the only version of that
  /// moment reachable before a purchase decision.
  tuneEngaged(
    question: 'Does moving the what-if before the paywall predict conversion?',
    params: {'resource', 'deltaBucket'},
  ),

  /// The arithmetic, now a detour rather than a step on the path.
  explainShown(question: 'Do the people who check our working convert better?'),

  /// Funnel step 3.
  ///
  /// `wallShown` is whether the proof slot named the binding constraint and
  /// its runner-up payoff (the no-discovery, close-guess path) rather than a
  /// tune discovery or a guess gap — the population the wall beat reached.
  paywallShown(
    question:
        'Which paywall variant did they see, and were they eligible '
        'for a trial?',
    params: {'variant', 'trialEligible', 'wallShown'},
  ),

  /// Funnel step 3b — the store answered (or failed to).
  ///
  /// [paywallShown] is the opener, fired pre-plans from
  /// `PaywallScreen.initState`; this is the resolution, fired on the
  /// loading → priced|empty transition, once per screen session via `track`
  /// (not `trackOnce`, which persists per install and would burn the mark).
  /// `loading` never emits — only terminal states do. `priced` means at
  /// least one priced plan rendered with the buy button enabled; `empty`
  /// means the paywall rendered without prices (store unreachable — see
  /// `degraded`/`storeUnreachable`). `variant` matches [paywallShown] so
  /// priced-vs-empty rates compare per copy arm.
  paywallReady(
    question: 'Did the store price the paywall this session, per variant?',
    params: {'storeState', 'variant'},
  ),

  /// STRATEGY 2 · the paywall fired after value (the funnel reached the
  /// number first) rather than on cold open.
  ///
  /// `afterReveal` is the guard's own verdict — true when the session or the
  /// stored draft reached reveal/tune/explain before this showing. A false
  /// here is a bug report: the gate on first value failed.
  paywallTriggeredAfterValue(
    question: 'Did the paywall fire only after the first reveal?',
    params: {'variant', 'afterReveal'},
  ),

  paywallDismissed(
    question: 'How many dismiss onto the locked home rather than deciding?',
    params: {'variant'},
  ),

  /// The hard paywall held instead of dismissing: the close tap arrived after
  /// the per-session dismiss cap and stayed on the offer. `source` is `cap`.
  hardGateHit(
    question: 'How often does the hard paywall hold when asked to dismiss?',
    params: {'source'},
  ),

  /// A second-or-later showing of the offer through `openOffer`, after the
  /// post-reveal interstitial already fired. Tracked alongside [gateTapped]
  /// so the funnel can tell first showings from returns.
  paywallReentry(
    question: 'Which re-entry points bring people back to the offer?',
    params: {'feature'},
  ),

  /// STRATEGY 4 · multi-page paywall (value map → trial-anxiety → purchase).
  /// `index` is 1-based (1-3) so the funnel reads without a -1.
  paywallPageViewed(
    question: 'Which multi-page paywall step is seen?',
    params: {'index', 'variant'},
  ),

  /// STRATEGY 4 · Continue tap paging forward. `fromIndex` is 1-based.
  paywallPageContinued(
    question: 'Which multi-page paywall step continues forward?',
    params: {'fromIndex', 'variant'},
  ),

  /// Which withheld surface sent them to the offer.
  ///
  /// The whole reason `ProGate` carries a distinct tag per surface rather than
  /// one string is that "the paid feature people actually come back for" is a
  /// guess until this says otherwise. Fired from `openOffer`, which is the only
  /// route onto the paywall from inside the product, so the counts are
  /// comparable.
  ///
  /// **This is the instrument that grades ADR 0024.** The hard gate is a bet
  /// that withholding converts better than dimming, and it will cost
  /// install-to-paid before it pays. Collapsing these tags would leave the bet
  /// unmeasurable and the decision unarguable either way.
  gateTapped(
    question: 'Which gated feature drives people to the offer?',
    params: {'feature'},
  ),

  /// Funnel step 4.
  ///
  /// STRATEGY 5 · trial is annual-only (7-day on Annual, none on Monthly).
  /// `plan` is the purchased plan id, `day` is 0 on the Day-0 start event.
  trialStarted(
    question: 'Which variant starts trials?',
    params: {'variant', 'plan', 'day'},
  ),

  /// STRATEGY 5 · the store returned a trial on monthly and the UI
  /// suppressed it. Fired when a monthly plan carries `introOffer` that is
  /// never surfaced — monthly never shows trial language even if the store
  /// misconfigures eligibility.
  trialEligibleSuppressed(
    question: 'How often does the store offer a monthly trial we suppress?',
    params: {'plan', 'reason'},
  ),

  /// Funnel step 5 — the first thing that makes the number theirs.
  firstLog(
    question:
        'How long after the trial starts do people log for the first '
        'time, and how many never do?',
    params: {'hoursSinceTrialStart', 'resource'},
  ),

  /// Funnel step 6 — the D4 aha: the day the estimate becomes measured.
  ///
  /// The single most important event in the product. It is the moment the app
  /// stops guessing about this van, and the hypothesis is that reaching it
  /// predicts conversion better than anything on the paywall does.
  modelBecameMeasured(
    question: 'Does reaching a measured model predict conversion?',
    params: {'daysSinceInstall', 'logCount', 'resource'},
  ),

  /// Funnel step 7.
  converted(
    question: 'Which variant, and after how long?',
    params: {'variant', 'plan', 'daysSinceInstall'},
  ),

  trialLapsed(
    question: 'How many trials end without a decision being made at all?',
    params: {'variant', 'logCount'},
  ),

  /// STRATEGY 7 · win-back surface seen.
  ///
  /// Fired once per paywall session when the lapsed/cancelled reader gets the
  /// welcome-back copy + manage link (see `_isWinback`). `variant` matches
  /// [paywallShown] so win-back reach compares per copy arm.
  winbackShown(
    question: 'How many lapsed users see the win-back offer, per variant?',
    params: {'variant'},
  ),

  /// STRATEGY 7 · win-back conversion: a lapsed or cancelled install paid
  /// again. Fired from `_trackReactivated` (buy/restore path) and from
  /// `EntitlementSync._maybeFireConverted` (refresh/push path) — both fire
  /// alongside, never instead of, [converted], which stays the funnel step 7
  /// instrument. `track`, not `trackOnce`: a second lapse-and-return is a
  /// second win-back.
  reactivated(
    question: 'How many lapsed or cancelled users resubscribe?',
    params: {'variant', 'plan'},
  ),

  /// Operational. Distinguishes "did not convert" from "never got the chance".
  degraded(
    question: 'How often does a user see a degraded state, and which one?',
    params: {'kind'},
  ),

  killSwitchTripped(
    question: 'Was a subsystem disabled remotely, and did it take effect?',
    params: {'flag'},
  ),

  /// Fire from the purchase workstream after a restore finishes.
  restoreCompleted(
    question: 'How many restores unlock something vs find nothing?',
    params: {'unlocked'},
  ),

  /// Fire from the notify workstream when the OS permission prompt resolves.
  notificationAsked(
    question: 'How many grant notifications once they can see what it buys?',
    params: {'outcome'},
  ),

  /// Fired from the diagnostics export once the bundle is shared.
  supportBundleShared(
    question: 'How often does a support conversation start from the app?',
  ),

  /// Fire from the auth workstream when a sign-in method links.
  authLinked(
    question: 'Which sign-in method do people actually link?',
    params: {'method'},
  ),

  /// Defined here for the sync workstream: fire from the outbox drain when a
  /// row goes terminal. The drain itself is owned by that workstream.
  syncTerminal(
    question: 'Which entities stop syncing for good, and how often?',
    params: {'entity'},
  );

  const Event({required this.question, this.params = const {}});

  /// What this event is for. See the class doc — this is a gate, not a comment.
  final String question;

  /// The parameter names this event may carry. Anything else is a bug and
  /// [Analytics.track] asserts on it in debug.
  ///
  /// Deliberately small and deliberately coarse. `autonomyBucket`, not
  /// `autonomyHours`: the exact number is a fingerprint of a specific van, and
  /// every question above is answered by the bucket.
  final Set<String> params;
}

/// Coarse buckets for anything numeric that leaves the device.
///
/// P29's privacy-by-construction rule applied to the one place it is easy to
/// forget: a continuous value is an identifier. "73 hours of autonomy on a
/// Sprinter with 140 litres" is one van in the dataset; "2–4 days" is
/// thousands.
String bucketHours(int hours) => switch (hours) {
  < 24 => '<1d',
  < 48 => '1-2d',
  < 96 => '2-4d',
  < 168 => '4-7d',
  _ => '7d+',
};

/// Same rule again for a what-if delta, which is signed.
///
/// `bucketHours` cannot be reused: it is unsigned, and "-30 hours" and "+30
/// hours" are the two opposite findings this event exists to tell apart. The
/// sign is the answer; the magnitude only has to be coarse.
String bucketDelta(int hours) => switch (hours) {
  <= -24 => '<-1d',
  < 0 => '-0-1d',
  0 => '0',
  < 24 => '+0-1d',
  < 72 => '+1-3d',
  _ => '+3d',
};

/// The same rule again for a small count — how many entries a user has logged.
///
/// A wrapper rather than a second switch: the boundaries that make elapsed days
/// coarse enough make a log count coarse enough, and two copies of the same
/// ladder drift the first time one of them is tuned. A wrapper rather than
/// calling `bucketDays` at the call site, because `bucketDays(logCount)` reads
/// as a bug every time anybody sees it.
String bucketCount(int count) => bucketDays(count);

/// Same rule for elapsed days.
String bucketDays(int days) => switch (days) {
  0 => '0',
  1 => '1',
  <= 3 => '2-3',
  <= 7 => '4-7',
  <= 14 => '8-14',
  <= 30 => '15-30',
  _ => '30+',
};
