/// The screens P15 and P17 added, driven through the router.
///
/// None of these render MapLibre. That is deliberate and it is why every
/// decision about *which* stops to show lives above `ServiceMapView`: a
/// platform view cannot be pumped in `flutter test`, so the ranking, the
/// filters and the empty states are all testable and the map surface is not.
/// The 60 fps marker budget is measured on device, not here.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/features/map/presentation/service_list.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// [db] present means "a working install with nothing downloaded" — which is
/// what the empty-state tests are about. Absent means the widget-test default,
/// where every repo read errors; the screens must survive that too, but what
/// they show is the read-failed state, not an empty claim.
Future<void> pump(WidgetTester tester, String location, {AppDb? db}) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  final router = createRouter();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [if (db != null) maybeAppDbProvider.overrideWithValue(db)],
      child: MaterialApp.router(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        routerConfig: router,
        theme: ThemeData(brightness: Brightness.dark),
      ),
    ),
  );
  router.go(location);
  if (db != null) {
    // Drift's first stream emission arrives via real async work that fake
    // async never runs; without this the screen stays on its loading
    // placeholder and every "settled data" assertion below finds nothing.
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
  }
  await tester.pumpAndSettle();
}

AppDb emptyDb() {
  final db = AppDb.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

void main() {
  testWidgets('the downloads screen is reachable and honest when empty', (
    tester,
  ) async {
    // A real, empty database: "honest when empty" is a claim about settled
    // data. Without one the query errors, and the screen now (correctly)
    // shows a read-failed card instead of asserting the downloads are gone.
    await pump(tester, Routes.regions, db: emptyDb());

    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('On this phone'), findsOneWidget);
    // Zero, spelled out, rather than a blank panel that reads as broken.
    expect(find.text('0 B'), findsOneWidget);
    expect(find.textContaining('Nothing is downloaded yet'), findsOneWidget);

    // Live drift streams: unmount inside the test and pump, or the
    // stream-close timer is still pending when the harness checks.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('a stop that is not downloaded says so, and does not crash', (
    tester,
  ) async {
    // The deep-link case: a working install where this region was never
    // downloaded, because a link shared between two users lands here every
    // time the second one has not downloaded that area. The database is
    // present and the stop is absent — a *failed read* is a different state
    // and renders as one now.
    await pump(tester, Routes.serviceDetailFor('osm:node/999'), db: emptyDb());

    expect(find.text('Stop not downloaded'), findsOneWidget);
    expect(find.textContaining('Download the region it is in'), findsOneWidget);

    // Same drift stream-close teardown as the downloads test above.
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  test('a stop link survives the slash in an OSM id', () {
    // `osm:node/123456` has a slash in it. Interpolated raw, the link becomes
    // three path segments, matches no route, and goes nowhere — silently. This
    // is the encoding that stops that, and it is asserted rather than assumed
    // because the failure has no symptom other than a dead link.
    expect(
      Routes.serviceDetailFor('osm:node/123456'),
      '/stop/osm%3Anode%2F123456',
    );
    expect(Routes.serviceFor('osm:way/98'), '/service/osm%3Away%2F98');
    expect(Routes.serviceDetailFor('plain').split('/'), hasLength(3));
  });

  testWidgets('the map tab shows the ranked list and says why it is empty', (
    tester,
  ) async {
    await pump(tester, Routes.home);

    // The MAP tab of the shell.
    await tester.tap(find.text('MAP'));
    await tester.pumpAndSettle();

    expect(find.text('Stops near you'), findsOneWidget);
    expect(find.text('Ranked by detour, not distance.'), findsOneWidget);

    // Only filters that can actually do something are offered.
    //
    // This used to assert the opposite — that "On route" and "Fits my van"
    // appeared even though both were wired to a hardcoded `null` and were
    // therefore permanently greyed out, in every build, for every user. A
    // disabled control is discoverable; one that can never enable is just a
    // feature the app claims to have. "On route" now appears the moment the
    // phone has two day-anchors to draw a corridor from (it does not here, in a
    // fresh profile), and "Fits my van" is gone until something asks for a van
    // height.
    expect(find.text('On route'), findsNothing);
    expect(find.text('Fits my van'), findsNothing);
    expect(find.text('Free'), findsOneWidget);
    expect(find.text('Hide blocked'), findsOneWidget);

    // With no position and no data, the empty state names the reason rather
    // than showing a blank list.
    expect(find.text('No location yet'), findsOneWidget);
  });

  testWidgets('the resource filter is pre-selected, not left blank', (
    tester,
  ) async {
    await pump(tester, Routes.home);
    await tester.tap(find.text('MAP'));
    await tester.pumpAndSettle();

    // Four resources, and one of them is already chosen — the binding one.
    // Making the user pick it again is making them tell the app something it
    // already knows.
    for (final label in ['Water', 'Grey', 'Propane', 'Power']) {
      expect(find.text(label), findsOneWidget);
    }
  });

  group('the empty state tells its nothings apart', () {
    // `ServiceList` directly rather than through the router: the branch under
    // test needs a position, cached stops and an active filter at the same
    // time, and building that through the map tab tests the fixture more than
    // the code.
    Future<L> pumpList(
      WidgetTester tester, {
      required bool filtered,
      required int nearbyCount,
      bool hasPosition = true,
      VoidCallback? onClear,
      VoidCallback? onAdd,
    }) {
      late L l;
      return tester
          .pumpWidget(
            ProviderScope(
              child: MaterialApp(
                localizationsDelegates: L.localizationsDelegates,
                supportedLocales: L.supportedLocales,
                theme: ThemeData(brightness: Brightness.dark),
                home: Builder(
                  builder: (context) {
                    l = L.of(context);
                    return Scaffold(
                      body: ServiceList(
                        ranked: const [],
                        resourceKey: 'water',
                        formats: const Formats(),
                        hasPosition: hasPosition,
                        nearbyCount: nearbyCount,
                        filtered: filtered,
                        onClearFilters: onClear ?? () {},
                        onAddLocation: onAdd,
                        onSelected: (_) {},
                      ),
                    );
                  },
                ),
              ),
            ),
          )
          .then((_) => l);
    }

    testWidgets('filters hiding everything is not "nothing downloaded"', (
      tester,
    ) async {
      // The bug: with "Free only" on and no free stops nearby, the list told
      // the user nothing was downloaded here and to go and download a region —
      // advice that cannot work, because the stops were already on the phone.
      // The log history screen has always drawn this distinction; the map
      // never did.
      final l = await pumpList(tester, filtered: true, nearbyCount: 12);

      expect(find.text(l.listEmptyFilteredTitle), findsOneWidget);
      expect(find.text(l.listEmptyNoDataTitle), findsNothing);
      expect(find.text(l.listEmptyNoTilesTitle), findsNothing);
    });

    testWidgets('and offers the one-tap way out', (tester) async {
      // `MapFilterNotifier.clear` existed with no caller at all: chips could
      // only be turned off one at a time, and nothing anywhere said so.
      var cleared = false;
      final l = await pumpList(
        tester,
        filtered: true,
        nearbyCount: 3,
        onClear: () => cleared = true,
      );

      await tester.tap(find.text(l.listClearFilters));
      await tester.pumpAndSettle();
      expect(cleared, isTrue);
    });

    testWidgets('a filter with nothing behind it is not blamed', (
      tester,
    ) async {
      // Filters on, but genuinely nothing cached here. Blaming the chips would
      // send the user to clear them and find the list still empty.
      final l = await pumpList(tester, filtered: true, nearbyCount: 0);

      expect(find.text(l.listEmptyFilteredTitle), findsNothing);
      expect(find.text(l.listClearFilters), findsNothing);
    });

    testWidgets('no position outranks every other explanation', (tester) async {
      // With no fix there is no ranking for a filter to have narrowed, so the
      // filter branch must not steal the answer.
      final l = await pumpList(
        tester,
        filtered: true,
        nearbyCount: 9,
        hasPosition: false,
      );

      expect(find.text(l.listEmptyNoLocationTitle), findsOneWidget);
      expect(find.text(l.listEmptyFilteredTitle), findsNothing);
    });

    testWidgets('no position offers the way out, not just the reason', (
      tester,
    ) async {
      // The bug: "No location yet" explained the problem but offered no action,
      // stranding the user on an empty list. The button pushes the primer,
      // which owns every permission outcome and its fix.
      var tapped = false;
      await pumpList(
        tester,
        filtered: false,
        nearbyCount: 0,
        hasPosition: false,
        onAdd: () => tapped = true,
      );

      await tester.tap(find.text('Add location'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('no button without a way out', (tester) async {
      // Null callback (previews, tests) renders the explanation alone rather
      // than a dead control.
      await pumpList(
        tester,
        filtered: false,
        nearbyCount: 0,
        hasPosition: false,
      );

      expect(find.text('Add location'), findsNothing);
    });
  });
}
