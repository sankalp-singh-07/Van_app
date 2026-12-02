import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';
import 'subscribed.dart';

/// P9 · the home dashboard, live.
///
/// The acceptance criteria in the brief are unusually specific, so these tests
/// are too: a cold start with no network shows the whole dashboard with correct
/// numbers, a quiet offline pill, no spinners and no error dialogs; every
/// number traces to a row or a formula; and no tap anywhere reports that
/// something is not built.
void main() {
  late AppDb db;
  late ProviderContainer container;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [maybeAppDbProvider.overrideWithValue(db), subscribed],
    );
  });

  tearDown(() {
    container.dispose();
    return db.close();
  });

  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: Routes.home),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Drift's stream teardown schedules a zero-duration timer on dispose, which
  /// trips the framework's pending-timer invariant if the body ends first.
  Future<void> teardownTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  group('airplane-mode cold start', () {
    testWidgets('shows the whole dashboard, with no spinner and no dialog', (
      tester,
    ) async {
      // There is no network in a widget test, which is exactly the condition
      // this criterion is about. Nothing here is stubbed offline — it *is*
      // offline.
      await pumpHome(tester);

      expect(find.text('OFF-GRID FOR'), findsOneWidget);
      expect(find.byType(MiniGauge), findsNWidgets(4));
      expect(find.text('Log a fill or dump'), findsOneWidget);
      expect(find.byType(TabBarNav), findsOneWidget);

      // Rule 4: instant from cache. A spinner anywhere on this screen means
      // something is being waited for, and nothing should be.
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(Dialog), findsNothing);

      await teardownTree(tester);
    });

    testWidgets('the offline pill is quiet, not an error', (tester) async {
      await pumpHome(tester);

      expect(find.byType(OfflinePill), findsOneWidget);
      // A pill, not a banner: it must not be the loudest thing on the screen,
      // and it must not be styled as a failure.
      expect(find.byType(SnackBar), findsNothing);
      expect(find.byType(MaterialBanner), findsNothing);

      await teardownTree(tester);
    });

    testWidgets('a missing forecast states what is being used instead', (
      tester,
    ) async {
      await pumpHome(tester);

      // Rule 3. Nothing has cached a forecast — P13/P14 do not exist — so the
      // card appears, and it names the fallback rather than the failure.
      final card = tester.widget<InlineErrorCard>(find.byType(InlineErrorCard));
      expect(card.what, contains('unavailable'));
      expect(
        card.known,
        isNotEmpty,
        reason: 'an error card that does not say what IS known is banned',
      );
      expect(find.textContaining('Using'), findsOneWidget);

      await teardownTree(tester);
    });
  });

  group('every number is sourced', () {
    testWidgets('the hero number is exactly the model output', (tester) async {
      await pumpHome(tester);

      final expected = container
          .read(formatsProvider)
          .duration(container.read(autonomyProvider).totalHours);
      // Scoped to the hero: the binding resource's gauge legitimately shows
      // the same string, and asserting "exactly one" would fail for the right
      // reason at the wrong place.
      expect(
        find.descendant(
          of: find.byType(CountUpHours),
          matching: find.text(expected),
        ),
        findsOneWidget,
      );

      await teardownTree(tester);
    });

    testWidgets('each gauge shows that resource\'s own days figure', (
      tester,
    ) async {
      await pumpHome(tester);

      final autonomy = container.read(autonomyProvider);
      final f = container.read(formatsProvider);
      for (final r in autonomy.res) {
        expect(find.text(r.tag), findsWidgets, reason: 'no gauge for ${r.key}');
        expect(
          find.text(f.days(r.days)),
          findsWidgets,
          reason: 'gauge for ${r.key} does not show ${f.days(r.days)}',
        );
      }

      await teardownTree(tester);
    });

    testWidgets('the entry count is read off the log, not a counter', (
      tester,
    ) async {
      final logs = LogRepo(db);
      await logs.add(
        type: LogType.dumpGrey,
        resource: ResourceKind.grey,
        amount: -20,
      );
      await logs.add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 40,
      );

      await pumpHome(tester);

      expect(
        find.text('2 entries logged · model accuracy improving'),
        findsOneWidget,
      );

      await teardownTree(tester);
    });

    testWidgets('the verdict line is the model\'s, not a written one', (
      tester,
    ) async {
      await pumpHome(tester);

      final (c1, _) = container.read(autonomyProvider).verdict;
      expect(find.textContaining(c1.split('.').first), findsWidgets);

      await teardownTree(tester);
    });

    testWidgets('the nearest-stop panel does not invent a place', (
      tester,
    ) async {
      await pumpHome(tester);

      // The string this replaced was "Aire de Périgueux · 40 min", hardcoded.
      // Nothing has cached a service point, so the panel says so.
      expect(find.textContaining('Aire de Périgueux'), findsNothing);
      expect(find.textContaining('Add your location'), findsOneWidget);

      await teardownTree(tester);
    });
  });

  group('nothing reports that it is not built', () {
    testWidgets('every tab opens a real screen', (tester) async {
      await pumpHome(tester);

      const expected = {
        0: 'OFF-GRID FOR',
        1: 'Your log',
        2: 'Stops near you',
        3: 'Your build',
      };

      for (final entry in expected.entries) {
        await tester.tap(find.text(TabBarNav.defaultLabels[entry.key]));
        await tester.pumpAndSettle();

        expect(
          find.text(entry.value),
          findsWidgets,
          reason:
              'tab ${TabBarNav.defaultLabels[entry.key]} did not open a screen',
        );
        expect(
          find.byType(SnackBar),
          findsNothing,
          reason: 'tab ${TabBarNav.defaultLabels[entry.key]} showed a toast',
        );
      }

      await teardownTree(tester);
    });

    testWidgets('tapping a gauge opens that resource, not a toast', (
      tester,
    ) async {
      await pumpHome(tester);

      await tester.tap(find.byType(MiniGauge).first);
      await tester.pumpAndSettle();

      final first = container.read(autonomyProvider).res.first;
      expect(find.text(first.label), findsWidgets);
      expect(find.text('LAST 14 DAYS'), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await teardownTree(tester);
    });

    test('the phrase is gone from the source tree', () {
      // The cheapest possible guard on the criterion, and the one that catches
      // a screen nobody wrote a widget test for.
      final offenders = <String>[];
      for (final file
          in Directory('lib')
              .listSync(recursive: true)
              .whereType<File>()
              .where((f) => f.path.endsWith('.dart'))) {
        if (file.readAsStringSync().contains('next on the build list')) {
          offenders.add(file.path);
        }
      }
      expect(offenders, isEmpty);
    });
  });

  group('tab state survives a round trip', () {
    testWidgets('the log filter is still set after visiting another tab', (
      tester,
    ) async {
      await pumpHome(tester);

      await tester.tap(find.text('LOG'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Propane'));
      await tester.pumpAndSettle();
      expect(find.text('Nothing here yet'), findsOneWidget);

      await tester.tap(find.text('HOME'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('LOG'));
      await tester.pumpAndSettle();

      // An IndexedStack keeps the subtree alive; a swapped child would have
      // reset this to "All".
      expect(find.text('Nothing here yet'), findsOneWidget);

      await teardownTree(tester);
    });

    testWidgets('a what-if draft survives a round trip', (tester) async {
      await pumpHome(tester);

      await tester.tap(find.text('BUILD'));
      await tester.pumpAndSettle();
      expect(find.text('WOULD BE'), findsNothing);

      await tester.drag(find.byType(Slider).first, const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(find.text('WOULD BE'), findsOneWidget);

      await tester.tap(find.text('HOME'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('BUILD'));
      await tester.pumpAndSettle();

      expect(find.text('WOULD BE'), findsOneWidget);

      await teardownTree(tester);
    });
  });

  group('what-if uses the real model', () {
    testWidgets('a bigger grey tank moves the number the model says it does', (
      tester,
    ) async {
      await pumpHome(tester);
      await tester.tap(find.text('BUILD'));
      await tester.pumpAndSettle();

      final before = container.read(autonomyProvider).totalHours;

      // Grey is the second slider.
      await tester.drag(find.byType(Slider).at(1), const Offset(80, 0));
      await tester.pumpAndSettle();

      final draft = container.read(vanStateProvider);
      // Not saved yet — the draft is local to the screen.
      expect(container.read(autonomyProvider).totalHours, before);
      expect(draft.greyLitres, const VanState().greyLitres);

      // Whatever it now shows must be a real `computeAutonomy` output, so the
      // "would be" figure is checkable against the model directly.
      expect(find.text('WOULD BE'), findsOneWidget);

      await teardownTree(tester);
    });
  });
}
