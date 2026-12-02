import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/l10n/app_localizations_en.dart';
import 'package:vantera/l10n/l10n_bridges.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The wall beat: names the binding constraint and what sits behind it, with
/// zero new taps. Copy pinned below, wiring pinned on screen.
void main() {
  // A van pinned on one wall: 8 L fresh against big everything-else.
  // rigIdx set: the router's cold-guard needs an in-flow signal for funnel
  // arrivals — driving the reveal/paywall without one asserts the guard,
  // not the wall (see router_test.dart). The explicit levels override the
  // rig defaults, so the wall stays water.
  const waterWall = VanState(
    rigIdx: 0,
    freshLitres: 8,
    greyLitres: 200,
    batteryAh: 400,
    solarW: 400,
    bottles: 2,
  );

  group('revealWallLine', () {
    test('names the wall and what sits behind it', () {
      final a = computeAutonomy(waterWall);
      expect(a.binding.key, 'water', reason: 'fixture is not a water wall');
      expect(a.isCloseCall, isFalse);
      expect(wallAvailable(a), isTrue);

      final line = revealWallLine(
        LEn(),
        const Formats(),
        a,
        closeGuess: false,
        now: DateTime(2026, 9, 1, 12),
        realForecastDays: 7,
      )!;
      expect(line, startsWith('Fresh water is your wall. Behind it: '));
    });

    test('close guess pivots from how long to what sets it', () {
      final a = computeAutonomy(waterWall);
      final line = revealWallLine(
        LEn(),
        const Formats(),
        a,
        closeGuess: true,
        now: DateTime(2026, 9, 1, 12),
        realForecastDays: 7,
      )!;
      expect(line, contains('fresh water sets that number'));
    });

    test('a shared wall names nothing', () {
      final a = computeAutonomy(
        const VanState(
          freshLitres: 200,
          greyLitres: 20,
          batteryAh: 70,
          solarW: 100,
          bottles: 1,
        ),
      );
      expect(a.isCloseCall, isTrue, reason: 'fixture is not a close call');
      expect(wallAvailable(a), isFalse);
      expect(
        revealWallLine(
          LEn(),
          const Formats(),
          a,
          closeGuess: false,
          now: DateTime(2026, 9, 1, 12),
          realForecastDays: 7,
        ),
        isNull,
      );
      expect(paywallWallTitleText(LEn(), a), isNull);
    });

    test('paywall panel points at the withheld mechanism', () {
      final a = computeAutonomy(waterWall);
      expect(paywallWallTitleText(LEn(), a), 'Fresh water is the wall.');
      final body = paywallWallBodyText(
        LEn(),
        const Formats(),
        a,
        now: DateTime(2026, 9, 1, 12),
        realForecastDays: 7,
      )!;
      expect(body, startsWith('Behind it: '));
      expect(body, contains('full estimate'));
    });
  });

  group('on screen', () {
    late AppDb db;
    late ProviderContainer container;

    setUp(() {
      db = AppDb.forTesting(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [maybeAppDbProvider.overrideWithValue(db)],
      );
      container.read(vanStateProvider.notifier).update((_) => waterWall);
    });
    tearDown(() {
      container.dispose();
      return db.close();
    });

    Future<void> pumpAt(WidgetTester tester, String route) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            routerConfig: createRouter(initialLocation: route),
            theme: ThemeData(brightness: Brightness.dark),
          ),
        ),
      );
    }

    testWidgets('reveal ends with the wall named', (tester) async {
      await pumpAt(tester, Routes.reveal);
      await tester.pumpAndSettle();
      expect(find.textContaining('is your wall. Behind it: '), findsOneWidget);
    });

    testWidgets('paywall proof slot names the wall when no gap exists', (
      tester,
    ) async {
      await pumpAt(tester, Routes.paywall);
      await tester.pumpAndSettle();
      // STRATEGY 4 · proof sits on page 1 (value map), already visible —
      // no scroll needed. scrollUntilVisible can't disambiguate the
      // PageView + inner ListViews' scrollables.
      expect(find.textContaining('is the wall.'), findsOneWidget);
    });
  });
}
