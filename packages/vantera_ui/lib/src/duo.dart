import 'dart:ui' as ui;

import 'package:flutter/material.dart';

/// Foldable Duo breakpoints + hinge helper. Phones (<600) never reach wide.
const duoGutter = 12.0;

bool isNarrow(double w) => w < 600;
bool isMedium(double w) => w >= 600 && w < 900;
bool isWide(double w) => w >= 900;

/// Width of a vertical hinge/fold intersecting the screen, else 0.
///
/// Reads [MediaQuery.displayFeatures] when present; 0 on phones and on
/// Flutter versions/devices without one. Skips cutouts, skips horizontal
/// folds (their width spans the screen, not a gap in it).
double hingeGap(BuildContext context) {
  final features = MediaQuery.maybeOf(context)?.displayFeatures ?? const [];
  for (final f in features) {
    if (f.type == ui.DisplayFeatureType.cutout) continue;
    if (f.bounds.width > 0 && f.bounds.width < f.bounds.height) {
      return f.bounds.width;
    }
  }
  return 0;
}
