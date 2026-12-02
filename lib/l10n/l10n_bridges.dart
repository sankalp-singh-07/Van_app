/// Adapters that hand the app's localisations to packages that cannot import
/// them.
///
/// `vantera_ui` has no dependency on this package by design — it is a design
/// system, and a design system that reaches back into the app is one that
/// cannot be reused or tested on its own. So the widgets that need sentences
/// declare a record of functions and the app fills it in here, exactly as it
/// already does with `Formats` for units and dates.
library;

import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../app/failure.dart';
import '../data/tables.dart';
import 'app_localizations.dart';

/// `confidenceLabel`, localised. The `vantera_ui` original hardcodes English
/// because the package cannot see the app's localisations; screens that have
/// an `L` in hand use this instead.
String confidenceText(L l, Confidence c) => switch (c) {
  Confidence.estimated => l.confidenceEstimated,
  Confidence.learning => l.confidenceLearning,
  Confidence.measured => l.confidenceMeasured,
};

/// The name of a resource as it appears inside a sentence — lowercase, in
/// words rather than as a key.
///
/// One table, because five call sites had four copies of it between them: the
/// forecast screen's `_spoken`, its `_Caveats._spoken` (which disagreed about
/// `'power'`), `ForecastStrip._spoken` inside `vantera_ui`, and
/// `Autonomy._short` inside the domain.
String resourceWord(L l, String key) => switch (key) {
  'water' => l.spokenFreshWater,
  'grey' => l.spokenGreyWater,
  'power' => l.spokenPower,
  _ => l.spokenPropane,
};

/// `Autonomy.verdict`, localised.
///
/// The two-line sentence under the hero number — the reveal, the dashboard and
/// the paywall all render it. The domain decides *which* verdict is true
/// ([Autonomy.verdictFacts]); this decides what words it is made of, exactly as
/// [confidenceText] does for `Confidence`.
///
/// The `vantera_domain` original is still English and still correct — the
/// home-screen widget and the Siri response have no `BuildContext` — but no
/// screen reads it.
(String, String) verdictText(L l, Autonomy autonomy) {
  final facts = autonomy.verdictFacts;
  return switch (facts.kind) {
    VerdictKind.closeCall => (
      // Sentence case on the finished list, never on the first name: which
      // resource lands first depends on which ones are contending, so
      // capitalising any one of them renders a capital mid-sentence half the
      // time and a lowercase sentence opening the other half.
      l.verdictCloseCall(
        _capitalise(
          _sentenceList(l, [
            for (final k in facts.contenderKeys) resourceWord(l, k),
          ]),
        ),
      ),
      l.verdictCloseCallDetail,
    ),
    VerdictKind.grey => (l.verdictGrey, l.verdictNotPower),
    VerdictKind.water => (l.verdictWater, l.verdictNotPower),
    VerdictKind.power => (
      l.verdictPower,
      l.verdictPowerHeadroom(facts.headroomDays!),
    ),
    VerdictKind.powerNoHeadroom => (l.verdictPower, l.verdictPowerNoHeadroom),
    VerdictKind.propane => (l.verdictPropane, l.verdictPropaneDetail),
  };
}

/// Whether the reveal's second beat may name a wall for this van.
///
/// Pure domain — no localisations, so safe to call from anywhere, including
/// the analytics snapshot, which cannot touch a `BuildContext`.
bool wallAvailable(Autonomy a) {
  final days = a.nextConstraint?.days;
  if (a.isCloseCall || a.binding.days == null || days == null) return false;
  // A runner-up tied with the binding is the same date said twice.
  return (days * 24).round() > a.totalHours;
}

/// What sits behind the wall, said as a date when the runner-up lands inside
/// the real forecast and as a duration otherwise — a weekday derived from
/// climatology would be an invented number (see `autonomyHorizon`).
String _wallBehind(
  Formats f,
  Autonomy a, {
  required DateTime now,
  required int realForecastDays,
}) {
  final behindHours = (a.nextConstraint!.days! * 24).round();
  final horizon = autonomyHorizon(
    totalHours: behindHours,
    now: now,
    realForecastDays: realForecastDays,
  );
  return horizon.band == HorizonBand.dated
      ? f.weekday(horizon.at)
      : f.duration(behindHours);
}

/// The reveal's second beat, or null when no honest wall exists.
///
/// Names the single binding constraint and what sits behind it. The mechanism
/// — what burns it fastest, how to fix it — stays behind the paywall; this is
/// the *what*, and the experiment above the price is three ways of why.
String? revealWallLine(
  L l,
  Formats f,
  Autonomy a, {
  required bool closeGuess,
  required DateTime now,
  required int realForecastDays,
}) {
  if (!wallAvailable(a)) return null;
  final behind = _wallBehind(
    f,
    a,
    now: now,
    realForecastDays: realForecastDays,
  );
  final word = resourceWord(l, a.binding.key);
  return closeGuess
      ? l.revealWallClose(word, behind)
      : l.revealWall(_capitalise(word), behind);
}

/// The paywall proof-panel heading for the no-discovery, close-guess case —
/// the slot that used to render nothing now names the binding constraint.
String? paywallWallTitleText(L l, Autonomy a) => wallAvailable(a)
    ? l.paywallWallTitle(_capitalise(resourceWord(l, a.binding.key)))
    : null;

/// Body of the same panel: the runner-up payoff, plus a pointer at the
/// withheld mechanism rather than a description of it.
String? paywallWallBodyText(
  L l,
  Formats f,
  Autonomy a, {
  required DateTime now,
  required int realForecastDays,
}) {
  if (!wallAvailable(a)) return null;
  return l.paywallWall(
    _wallBehind(f, a, now: now, realForecastDays: realForecastDays),
  );
}

/// The sentences `ForecastStrip` speaks. See [ForecastStripStrings].
///
/// The flip sentence is the outlook strip's whole payoff — "Thursday — cloud
/// cover drops solar to 40%. Power becomes your limit instead." — and it was
/// assembled from English fragments inside `vantera_ui`, which put the most
/// prominent line on the dashboard outside the ARB.
ForecastStripStrings forecastStripStrings(L l) => (
  now: l.stripNow,
  today: l.today,
  daySemantic: (when, key) => l.stripDaySemantic(when, resourceWord(l, key)),
  flipTail: (because, key) {
    final resource = _capitalise(resourceWord(l, key));
    return because == null
        ? l.stripFlipTail(resource)
        : l.stripFlipTailBecause(because, resource);
  },
);

/// The tab bar's four destinations, in `TabBarNav`'s order.
List<String> tabLabels(L l) => [l.tabHome, l.tabLog, l.tabMap, l.tabBuild];

/// Sentence-cases a resource word for list openings.
///
/// Locale-insensitive by design: Dart's `toUpperCase()` uses the default
/// Unicode mapping (note Turkish i — no tr locale is supported, so it is
/// safe), and CJK scripts (ja/zh/ko) have no case so the word passes through
/// unchanged. Callers needing fully localised capitalisation should add ARB
/// capitalized variants instead of growing this.
String _capitalise(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

/// Locale-aware sentence-case via the active locale name.
String capitaliseFor(String localeName, String s) {
  final lang = localeName.split('_').first.split('-').first.toLowerCase();
  if (lang == 'ja' || lang == 'zh' || lang == 'ko') return s;
  return _capitalise(s);
}

/// "a and b" / "a, b and c". The same joiner the explainer uses, so a list of
/// resources reads identically wherever it appears.
///
/// The non-final separator comes from `explainListSeparator` (", " in Latin
/// scripts, "、" in ja/zh) so CJK lists do not get Latin commas.
String _sentenceList(L l, List<String> xs) {
  if (xs.length < 2) return xs.join();
  String sep;
  try {
    sep = l.explainListSeparator;
  } on Object {
    sep = ', ';
  }
  return l.explainListAnd(xs.take(xs.length - 1).join(sep), xs.last);
}

/// Localised list join for share/setup lines ("a · b · c" in EN).
/// Uses the middle dot like the existing share line; locales needing a
/// different joiner can add an ARB key later without touching call sites.
String localizedJoin(L l, List<String> xs) => xs.join(' · ');

/// The "what broke" half of a [Failure], rendered at the last moment.
///
/// `classify` runs with no `BuildContext`, so a [Failure] carries its kind and
/// its feature name rather than a finished sentence; the sentence templates
/// live in the ARB and are chosen here, per kind, when a screen renders.
String failureWhat(L l, Failure f) => switch (f.kind) {
  FailureKind.offline => l.failureOffline(f.feature),
  FailureKind.storageFull => l.failureStorageFull(f.feature),
  FailureKind.clockSkew => l.failureClockSkew(f.feature),
  FailureKind.permissionRevoked => l.failurePermissionRevoked(f.feature),
  // Restart-or-support, never retry: `classify` already marks these
  // non-retryable, and render sites must pass onRetry:null for them — a retry
  // button on a corrupt database is a lie. `backgroundKilled` stays on the
  // generic sentence: it is tone-silent and never rendered.
  FailureKind.databaseCorrupt => l.failureDatabaseCorrupt(f.feature),
  FailureKind.migrationFailed => l.failureMigrationFailed(f.feature),
  _ => l.failureUnavailable(f.feature),
};

/// The "still known" half. Already localised by the call site that classified,
/// so this is pass-through — kept beside [failureWhat] so a render site asks
/// one place for both halves.
String failureKnown(L l, Failure f) => f.known;

/// Localised replacement for [Formats.age].
///
/// `Formats.age` hardcodes English because `vantera_domain` cannot import
/// `L`. Any screen that has a `BuildContext` must use this instead so the
/// forecast provenance line ("Updated 2 h ago.") translates; otherwise a
/// German device still shows "2 h ago" inside an otherwise German sentence.
String localizedAge(L l, Duration d) {
  if (d.inMinutes < 60) return l.agoJustNow;
  if (d.inHours < 24) return l.agoHours(d.inHours);
  return l.agoDays(d.inDays);
}

/// Localised provenance for a log row. The provider stores the key as English
/// for domain tests and for devices without a `BuildContext`; any widget that
/// has an `L` must use this so the observation detail translates.
/// // ponytail: bridge keeps domain pure, same pattern as localizedAge
String provenanceText(L l, LogSource source) => switch (source) {
  LogSource.manual => l.provenanceManual,
  LogSource.inferred => l.provenanceInferred,
  LogSource.sensor => l.provenanceSensor,
};

/// The unit a screen reader speaks for [resourceKey] in the user's system.
/// A word, never a symbol — "L" is read aloud as the letter L, and a US user
/// hearing "litres" over a chart showing gallons is worse than either.
String spokenUnit(L l, Formats f, String resourceKey) =>
    switch (canonicalMeasure(resourceKey, 0).inSystem(f.system).unit) {
      Unit.litre => l.unitSpokenLitres,
      Unit.usGallon || Unit.ukGallon => l.unitSpokenGallons,
      Unit.kilogram => l.unitSpokenKilograms,
      Unit.pound => l.unitSpokenPounds,
      _ => l.unitSpokenWattHours,
    };

/// The strings `DailyBarChart` speaks, for one resource.
///
/// The chart hands over *canonical* amounts and this converts them exactly
/// once on the way to a sentence — the [Measure] rule, applied to speech. It
/// used to speak the raw canonical number next to a metric unit name, so an
/// imperial user heard litres they could not check against anything on screen.
ChartStrings chartStrings(L l, Formats f, String resourceKey) {
  final unit = spokenUnit(l, f, resourceKey);
  String amount(double canonical) =>
      f.measure(canonicalMeasure(resourceKey, canonical), withSymbol: false);
  return (
    dayValue: (weekday, date, canonical) =>
        l.chartDayValue(weekday, date, amount(canonical), unit),
    dayEmpty: l.chartDayEmpty,
    estimatePerDay: (canonical) =>
        l.chartEstimatePerDay(amount(canonical), unit),
    empty: l.chartEmpty,
    summary: l.chartSummary,
  );
}
