import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../../../app/data_providers.dart';
import '../../../data/tables.dart';
import '../../../l10n/app_localizations.dart';
import '../../onboarding/location.dart';

/// The four things people log, and everything the sheet needs to know about
/// each one.
///
/// A table rather than four hand-written branches: the sheet renders it, the
/// history screen reads labels out of it, and adding propane-by-bottle later is
/// one row here instead of an edit in three files.
class LogAction {
  const LogAction({
    required this.type,
    required this.resource,
    required this.resourceKey,
    required this.step,
    required this.fills,
    this.instant = false,
  });

  final LogType type;
  final ResourceKind resource;

  /// The `Resource.key` this teaches — the domain's key, not the table's enum.
  final String resourceKey;

  /// What this action is called. A method rather than a field because the table
  /// is `const` and has no `BuildContext`: the display strings are resolved at
  /// the call site, where there is one.
  /// Keyed on [type], not on [resourceKey].
  ///
  /// Black and grey share a `resourceKey` — the model has one waste-water
  /// resource and `black` maps onto it (see `model_providers.dart`) — so
  /// switching on the key gave a black-cassette user a picker that said
  /// "Dumped grey" and a history that agreed with it. What the tank is called
  /// is the user's own answer from onboarding, and it is the type that carries
  /// it.
  String label(L l) => switch (type) {
    LogType.fillFresh => l.logActionFillWater,
    LogType.dumpGrey => l.logActionDumpGrey,
    LogType.dumpBlack => l.logActionDumpBlack,
    LogType.fillPropane => l.logActionFillPropane,
    _ => l.logActionShorePower,
  };

  /// Shown in the undo toast. Past tense, because it already happened.
  String confirmation(L l) => switch (type) {
    LogType.fillFresh => l.logConfirmFillWater,
    LogType.dumpGrey => l.logConfirmDumpGrey,
    LogType.dumpBlack => l.logConfirmDumpBlack,
    LogType.fillPropane => l.logConfirmFillPropane,
    _ => l.logConfirmShorePower,
  };

  /// Under the readout in "filled it up" mode.
  String fullHint(L l) => switch (type) {
    LogType.fillFresh => l.logFullHintWater,
    LogType.dumpGrey => l.logFullHintGrey,
    LogType.dumpBlack => l.logFullHintBlack,
    LogType.fillPropane => l.logFullHintPropane,
    _ => l.logFullHintPower,
  };

  /// Stepper increment, canonical unit.
  final double step;

  /// True when the event *adds* to the resource (a fill), false when it
  /// removes (a dump). This is the sign of the delta, and it is the single
  /// most consequential field here — getting it backwards teaches the
  /// estimator that dumping grey water fills the tank.
  final bool fills;

  /// No amount to enter; one tap logs it.
  final bool instant;

  /// The tank this action fills or empties, canonical unit.
  double capacity(VanState van, Autonomy autonomy) => switch (resourceKey) {
    'water' => van.freshLitres.toDouble(),
    'grey' => van.greyLitres.toDouble(),
    'propane' => (van.bottleKg * van.bottles).toDouble(),
    _ => autonomy.usableWh.toDouble(),
  };

  /// Wrap a canonical number so it converts exactly once on the way to a
  /// string — the [Measure] rule, applied at the log sheet's boundary.
  Measure measure(double canonical) => switch (resourceKey) {
    'water' || 'grey' => Measure.litres(canonical, step: step),
    'propane' => Measure.kilograms(canonical, step: step),
    _ => Measure.wattHours(canonical, step: step),
  };

  /// Which ways of saying "how much" make sense for this action.
  List<EntryMode> get modes => instant
      ? const [EntryMode.toFull]
      : const [EntryMode.toFull, EntryMode.delta, EntryMode.reads];
}

/// Every action the app knows how to render, including the ones a given van is
/// never offered.
///
/// This is the **lookup** table — the history screen and the resource detail
/// resolve a stored `LogType` through it, and a row written on another phone,
/// or before the user changed their tank type, still has to render. What a
/// particular van is *offered* is [logActionsFor].
const kLogActions = [
  LogAction(
    type: LogType.fillFresh,
    resource: ResourceKind.fresh,
    resourceKey: 'water',
    step: 5,
    fills: true,
  ),
  LogAction(
    type: LogType.dumpGrey,
    resource: ResourceKind.grey,
    resourceKey: 'grey',
    step: 5,
    fills: false,
  ),
  // Same resource key on purpose: the model has one waste-water constraint and
  // `ResourceKind.black` maps onto it, so a black dump teaches exactly what a
  // grey dump does. Only the name and the stored type differ, and those are the
  // parts the user recognises.
  LogAction(
    type: LogType.dumpBlack,
    resource: ResourceKind.black,
    resourceKey: 'grey',
    step: 5,
    fills: false,
  ),
  LogAction(
    type: LogType.fillPropane,
    resource: ResourceKind.propane,
    resourceKey: 'propane',
    step: 1,
    fills: true,
  ),
  LogAction(
    type: LogType.shorePower,
    resource: ResourceKind.power,
    resourceKey: 'power',
    step: 100,
    fills: true,
    instant: true,
  ),
];

/// The actions **this** van is offered, in picker order.
///
/// Three decisions, all of them the user's own answer on the systems screen:
///
///  * a black cassette gets "Dumped black" and never "Dumped grey";
///  * a grey tank gets the reverse;
///  * `none` — no waste tank fitted — gets neither, because offering a dump for
///    a tank that does not exist is how the estimator learns from an event that
///    cannot have happened.
///
/// Everything else is unconditional: every van has water, propane and a
/// battery, and the model gives all three a resource whether or not they are
/// fitted generously.
List<LogAction> logActionsFor(VanState van) {
  final waste = switch (van.greyType) {
    'black' => LogType.dumpBlack,
    'none' => null,
    _ => LogType.dumpGrey,
  };
  return [
    for (final a in kLogActions)
      if (a.type != LogType.dumpGrey && a.type != LogType.dumpBlack)
        a
      else if (a.type == waste)
        a,
  ];
}

/// The action a system surface named, or null.
///
/// [name] is a `LogType` name — `fillFresh`, `dumpGrey`, `fillPropane`,
/// `shorePower` — because that is the enum the whole data layer already keys
/// on, and inventing a second vocabulary for the Siri phrases would mean a
/// mapping table that can drift. Null for anything unrecognised: a shortcut
/// left behind by an older build must open the plain log sheet, not nothing.
LogAction? logActionFor(String? name) {
  if (name == null) return null;
  for (final a in kLogActions) {
    if (a.type.name == name) return a;
  }
  return null;
}

/// The three things "how much" can mean.
///
/// They are not interchangeable and the estimator can tell them apart: an
/// absolute reading replaces the running level, a delta adds to it. Collapsing
/// them into one number is how a partial fill gets learned as a full one.
enum EntryMode {
  /// "Filled it up" / "emptied it" — an absolute reading at capacity or zero.
  toFull,

  /// "Added 20 L" — a signed delta.
  delta,

  /// "Tank reads 60%" — an absolute reading somewhere in between.
  reads;

  String label(L l, LogAction action) => switch (this) {
    toFull => action.fills ? l.logModeFilledUp : l.logModeEmptied,
    delta => action.fills ? l.logModeAdded : l.logModeDumped,
    reads => l.logModeTankReads,
  };

  /// The value to start from when the user switches to this mode.
  double seed({
    required LogAction action,
    required double capacity,
    required double previous,
  }) => switch (this) {
    // A dump empties to zero, but a zero *delta* is rejected by the database,
    // so the delta mode seeds from a sensible fraction instead of from nothing.
    toFull => action.fills ? capacity : 0,
    delta =>
      previous > 0 && previous < capacity
          ? previous
          : (capacity / 2).clamp(action.step, double.infinity),
    reads => previous.clamp(0, capacity),
  };

  /// Turn the entered number into the two columns the table actually stores.
  ///
  /// This is the only place the sign of a delta is decided, and the reason
  /// `LogAction.fills` exists.
  ({double amount, bool isAbsolute}) resolve({
    required LogAction action,
    required double value,
    required double capacity,
  }) => switch (this) {
    toFull => (amount: action.fills ? capacity : 0, isAbsolute: true),
    delta => (
      // Magnitude, then sign. `value` is always entered as a positive
      // quantity — nobody types "minus twenty litres of grey water".
      amount: action.fills ? value.abs() : -value.abs(),
      isAbsolute: false,
    ),
    reads => (amount: value.clamp(0, capacity), isAbsolute: true),
  };
}

/// The most recent position we managed to get, or nulls.
///
/// **The log write must never await this.** A fix can take seconds, and an
/// entry that is not on disk until the GPS answers is an entry that a force-quit
/// loses — which is precisely the acceptance criterion P10 states. So the sheet
/// kicks [prefetchPosition] when it opens and the commit reads whatever has
/// landed by then, synchronously. Usually that is a fix, because the user
/// spends a second or two choosing; sometimes it is nulls, and an entry with no
/// coordinates is a fully supported entry.
class PositionCache extends Notifier<({double? latitude, double? longitude})> {
  @override
  ({double? latitude, double? longitude}) build() =>
      (latitude: null, longitude: null);

  /// Fire and forget. Never throws — see `silentPosition`.
  Future<void> refresh() async {
    final at = await silentPosition(ref.read(geolocatorProvider));
    // The notifier can be disposed while the platform channel is still out.
    if (at.latitude != null) state = at;
  }
}

final positionCacheProvider =
    NotifierProvider<PositionCache, ({double? latitude, double? longitude})>(
      PositionCache.new,
    );

/// What this user entered last time for this action, or null the first time.
///
/// The "remembered default per user" the brief asks for, without a settings
/// column or a migration: the log *is* the record of what they do, and reading
/// the last entry cannot drift out of step with it. It also survives a
/// reinstall-and-restore for free.
final rememberedAmountProvider = Provider.family<double?, LogType>((ref, type) {
  final rows = ref.watch(logEntriesProvider).asData?.value ?? const [];
  for (final r in rows) {
    // `watchAll` is newest first, so the first match is the most recent.
    if (r.type == type) return r.amount.abs();
  }
  return null;
});
