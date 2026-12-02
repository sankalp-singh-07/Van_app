/// P19/P20 · the number as it leaves the app.
///
/// A home screen widget, a Lock Screen complication, a Live Activity and a
/// Siri answer are four renderers of one fact, and they run in four processes
/// that cannot call `computeAutonomy`. So the fact is frozen here, once, into a
/// value that serialises — and every surface reads *this*, never the model.
///
/// Two rules make the outside-the-app number honest, and both are properties of
/// this type rather than of the four renderers:
///
///  * **Nothing is rendered without [updatedAt].** A widget shows whatever it
///    was last handed, for as long as the OS decides, which may be hours. The
///    timestamp travels with the number so a stale one can say so; [isStale]
///    is the threshold, and every renderer is required to surface the age past
///    it. There is no constructor that omits the time.
///  * **[SurfaceState] is the whole ladder.** Empty, estimated, measured and
///    locked are the four things the number can be, they are mutually
///    exclusive, and they are decided here — not by a native `if` in Swift and
///    a second, subtly different one in Kotlin.
///
/// Pure and clockless like the rest of this package: [now] is a parameter.
library;

import 'autonomy.dart';
import 'consumption_estimator.dart';
import 'formatters.dart';

/// How much the number is worth, in one value.
///
/// Ordered by how much the app knows. Deliberately not a pair of booleans —
/// "locked and estimated" and "empty but measured" are states the renderers
/// would then have to have an opinion about, and there is no right answer for
/// them.
enum SurfaceState {
  /// No van yet, or no model yet. Onboarding is unfinished. The widget renders
  /// its prompt, not a zero — a zeroed hero number on a home screen reads as
  /// "you have no autonomy", which is a different and alarming claim.
  empty,

  /// Running on P4's prior. The number is real arithmetic over a documented
  /// parameter, and it is labelled as an estimate everywhere it appears.
  estimated,

  /// The rate came from this van's own logs.
  measured,

  /// The subscription ended. Since ADR 0024 the surfaces withhold the number
  /// rather than dimming it: no hero, no hours, no gauges. Nothing was wiped —
  /// every log is still on the phone and still exportable.
  locked,
}

/// Past this, a surface must show the age alongside the number.
///
/// Six hours because the model moves on the scale of days: a number computed
/// this morning is still the right number this afternoon, and stamping "4 h
/// ago" on a correct figure trains people to ignore the stamp. A number from
/// yesterday is a different matter.
const kSurfaceStaleAfter = Duration(hours: 6);

/// One mini gauge. Four of these, in the fixed order of `Autonomy.res`.
class SurfaceGauge {
  const SurfaceGauge({
    required this.key,
    required this.tag,
    required this.fraction,
    required this.label,
  });

  /// water | grey | power | propane. The renderers map this to a colour, for
  /// the same reason `Resource` does not carry one.
  final String key;

  /// "H₂O", "GRY", "PWR", "LPG" — straight off the resource, so the widget and
  /// the dashboard cannot label the same ring differently.
  final String tag;

  /// How much of the 7-day ring is filled, 0..1. Already clamped.
  final double fraction;

  /// "3d 04h", or "14d+" for one that does not bind.
  final String label;

  Map<String, Object?> toJson() => {
    'key': key,
    'tag': tag,
    'fraction': fraction,
    'label': label,
  };

  static SurfaceGauge fromJson(Map<String, Object?> j) => SurfaceGauge(
    key: j['key']! as String,
    tag: j['tag']! as String,
    fraction: (j['fraction']! as num).toDouble(),
    label: j['label']! as String,
  );
}

/// Everything any surface outside the app is allowed to say, and when it was
/// true.
class SurfaceSnapshot {
  const SurfaceSnapshot({
    required this.state,
    required this.hero,
    required this.hours,
    required this.bindingKey,
    required this.bindingLine,
    required this.gauges,
    required this.updatedAt,
  });

  /// The state with no model behind it. Nothing says zero: on a home screen a
  /// confident 0d 00h is worse than a blank.
  factory SurfaceSnapshot.empty(DateTime now) => SurfaceSnapshot(
    state: SurfaceState.empty,
    hero: '—',
    hours: null,
    bindingKey: '',
    bindingLine: 'Set up your van',
    gauges: const [],
    updatedAt: now,
  );

  /// Freeze the live model. [locked] wins over confidence — a withheld
  /// number's provenance is not the interesting thing about it — and
  /// **withholds the number rather than freezing it**. The soft lock
  /// still shipped the live hero to the home screen and to Siri, leaving the
  /// one number the subscription is for permanently free on the surface most
  /// people read. ADR 0024 sends no hero, no hours and no gauges — four rings
  /// at the right fractions are the answer, drawn rather than written.
  factory SurfaceSnapshot.of(
    Autonomy autonomy, {
    required Formats formats,
    required DateTime now,
    bool locked = false,
  }) => SurfaceSnapshot(
    state: locked
        ? SurfaceState.locked
        : autonomy.confidence == Confidence.measured
        ? SurfaceState.measured
        : SurfaceState.estimated,
    hero: locked ? kWithheldHero : formats.duration(autonomy.totalHours),
    hours: locked ? null : autonomy.totalHours,
    // Kept: it names *which* resource without saying how long is left, and the
    // native renderers pick an icon from it.
    bindingKey: autonomy.binding.key,
    bindingLine: locked ? '' : shortBinding(autonomy),
    gauges: [
      if (!locked)
        for (final r in autonomy.res)
          SurfaceGauge(
            key: r.key,
            tag: r.tag,
            fraction: r.ringFraction,
            label: formats.days(r.days),
          ),
    ],
    updatedAt: now,
  );

  final SurfaceState state;

  /// The hero number, already formatted in the user's locale: "3d 02h".
  /// Formatted here because `Formats` owns every number in this product — a
  /// widget grouping thousands differently to the dashboard is the bug that
  /// class exists to prevent.
  final String hero;

  /// The same number unformatted, for surfaces that compare rather than print.
  ///
  /// Null in [SurfaceState.empty] and, since ADR 0024, in
  /// [SurfaceState.locked]: a native renderer that can still read the hours can
  /// still print them, and a gate only the Dart side honours is not a gate.
  final int? hours;

  /// water | grey | power | propane, or empty when there is no model.
  final String bindingKey;

  /// "grey binds" — `Autonomy.verdict` short enough for a 158 pt square. Empty
  /// when locked, because it names how long is left.
  final String bindingLine;

  final List<SurfaceGauge> gauges;

  /// When the model was last computed. Local time: every consumer renders a
  /// wall clock or an age.
  final DateTime updatedAt;

  bool isStale(DateTime now) => now.difference(updatedAt) > kSurfaceStaleAfter;

  /// What Siri answers and what the share sheet sends. One sentence, no
  /// adjectives, no exclamation.
  String get sentence => switch (state) {
    SurfaceState.empty => 'Finish setting up your van and I can tell you.',
    // Names nothing the number could be inferred from, and does say the thing
    // the person asking is actually worried about.
    SurfaceState.locked =>
      'Your subscription has ended, so I am not working this out any more. '
          'Everything you logged is still on your phone.',
    _ => '$hero. $bindingLine.',
  };

  Map<String, Object?> toJson() => {
    'state': state.name,
    'hero': hero,
    'hours': hours,
    'bindingKey': bindingKey,
    'bindingLine': bindingLine,
    'gauges': [for (final g in gauges) g.toJson()],
    // Epoch millis, not ISO: the readers are Swift and Kotlin, and every one of
    // them can build a date off a number without a date parser and a locale.
    'updatedAt': updatedAt.millisecondsSinceEpoch,
    // Denormalised on purpose: the renderer that most needs it — a Lock Screen
    // complication with one line of room — can least afford a duration
    // comparison, and it is recomputed on every push anyway.
    'staleAfter': kSurfaceStaleAfter.inMilliseconds,
  };

  static SurfaceSnapshot fromJson(Map<String, Object?> j) => SurfaceSnapshot(
    state: SurfaceState.values.byName(j['state']! as String),
    hero: j['hero']! as String,
    hours: (j['hours'] as num?)?.toInt(),
    bindingKey: j['bindingKey']! as String,
    bindingLine: j['bindingLine']! as String,
    gauges: [
      for (final g in j['gauges']! as List)
        SurfaceGauge.fromJson((g as Map).cast<String, Object?>()),
    ],
    updatedAt: DateTime.fromMillisecondsSinceEpoch(j['updatedAt']! as int),
  );

  /// Equality over everything a surface renders, [updatedAt] excluded.
  ///
  /// This is what stops the widget being rewritten and the OS budget being
  /// spent every time the model recomputes to the same visible number — which
  /// it does on every app resume. See `SurfaceSync`.
  bool rendersSameAs(SurfaceSnapshot other) =>
      state == other.state &&
      hero == other.hero &&
      bindingLine == other.bindingLine &&
      gauges.length == other.gauges.length &&
      List.generate(
        gauges.length,
        (i) =>
            gauges[i].label == other.gauges[i].label &&
            // Quantised: a ring redrawn for a sub-percent change is a widget
            // refresh spent on something nobody can see.
            (gauges[i].fraction - other.gauges[i].fraction).abs() < 0.01,
      ).every((x) => x);
}

/// "grey binds" — the constraint in two words.
///
/// The dashboard has room for `Autonomy.verdict`'s two sentences and a widget
/// does not, so this is the short form. It still names the resource rather than
/// saying "low", because naming it is the entire product.
String shortBinding(Autonomy autonomy) {
  if (autonomy.isCloseCall) {
    return '${autonomy.contenders.map((r) => _word(r.key)).join(' and ')} bind';
  }
  return '${_word(autonomy.binding.key)} binds';
}

String _word(String key) => switch (key) {
  'water' => 'water',
  'grey' => 'grey',
  'power' => 'power',
  _ => 'propane',
};

/// What a locked surface prints where the number goes.
///
/// An em dash rather than a lock glyph or the word "locked": the native
/// renderers lay this out as an ordinary hero string in a fixed slot, and it
/// reads as "no value" in every locale without needing to be translated. The
/// explanation belongs to [SurfaceSnapshot.sentence], which has room for it.
const kWithheldHero = '—';

/// The Live Activity threshold: the binding resource is inside this, so an
/// active, time-boxed thing is happening and the Dynamic Island earns its slot.
///
/// Twelve hours because that is one sleep plus a morning — long enough to still
/// do something about it, short enough that a persistent island is not just
/// ambient decoration. Above this there is no activity at all; the widget
/// already shows the number.
const kLiveActivityWithin = Duration(hours: 12);

bool shouldRunLiveActivity(SurfaceSnapshot s) =>
    s.state != SurfaceState.empty &&
    s.state != SurfaceState.locked &&
    s.hours != null &&
    s.hours! <= kLiveActivityWithin.inHours;
