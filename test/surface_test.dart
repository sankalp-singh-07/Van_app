import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/account_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/l10n/app_localizations_en.dart';
import 'package:vantera/surface/share.dart';
import 'package:vantera/surface/surface_providers.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P19/P20 · the app's half of the outside-the-app surfaces.
///
/// Everything here runs without a database, which is what a widget test is:
/// the model is real, the platform is not. That split is the whole reason
/// `SurfaceSnapshot` exists as a value rather than as a call into a plugin.
void main() {
  Future<ProviderContainer> pump(WidgetTester tester, String location) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final router = createRouter();
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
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
    return container;
  }

  group('a system surface that names its action', () {
    testWidgets('opens the log sheet past the picker', (tester) async {
      await pump(tester, '/log?action=dumpGrey');

      // Straight to "how much" — the picker's other three tiles are gone.
      expect(find.text('Filled fresh water'), findsNothing);
      expect(find.text('Emptied'), findsOneWidget);
    });

    testWidgets('an unknown action is the plain quick log, not nothing', (
      tester,
    ) async {
      // A shortcut left behind by an older build, or a Siri phrase for an
      // action that has since been renamed.
      await pump(tester, '/log?action=dumpEverything');

      expect(find.text('Quick log'), findsOneWidget);
      expect(find.text('Dumped grey'), findsOneWidget);
    });

    testWidgets('no action at all is unchanged from before P20', (
      tester,
    ) async {
      await pump(tester, Routes.log);

      expect(find.text('Quick log'), findsOneWidget);
      expect(find.text('Dumped grey'), findsOneWidget);
    });
  });

  group('the snapshot the surfaces render', () {
    // No widget tree: this is a provider, and pumping `HomeShell` to read it
    // would drag the dashboard's animations into an assertion about a value.
    ProviderContainer container() {
      final c = ProviderContainer();
      addTearDown(c.dispose);
      return c;
    }

    test('is empty until a rig is chosen', () {
      // `VanState`'s defaults are plausible numbers nobody has confirmed. A
      // home screen widget must not present them as this user's autonomy.
      expect(
        container().read(surfaceSnapshotProvider).state,
        SurfaceState.empty,
      );
    });

    test('carries the model once there is one', () {
      final c = container();
      c.read(vanStateProvider.notifier).update((s) => s.copyWith(rigIdx: 0));

      final snapshot = c.read(surfaceSnapshotProvider);
      expect(snapshot.state, SurfaceState.estimated);
      expect(snapshot.gauges, hasLength(4));
      // The same string the dashboard's hero shows, from the same formatter.
      expect(
        snapshot.hero,
        c.read(formatsProvider).duration(c.read(autonomyProvider).totalHours),
      );
    });

    test('follows the soft lock', () {
      final c = container();
      c.read(vanStateProvider.notifier).update((s) => s.copyWith(rigIdx: 0));
      c.read(paywallDismissedProvider.notifier).set(true);

      expect(c.read(surfaceSnapshotProvider).state, SurfaceState.locked);
    });
  });

  group('SurfaceSync', () {
    test('does nothing without a database', () async {
      final c = ProviderContainer();
      addTearDown(c.dispose);

      // No database means no van, no preferences and no number — there is
      // nothing a home screen could usefully be handed. The guard is also what
      // keeps every other test in this suite off the plugin.
      await c.read(surfaceSyncProvider).start();
      await c.read(surfaceSyncProvider).pushNow(force: true);
    });
  });

  group('the share text', () {
    test('names the number and the setup that produced it', () {
      const van = VanState(rigIdx: 0);
      final snapshot = SurfaceSnapshot.of(
        computeAutonomy(van),
        formats: defaultFormats,
        now: DateTime(2026, 8, 9),
      );

      final text = shareText(
        snapshot: snapshot,
        van: van,
        formats: defaultFormats,
        l: LEn(),
      );

      expect(text, contains(snapshot.hero));
      expect(text, contains(snapshot.bindingLine));
      // A figure with no rig behind it is not comparable to anything, which is
      // the first reply to every one of these posts.
      expect(text, contains('fresh'));
      expect(text, contains('solar'));
    });

    test('says nothing it cannot back up before there is a model', () {
      final text = shareText(
        snapshot: SurfaceSnapshot.empty(DateTime(2026, 8, 9)),
        van: const VanState(),
        formats: defaultFormats,
        l: LEn(),
      );

      expect(text, isNot(contains('—')));
      expect(text, isNot(contains('0d')));
    });
  });
}
