import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Every screen must be reachable by deep link, not only by walking the arc.
/// These drive the router directly rather than tapping through onboarding.
///
/// Funnel and shell deep links assume a finished onboarding (completed
/// profile override): a first-run cold link to the funnel falls back to
/// cold by contract (see the cold-guard test below), so driving one without
/// a profile asserts the guard, not the screen.
void main() {
  Future<GoRouterHarness> pump(
    WidgetTester tester,
    String location, {
    bool onboarded = true,
  }) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final router = createRouter();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // Finished onboarding: the guard lets every deep link through and
          // the gate stays open with no database (widget-test default).
          if (onboarded)
            resumedProfileProvider.overrideWithValue((
              van: const VanState(rigIdx: 0),
              step: null,
            )),
        ],
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: router,
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    router.go(location);
    await tester.pumpAndSettle();
    return GoRouterHarness(router);
  }

  testWidgets('first-run funnel deep links fall back to cold', (tester) async {
    await pump(tester, Routes.reveal, onboarded: false);
    expect(find.text('Set up my van'), findsOneWidget);
    await pump(tester, Routes.paywall, onboarded: false);
    expect(find.text('Set up my van'), findsOneWidget);
  });

  testWidgets('every arc route resolves to its screen', (tester) async {
    const expected = {
      Routes.cold: 'How many days until you have to move?',
      Routes.rig: 'Which van?',
      Routes.systems: 'Your systems',
      Routes.crew: "Who's aboard?",
      Routes.explain: 'The arithmetic',
      Routes.home: 'OFF-GRID FOR',
    };

    for (final entry in expected.entries) {
      await pump(tester, entry.key);
      expect(
        find.text(entry.value),
        findsWidgets,
        reason: 'route ${entry.key} should show "${entry.value}"',
      );
    }
  });

  testWidgets('vantera://log opens the quick-log sheet over home', (
    tester,
  ) async {
    await pump(tester, Routes.log);

    expect(find.text('Quick log'), findsOneWidget);
    expect(find.text('Dumped grey'), findsOneWidget);
    // The sheet is a modal over home, not a screen of its own.
    expect(find.text('OFF-GRID FOR'), findsOneWidget);
  });

  testWidgets('/trial resolves — it is what a lifecycle push opens', (
    tester,
  ) async {
    // Without a trial on the profile the sheet has nothing true to say, so the
    // route lands on home and stays there. That is the honest behaviour, and it
    // is what a widget test — which has no database — reproduces exactly.
    await pump(tester, Routes.trial);
    expect(find.text('OFF-GRID FOR'), findsWidgets);
  });

  testWidgets('vantera://service/<id> is routable and reports honestly', (
    tester,
  ) async {
    await pump(tester, '/service/aire-de-perigueux');
    await tester.pumpAndSettle();

    // The link is a request to look at a stop, so it lands on the map tab
    // rather than on home. The service finder (P15/P16) has not cached
    // anything, and the tab says exactly that instead of inventing a pin.
    expect(find.text('Stops near you'), findsOneWidget);
    expect(find.text('No location yet'), findsOneWidget);
  });

  testWidgets('the paywall is reachable directly', (tester) async {
    await pump(tester, Routes.paywall);

    // The headline is above the fold; the CTA needs a scroll, exactly as in
    // the arc walk.
    expect(
      find.text('That’s your van’s number, not a rule of thumb.'),
      findsOneWidget,
    );
    await tester.scrollUntilVisible(
      find.text('Start 7 days free'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Start 7 days free'), findsOneWidget);
  });
}

/// Small wrapper so the tests read as intent rather than plumbing.
class GoRouterHarness {
  const GoRouterHarness(this.router);

  final Object router;
}
