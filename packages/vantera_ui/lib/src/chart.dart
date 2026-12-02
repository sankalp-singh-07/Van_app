/// The 14-day consumption chart on the resource detail screen (F2).
///
/// Two requirements shape everything here, and they pull in opposite
/// directions. It has to be legible at a glance through a windscreen in direct
/// sun — so: thick bars, one colour, no gridlines, no axis furniture, no
/// legend. And it has to be legible to a screen reader — so the bars are not
/// the content. [DailyBarChart] is `excludeSemantics` over a real semantic
/// table of day/amount pairs, because "chart, image" is what a chart with an
/// image label actually announces, and that is useless.
library;

import 'dart:math';

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'tokens.dart';
import 'type.dart';

/// The strings this chart speaks, supplied by the app.
///
/// `vantera_ui` deliberately has no dependency on the app package, so it cannot
/// reach `AppLocalizations` — and a design-system widget that hardcodes English
/// is a widget that cannot be translated no matter what the app does. The
/// caller passes the sentences in, the same way it already passes [Formats] in
/// for units and dates.
typedef ChartStrings = ({
  /// "{weekday} {date}: {amount} {unit}". [amount] is the day's *canonical*
  /// value — the caller converts and formats it, because only the caller knows
  /// the user's unit system, and a chart that formats canonically speaks
  /// litres over bars a US user reads as gallons.
  String Function(String weekday, String date, double amount) dayValue,

  /// "{weekday} {date}: nothing logged"
  String Function(String weekday, String date) dayEmpty,

  /// "Estimated {amount} {unit} per day". [amount] canonical, as above.
  String Function(double amount) estimatePerDay,

  /// "Daily use chart. Nothing logged in the last {days} days."
  String Function(int days) empty,

  /// "Daily use chart, {days} days, {measured} of them measured."
  String Function(int days, int measured) summary,
});

class DailyBarChart extends StatelessWidget {
  const DailyBarChart({
    required this.series,
    required this.color,
    required this.unitLabel,
    required this.strings,
    this.estimatePerDay,
    this.formats = defaultFormats,
    this.height = 132,
    super.key,
  });

  /// What this chart says out loud. See [ChartStrings].
  final ChartStrings strings;

  /// Oldest first. Days with `measured == false` draw nothing — an unmeasured
  /// day is not a zero-consumption day, and a zero-height bar says it is.
  final List<DailyUse> series;

  final Color color;

  /// The unit spoken by the screen reader: "litres", "watt-hours". Not a
  /// symbol — "L" is read aloud as the letter L.
  final String unitLabel;

  /// The P4 prior, drawn as a dashed rule across the plot. Null hides it.
  final double? estimatePerDay;

  final Formats formats;
  final double height;

  /// The tallest thing the y-axis has to contain. Never zero, so an all-empty
  /// chart still lays out instead of dividing by it.
  double get _peak {
    final bars = series.where((d) => d.measured).map((d) => d.amount);
    return [
      if (bars.isNotEmpty) bars.reduce(max),
      ?estimatePerDay,
      1e-9,
    ].reduce(max);
  }

  @override
  Widget build(BuildContext context) {
    final measured = series.where((d) => d.measured).toList();

    return Semantics(
      container: true,
      label: measured.isEmpty
          ? strings.empty(series.length)
          : strings.summary(series.length, measured.length),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: height,
            child: Stack(
              children: [
                // The picture. Explicitly excluded — the overlay below is the
                // content, and "chart, image" is what a chart with an image
                // label actually announces.
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: _BarPainter(
                        series: series,
                        color: color,
                        peak: _peak,
                        estimatePerDay: estimatePerDay,
                      ),
                      child: const SizedBox.expand(),
                    ),
                  ),
                ),
                // The data, as one invisible node per day laid over its own
                // bar. It has to be laid out and it has to have area:
                // VoiceOver and TalkBack navigate by rect, so the previous
                // version — a `SizedBox(height: 0)` of `SizedBox.shrink()`
                // children — produced zero-area nodes that both of them skip,
                // while `find.bySemanticsLabel` walked the tree happily and
                // the test passed. `Opacity(0)` is no good either: Flutter
                // drops semantics for a fully transparent subtree on purpose.
                //
                // Sitting on the bars is better than hiding beside them
                // anyway. Touch-exploring the chart now reads the day under
                // the finger, which is what a sighted user gets by looking.
                Positioned.fill(child: _overlay()),
              ],
            ),
          ),
          const SizedBox(height: 6),
          ExcludeSemantics(child: _axis()),
          if (estimatePerDay != null)
            Semantics(
              label: strings.estimatePerDay(estimatePerDay!),
              child: const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }

  /// First and last day only. Fourteen rotated date labels is the kind of axis
  /// that makes a chart unreadable at exactly the moment it needs to be read.
  Widget _axis() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Text(
        series.isEmpty ? '' : formats.weekday(series.first.day),
        style: mono(size: 10),
      ),
      Text(
        series.isEmpty ? '' : formats.weekday(series.last.day),
        style: mono(size: 10),
      ),
    ],
  );

  /// One semantic node per day, each covering the column its bar is drawn in.
  ///
  /// A day with nothing measured still gets a node that says so, rather than a
  /// gap the user has to infer from silence — an unmeasured day and a
  /// zero-consumption day are different facts, which is the same distinction
  /// the painter makes by drawing nothing rather than a zero-height bar.
  Widget _overlay() => Semantics(
    explicitChildNodes: true,
    child: Row(
      children: [
        for (final d in series)
          Expanded(
            child: Semantics(
              label: d.measured
                  ? strings.dayValue(
                      formats.weekday(d.day),
                      formats.date(d.day),
                      d.amount,
                    )
                  : strings.dayEmpty(
                      formats.weekday(d.day),
                      formats.date(d.day),
                    ),
              child: const SizedBox.expand(),
            ),
          ),
      ],
    ),
  );
}

class _BarPainter extends CustomPainter {
  _BarPainter({
    required this.series,
    required this.color,
    required this.peak,
    required this.estimatePerDay,
  });

  final List<DailyUse> series;
  final Color color;
  final double peak;
  final double? estimatePerDay;

  @override
  void paint(Canvas canvas, Size size) {
    if (series.isEmpty) return;

    final slot = size.width / series.length;
    // A 3 px gutter each side, and never a sub-pixel bar: at 90 days the slot
    // is under 4 px, and a 1 px bar with a 3 px gap is a chart of nothing.
    final barWidth = max(slot - 3, 1.5);
    final radius = Radius.circular(min(barWidth / 2, 3));

    final paint = Paint()..color = color;
    for (final (i, d) in series.indexed) {
      if (!d.measured) continue;
      // Floor the drawn height so a real but tiny day is still a mark, the
      // same rule the arc gauge uses.
      final h = max(size.height * (d.amount / peak), 2.0);
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(
            i * slot + (slot - barWidth) / 2,
            size.height - h,
            barWidth,
            h,
          ),
          topLeft: radius,
          topRight: radius,
        ),
        paint,
      );
    }

    final est = estimatePerDay;
    if (est == null || est <= 0) return;
    _dashedRule(canvas, size, size.height * (1 - (est / peak).clamp(0.0, 1.0)));
  }

  /// The estimate line. Dashed, in the muted grey, because it is what we
  /// guessed — the solid bars are what actually happened.
  void _dashedRule(Canvas canvas, Size size, double y) {
    final paint = Paint()
      ..color = C.muted
      ..strokeWidth = 1;
    for (var x = 0.0; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, y), Offset(min(x + 4, size.width), y), paint);
    }
  }

  // Structural, not identity — the same fix `_ArcPainter` documents. A caller
  // that keeps one `List<DailyUse>` in state and mutates it in place hands the
  // same reference back, `old.series != series` is false, and the chart never
  // repaints: fourteen days of stale bars with nothing to indicate it.
  @override
  bool shouldRepaint(_BarPainter old) =>
      !listEquals(old.series, series) ||
      old.color != color ||
      old.peak != peak ||
      old.estimatePerDay != estimatePerDay;
}
