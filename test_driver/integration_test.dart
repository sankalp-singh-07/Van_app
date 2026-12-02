import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver.dart';

import '../tool/budgets.dart';

/// Driver for everything under `integration_test/`.
///
/// The frame budgets are asserted **here**, not in the tests, because the frame
/// timings only exist on this side of the driver connection — the test runs on
/// the device and reports a timeline; the host turns that timeline into a
/// verdict and a build failure.
///
/// One driver for every timeline rather than one per test: the budgets live in
/// `tool/budgets.dart` keyed by report key, so adding a measured interaction
/// means adding a `watchPerformance` block and a line in that table, and never
/// means writing another driver that drifts from this one.
Future<void> main() => integrationDriver(
  responseDataCallback: (data) async {
    if (data == null) {
      throw StateError('the device reported no timeline');
    }

    // Keep the raw timelines as build artifacts. When this fails, "which
    // frame" is the only useful question, and a pass/fail line cannot answer
    // it.
    final dir = Directory('build/integration_response_data');
    if (!dir.existsSync()) dir.createSync(recursive: true);

    final failures = <String>[];

    for (final entry in data.entries) {
      final budget = frameBudgets[entry.key];
      if (budget == null) {
        // A timeline nobody set a budget for is a measurement nobody is
        // holding to anything. Say so — silently ignoring it is how a
        // performance test becomes decorative.
        stdout.writeln('warning: no budget for report key "${entry.key}"');
        continue;
      }

      final timeline = entry.value as Map<String, dynamic>;
      final summary = _Summary(timeline);

      File(
        '${dir.path}/${entry.key}.json',
      ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(timeline));

      stdout.writeln(
        '${entry.key}: ${summary.frameCount} frames, '
        'build p90 ${summary.buildP90Ms.toStringAsFixed(2)} ms, '
        'raster p90 ${summary.rasterP90Ms.toStringAsFixed(2)} ms, '
        '${summary.missedBuild + summary.missedRaster} over budget.',
      );

      if (summary.buildP90Ms > budget.buildP90Ms ||
          summary.rasterP90Ms > budget.rasterP90Ms) {
        failures.add(
          '${entry.key} missed its frame budget: build p90 '
          '${summary.buildP90Ms.toStringAsFixed(2)} ms (budget '
          '${budget.buildP90Ms.toStringAsFixed(2)}), raster p90 '
          '${summary.rasterP90Ms.toStringAsFixed(2)} ms (budget '
          '${budget.rasterP90Ms.toStringAsFixed(2)}).',
        );
      }
    }

    if (failures.isNotEmpty) {
      throw StateError(
        '${failures.join('\n')}\n'
        'Timelines written to build/integration_response_data/.',
      );
    }
  },
);

/// The few numbers `watchPerformance` reports that the budgets are about.
class _Summary {
  _Summary(Map<String, dynamic> timeline)
    : frameCount = _int(timeline, 'frame_count'),
      buildP90Ms = _ms(
        timeline,
        '90th_percentile_frame_build_time_millis',
        'frame_build_time_millis',
      ),
      rasterP90Ms = _ms(
        timeline,
        '90th_percentile_frame_rasterizer_time_millis',
        'frame_rasterizer_time_millis',
      ),
      missedBuild = _int(timeline, 'missed_frame_build_budget_count'),
      missedRaster = _int(timeline, 'missed_frame_rasterizer_budget_count');

  final int frameCount;
  final double buildP90Ms;
  final double rasterP90Ms;
  final int missedBuild;
  final int missedRaster;

  static int _int(Map<String, dynamic> m, String key) =>
      (m[key] as num?)?.toInt() ?? 0;

  /// The summary key names have moved between Flutter versions. Fall back to
  /// the average rather than silently reporting zero — a budget assertion that
  /// reads a missing key as "perfect" is worse than no assertion at all.
  static double _ms(Map<String, dynamic> m, String key, String fallback) {
    final value = m[key] ?? m['average_$fallback'];
    if (value == null) {
      throw StateError('timeline has no $key or average_$fallback: ${m.keys}');
    }
    return (value as num).toDouble();
  }
}
