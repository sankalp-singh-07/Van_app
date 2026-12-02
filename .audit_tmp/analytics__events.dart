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

  /// Funnel step 2 — the moment the product makes its case.
  ///
  /// The guess params are the prediction error, bucketed — the only way to
  /// tell afterwards whether the summary's guess step is doing anything.
  /// Absent when the user declined to guess.
  revealShown(
    question: 'Does everyone who finishes onboarding see the number?',
    params: {'autonomyBucket', 'skipped', 'guessBucket', 'guessDeltaBucket'},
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
  paywallShown(
    question:
        'Which paywall variant did they see, and were they eligible '
        'for a trial?',
    params: {'variant', 'trialEligible'},
  ),

  paywallDismissed(
    question: 'How many dismiss into the soft lock rather than deciding?',
    params: {'variant'},
  ),

  /// Which withheld surface sent them to the offer.
  ///
  /// The whole reason `ProGate` sits on four surfaces rather than on one is
  /// that "the paid feature people actually come back for" is a guess until
  /// this says otherwise. Fired from `openOffer`, which is the only route onto
  /// the paywall from inside the product, so the counts are comparable.
  gateTapped(
    question: 'Which gated feature drives people to the offer?',
    params: {'feature'},
  ),

  /// Funnel step 4.
  trialStarted(question: 'Which variant starts trials?', params: {'variant'}),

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

  /// Operational. Distinguishes "did not convert" from "never got the chance".
  degraded(
    question: 'How often does a user see a degraded state, and which one?',
    params: {'kind'},
  ),

  killSwitchTripped(
    question: 'Was a subsystem disabled remotely, and did it take effect?',
    params: {'flag'},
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
// x
