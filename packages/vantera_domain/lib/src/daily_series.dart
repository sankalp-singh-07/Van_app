/// Daily consumption, for the 14-day chart on the resource detail screen (F2).
///
/// The log does not record daily use — it records *fills and dumps*, which the
/// estimator turns into intervals. An interval says "18 L over 4.2 days"; the
/// chart needs "how much on Tuesday". There is no honest way to recover the
/// real Tuesday from a 4-day interval, so this spreads each interval evenly
/// across the days it covers and says so: [DailyUse.measured] is what the bar
/// chart renders solid, and a day no interval covers renders as nothing at all
/// rather than as a zero, because "we don't know" and "you used none" are
/// different facts and drawing them the same way is the lie this file exists to
/// avoid.
library;

import 'dart:math';

import 'consumption_estimator.dart';

/// One day's bar.
class DailyUse {
  const DailyUse({
    required this.day,
    required this.amount,
    required this.measured,
  });

  /// Local midnight of the day this bar covers.
  final DateTime day;

  /// Consumed that day, in the resource's own unit. Zero when [measured] is
  /// false — the caller must not draw it.
  final double amount;

  /// Whether any logged interval covered this day.
  final bool measured;
}

/// Local midnight of [d]. Days are the unit the user thinks in, and they are
/// local: an interval that ends at 01:00 local belongs to that day, not to
/// yesterday because UTC says so.
DateTime dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// The trailing [days] days ending today, oldest first.
///
/// Always returns exactly [days] entries, so the chart's x-axis is stable and a
/// van with two logs does not render a two-bar chart that looks like a full one.
List<DailyUse> dailySeries(
  List<Consumption> intervals, {
  required DateTime now,
  int days = 14,
}) {
  final today = dayOf(now);
  final start = today.subtract(Duration(days: days - 1));

  final amounts = List<double>.filled(days, 0);
  final covered = List<bool>.filled(days, false);

  for (final c in intervals) {
    if (!(c.days > 0) || !c.days.isFinite || !(c.amount > 0)) continue;

    // The interval ran from `at - days` to `at`. Both ends are instants, so the
    // overlap with a calendar day is a fraction of a day, not a whole one.
    final endMs = c.at.millisecondsSinceEpoch;
    final startMs = endMs - (c.days * Duration.millisecondsPerDay).round();
    final perMs = c.amount / max(endMs - startMs, 1);

    for (var i = 0; i < days; i++) {
      final dayStart = start.add(Duration(days: i)).millisecondsSinceEpoch;
      final dayEnd = dayStart + Duration.millisecondsPerDay;
      final overlap = min(endMs, dayEnd) - max(startMs, dayStart);
      if (overlap <= 0) continue;
      amounts[i] += perMs * overlap;
      covered[i] = true;
    }
  }

  return [
    for (var i = 0; i < days; i++)
      DailyUse(
        day: start.add(Duration(days: i)),
        amount: covered[i] ? amounts[i] : 0,
        measured: covered[i],
      ),
  ];
}

/// Measured mean over the covered days, or null when nothing is covered.
///
/// This is what the "−18 % vs. est." delta on F2 is computed from. It averages
/// over the days that were actually measured, not over all [days] — a van
/// logged for three of the last fourteen has a three-day mean, not a mean
/// diluted by eleven days of silence.
double? measuredMean(List<DailyUse> series) {
  final seen = series.where((d) => d.measured).toList();
  if (seen.isEmpty) return null;
  return seen.fold(0.0, (a, d) => a + d.amount) / seen.length;
}

/// Signed fraction: measured ÷ estimated − 1. Null when either side is missing.
/// −0.18 renders as "−18 % vs. est.".
double? deltaVsEstimate(List<DailyUse> series, double estimatedPerDay) {
  final mean = measuredMean(series);
  if (mean == null || estimatedPerDay <= 0) return null;
  return mean / estimatedPerDay - 1;
}
