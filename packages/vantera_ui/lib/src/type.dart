import 'package:flutter/material.dart';

import 'tokens.dart';

/// The fonts ship inside this package, so every style has to name it.
const _pkg = 'vantera_ui';

TextStyle sans({
  double size = 15,
  FontWeight weight = FontWeight.w400,
  Color color = C.text,
  double? height,
  double? spacing,
}) => TextStyle(
  fontFamily: 'Inter',
  package: _pkg,
  fontSize: size,
  fontWeight: weight,
  color: color,
  height: height,
  letterSpacing: spacing,
);

TextStyle mono({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = C.dim,
  double? spacing,
  double? height,
}) => TextStyle(
  fontFamily: 'JetBrainsMono',
  package: _pkg,
  fontSize: size,
  fontWeight: weight,
  color: color,
  letterSpacing: spacing,
  height: height,
);

/// Tabular figures so the hero number doesn't jitter while it counts up.
TextStyle monoTabular({
  double size = 12,
  FontWeight weight = FontWeight.w400,
  Color color = C.text,
  double? spacing,
}) => mono(
  size: size,
  weight: weight,
  color: color,
  spacing: spacing,
).copyWith(fontFeatures: const [FontFeature.tabularFigures()]);

/// STEP 1 / 4 — the small tracked mono eyebrow.
///
/// Floored at 12 px: 10–11 px mono is decorative-only (chart axes, pills,
/// tab labels inside labelled controls) with `excludeSemantics` + a full
/// semantic label. Body-adjacent prose like this speaks for itself and must
/// clear the floor.
Widget eyebrow(String text, {Color color = C.dim, double spacing = 2}) => Text(
  text,
  style: mono(size: 12, color: color, spacing: spacing),
);
