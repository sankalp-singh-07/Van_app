import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/features/home/presentation/home_tab.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/main.dart';

/// Walks the whole arc at iPhone 16 Pro size. Fails on a broken transition or
/// any layout that overflows — the two things a screen-by-screen port breaks.
void main() {
  testWidgets('cold open → reveal → paywall → home', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    // A real database, because the last leg of this walk logs an entry and
    // reads the count back off the log. A counter in memory would pass this
    // test without proving the thing the test is for.
    final db = AppDb.forTesting(NativeDatabase.memory());
    addTearDown(db.close);

    await tester.pumpWidget(VanteraApp(db: db));

    Future<void> tap(String label) async {
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
    }

    await tap('Set up my van');
    expect(find.text('Which van?'), findsOneWidget);

    await tap('Mercedes Sprinter');
    expect(find.text('confirmed from factory data'), findsOneWidget);

    await tap('Continue');
    expect(find.text('Your systems'), findsOneWidget);

    await tap('Continue');
    expect(find.text("Who's aboard?"), findsOneWidget);

    // Crew Continue is always enabled (duo default is valid, and a return
    // visit via a summary edit row recreates the State with nothing picked
    // yet). The walk still picks one like a user would.
    // 'Two of us' is the state's old default made explicit, so every number
    // downstream of crew size is exactly what it was.
    await tap('Two of us');

    // Three questions, not four: location left onboarding and is now asked
    // from the reveal, where the number on screen is the reason to grant it.
    await tap('Continue');
    expect(find.text('Check this over.'), findsOneWidget);

    // The prediction is optional: the primary stays enabled and everything
    // downstream handles a null guess (wall fallback on the reveal).
    // The walk still commits one like a user would.
    expect(find.text('Show me the number'), findsOneWidget);
    await tester.ensureVisible(find.text('A week'));
    await tester.pumpAndSettle();
    await tap('A week');

    await tap('Show me the number');

    // The reveal is skippable by tap — the number is the point, not the show.
    // The eyebrow is their own guess now, so the number counting up beneath it
    // is visibly failing to reach it.
    await tester.tap(find.text('YOU SAID A WEEK'));
    await tester.pumpAndSettle();
    expect(
      find.text('3d 18h'),
      findsOneWidget,
    ); // grey binds at 45 L / 12 L per day

    // The permission ask, in its new position. "Not now" is a first-class
    // path: the app is fully functional with no position, and declining must
    // land back on the number rather than anywhere else.
    await tap('Sharpen my solar');
    expect(find.textContaining('sunlight'), findsOneWidget);

    await tap('Not now');
    // Re-entering the reveal builds a fresh State, but the guess is
    // session-scoped rather than screen-scoped, so it survives the round trip.
    await tester.tap(find.text('YOU SAID A WEEK'));
    await tester.pumpAndSettle();
    expect(find.text('3d 18h'), findsOneWidget);

    await tap('What would give me longer?');
    expect(find.text('What would give you longer?'), findsOneWidget);

    await tap('How we got this');
    expect(find.text('The arithmetic'), findsOneWidget);

    await tap('Start my free trial');
    await tester.scrollUntilVisible(find.text('Start 7 days free'), 200);
    await tester.pumpAndSettle();

    await tap('Start 7 days free');
    // No trial length in the title: the length is the store's answer, and the
    // old "7 days, on us" was a promise the till could refuse.
    expect(find.text("You're in. The trial has started."), findsOneWidget);

    await tap("I'll do it later");
    expect(find.text('OFF-GRID FOR'), findsOneWidget);

    // Scoped to the home tab's own list. `HomeShell` is an `IndexedStack`, so
    // all four tabs are built and there are four `Scrollable`s in the tree —
    // and `scrollUntilVisible` with no `scrollable:` calls `.widget` on the
    // lot, which throws "Too many elements" rather than naming the ambiguity.
    await tester.scrollUntilVisible(
      find.text('Log a fill or dump'),
      200,
      scrollable: find.descendant(
        of: find.byType(HomeTab),
        matching: find.byType(Scrollable),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.text('Nothing logged yet. Estimates until you log a fill.'),
      findsOneWidget,
    );

    // Quick-log sheet writes a real row, which the home screen reads back.
    // Two taps for the common case, which is the P10 acceptance criterion.
    await tap('Log a fill or dump');
    await tap('Dumped grey');
    await tap('Log it');
    await tester.pumpAndSettle();

    expect(
      find.text('1 entry logged · model accuracy improving'),
      findsOneWidget,
    );

    // Tear the tree down inside the test body. Drift schedules its query-stream
    // cleanup on a zero-duration timer when the ProviderScope disposes, and a
    // timer still pending when the body ends trips the framework's invariant
    // check — which then wedges every test after this one in the same file.
    await tester.pumpWidget(const SizedBox.shrink());
    // A non-zero duration, because that is what advances the fake clock far
    // enough for a zero-duration timer to actually fire.
    await tester.pump(const Duration(milliseconds: 1));
  });

  testWidgets('dismissing the paywall gates home', (tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        home: SizedBox(),
      ),
    );
    await tester.pumpWidget(const VanteraApp());

    await tester.tap(find.text('Set up my van'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mercedes Sprinter'));
    await tester.pumpAndSettle();
    for (final _ in [0, 1]) {
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
    }
    // Crew Continue is always enabled (see the arc walk above): the extra
    // pick keeps the walk's downstream numbers identical, not the gate.
    // 'Two of us' is the old default made explicit, preserving the walk's
    // downstream expectations.
    await tester.tap(find.text('Two of us'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('A week'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('A week'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Show me the number'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('YOU SAID A WEEK'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('What would give me longer?'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start my free trial'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // ADR 0024. "Not now" used to land on a dimmed but readable dashboard;
    // it now lands on the gate over it. The dashboard is still *rendered*
    // underneath, blurred — the ask is their own number, not an empty room —
    // which is asserted in `gate_test.dart` where it can be done without
    // walking the whole arc first.
    final l = L.of(tester.element(find.byType(Scaffold).first));
    expect(find.text(l.gateHomeTitle), findsOneWidget);
    expect(find.text(l.gateUnlock), findsOneWidget);

    // The way out that is not a purchase, and the one thing on this screen
    // that must never regress: export and erasure live on the gated build
    // tab, so this footer link is the only entrance a locked user can reach.
    expect(find.text(l.gateMyData), findsOneWidget);
  });
}
