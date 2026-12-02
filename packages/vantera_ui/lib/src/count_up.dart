import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'tokens.dart';
import 'type.dart';

/// The hero number, animating to its new value instead of snapping.
///
/// Every recompute — a log, a sensor reading, a forecast refresh, the clock
/// ticking past midnight — lands here, and a number that jumps makes the app
/// feel like it guessed. Two things stop the jitter the design brief calls out:
/// [monoTabular] gives every digit the same advance width, and the tween runs
/// on the *value* rather than on the string, so "2d 23h" → "3d 0h" passes
/// through every intermediate hour rather than swapping glyphs.
///
/// Reduce-motion is honoured here rather than at the call site. There is no
/// version of "the number slides up" that is safe for someone who asked the OS
/// for no animation, and putting the check in the widget means no screen can
/// forget it.
class CountUpHours extends StatelessWidget {
  const CountUpHours({
    required this.hours,
    required this.formats,
    this.size = 68,
    this.color = C.accent,
    this.spacing = -2.7,
    this.duration = const Duration(milliseconds: 650),
    this.semanticLabel,
    super.key,
  });

  /// Total hours of autonomy — the one number the product exists to show.
  final int hours;

  final Formats formats;
  final double size;
  final Color color;
  final double spacing;
  final Duration duration;

  /// What a screen reader announces. Pass `l.revealHeroSemantic(...)` from the
  /// app so the hero speaks the ARB sentence. Null falls back to English for
  /// standalone/test use — app call sites must pass it explicitly.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final style = monoTabular(
      size: size,
      weight: FontWeight.w500,
      color: color,
      spacing: spacing,
    );

    // The spoken value is always the final one. A screen reader announcing
    // every frame of a count-up is the accessibility equivalent of a slot
    // machine.
    Widget wrap(Widget child) => Semantics(
      label: semanticLabel ?? 'Off grid for ${formats.duration(hours)}',
      excludeSemantics: true,
      child: child,
    );

    if (MediaQuery.disableAnimationsOf(context)) {
      return wrap(Text(formats.duration(hours), style: style));
    }

    return wrap(
      TweenAnimationBuilder<double>(
        tween: Tween(end: hours.toDouble()),
        duration: duration,
        curve: Curves.easeOutQuart,
        builder: (context, value, _) =>
            Text(formats.duration(value.round()), style: style),
      ),
    );
  }
}
