import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'gauge.dart';
import 'pressable.dart';
import 'state_rules.dart';
import 'tokens.dart';
import 'type.dart';
import 'widgets.dart';

/// One resource's gauge + days-remaining. Used across the home grid.
///
/// The ring is dashed while the rate is estimated and solid once it is
/// measured, and the same fact is in the semantic label — State Rule 2 has to
/// survive both a screen reader and direct sunlight, and a dash survives
/// neither on its own.
class MiniGauge extends StatelessWidget {
  const MiniGauge(
    this.r, {
    this.formats = defaultFormats,
    this.onTap,
    this.confidenceText,
    this.hint,
    super.key,
  });

  final Resource r;
  final Formats formats;

  /// Taps through to the resource detail screen (F2).
  final VoidCallback? onTap;

  /// [confidenceLabel] for [r], localised by the app. Null falls back to this
  /// package's English — which is what every caller used to get, silently,
  /// while the screens beside it rendered the ARB's version of the same
  /// sentence. Two vocabularies for one fact is one that drifts.
  final String? confidenceText;

  /// Spoken after the label when [onTap] is set: "opens fresh water in detail".
  /// Null falls back to English for the same reason as [confidenceText].
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final color = resourceColor(r.key);
    final gauge = Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      decoration: BoxDecoration(
        color: C.sunken,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: C.border),
      ),
      child: Column(
        children: [
          ArcGauge(
            size: 52,
            strokeWidth: 4.5,
            rings: [
              (
                radius: 24 * 52 / 60,
                color: color,
                fraction: r.ringFraction,
                dashed: isDashed(r.confidence),
              ),
            ],
          ),
          const SizedBox(height: 4),
          // Ellipsis rather than overflow. These sit in fixed-width cells on
          // the home grid, so a long tag, a translated unit or a large
          // `textScaler` used to run straight past the gauge and paint the
          // debug stripes. `OfflinePill` made the same call for the same
          // reason — and not `FittedBox`, which would silently undo the user's
          // text-size setting.
          Text(
            r.tag,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: mono(size: 11, color: color, spacing: 1),
          ),
          Text(
            formats.days(r.days),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: monoTabular(),
          ),
        ],
      ),
    );

    final label =
        '${r.label}, ${r.daysLabel}, '
        '${confidenceText ?? confidenceLabel(r.confidence)}';
    if (onTap == null) {
      return Semantics(label: label, excludeSemantics: true, child: gauge);
    }
    return Pressable(
      label: label,
      hint: hint ?? 'Opens ${r.label.toLowerCase()} in detail',
      onTap: onTap,
      focusRadius: 18,
      child: gauge,
    );
  }
}

/// One column of the outlook strip: a day, and which resource binds on it.
typedef ForecastDay = ({DateTime day, String bindingKey});

/// The sentences [ForecastStrip] speaks, supplied by the app.
///
/// Same contract as [ChartStrings], and it exists for the same reason: this
/// package cannot see the app's localisations, and the flip sentence — "Thursday
/// — cloud cover drops solar to 40%. Power becomes your limit instead." — is the
/// single most-read piece of prose the strip produces. It used to be assembled
/// from English fragments here, which put the payoff line of the home screen
/// outside the ARB entirely.
///
/// The resource *key* is passed rather than a word, so the mapping from
/// `'grey'` to "grey water" happens once, in the app, next to every other one.
typedef ForecastStripStrings = ({
  /// The visible label on the first column. "Now".
  String now,

  /// What the first column is called when spoken. "Today" — a screen reader
  /// saying "Now, limited by power" reads as a status, not as a day.
  String today,

  /// "Today, limited by fresh water".
  String Function(String when, String resourceKey) daySemantic,

  /// Everything after the bolded weekday in the flip sentence, including the
  /// leading punctuation: the app owns the whole sentence but not the emphasis.
  String Function(String? because, String resourceKey) flipTail,
});

/// Five-day outlook. Shared by the reveal and the home screen.
///
/// The day the binding constraint flips is the whole point of the strip, so the
/// strip *derives* the flip from [days] rather than being told where it is. A
/// hardcoded flip index was the original sin here: it drew a change of
/// constraint on a Thursday whether or not the model predicted one.
class ForecastStrip extends StatelessWidget {
  const ForecastStrip({
    required this.days,
    required this.strings,
    this.because,
    this.formats = defaultFormats,
    super.key,
  });

  /// Today first. Each entry's `bindingKey` is what `computeAutonomy` returns
  /// for that day's conditions — no entry here is a guess.
  final List<ForecastDay> days;

  /// Why the constraint changes, in the user's words: "cloud cover drops solar
  /// to 40%". Only shown when there is actually a flip to explain.
  final String? because;

  /// What this strip says out loud and in its flip sentence. See
  /// [ForecastStripStrings].
  final ForecastStripStrings strings;

  final Formats formats;

  /// First day whose constraint differs from today's, or null when it never
  /// changes over the window.
  int? get flipIndex {
    if (days.isEmpty) return null;
    final first = days.first.bindingKey;
    final i = days.indexWhere((d) => d.bindingKey != first);
    return i <= 0 ? null : i;
  }

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();

    final flip = flipIndex;
    final todayKey = days.first.bindingKey;

    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final (i, d) in days.indexed)
                Semantics(
                  label: strings.daySemantic(
                    i == 0 ? strings.today : formats.weekday(d.day),
                    d.bindingKey,
                  ),
                  excludeSemantics: true,
                  child: Column(
                    children: [
                      Text(
                        i == 0 ? strings.now : formats.weekday(d.day),
                        style: mono(size: 11, color: C.muted),
                      ),
                      const SizedBox(height: 6),
                      // Shape as well as colour. Hue alone made the strip's
                      // one real signal — which resource binds, and the day it
                      // changes — invisible to a colour-blind user: grey
                      // (violet) against propane (orange) is a hard pair under
                      // deuteranopia, and modulating alpha turned the flip day
                      // into a saturation difference on top of that. A ring
                      // versus a filled dot survives both, and survives direct
                      // sun, which is the same argument the dashed gauge makes.
                      _BindingDot(
                        color: resourceColor(d.bindingKey),
                        // Today's constraint is drawn hollow and fading with
                        // distance; the day it changes is a solid dot at full
                        // strength, because that is the one to look at.
                        filled: d.bindingKey != todayKey,
                        opacity: d.bindingKey == todayKey
                            ? 0.55 + 0.45 * (1 - i / days.length)
                            : 1,
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (flip != null) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: C.border),
            const SizedBox(height: 10),
            Text.rich(
              TextSpan(
                style: sans(size: 13, color: C.muted, height: 1.45),
                children: [
                  TextSpan(
                    text: formats.weekday(days[flip].day),
                    style: sans(size: 13, weight: FontWeight.w600),
                  ),
                  TextSpan(
                    text: strings.flipTail(because, days[flip].bindingKey),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One day's binding-constraint marker: filled when the constraint differs
/// from today's, hollow when it is the same.
class _BindingDot extends StatelessWidget {
  const _BindingDot({
    required this.color,
    required this.filled,
    required this.opacity,
  });

  final Color color;
  final bool filled;
  final double opacity;

  @override
  Widget build(BuildContext context) {
    // Floored at 0.85: fading with distance must never drop a marker below
    // a readable contrast against the panel.
    final c = color.withValues(alpha: opacity.clamp(0.85, 1.0));
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? c : Colors.transparent,
        // Shape as well as colour: the flip day carries a light outer ring
        // on top of its fill, so it differs from the hollow same-day ring
        // by shape, not by saturation alone.
        border: Border.all(
          color: filled ? C.text : c,
          width: filled ? 2.0 : 1.6,
        ),
      ),
    );
  }
}

/// Bottom navigation.
///
/// Four destinations, all of them real. There is deliberately no fifth tab that
/// reports it is not built yet — a navigation bar that lies about where it goes
/// is worse than one with fewer entries.
class TabBarNav extends StatelessWidget {
  const TabBarNav({
    required this.onTap,
    this.activeIndex = 0,
    this.labels = defaultLabels,
    super.key,
  }) : assert(
         !identical(labels, defaultLabels),
         'Pass ARB labels explicitly (tabLabels); '
         'defaultLabels is a standalone/test fallback.',
       );

  final ValueChanged<int> onTap;
  final int activeIndex;

  /// The four destination names, in order. Supplied by the app so the primary
  /// navigation of the product is inside the ARB like everything else; the
  /// English default keeps this package usable and testable on its own.
  final List<String> labels;

  static const defaultLabels = ['HOME', 'LOG', 'MAP', 'BUILD'];

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: C.sunken,
      border: Border(top: BorderSide(color: C.border)),
    ),
    padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
    child: Row(
      children: [
        for (final (i, label) in labels.indexed)
          Expanded(
            child: Pressable(
              selected: i == activeIndex,
              inMutuallyExclusiveGroup: true,
              label: label,
              onTap: () => onTap(i),
              focusRadius: 10,
              child: Padding(
                // 8 + an 11 px line box + 10 of container padding clears the
                // 48 px minimum target without changing the design's look.
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(
                  // Upper-cased here so ARB holds natural case.
                  // Note Turkish i: no tr locale supported, Unicode mapping safe.
                  label.toUpperCase(),
                  textAlign: TextAlign.center,
                  style: mono(
                    size: 11,
                    spacing: 1.5,
                    color: i == activeIndex ? C.accent : C.dim,
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
