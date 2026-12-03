import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/log_repo.dart';

/// P26 · "jank-free scroll on the home and log screens", measured on hardware.
///
/// The same argument as `reveal_jank_test.dart`: `flutter test` renders into a
/// fake clock with no raster thread, so every frame is free there and a jank
/// assertion would pass on a list that stutters visibly on a real phone. The
/// budgets live in `tool/budgets.dart` and are asserted host-side by
/// `test_driver/integration_test.dart`.
///
///     flutter drive \
///       --driver=test_driver/integration_test.dart \
///       --target=integration_test/scroll_jank_test.dart \
///       --profile
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Enough history that the log list actually recycles rows.
  ///
  /// 400 is roughly two years of a real van's logging. A list that is jank-free
  /// at twenty rows proves nothing — twenty rows fit on the screen and never
  /// build a second time.
  Future<AppDb> seed() async {
    final db = AppDb.forTesting(NativeDatabase.memory());
    final repo = LogRepo(db);
    final start = DateTime.utc(2024, 1, 1);

    for (var i = 0; i < 400; i++) {
      await repo.add(
        type: switch (i % 4) {
          0 => LogType.fillFresh,
          1 => LogType.dumpGrey,
          2 => LogType.fillPropane,
          _ => LogType.shorePower,
        },
        resource: switch (i % 4) {
          0 => ResourceKind.fresh,
          1 => ResourceKind.grey,
          2 => ResourceKind.propane,
          _ => ResourceKind.power,
        },
        amount: 10 + (i % 7) * 3,
        occurredAt: start.add(Duration(hours: i * 6)),
      );
    }
    return db;
  }

  Future<void> pumpAt(WidgetTester tester, AppDb db, String route) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [maybeAppDbProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: route),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// A fling, not a drag. A drag is driven by the test at whatever rate the
  /// test can produce events; a fling hands the list to the physics simulation
  /// and measures what the user actually sees when they flick the screen.
  Future<void> fling(WidgetTester tester, Finder target) async {
    for (var i = 0; i < 3; i++) {
      await tester.fling(target, const Offset(0, -600), 3000);
      await tester.pumpAndSettle();
      await tester.fling(target, const Offset(0, 600), 3000);
      await tester.pumpAndSettle();
    }
  }

  testWidgets('the home screen scrolls without dropping frames', (
    tester,
  ) async {
    final db = await seed();
    addTearDown(db.close);
    await pumpAt(tester, db, Routes.home);

    await binding.watchPerformance(
      () => fling(tester, find.byType(SingleChildScrollView).first),
      reportKey: 'home_scroll',
    );

    expect(
      binding.reportData?['home_scroll'],
      isNotNull,
      reason:
          'no frame timings captured — is this running under '
          '`flutter drive --profile`?',
    );
  });

  testWidgets('the log history scrolls without dropping frames', (
    tester,
  ) async {
    final db = await seed();
    addTearDown(db.close);
    await pumpAt(tester, db, Routes.home);

    // Through the tab bar rather than by routing straight to the list: the
    // shell is what holds the scroll position and the keep-alives, and a list
    // measured outside its shell is not the list the user scrolls.
    await tester.tap(find.text('LOG'));
    await tester.pumpAndSettle();

    await binding.watchPerformance(
      () => fling(tester, find.byType(ListView).first),
      reportKey: 'log_scroll',
    );

    expect(binding.reportData?['log_scroll'], isNotNull);
  });
}
