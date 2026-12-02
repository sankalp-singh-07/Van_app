import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';
import 'subscribed.dart';

/// P25 · "automated a11y scan clean on every screen in CI".
///
/// The scan is Flutter's own `meetsGuideline`, run over every route in the
/// product. It is not a substitute for the manual screen-reader passes in
/// `docs/qa/screen-reader-scripts.md` — no automated check can tell you whether
/// a label makes sense — but it is what catches the unlabelled icon button and
/// the 32 px tap target the day they are added, which is the failure mode a
/// quarterly manual audit is worst at.
///
/// Route-driven rather than widget-driven on purpose: a list of widgets to
/// check goes stale the moment someone adds a screen, whereas a screen that
/// exists has a route or it is unreachable.
///
/// The tap-target bar is iOS's 44 dp rather than Android's 48. The design's
/// tab bar and quiet links are built to 44 and the brief asks for 44; holding
/// them to 48 would fail the build on a target the product deliberately chose.
/// Primary actions are checked against the brief's own 56 separately, below.
void main() {
  late AppDb db;

  setUp(() => db = AppDb.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> pump(
    WidgetTester tester,
    String route, {
    TextScaler scaler = TextScaler.noScaling,
    bool reduceMotion = false,
  }) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    // An *uncontrolled* scope, disposed in a tear-down rather than by the
    // widget tree. Riverpod tears a plain `ProviderScope` down inside the
    // final frame, and drift schedules a zero-duration timer when it closes a
    // query stream — which lands after `pumpWidget` and before the harness
    // checks for pending timers, failing every screen that reads the database
    // for a reason that has nothing to do with accessibility.
    final container = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        subscribed,
        // A configured van, so the screens render their populated layout —
        // which is the taller one, and the one with controls on it.
        resumedProfileProvider.overrideWithValue((
          van: const VanState(rigIdx: 0),
          step: route,
        )),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          debugShowCheckedModeBanner: false,
          routerConfig: createRouter(initialLocation: route),
          theme: ThemeData(brightness: Brightness.dark),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: scaler, disableAnimations: reduceMotion),
            child: child!,
          ),
        ),
      ),
    );
    // Bounded. A screen that never settles is a defect — an animation with no
    // end, or a stream that rebuilds forever — and the default ten-minute
    // timeout turns that defect into a CI job that looks hung rather than
    // failed.
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 30),
    );
  }

  /// Let the debounces elapse before the tree is torn down.
  ///
  /// The surface push and the notification reconcile both coalesce on a
  /// two-second timer. `pumpAndSettle` does not advance past a `Timer` that
  /// schedules no frame, so without this the harness tears down with one
  /// pending and fails the test for a reason that has nothing to do with
  /// accessibility.
  Future<void> drain(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 3));

  /// Every screen with a route, minus the map.
  ///
  /// The map tab hosts a `maplibre_gl` platform view, which does not exist in
  /// a widget test — there is nothing there to scan. Its accessibility is
  /// covered by the screen-reader script and by `service_finder_ui_test.dart`,
  /// which exercises the list and the nearest panel that sit above it.
  const screens = <String>[
    Routes.cold,
    Routes.rig,
    Routes.systems,
    Routes.crew,
    Routes.location,
    Routes.summary,
    Routes.reveal,
    Routes.tune,
    Routes.explain,
    Routes.paywall,
    Routes.confirmed,
    Routes.home,
    Routes.forecast,
    Routes.regions,
    Routes.trial,
  ];

  group('automated scan', () {
    for (final route in screens) {
      testWidgets('$route is clean', (tester) async {
        final handle = tester.ensureSemantics();
        await pump(tester, route);

        // Everything you can tap has a name. This is the check that catches an
        // icon button shipped with no label, which is invisible in review and
        // total for a screen-reader user.
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

        // Everything you can tap is big enough to hit one-handed in a moving
        // vehicle.
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));

        // Contrast is deliberately *not* checked here.
        //
        // `textContrastGuideline` samples rendered pixels and takes the most
        // common light and dark values inside each semantics rect. That works
        // for Material's 14 px sans; against this design's 11 px mono it picks
        // up antialiased edge pixels and reports 1.17:1 for text whose actual
        // token pair measures 5.09:1. Keeping it would mean suppressing it on
        // most screens, and a suppressed check is worse than an absent one.
        //
        // `test/contrast_test.dart` is the real audit: it measures the token
        // pairs, holds them to WCAG 2.2 AA, and writes `docs/qa/contrast.md`.
        // That is what caught `C.dim` at 3.41:1 on `C.bg`.

        handle.dispose();
        await drain(tester);
      });
    }
  });

  group('dynamic type', () {
    // 3.0 is iOS accessibility XXXL, and roughly where Android's largest font
    // setting plus display scaling lands. `onboarding_a11y_test.dart` already
    // covers the onboarding steps in detail; this covers everything after it.
    //
    // Flutter reports an overflow by throwing during layout and `testWidgets`
    // fails on an unhandled framework exception, so pumping the screen and
    // reaching the end of the test *is* the no-truncation assertion.
    for (final route in screens) {
      testWidgets('$route survives accessibility XXL', (tester) async {
        await pump(tester, route, scaler: const TextScaler.linear(3));
        await drain(tester);
      });
    }
  });

  group('reduce motion', () {
    // Reduce-motion means no movement, so a screen asked for it must have no
    // ticker running once it has settled. `transientCallbackCount` is the
    // number of animations driving frames; asserting on it rather than on a
    // frame count is what keeps this test about motion instead of about how
    // many times a stream happened to deliver.
    for (final route in screens) {
      testWidgets('$route runs no animation', (tester) async {
        await pump(tester, route, reduceMotion: true);
        expect(
          tester.binding.transientCallbackCount,
          0,
          reason: '$route is still animating with reduce-motion on',
        );
        await drain(tester);
      });
    }
  });

  group('primary actions', () {
    testWidgets('are at least 56 dp tall', (tester) async {
      for (final route in screens) {
        await pump(tester, route);
        for (final element in find.byType(AccentButton).evaluate()) {
          expect(
            element.size!.height,
            greaterThanOrEqualTo(56),
            reason:
                'the primary action on $route is '
                '${element.size!.height} dp tall',
          );
        }
        await drain(tester);
      }
    });
  });

  group('non-colour encoding', () {
    testWidgets('the four gauges are distinguishable without colour', (
      tester,
    ) async {
      await pump(tester, Routes.home);

      // Deuteranopia makes lime and orange near-identical, and the grey/water
      // pair is a hue shift away for a tritanope. The tag is what carries the
      // resource when the colour does not, so it has to be on screen — not
      // only in the semantic label, which a sighted colour-blind user never
      // hears.
      for (final tag in const ['H₂O', 'GRY', 'PWR', 'LPG']) {
        expect(find.text(tag), findsWidgets, reason: '$tag has no text label');
      }
      await drain(tester);
    });

    testWidgets('confidence is stated, not only dashed', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, Routes.home);

      // State Rule 2. A dashed ring is invisible to a screen reader and nearly
      // invisible in direct sun, so the same fact is in the label.
      expect(
        find.bySemanticsLabel(RegExp('estimated from your setup')),
        findsWidgets,
      );
      handle.dispose();
      await drain(tester);
    });
  });
}
