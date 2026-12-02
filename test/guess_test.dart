import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/features/onboarding/presentation/summary_screen.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The guess: the prediction taken on the summary screen and spent on the
/// reveal. Without it the reveal shows a number the user has nothing to compare
/// against, which is a fact rather than a surprise.
///
/// `guessGap` is the whole of the logic — three signs, a floor case and a
/// deadband — and every string downstream is composed from what it returns.
void main() {
  const f = Formats();

  const twoDays = (display: '2 days', hours: 48, isFloor: false);
  const aWeek = (display: 'a week', hours: 168, isFloor: false);
  const orMore = (display: 'a week or more', hours: 168, isFloor: true);

  group('guessGap', () {
    test('no guess is not a gap', () {
      expect(guessGap(null, 90, f), isNull);
    });

    test('over-estimating reports the shortfall', () {
      final gap = guessGap(aWeek, 90, f)!;
      expect(gap.over, isTrue);
      expect(gap.atLeast, isFalse);
      expect(gap.delta, f.duration(78));
    });

    test('under-estimating is a finding too, with the sign flipped', () {
      final gap = guessGap(twoDays, 120, f)!;
      expect(gap.over, isFalse);
      expect(gap.delta, f.duration(72));
    });

    test('within half a day is silence, not a correction', () {
      // The model quotes a band, not a point. Telling someone they were four
      // hours out claims a precision the explainer explicitly disclaims.
      expect(guessGap(twoDays, 48, f), isNull);
      expect(guessGap(twoDays, 52, f), isNull);
      expect(guessGap(twoDays, 44, f), isNull);
      expect(guessGap(twoDays, 36, f), isNotNull);
    });

    test('"a week or more" is a floor, so the gap it quotes is one too', () {
      final gap = guessGap(orMore, 90, f)!;
      expect(gap.atLeast, isTrue);
      expect(gap.over, isTrue);
      expect(gap.delta, f.duration(78));
    });

    test('"a week or more" against nine days is a correct guess', () {
      // The one case that would otherwise print "that's 2d less than you
      // thought" at someone who was right. We know only their lower bound.
      expect(guessGap(orMore, 216, f), isNull);
    });

    test('an unbounded van does not produce a nonsense correction', () {
      // Every resource unbounded: `totalHours` falls back to two weeks, which
      // is above every bucket, so the only reachable branch is under-estimated
      // — never a shortfall against a number the model never claimed.
      final unbounded = computeAutonomy(
        const VanState(freshLitres: 300, greyLitres: 150, solarW: 1200),
      );
      final gap = guessGap(aWeek, unbounded.totalHours, f);
      if (gap != null) expect(gap.over, unbounded.totalHours < aWeek.hours);
      expect(guessGap(orMore, unbounded.totalHours, f), isNull);
    });
  });

  group('the summary gate', () {
    Future<ProviderContainer> pumpSummary(WidgetTester tester) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(
        overrides: [
          // A picked rig, so the router's onboarding guard — which bounces a
          // rig-less first run off the later steps — lets this pump through.
          resumedProfileProvider.overrideWithValue((
            van: const VanState(rigIdx: 0),
            // A finished profile: the guard needs the rig, and a non-null
            // draft step would bounce the post-summary funnel back here.
            step: null,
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
            routerConfig: createRouter(initialLocation: Routes.summary),
            theme: ThemeData(brightness: Brightness.dark),
          ),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    /// The prompt lives at the end of the scrolling list now, so on a short
    /// viewport it may start below the fold.
    Future<void> pickAWeek(WidgetTester tester) async {
      await tester.ensureVisible(find.text('A week'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('A week'));
      await tester.pumpAndSettle();
    }

    testWidgets('the reveal is reachable without a guess (guess optional)', (
      tester,
    ) async {
      final container = await pumpSummary(tester);

      expect(container.read(guessProvider), isNull);
      // Always-enabled CTA: the guess is optional, downstream handles null
      // via guessGap==null and the reveal falls back to the wall line.
      expect(find.text('Show me the number'), findsOneWidget);
      expect(find.text('Pick a guess above'), findsNothing);

      await tester.tap(find.text('Show me the number'));
      await tester.pumpAndSettle();
      expect(find.text('Check this over.'), findsNothing);
      // Null-guess fallback: generic eyebrow, never a personalised one.
      expect(find.text('YOU CAN STAY OUT'), findsOneWidget);
      expect(find.textContaining('YOU SAID'), findsNothing);
    });

    testWidgets('a committed guess still spends through to the reveal', (
      tester,
    ) async {
      final container = await pumpSummary(tester);

      await pickAWeek(tester);
      expect(container.read(guessProvider), aWeek);

      await tester.tap(find.text('Show me the number'));
      await tester.pumpAndSettle();
      expect(find.text('Check this over.'), findsNothing);
    });

    testWidgets('the reveal spends the guess, even under reduce motion', (
      tester,
    ) async {
      // Reduce motion jumps straight to `t = total` in `initState`, skipping
      // every beat. It is where a beat-gated string most easily vanishes, and
      // both new strings are beat-gated.
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );

      final container = await pumpSummary(tester);
      await pickAWeek(tester);
      await tester.tap(find.text('Show me the number'));
      await tester.pumpAndSettle();
      // Reduce motion freezes the loader's progress bar, so pumpAndSettle
      // has no scheduled frames to advance; step past its minimum build.
      await tester.pump(const Duration(milliseconds: 1500));

      final total = container.read(autonomyProvider).totalHours;
      final gap = guessGap(aWeek, total, f)!;

      expect(find.text('YOU SAID A WEEK'), findsOneWidget);
      expect(find.text('YOU CAN STAY OUT'), findsNothing);
      expect(
        find.text("That's ${gap.delta} less than you thought."),
        findsOneWidget,
      );
    });
  });
}
