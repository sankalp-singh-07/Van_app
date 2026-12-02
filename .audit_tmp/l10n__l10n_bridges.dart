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
import 'app_localizations.dart';

/// `confidenceLabel`, localised. The `vantera_ui` original hardcodes English
/// because the package cannot see the app's localisations; screens that have
/// an `L` in hand use this instead.
String confidenceText(L l, Confidence c) => switch (c) {
  Confidence.estimated => l.confidenceEstimated,
  Confidence.learning => l.confidenceLearning,
  Confidence.measured => l.confidenceMeasured,
};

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
  _ => l.failureUnavailable(f.feature),
};

/// The "still known" half. Already localised by the call site that classified,
/// so this is pass-through — kept beside [failureWhat] so a render site asks
/// one place for both halves.
String failureKnown(L l, Failure f) => f.known;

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
// x
