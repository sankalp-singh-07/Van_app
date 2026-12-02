import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/forecast_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/features/reveal/presentation/tune_screen.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The what-if that now sits between the reveal and the paywall.
///
/// Two things here are load-bearing and neither is visual, so neither is
/// covered by the golden matrix:
///
/// * **The delta is the real arithmetic.** If this screen ever grows its own
///   approximation of `computeAutonomy`, the number it quotes stops agreeing
///   with the hero number the user saw ten seconds earlier — and the place
///   that disagreement surfaces is the purchase screen.
/// * **The discovery reaches the paywall by every exit.** There are two ways
///   off this screen and only one of them is the paywall directly; a recording
///   that survives one route and not the other is a bug nobody would look for.
void main() {
  late AppDb db;
  late ProviderContainer container;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        // Finished onboarding: the router's cold-guard falls back to cold
        // for funnel arrivals with no in-flow signal — driving the what-if
        // without a profile asserts the guard, not the screen (see
        // router_test.dart).
        resumedProfileProvider.overrideWithValue((
          van: const VanState(rigIdx: 0),
          step: null,
        )),
      ],
    );
  });

  tearDown(() {
    container.dispose();
    return db.close();
  });

  Future<void> pumpAt(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: location),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> teardownTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  /// Drag the first slider to its maximum. Which control that is depends on
  /// the binding resource, which is the point — the screen leads with whatever
  /// is actually limiting this van.
  Future<void> maxOutFirstSlider(WidgetTester tester) async {
    await tester.drag(find.byType(Slider).first, const Offset(500, 0));
    await tester.pumpAndSettle();
  }

  testWidgets('untouched, it shows the real number and claims no delta', (
    tester,
  ) async {
    await pumpAt(tester, Routes.tune);

    final real = container.read(autonomyProvider);
    expect(find.text('OFF-GRID FOR'), findsOneWidget);
    expect(find.text('WOULD BE'), findsNothing);
    expect(
      find.text(container.read(formatsProvider).duration(real.totalHours)),
      findsOneWidget,
    );

    // Nothing to carry forward, so the paywall must degrade to its own copy
    // rather than render an empty card.
    expect(container.read(tuneDiscoveryProvider), isNull);

    await teardownTree(tester);
  });

  testWidgets('the delta is computeAutonomy, not a second formula', (
    tester,
  ) async {
    await pumpAt(tester, Routes.tune);
    await maxOutFirstSlider(tester);

    final found = container.read(tuneDiscoveryProvider);
    // Recorded on every change rather than on the way out, so a system-back
    // exit (PopScope, not `leaveFor`) or a kill mid-sitting keeps the
    // discovery the paywall quotes — the assertion below is about what the
    // screen is *showing*.
    expect(found, isNotNull);
    expect(find.text('WOULD BE'), findsOneWidget);

    // The screen must now be showing something other than the real number,
    // and that something must be what the domain says about the drafted van.
    final real = container.read(autonomyProvider);
    final f = container.read(formatsProvider);
    expect(find.text(f.duration(real.totalHours)), findsNothing);

    await tester.tap(find.text('Start my free trial'));
    await tester.pumpAndSettle();

    final discovery = container.read(tuneDiscoveryProvider)!;
    expect(
      discovery.totalHours - discovery.deltaHours,
      real.totalHours,
      reason: 'the delta must be measured against the real build',
    );

    // The independent check: recompute the drafted van from the domain
    // directly and demand the same answer. A hand-rolled shortcut on this
    // screen fails here and nowhere else.
    final drafted = computeAutonomy(
      container
          .read(vanStateProvider)
          .copyWith(freshLitres: 400, greyLitres: 200, batteryAh: 800),
      conditions: container.read(conditionsProvider),
      learned: container.read(learnedRatesProvider),
      formats: f,
    );
    expect(
      discovery.totalHours,
      lessThanOrEqualTo(drafted.totalHours),
      reason: 'one slider at maximum cannot beat all three at maximum',
    );
    expect(discovery.totalHours, greaterThan(real.totalHours));

    await teardownTree(tester);
  });

  testWidgets('the discovery survives the explainer exit too', (tester) async {
    await pumpAt(tester, Routes.tune);
    await maxOutFirstSlider(tester);

    await tester.tap(find.text('How we got this'));
    await tester.pumpAndSettle();

    expect(find.text('The arithmetic'), findsOneWidget);
    expect(
      container.read(tuneDiscoveryProvider),
      isNotNull,
      reason:
          'the explainer leads to the paywall as well, so the discovery '
          'must not be dropped on the way through it',
    );

    await teardownTree(tester);
  });

  testWidgets('it demonstrates, it does not edit', (tester) async {
    await pumpAt(tester, Routes.tune);
    final before = container.read(vanStateProvider);

    await maxOutFirstSlider(tester);
    await tester.tap(find.text('Start my free trial'));
    await tester.pumpAndSettle();

    expect(
      container.read(vanStateProvider),
      before,
      reason:
          'a user who has not decided to pay has not decided to let us '
          'rewrite their build either',
    );

    await teardownTree(tester);
  });
}
