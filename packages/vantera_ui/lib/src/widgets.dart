import 'package:flutter/material.dart';

import 'a11y.dart';
import 'pressable.dart';
import 'tokens.dart';
import 'type.dart';

/// The one button style in the whole product: full-bleed lime.
///
/// 56 dp is a *minimum*, not a fixed box. At accessibility text sizes a fixed
/// 56 px button clips its own label, and a clipped primary action is the single
/// most common way a dynamic-type pass fails in the wild.
///
/// P25 · it used to be a parameter, and six screens had quietly shaved it to
/// 52 or 44 to buy back a few pixels of layout. The brief's floor for a primary
/// action is 56, so the knob is gone: there is no value of it that was ever
/// correct, and `test/a11y_test.dart` would have failed every one of them.
class AccentButton extends StatelessWidget {
  const AccentButton(
    this.label, {
    required this.onTap,
    this.enabled = true,
    this.semanticHint,
    super.key,
  });

  /// The brief's floor for a primary action, in dp.
  static const minHeight = 56.0;

  final String label;
  final VoidCallback onTap;

  /// False renders the button dimmed and inert, and tells the screen reader so
  /// — a button that silently ignores taps is worse than one that says why.
  final bool enabled;

  /// Spoken after the label. Use it when the visible text is not the whole
  /// story ("Continue" → "goes to your systems").
  final String? semanticHint;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    hint: semanticHint,
    enabled: enabled,
    onTap: onTap,
    minTarget: minHeight,
    focusRadius: 18,
    child: Container(
      width: double.infinity,
      constraints: const BoxConstraints(minHeight: minHeight),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: enabled ? C.accent : C.panel,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: sans(
          size: 17,
          weight: FontWeight.w600,
          color: enabled ? C.bg : C.dim,
        ),
      ),
    ),
  );
}

/// A text link with a real tap target.
///
/// Exists because "Restore purchases", "Terms" and "Privacy" were bare `Text`
/// inside a bare `GestureDetector` — a hit area the height of their own
/// x-height, on controls both stores require to be present and usable. Same
/// padding rule as [QuietButton], same focus behaviour as everything else.
class TextLink extends StatelessWidget {
  const TextLink(this.label, {required this.onTap, this.style, super.key});

  final String label;
  final VoidCallback onTap;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    focusRadius: 8,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
      child: Text(label, style: style ?? sans(size: 13, color: C.dim)),
    ),
  );
}

/// Quiet text link under a primary action ("I'll do it later").
class QuietButton extends StatelessWidget {
  const QuietButton(this.label, {required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    child: Padding(
      // 14 all round on a ~20 px line box clears the 48 px minimum target.
      padding: const EdgeInsets.all(14),
      child: Center(
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: sans(color: C.muted),
        ),
      ),
    ),
  );
}

/// Raised panel — the only container shape used.
class Panel extends StatelessWidget {
  const Panel({
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.selected = false,
    this.onTap,
    this.semanticLabel,
    this.inMutuallyExclusiveGroup = false,
    super.key,
  });

  final Widget child;
  final EdgeInsets padding;
  final bool selected;
  final VoidCallback? onTap;

  /// True when this panel is one option of a radio group — a verdict list, a
  /// plan picker. What makes VoiceOver and TalkBack say "selected, 2 of 4"
  /// instead of reading unrelated buttons, exactly as [SegOption] already does.
  final bool inMutuallyExclusiveGroup;

  /// Replaces the panel's contents for a screen reader. Leave null when the
  /// contents already read well aloud, which for a card of text they usually
  /// do.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final box = AnimatedContainer(
      duration: motion(context, const Duration(milliseconds: 200)),
      padding: padding,
      decoration: BoxDecoration(
        color: C.panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: selected ? C.accent : C.border,
          width: selected ? 1.5 : 1,
        ),
        boxShadow: selected
            ? [const BoxShadow(color: Color(0x12E4FF54), blurRadius: 28)]
            : null,
      ),
      child: child,
    );
    if (onTap == null) return box;
    return Pressable(
      onTap: onTap,
      selected: selected,
      inMutuallyExclusiveGroup: inMutuallyExclusiveGroup,
      label: semanticLabel,
      // A panel's content *is* its label when the caller has not supplied one
      // — it is a card of real text, not an icon — so the children stay in the
      // semantics tree rather than being replaced by a bare "button".
      excludeSemantics: semanticLabel != null,
      focusRadius: 18,
      child: box,
    );
  }
}

/// Pill / chip segmented option. Used for grey type, chemistry, bottles, crew.
class SegOption extends StatelessWidget {
  const SegOption(
    this.label, {
    required this.selected,
    required this.onTap,
    this.big = false,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool big;

  @override
  Widget build(BuildContext context) => Pressable(
    // `inMutuallyExclusiveGroup` is what makes VoiceOver and TalkBack say
    // "selected, 2 of 3" instead of reading three unrelated buttons.
    inMutuallyExclusiveGroup: true,
    selected: selected,
    label: label,
    onTap: onTap,
    focusRadius: big ? 16 : 12,
    child: AnimatedContainer(
      duration: motion(context, const Duration(milliseconds: 150)),
      // 48, not 44. 44 clears Apple's HIG and WCAG's minimum but sits under
      // Material's guideline and the figure the Play pre-launch accessibility
      // report checks — and these are the primary controls of four onboarding
      // screens, packed edge to edge with a 6 px gap.
      constraints: const BoxConstraints(minHeight: kMinTarget),
      padding: big
          ? const EdgeInsets.all(16)
          : const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      decoration: BoxDecoration(
        color: selected ? (big ? C.panel : C.border) : Colors.transparent,
        borderRadius: BorderRadius.circular(big ? 14 : 10),
        border: Border.all(color: selected ? C.borderLit : C.borderFaint),
      ),
      alignment: big ? Alignment.centerLeft : Alignment.center,
      child: Text(
        label,
        textAlign: big ? TextAlign.left : TextAlign.center,
        style: sans(
          size: big ? 16 : 13,
          weight: selected ? FontWeight.w600 : FontWeight.w400,
          color: selected ? C.text : C.muted,
        ),
      ),
    ),
  );
}

/// Row of equal-width [SegOption]s.
class SegRow extends StatelessWidget {
  const SegRow({
    required this.labels,
    required this.selectedIndex,
    required this.onPick,
    super.key,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < labels.length; i++) ...[
        if (i > 0) const SizedBox(width: 6),
        Expanded(
          child: SegOption(
            labels[i],
            selected: i == selectedIndex,
            onTap: () => onPick(i),
          ),
        ),
      ],
    ],
  );
}

/// Slider styled to the design's thin track + pale thumb.
///
/// Track 6 dp (was 4) and thumb 14 dp radius (was 11) in onboarding context:
/// a 4 px track + 22 px thumb is a precise pointer control, not a thumb
/// control. [semanticLabel] is required in debug — five identical unlabelled
/// sliders is the failure mode. Callers without a unit use [spokenUnit] in
/// `l10n_bridges.dart` for [semanticValue].
class TankSlider extends StatelessWidget {
  const TankSlider({
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChanged,
    this.semanticLabel,
    this.semanticValue,
    super.key,
  }) : assert(
         semanticLabel != null,
         'Pass semanticLabel (e.g. l.systemsBatterySemantic); '
         'unlabelled sliders are identical to a screen reader.',
       );

  final int value, min, max, step;
  final ValueChanged<int> onChanged;

  /// What the slider adjusts ("Fresh water capacity"). Without it a screen
  /// reader announces five identical unlabelled sliders on the systems screen.
  final String? semanticLabel;

  /// The current value *as the user would say it* — "100 litres", not "100".
  /// Falls back to the raw number when the caller has no unit to hand.
  final String? semanticValue;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    container: semanticLabel != null,
    child: _slider,
  );

  Widget get _slider => SliderTheme(
    data: SliderThemeData(
      trackHeight: 6,
      activeTrackColor: C.border,
      inactiveTrackColor: C.border,
      thumbColor: C.text,
      overlayColor: const Color(0x22F2F4F3),
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 24),
      tickMarkShape: SliderTickMarkShape.noTickMark,
    ),
    child: Slider(
      value: value.toDouble().clamp(min.toDouble(), max.toDouble()),
      min: min.toDouble(),
      max: max.toDouble(),
      divisions: (max - min) ~/ step,
      onChanged: (v) => onChanged(v.round()),
      semanticFormatterCallback: semanticValue == null
          ? null
          // The callback is handed the *live* value mid-drag, but the caller
          // built [semanticValue] from the committed one. They agree at rest,
          // which is when the announcement is made.
          : (_) => semanticValue!,
    ),
  );
}

/// The van silhouette on the cold-open screen.
class VanGlyph extends StatelessWidget {
  const VanGlyph({super.key});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(56, 26), painter: _VanPainter());
}

class _VanPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 72; // source viewBox is 72×30
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2 * s
      ..strokeJoin = StrokeJoin.round
      ..color = C.dim;
    final path = Path()
      ..moveTo(3 * s, 24 * s)
      ..lineTo(3 * s, 12 * s)
      ..quadraticBezierTo(3 * s, 8 * s, 7 * s, 8 * s)
      ..lineTo(34 * s, 8 * s)
      ..lineTo(42 * s, 2 * s)
      ..lineTo(64 * s, 2 * s)
      ..quadraticBezierTo(69 * s, 2 * s, 69 * s, 7 * s)
      ..lineTo(69 * s, 24 * s);
    canvas.drawPath(path, p);
    canvas.drawCircle(Offset(17 * s, 24 * s), 4.5 * s, p);
    canvas.drawCircle(Offset(55 * s, 24 * s), 4.5 * s, p);
  }

  @override
  bool shouldRepaint(_VanPainter old) => false;
}
