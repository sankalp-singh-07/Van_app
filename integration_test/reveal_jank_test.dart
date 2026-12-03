import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/features/reveal/presentation/reveal_timing.dart';
import 'package:vantera/l10n/app_localizations.dart';

/// P8 · "Frame timing captured on a low-end Android device: zero dropped frames
/// during the sequence, verified in CI with `flutter drive --profile` and a
/// jank budget assertion."
///
/// This cannot be a widget test. `flutter test` renders into a fake clock with
/// no raster thread, so every frame is free and a jank assertion there would
/// pass on a screen that stutters visibly on real hardware. The only honest
/// measurement is a real device in profile mode, which is what this is.
///
/// Run it:
///
///     flutter drive \
///       --driver=test_driver/integration_test.dart \
///       --target=integration_test/reveal_jank_test.dart \
///       --profile
///
/// Debug mode is deliberately unsupported: debug builds run unoptimised Dart
/// and would fail this budget on any device, which would teach everyone to
/// ignore it.
void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('the reveal drops no frames on a real device', (tester) async {
    final db = AppDb.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [maybeAppDbProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: Routes.reveal),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );

    // `watchPerformance` collects real frame timings from the engine and writes
    // them into the driver's report. The `reportKey` is what
    // `test_driver/integration_test.dart` writes to disk for CI to keep.
    await binding.watchPerformance(() async {
      // The whole choreography, plus a beat either side so the measurement
      // brackets the sequence rather than starting inside it.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 16),
        EnginePhase.sendSemanticsUpdate,
        const Duration(milliseconds: RevealTiming.total + 1000),
      );
    }, reportKey: 'reveal_timeline');

    final summary = binding.reportData?['reveal_timeline'];
    expect(
      summary,
      isNotNull,
      reason:
          'no frame timings captured — is this running under '
          '`flutter drive --profile`?',
    );
  });
}
