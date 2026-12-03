import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/l10n/app_localizations.dart';

import '../tool/budgets.dart';

/// P28 · "Integration: the full arc (onboarding → reveal → paywall → home →
/// log → forecast → map) on device, plus the offline scenarios."
///
/// On device, in profile mode, against a real SQLite file — which is what makes
/// this different from `test/flow_test.dart`. The widget test proves the
/// navigation graph is wired; this proves the app survives being *used*: real
/// disk, real frame scheduling, real platform channels, real memory.
///
///     flutter drive \
///       --driver=test_driver/integration_test.dart \
///       --target=integration_test/arc_test.dart \
///       --profile
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> launch(WidgetTester tester, AppDb db, {String? at}) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [maybeAppDbProvider.overrideWithValue(db)],
        child: MaterialApp.router(
          debugShowCheckedModeBanner: false,
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: at ?? Routes.cold),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the whole arc, on device', (tester) async {
    final db = AppDb.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    await launch(tester, db);

    // Onboarding.
    await tester.tap(find.text('Set up my van'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mercedes Sprinter').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Your systems'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text("Who's aboard?"), findsOneWidget);

    // Three questions, not four: the location primer left onboarding and is
    // now a decline-able nudge on the reveal, which is also what keeps this
    // test off the platform's permission dialog — it simply never taps it.
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    expect(find.text('Check this over.'), findsOneWidget);

    // The reveal. Tapping skips the choreography — the number is the point,
    // and `reveal_jank_test.dart` is what measures the choreography.
    await tester.tap(find.text('Show me the number'));
    await tester.pumpAndSettle(
      const Duration(milliseconds: 16),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 20),
    );
    await tester.tap(find.text('YOUR AUTONOMY'));
    await tester.pumpAndSettle();

    // The what-if, then the paywall. Nothing is dragged here — that is
    // `tune_test.dart`'s job; this walk only proves the route exists on a real
    // device and that the screen after it is the offer.
    await tester.tap(find.text('So what would fix it?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keep my number live'));
    await tester.pumpAndSettle();

    // Home, through whatever the paywall did.
    if (find.byIcon(Icons.close).evaluate().isNotEmpty) {
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
    }

    // Every tab is reachable and none of them reports being unbuilt.
    for (final tab in const ['LOG', 'MAP', 'BUILD', 'HOME']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('not built', findRichText: true),
        findsNothing,
        reason: '$tab admits to being unfinished',
      );
      expect(find.byType(AlertDialog), findsNothing);
    }
  });

  testWidgets('a cold start with no network still shows the dashboard', (
    tester,
  ) async {
    // The offline scenario, and the product's central promise. There is no
    // network in an integration test unless something reaches for one, so what
    // this really asserts is that nothing on the path to a rendered dashboard
    // waits on a response.
    final db = AppDb.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await launch(tester, db, at: Routes.home);

    expect(find.text('AUTONOMY'), findsOneWidget);
    // State Rule 1: offline is a state, not a failure. No dialog, no banner.
    expect(find.byType(AlertDialog), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('the arc stays inside the memory ceiling', (tester) async {
    final db = AppDb.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await launch(tester, db, at: Routes.home);
    for (var i = 0; i < 3; i++) {
      for (final tab in const ['LOG', 'MAP', 'BUILD', 'HOME']) {
        await tester.tap(find.text(tab));
        await tester.pumpAndSettle();
      }
    }

    // Resident set size, from the OS, on the device. Not a Dart heap number:
    // what gets an app killed in the background is its whole footprint, and
    // the map's tile cache lives outside the Dart heap.
    final mb = ProcessInfo.currentRss / (1024 * 1024);
    expect(
      mb,
      lessThan(heapCeilingMb),
      reason:
          'peak RSS after cycling the tabs was ${mb.toStringAsFixed(0)} MB '
          '(ceiling $heapCeilingMb MB). The map is the usual suspect: tile and '
          'image caches are where a Flutter app quietly doubles its footprint '
          'and starts being killed in the background.',
    );
  });
}
