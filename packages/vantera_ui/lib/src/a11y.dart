/// The two accessibility facts the design system owns: whether motion is
/// allowed, and whether a colour pair is legible.
///
/// They live in the design package rather than in a screen because both are
/// properties of the *tokens*. A screen that hardcodes `Duration(milliseconds:
/// 200)` has silently opted out of reduce-motion, and a screen that picks
/// `C.dim` for body text has silently opted out of AA — neither is visible in
/// review. Put the check next to the token and the mistake becomes a compile
/// or a test failure instead.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Wraps every animation duration in the app.
///
/// Zero, not "shorter". Reduce-motion is a request for no movement at all —
/// vestibular disorders are not soothed by a faster slide — and an
/// `AnimatedContainer` given `Duration.zero` jumps straight to its end state,
/// which is exactly the intent.
///
/// Reads through [MediaQuery] so the widget rebuilds when the user flips the
/// switch without relaunching, and so a test can override it.
Duration motion(BuildContext context, Duration full) =>
    MediaQuery.disableAnimationsOf(context) ? Duration.zero : full;

/// The same switch, read from the platform, for the callers that have no
/// context: a route's `transitionDuration` is chosen while the page is being
/// constructed, before it is in the tree.
bool get reduceMotion =>
    WidgetsBinding.instance.accessibilityFeatures.disableAnimations;

/// WCAG 2.2 relative luminance.
double relativeLuminance(Color c) =>
    0.2126 * _linear(c.r) + 0.7152 * _linear(c.g) + 0.0722 * _linear(c.b);

double _linear(double channel) => channel <= 0.03928
    ? channel / 12.92
    : math.pow((channel + 0.055) / 1.055, 2.4).toDouble();

/// WCAG 2.2 contrast ratio, 1..21. Order-independent.
///
/// Both colours must be opaque. A translucent foreground has no single ratio —
/// it depends on what is behind it — and silently compositing against black
/// here would report a number the user never sees. Compose first, then measure.
double contrastRatio(Color a, Color b) {
  assert(a.a == 1 && b.a == 1, 'contrastRatio needs opaque colours');
  final (x, y) = (relativeLuminance(a), relativeLuminance(b));
  return (math.max(x, y) + 0.05) / (math.min(x, y) + 0.05);
}

/// The AA threshold for text of a given size and weight.
///
/// WCAG's "large text" is 18 pt (24 px) or 14 pt (18.66 px) bold. Below that
/// the bar is 4.5:1; at or above it, 3:1.
double aaThreshold({required double px, FontWeight weight = FontWeight.w400}) =>
    px >= 24 || (px >= 18.66 && weight.value >= FontWeight.w700.value)
    ? 3
    : 4.5;
