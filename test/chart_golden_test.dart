@Tags(['golden'])
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/l10n/l10n_bridges.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

/// P11 · "Chart golden tests across data densities: 0, 1, 3, 14, 90 days." And
/// P8 · "Golden test of the final frame."
///
/// **Tagged, and skipped by default** (see `dart_test.yaml`) — golden images
/// are host-specific. Generate baselines on your platform with:
///
///     flutter test --tags golden --run-skipped --update-goldens
///
/// The behavioural coverage that runs everywhere lives in `explain_test.dart`,
/// `dashboard_test.dart` and `reveal_timing_test.dart`. These images catch the
/// visual regression a human would notice and an assertion would not — a bar
/// chart that draws sub-pixel bars at 90 days, or an estimate line that lands
/// off the top of the plot.
void main() {
  /// A series whose bars vary, so a density change is visible rather than a
  /// flat block. Deterministic — no clock, no random.
  List<DailyUse> series(int days) {
    final end = DateTime(2026, 8, 9);
    return [
      for (var i = 0; i < days; i++)
        DailyUse(
          day: end.subtract(Duration(days: days - 1 - i)),
          // A slow drift with a weekly ripple: the shape a real van produces.
          amount: 10 + (i % 7) * 1.8 + i * 0.05,
          measured: true,
        ),
    ];
  }

  Future<void> shootChart(
    WidgetTester tester,
    String name, {
    required List<DailyUse> data,
    double? estimate = 13,
  }) async {
    tester.view.physicalSize = const Size(393 * 3, 320 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(brightness: Brightness.dark),
        home: Scaffold(
          backgroundColor: C.bg,
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Panel(
                child: Builder(
                  builder: (context) => DailyBarChart(
                    series: data,
                    color: C.grey,
                    unitLabel: 'litres',
                    strings: chartStrings(
                      L.of(context),
                      defaultFormats,
                      'grey',
                    ),
                    estimatePerDay: estimate,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(DailyBarChart),
      matchesGoldenFile('goldens/chart_$name.png'),
    );
  }

  group('the 14-day chart across data densities', () {
    testWidgets('0 days — nothing measured', (tester) async {
      // Every bar unmeasured. It must render as an empty plot with the
      // estimate line, never as fourteen zero-height bars.
      await shootChart(
        tester,
        'days_0',
        data: [
          for (var i = 0; i < 14; i++)
            DailyUse(
              day: DateTime(2026, 8, 9).subtract(Duration(days: 13 - i)),
              amount: 0,
              measured: false,
            ),
        ],
      );
    });

    testWidgets('1 day', (tester) async {
      await shootChart(tester, 'days_1', data: series(1));
    });

    testWidgets('3 days', (tester) async {
      await shootChart(tester, 'days_3', data: series(3));
    });

    testWidgets('14 days — the default window', (tester) async {
      await shootChart(tester, 'days_14', data: series(14));
    });

    testWidgets('90 days — bars narrower than their own gutter', (
      tester,
    ) async {
      // The density that breaks a naive bar painter: the slot is under 4 px, so
      // the bar has to have a floor or the chart draws nothing.
      await shootChart(tester, 'days_90', data: series(90));
    });

    testWidgets('a partly-measured window shows gaps, not zeroes', (
      tester,
    ) async {
      final data = series(14);
      await shootChart(
        tester,
        'days_14_gaps',
        data: [
          for (final (i, d) in data.indexed)
            if (i >= 4 && i <= 8)
              DailyUse(day: d.day, amount: 0, measured: false)
            else
              d,
        ],
      );
    });

    testWidgets('no estimate line when there is no estimate', (tester) async {
      await shootChart(
        tester,
        'days_14_no_estimate',
        data: series(14),
        estimate: null,
      );
    });
  });

  group('the reveal', () {
    testWidgets('final frame', (tester) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final db = AppDb.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [maybeAppDbProvider.overrideWithValue(db)],
          child: MaterialApp.router(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            debugShowCheckedModeBanner: false,
            routerConfig: createRouter(initialLocation: Routes.reveal),
            theme: ThemeData(brightness: Brightness.dark),
          ),
        ),
      );
      // Run the whole choreography, then shoot what it settles on.
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/reveal_final.png'),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });

    testWidgets('final frame under reduce motion is the same composition', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      final db = AppDb.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [maybeAppDbProvider.overrideWithValue(db)],
          child: MaterialApp.router(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            debugShowCheckedModeBanner: false,
            routerConfig: createRouter(initialLocation: Routes.reveal),
            theme: ThemeData(brightness: Brightness.dark),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Deliberately the *same* baseline as the animated run. Reduce motion
      // removes the animation, not the design — if these two ever diverge,
      // someone has shipped a different screen to the people who asked for
      // less movement.
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/reveal_final.png'),
      );

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });
  });
}
