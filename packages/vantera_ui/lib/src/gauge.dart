import 'dart:math';

import 'package:flutter/material.dart';

import 'tokens.dart';

/// One ring of an [ArcGauge].
///
/// [dashed] is State Rule 2 made visible: a dashed ring is a number the app is
/// still estimating, a solid one is a number it has measured. It is never the
/// only signal — see `confidenceLabel` — because a dash is invisible to a
/// screen reader and nearly invisible in direct sun.
typedef GaugeRing = ({
  /// Radius in logical pixels.
  double radius,
  Color color,

  /// Filled fraction, 0..1.
  double fraction,
  bool dashed,
});

/// A 270° arc gauge, matching the SVG rings in the design (start 135°, sweep 270°).
class ArcGauge extends StatelessWidget {
  const ArcGauge({
    required this.size,
    required this.rings,
    this.strokeWidth = 5,
    super.key,
  });

  final double size;
  final double strokeWidth;

  /// Outermost first.
  final List<GaugeRing> rings;

  @override
  Widget build(BuildContext context) => CustomPaint(
    size: Size.square(size),
    painter: _ArcPainter(rings, strokeWidth),
  );
}

class _ArcPainter extends CustomPainter {
  _ArcPainter(this.rings, this.strokeWidth);

  final List<GaugeRing> rings;
  final double strokeWidth;

  static const _start = 3 * pi / 4; // 135°
  static const _sweep = 3 * pi / 2; // 270°

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    for (final ring in rings) {
      final rect = Rect.fromCircle(center: centre, radius: ring.radius);
      final base = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..color = C.track;
      canvas.drawArc(rect, _start, _sweep, false, base);

      // Floored at 2/75 so an empty tank still reads as a mark, and clamped at
      // 1 because an over-filled reading — a manual level above the tank's
      // stated capacity, which users do enter — otherwise swept past 270° and
      // wrapped over the start of its own track, rendering a brimming tank as
      // a nearly empty one.
      final f = ring.fraction.clamp(2 / 75, 1.0);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..color = ring.color;

      if (!ring.dashed) {
        canvas.drawArc(rect, _start, _sweep * f, false, paint);
        continue;
      }

      // Dashes of a constant *arc length*, so the inner and outer rings of the
      // reveal read as the same pattern rather than as two different textures.
      const dashPx = 6.0;
      const gapPx = 4.0;
      final step = (dashPx + gapPx) / ring.radius;
      final total = _sweep * f;
      for (var a = 0.0; a < total; a += step) {
        canvas.drawArc(
          rect,
          _start + a,
          min(dashPx / ring.radius, total - a),
          false,
          paint,
        );
      }
    }
  }

  /// Compared by value, not by list identity.
  ///
  /// `old.rings != rings` was an identity check: two lists with identical
  /// contents are never `==`, so it repainted on every build, and a list
  /// mutated in place would never have repainted at all. Both are the wrong
  /// way round. Records compare structurally, so element-wise is exact.
  @override
  bool shouldRepaint(_ArcPainter old) =>
      old.strokeWidth != strokeWidth ||
      old.rings.length != rings.length ||
      Iterable<int>.generate(rings.length).any((i) => old.rings[i] != rings[i]);
}
