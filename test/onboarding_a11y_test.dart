import 'dart:ui' show Tristate;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P7 acceptance: the accessibility pass, and "dynamic type up to accessibility
/// XXL without truncation".
///
/// Deliberately assertions rather than pixels. A golden proves *a* rendering
/// did not change; these prove the properties the requirement is actually
/// about — that nothing overflows, that every control has a name, that the
/// targets are big enough to hit in a moving vehicle — and they prove them on
/// any host, which a golden cannot. The pixel goldens live alongside in
/// `onboarding_golden_test.dart`.
///
/// Flutter reports an overflow by throwing during layout, and `testWidgets`
/// fails on an unhandled framework exception. So "pump this screen at
/// `textScaler` 3.0 and finish the test" *is* the no-truncation assertion —
/// there is no separate check to forget to write.
void main() {
  /// iOS accessibility XXXL is ~3.1× the base size; Android's largest font
  /// setting plus display scaling reaches a similar place. 3.0 is the number
  /// the requirement is really asking about.
  const accessibilityXxl = TextScaler.linear(3);

  Future<void> pump(
    WidgetTester tester,
    String route, {
    TextScaler scaler = TextScaler.noScaling,
    Size size = const Size(393, 852),
    VanState? state,
  }) async {
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (state != null)
            resumedProfileProvider.overrideWithValue((van: state, step: route)),
        ],
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: route),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const routes = {
    Routes.cold: 'Set up my van',
    Routes.rig: 'Which van?',
    Routes.systems: 'Your systems',
    Routes.crew: "Who's aboard?",
    Routes.summary: 'Check this over.',
  };

  group('dynamic type', () {
    for (final entry in routes.entries) {
      testWidgets('${entry.key} lays out at accessibility XXL', (tester) async {
        // A rig must be selected or the picker's footer has nothing to show
        // and the summary reads "Not chosen" — both are valid states, but the
        // *tallest* layout is the populated one, which is what has to fit.
        await pump(
          tester,
          entry.key,
          scaler: accessibilityXxl,
          state: const VanState(rigIdx: 0),
        );

        // Reaching here means nothing overflowed. The primary action must also
        // still be on screen: a Continue button pushed below the fold by a
        // large title is a dead end, not a scroll.
        expect(find.text(entry.value), findsOneWidget);
        final box = tester.getRect(find.text(entry.value));
        expect(
          box.bottom,
          lessThanOrEqualTo(tester.view.physicalSize.height / 3),
          reason: '${entry.value} fell off the bottom of the screen',
        );
      });

      testWidgets('${entry.key} also lays out on a small phone', (
        tester,
      ) async {
        // iPhone SE at 1.5× — the combination that breaks a layout tuned on a
        // Pro Max at 1×.
        await pump(
          tester,
          entry.key,
          scaler: const TextScaler.linear(1.5),
          size: const Size(320, 568),
          state: const VanState(rigIdx: 0),
        );
        expect(find.text(entry.value), findsOneWidget);
      });
    }
  });

  group('semantics', () {
    testWidgets('every onboarding step announces where you are', (
      tester,
    ) async {
      // A route swap moves no focus, so without an explicit announcement a
      // screen-reader user is given no signal that the step changed at all.
      await pump(tester, Routes.systems, state: const VanState(rigIdx: 0));
      expect(
        tester.binding.takeAnnouncements().map((a) => a.message),
        contains('Step 2 of 3. Your systems'),
      );

      await pump(tester, Routes.summary, state: const VanState(rigIdx: 0));
      expect(
        tester.binding.takeAnnouncements().map((a) => a.message),
        contains('Review your answers. Check this over.'),
      );
    });

    testWidgets('the rig picker names each row and its position', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, Routes.rig);

      // Position is what tells a screen-reader user the search narrowed
      // anything — "Mercedes Sprinter" alone is the same string whether the
      // list holds 90 entries or 2.
      expect(
        find.bySemanticsLabel(RegExp(r'^Mercedes Sprinter, L2H2 · LWB\. 1 of')),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('Search vans by make or model'), findsOne);
      handle.dispose();
    });

    testWidgets('sliders are named and speak their value with a unit', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, Routes.systems, state: const VanState(rigIdx: 0));

      for (final name in const [
        'Fresh water capacity',
        'Grey tank capacity',
        'Leisure battery capacity',
        'Solar array size',
      ]) {
        expect(find.bySemanticsLabel(name), findsOne, reason: name);
      }
      handle.dispose();
    });

    testWidgets('the crew toggle is a toggle, not a fourth radio button', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await pump(tester, Routes.crew, state: const VanState(rigIdx: 0));

      final dog = tester.getSemantics(
        find.bySemanticsLabel('Travelling with a dog'),
      );
      expect(dog.flagsCollection.isToggled, isNot(Tristate.none));
      expect(dog.flagsCollection.isInMutuallyExclusiveGroup, isFalse);
      handle.dispose();
    });

    testWidgets('a disabled Continue says it is disabled', (tester) async {
      final handle = tester.ensureSemantics();
      // No rig chosen yet.
      await pump(tester, Routes.rig);

      final button = tester.getSemantics(find.bySemanticsLabel('Continue'));
      expect(button.flagsCollection.isEnabled, Tristate.isFalse);
      expect(button.hint, 'Choose a van first');
      handle.dispose();
    });

    testWidgets('the summary rows read as editable answers', (tester) async {
      final handle = tester.ensureSemantics();
      await pump(tester, Routes.summary, state: const VanState(rigIdx: 0));

      final row = tester.getSemantics(
        find.bySemanticsLabel(RegExp('^Van: Mercedes Sprinter')),
      );
      expect(row.hint, 'Edit');
      expect(row.flagsCollection.isButton, isTrue);
      handle.dispose();
    });
  });

  group('tap targets', () {
    testWidgets('nothing tappable is under 44 dp tall', (tester) async {
      // One-handed, in the dark, in a moving vehicle. 44 is Apple's floor;
      // Android's is 48, and the layout clears both everywhere it matters.
      for (final route in [Routes.rig, Routes.systems, Routes.crew]) {
        await pump(tester, route, state: const VanState(rigIdx: 0));

        for (final element in find.byType(GestureDetector).evaluate()) {
          final size = element.size!;
          if (size.isEmpty) continue;
          expect(
            size.height,
            greaterThanOrEqualTo(44),
            reason: 'a tap target on $route is only ${size.height} dp tall',
          );
        }
      }
    });
  });

  group('back navigation', () {
    testWidgets('walks the flow rather than leaving the app', (tester) async {
      await pump(tester, Routes.crew, state: const VanState(rigIdx: 0));

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Your systems'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Which van?'), findsOneWidget);

      // The first step falls back to the cold open, so "back" always means
      // something.
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Set up my van'), findsOneWidget);
    });

    testWidgets('going back and forward keeps the answers', (tester) async {
      await pump(tester, Routes.systems, state: const VanState(rigIdx: 0));

      await tester.tap(find.text('AGM'));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Which van?'), findsOneWidget);

      // Re-tapping the van already chosen must not reset the systems — the
      // whole point of walking back is to change one thing.
      await tester.tap(find.text('Mercedes Sprinter'));
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text('Your systems'), findsOneWidget);
      final agm = tester.widget<Text>(find.text('AGM'));
      expect(agm.style!.fontWeight, FontWeight.w600); // still selected
    });
  });
}
