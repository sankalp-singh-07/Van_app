import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/forecast_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The heater fuel question, end to end.
///
/// The arithmetic is already pinned in the domain — `golden_fixtures.dart` has
/// carried a `heaterBurnsPropane: false` case since P4, and
/// `simulate_test.dart` covers the plan. What was missing was any way for a
/// user to answer it, so the app assumed propane for every van. This asserts
/// the wiring that assumption ran through: the control writes to the profile,
/// and `conditionsProvider` — the one place a displayed `Conditions` is built
/// outside `simulateDays` — reads it back.
void main() {
  late AppDb db;

  setUp(() => db = AppDb.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<ProviderContainer> pumpSystems(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          maybeAppDbProvider.overrideWithValue(db),
          // A picked rig, so the router's onboarding guard — which bounces a
          // rig-less first run off the later steps — lets this pump through.
          resumedProfileProvider.overrideWithValue((
            van: const VanState(rigIdx: 0),
            step: Routes.systems,
          )),
        ],
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: Routes.systems),
        ),
      ),
    );
    await tester.pumpAndSettle();

    return ProviderScope.containerOf(tester.element(find.byType(MaterialApp)));
  }

  /// The propane card is the last one on a scrolling list, so the control is
  /// below the fold at every phone size. Tapping a finder that is off-screen
  /// silently does nothing, which is a test that passes for the wrong reason.
  /// `scrollUntilVisible` (not `ensureVisible`): lazily-built sliver children
  /// below the fold do not exist yet, so there is nothing to ensure visible
  /// until the list has scrolled them into being.
  Future<void> pickDiesel(WidgetTester tester) async {
    await tester.scrollUntilVisible(find.text('Diesel'), 300);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Diesel'));
    await tester.pumpAndSettle();
  }

  Future<void> settle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('the default answer is propane, and it is pre-selected', (
    tester,
  ) async {
    // The upgrade guarantee, at the UI. A user who never touches this control
    // computes exactly what every version before it computed. The heater
    // picker lives on the last card of a scrolling list, so scroll it into
    // being first — like a user would.
    final container = await pumpSystems(tester);
    await tester.scrollUntilVisible(find.text('Heater fuel'), 300);
    await tester.pumpAndSettle();

    expect(find.text('Heater fuel'), findsOneWidget);
    expect(container.read(vanStateProvider).heaterBurnsPropane, isTrue);
    expect(container.read(conditionsProvider).heaterBurnsPropane, isTrue);

    await settle(tester);
  });

  testWidgets('answering diesel reaches the conditions the model runs on', (
    tester,
  ) async {
    final container = await pumpSystems(tester);

    await pickDiesel(tester);

    expect(container.read(vanStateProvider).heaterBurnsPropane, isFalse);
    // The assertion that matters: the answer is not merely stored, it is what
    // `computeAutonomy` will be handed on the next rebuild.
    expect(container.read(conditionsProvider).heaterBurnsPropane, isFalse);

    await settle(tester);
  });

  testWidgets('and it survives the process, like every other answer', (
    tester,
  ) async {
    final container = await pumpSystems(tester);
    await pickDiesel(tester);
    // The draft is written on entering the next step; flushing is what the
    // lifecycle listener does when the app is backgrounded.
    await container.read(vanStateProvider.notifier).flush();
    await settle(tester);

    expect((await ProfileRepo(db).read())!.heaterBurnsPropane, isFalse);
  });

  test('a diesel heater changes the propane rate and nothing else', () {
    // Guards the blast radius. Answering this question must move propane and
    // leave water, grey and power untouched — the heater's *fan* is a power
    // load and stays one whatever the burner runs on, which is exactly what
    // the copy on the screen promises.
    const cold = Conditions(ambientC: -5, minC: -5);
    final propane = computeAutonomy(const VanState(), conditions: cold);
    final diesel = computeAutonomy(
      const VanState(heaterBurnsPropane: false),
      conditions: const Conditions(
        ambientC: -5,
        minC: -5,
        heaterBurnsPropane: false,
      ),
    );

    expect(
      diesel.byKey('propane').ratePerDay,
      lessThan(propane.byKey('propane').ratePerDay),
    );
    for (final key in ['water', 'grey', 'power']) {
      expect(
        diesel.byKey(key).ratePerDay,
        propane.byKey(key).ratePerDay,
        reason: '$key moved, and only propane should have',
      );
    }
  });
}
