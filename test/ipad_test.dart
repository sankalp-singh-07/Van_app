import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/features/build/presentation/build_tab.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/main.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import 'subscribed.dart';

/// Every screen, at every size an iPad can hand the app.
///
/// The same route-driven shape as `a11y_test.dart`, and for the same reason: a
/// list of widgets goes stale the moment somebody adds a screen, a list of
/// routes cannot.
///
/// The three sizes are not a sample, they are the three the app is actually
/// resized to in the field. Portrait and landscape are obvious. The 320 pt one
/// is Slide Over — `UIRequiresFullScreen` is absent from `Info.plist`, so an
/// iPad user can drag this app into a third of the screen at any moment, and
/// there is no way to opt a Flutter app out of being resized once that is true.
/// It is narrower than any iPhone the design was drawn for, which makes it the
/// size that finds the overflow.
void main() {
  late AppDb db;

  setUp(() => db = AppDb.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  Future<void> pump(WidgetTester tester, String route, Size size) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    // Uncontrolled and torn down in a tear-down, not by the tree — see the
    // note in `a11y_test.dart`; drift's zero-duration close timer lands after
    // the final frame otherwise.
    final container = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        subscribed,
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
          // The same wrapper `VanteraApp` installs. Repeated here rather than
          // pumping `VanteraApp` itself, which builds its own `ProviderScope`
          // and would take the `subscribed` override away; that the real app
          // installs it is asserted separately below.
          builder: (context, child) => Readable(child: child!),
        ),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 30),
    );
  }

  /// The two-second surface push and notification reconcile, drained before
  /// the tree comes down.
  Future<void> drain(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 3));

  /// Every screen with a route, minus the map — `maplibre_gl` is a platform
  /// view and does not exist in a widget test. Same list, same exclusion and
  /// same reasoning as `a11y_test.dart`.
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

  /// Logical points, the way iPadOS reports them.
  const sizes = <String, Size>{
    // iPad Pro 13", the largest thing the app has to fill.
    'portrait': Size(1024, 1366),
    'landscape': Size(1366, 1024),
    // Slide Over. Narrower than an iPhone SE.
    'slide over': Size(320, 1366),
  };

  for (final entry in sizes.entries) {
    group(entry.key, () {
      for (final route in screens) {
        testWidgets('$route lays out', (tester) async {
          await pump(tester, route, entry.value);

          // `pumpWidget` does not fail on a layout overflow — the exception is
          // caught by the framework and logged, and the golden is a picture of
          // yellow stripes. This is the assertion that turns "looks wrong on
          // an iPad" into a failing build.
          expect(
            tester.takeException(),
            isNull,
            reason: '$route overflows at ${entry.key}',
          );

          await drain(tester);
        });
      }
    });
  }

  /// What the wrapper is actually for. Without it every one of the screens
  /// above passes the overflow sweep and renders a 1326 dp line of body text,
  /// which is the whole iPad complaint — nothing breaks, everything stretches.
  testWidgets('content is held to a readable column on a large screen', (
    tester,
  ) async {
    await pump(tester, Routes.home, const Size(1366, 1024));

    expect(
      tester.getSize(find.byType(Scaffold).first).width,
      kMaxContentWidth,
      reason: 'the app should not be drawn 1366 dp wide',
    );
    // `Center` gives its child loose constraints on *both* axes, so a wrapper
    // written slightly wrong letterboxes the top and bottom as well and the
    // app renders as a floating card. Only the width is meant to be bounded.
    expect(
      tester.getSize(find.byType(Scaffold).first).height,
      1024,
      reason: 'only the width is constrained',
    );

    await drain(tester);
  });

  testWidgets('a phone is untouched by it', (tester) async {
    await pump(tester, Routes.home, const Size(393, 852));

    expect(
      tester.getSize(find.byType(Scaffold).first).width,
      393,
      reason: 'the column is wider than any phone, so it must not bind here',
    );

    await drain(tester);
  });

  /// The wrapper is only useful if the real app installs it. The sweep above
  /// applies it by hand, so without this the whole file would keep passing if
  /// `main.dart` dropped the line.
  testWidgets('VanteraApp installs it', (tester) async {
    await tester.pumpWidget(const VanteraApp());
    await tester.pumpAndSettle();

    expect(find.byType(Readable), findsOneWidget);
  });

  /// A rotation is a resize of a live tree, not a fresh build, and it is the
  /// one an iPad user performs constantly. A screen that lays out correctly
  /// from cold at both sizes can still fail here — a cached extent, a
  /// controller built from the first frame's width.
  testWidgets('rotating does not break a live screen', (tester) async {
    await pump(tester, Routes.home, const Size(1024, 1366));

    tester.view.physicalSize = const Size(1366, 1024) * 2;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'portrait → landscape');

    tester.view.physicalSize = const Size(1024, 1366) * 2;
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull, reason: 'landscape → portrait');

    await drain(tester);
  });

  /// The shell as the real app builds it. `main.dart` no longer wraps the
  /// whole tree in `Readable` — it moved down to `_route`, so the sweep
  /// above, which applies the wrapper by hand, can never show the sidebar.
  /// This pumps without it: full-width shell, nav chosen by width.
  Future<void> pumpWide(WidgetTester tester, String route, Size size) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);

    final container = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        subscribed,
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
        ),
      ),
    );
    await tester.pumpAndSettle(
      const Duration(milliseconds: 100),
      EnginePhase.sendSemanticsUpdate,
      const Duration(seconds: 30),
    );
  }

  group('wide shell', () {
    testWidgets('landscape iPad gets the sidebar', (tester) async {
      await pumpWide(tester, Routes.home, const Size(1366, 1024));

      expect(find.byType(SideNav), findsOneWidget);
      expect(find.byType(TabBarNav), findsNothing);
      expect(tester.takeException(), isNull);

      await drain(tester);
    });

    testWidgets('portrait iPad gets the sidebar too', (tester) async {
      await pumpWide(tester, Routes.home, const Size(1024, 1366));

      expect(find.byType(SideNav), findsOneWidget);
      expect(find.byType(TabBarNav), findsNothing);
      expect(tester.takeException(), isNull);

      await drain(tester);
    });

    testWidgets('phone keeps the tab bar and full width', (tester) async {
      await pumpWide(tester, Routes.home, const Size(393, 852));

      expect(find.byType(TabBarNav), findsOneWidget);
      expect(find.byType(SideNav), findsNothing);
      expect(
        tester.getSize(find.byType(Scaffold).first).width,
        393,
        reason: 'no global column on a phone: the shell is full-width',
      );
      expect(tester.takeException(), isNull);

      await drain(tester);
    });

    testWidgets('slide over is a one-column phone', (tester) async {
      await pumpWide(tester, Routes.home, const Size(320, 1366));

      expect(find.byType(TabBarNav), findsOneWidget);
      expect(find.byType(SideNav), findsNothing);
      expect(find.byType(CardFlow), findsOneWidget);
      final boxes = tester.widgetList<ConstrainedBox>(
        find.descendant(
          of: find.byType(CardFlow),
          matching: find.byType(ConstrainedBox),
        ),
      );
      expect(
        boxes.any((b) => b.constraints.maxWidth == kMaxContentWidth),
        isTrue,
        reason: 'one column is held to the readable measure',
      );
      expect(tester.takeException(), isNull);

      await drain(tester);
    });

    testWidgets('home flows into two columns on an iPad', (tester) async {
      await pumpWide(tester, Routes.home, const Size(1024, 1366));

      expect(find.byType(CardFlow), findsOneWidget);
      final boxes = tester.widgetList<ConstrainedBox>(
        find.descendant(
          of: find.byType(CardFlow),
          matching: find.byType(ConstrainedBox),
        ),
      );
      expect(
        boxes.any((b) => b.constraints.maxWidth == kMaxContentWidth * 2 + 12),
        isTrue,
        reason: 'two columns of phone-width cards, not one stretched column',
      );
      expect(tester.takeException(), isNull);

      await drain(tester);
    });

    testWidgets('log widens to 720, build flows into two', (tester) async {
      await pumpWide(tester, Routes.home, const Size(1024, 1366));

      // Offstage tabs are skipped by default; these live in the IndexedStack.
      // Build flows: its wide branch is a CardFlow, same as home's.
      final buildTab = find.byType(BuildTab, skipOffstage: false);
      expect(
        find.descendant(
          of: buildTab,
          matching: find.byType(CardFlow, skipOffstage: false),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: buildTab,
          matching: find.byType(ListView, skipOffstage: false),
          skipOffstage: false,
        ),
        findsNothing,
      );
      // Log stays one column — a chronological list cannot flow — held to
      // the wide measure rather than stretching across the tab. It is the
      // only Readable in the shell: every other tab manages width itself.
      final logColumn = find.byType(Readable, skipOffstage: false);
      expect(logColumn, findsOneWidget);
      expect(
        tester.widget<Readable>(logColumn).maxWidth,
        kWideContentWidth,
      );
      final logButton = find.descendant(
        of: logColumn,
        matching: find.byType(AccentButton, skipOffstage: false),
        skipOffstage: false,
      );
      expect(logButton, findsOneWidget);
      expect(
        tester.getSize(logButton).width,
        kWideContentWidth - 40,
        reason: '720 dp column centred in the tab, 20 dp padding each side',
      );
      expect(tester.takeException(), isNull);

      await drain(tester);
    });

    testWidgets('resizing swaps nav without overflow', (tester) async {
      await pumpWide(tester, Routes.home, const Size(1024, 1366));
      expect(find.byType(SideNav), findsOneWidget);

      tester.view.physicalSize = const Size(393, 852) * 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'iPad → phone');
      expect(find.byType(TabBarNav), findsOneWidget);
      expect(find.byType(SideNav), findsNothing);

      tester.view.physicalSize = const Size(1366, 1024) * 2;
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'phone → landscape');
      expect(find.byType(SideNav), findsOneWidget);

      tester.view.physicalSize = const Size(320, 1366) * 2;
      await tester.pumpAndSettle();
      expect(
        tester.takeException(),
        isNull,
        reason: 'landscape → slide over',
      );
      expect(find.byType(TabBarNav), findsOneWidget);

      await drain(tester);
    });
  });
}
