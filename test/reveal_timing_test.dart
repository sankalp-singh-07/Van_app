import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/features/reveal/presentation/reveal_timing.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P8 · the reveal is the emotional centre of the product, so its timing is a
/// specification, not an implementation detail.
///
/// The numbers below are the prototype's. If a change to this screen makes one
/// of these fail, the change is wrong until somebody decides otherwise on
/// purpose — which is the entire point of pinning them.
void main() {
  group('the choreography, to the millisecond', () {
    test('every beat is exactly where the prototype put it', () {
      expect(RevealTiming.total, 4600);

      expect(RevealTiming.ringsStart, 120.0);
      expect(RevealTiming.ringsStagger, 180.0);
      expect(RevealTiming.ringsDur, 900.0);

      expect(RevealTiming.tagsStart, 400.0);
      expect(RevealTiming.tagsStagger, 180.0);
      expect(RevealTiming.tagsDur, 500.0);

      expect(RevealTiming.dimStart, 1750.0);
      expect(RevealTiming.dimDur, 700.0);
      expect(RevealTiming.heroFadeDur, 350.0);

      expect(RevealTiming.countStart, 2050.0);
      expect(RevealTiming.countDur, 1100.0);

      expect(RevealTiming.verdictStart, 3150.0);
      expect(RevealTiming.verdictDur, 900.0);

      expect(RevealTiming.wallStart, 3600.0);
      expect(RevealTiming.wallDur, 900.0);
    });

    test('the sequence fits inside its own duration', () {
      // Every beat has to finish before the controller does, or the last frame
      // of the animation is not the final composition.
      for (final (start, dur) in const [
        (
          RevealTiming.ringsStart + 3 * RevealTiming.ringsStagger,
          RevealTiming.ringsDur,
        ),
        (
          RevealTiming.tagsStart + 3 * RevealTiming.tagsStagger,
          RevealTiming.tagsDur,
        ),
        (RevealTiming.dimStart, RevealTiming.dimDur),
        (RevealTiming.countStart, RevealTiming.countDur),
        (RevealTiming.verdictStart, RevealTiming.verdictDur),
        (RevealTiming.wallStart, RevealTiming.wallDur),
      ]) {
        expect(
          start + dur,
          lessThanOrEqualTo(RevealTiming.total.toDouble()),
          reason: 'a beat starting at $start runs past the sequence',
        );
      }
    });

    test('the number lands before the verdict speaks', () {
      // The verdict explains the number. It cannot arrive first.
      expect(
        RevealTiming.countLands,
        lessThanOrEqualTo(RevealTiming.verdictStart),
      );
    });

    test('beat clamps at both ends and is monotonic between them', () {
      expect(beat(0, 100, 200), 0);
      expect(beat(100, 100, 200), 0);
      expect(beat(200, 100, 200), 0.5);
      expect(beat(300, 100, 200), 1);
      expect(beat(9999, 100, 200), 1);
      // Before the start is zero, not negative — a negative opacity throws.
      expect(beat(-500, 100, 200), 0);
    });

    test('the hero counts from zero to the whole number, once', () {
      // The count is what everyone watches, so its curve is pinned too.
      const c = Curves.easeOutQuart;
      expect(
        beat(
          RevealTiming.countStart,
          RevealTiming.countStart,
          RevealTiming.countDur,
          curve: c,
        ),
        0,
      );
      expect(
        beat(
          RevealTiming.countLands,
          RevealTiming.countStart,
          RevealTiming.countDur,
          curve: c,
        ),
        1,
      );
      // Ease-out means most of the distance is covered early — that is what
      // makes it feel like it is arriving rather than accelerating away.
      expect(
        beat(
          RevealTiming.countStart + RevealTiming.countDur / 2,
          RevealTiming.countStart,
          RevealTiming.countDur,
          curve: c,
        ),
        greaterThan(0.5),
      );
    });
  });

  group('the reveal on screen', () {
    late AppDb db;
    late ProviderContainer container;

    setUp(() {
      db = AppDb.forTesting(NativeDatabase.memory());
      container = ProviderContainer(
        overrides: [
          maybeAppDbProvider.overrideWithValue(db),
          // Finished onboarding: the router's cold-guard falls back to cold
          // for funnel arrivals with no in-flow signal — driving the reveal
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

    Future<void> pumpReveal(WidgetTester tester) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            routerConfig: createRouter(initialLocation: Routes.reveal),
            theme: ThemeData(brightness: Brightness.dark),
          ),
        ),
      );
    }

    testWidgets('reduce motion shows the number immediately, with no jump', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      await pumpReveal(tester);
      // One frame. Not "after it settles" — the requirement is that there is
      // never a frame showing the empty state.
      await tester.pump();

      final expected = const Formats().duration(
        computeAutonomy(const VanState()).totalHours,
      );
      expect(find.text(expected), findsOneWidget);
      // The end-state affordance is present on that same first frame, so
      // nothing reflows in underneath the user's thumb.
      expect(find.text('What would give me longer?'), findsOneWidget);
    });

    testWidgets('without reduce motion the number starts at zero', (
      tester,
    ) async {
      await pumpReveal(tester);
      await tester.pump();

      expect(find.text('0d 0h'), findsOneWidget);
      expect(find.text('What would give me longer?'), findsNothing);
    });

    testWidgets('a tap anywhere skips to the final composition', (
      tester,
    ) async {
      await pumpReveal(tester);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('YOU CAN STAY OUT'));
      await tester.pumpAndSettle();

      final expected = const Formats().duration(
        computeAutonomy(const VanState()).totalHours,
      );
      expect(find.text(expected), findsOneWidget);
      expect(find.text('What would give me longer?'), findsOneWidget);
    });

    testWidgets('the sequence completes on its own in exactly its duration', (
      tester,
    ) async {
      await pumpReveal(tester);
      await tester.pump();

      // One millisecond short: still animating, affordance not yet shown.
      await tester.pump(const Duration(milliseconds: RevealTiming.total - 1));
      expect(find.text('What would give me longer?'), findsNothing);

      await tester.pump(const Duration(milliseconds: 2));
      expect(find.text('What would give me longer?'), findsOneWidget);
    });

    testWidgets('the hero never shows a number above the real one', (
      tester,
    ) async {
      await pumpReveal(tester);
      await tester.pump();

      final total = computeAutonomy(const VanState()).totalHours;

      // Walk the whole sequence in 50 ms steps and check every frame's hero
      // text parses to something inside 0..total. An overshoot curve on the
      // count would put a bigger number on screen than the app is claiming.
      for (var t = 0; t <= RevealTiming.total; t += 50) {
        final text = tester
            .widgetList<Text>(find.byType(Text))
            .map((w) => w.data)
            .firstWhere(
              (d) => d != null && RegExp(r'^\d+d \d+h$').hasMatch(d),
              orElse: () => null,
            );
        expect(text, isNotNull, reason: 'no hero number at t=$t');

        final parts = RegExp(r'^(\d+)d (\d+)h$').firstMatch(text!)!;
        final hours =
            int.parse(parts.group(1)!) * 24 + int.parse(parts.group(2)!);
        expect(
          hours,
          inInclusiveRange(0, total),
          reason: 'hero showed $hours h at t=$t, real value is $total h',
        );

        await tester.pump(const Duration(milliseconds: 50));
      }
    });

    testWidgets('the number does not change if the model does mid-reveal', (
      tester,
    ) async {
      await pumpReveal(tester);
      await tester.pump();
      final snapshot = const Formats().duration(
        computeAutonomy(const VanState()).totalHours,
      );

      await tester.pump(const Duration(milliseconds: 2500));

      // The summary edit path, in one line: the model changes while the count
      // is running. The animation must not retarget — it would count towards
      // one number and arrive at another.
      container
          .read(vanStateProvider.notifier)
          .update((s) => s.copyWith(freshLitres: 400, greyLitres: 200));
      await tester.pumpAndSettle();

      expect(
        find.text(snapshot),
        findsOneWidget,
        reason: 'the reveal retargeted mid-count',
      );
    });

    testWidgets('re-entering the reveal picks up the edited model', (
      tester,
    ) async {
      container
          .read(vanStateProvider.notifier)
          .update((s) => s.copyWith(greyLitres: 90));
      await pumpReveal(tester);
      await tester.pumpAndSettle();

      // A fresh State takes a fresh snapshot, which is exactly what walking
      // back from the summary, editing, and continuing has to do.
      expect(
        find.text(
          const Formats().duration(
            computeAutonomy(const VanState(greyLitres: 90)).totalHours,
          ),
        ),
        findsOneWidget,
      );
    });
  });

  group('the number is cheap enough to compute on the UI thread', () {
    test('computeAutonomy runs far inside one frame budget', () {
      // P8 says: measure first, isolate only if measurement demands it. This is
      // the measurement, and it is why there is no isolate.
      const van = VanState();
      // Warm up, so the first-call JIT cost is not what gets timed.
      for (var i = 0; i < 50; i++) {
        computeAutonomy(van);
      }

      final sw = Stopwatch()..start();
      const runs = 200;
      for (var i = 0; i < runs; i++) {
        computeAutonomy(van);
      }
      sw.stop();

      final perCallUs = sw.elapsedMicroseconds / runs;
      // A 60 fps frame is 16,667 µs. A 5% budget is generous and still two
      // orders of magnitude above what this actually costs; the assertion is
      // here to catch somebody putting a database read or a fold over the whole
      // log inside the model, not to police microseconds.
      expect(
        perCallUs,
        lessThan(16667 * 0.05),
        reason:
            'computeAutonomy took ${perCallUs.toStringAsFixed(1)} µs; if this '
            'is genuinely needed, move it off the UI thread rather than '
            'relaxing the budget',
      );
    });
  });
}
