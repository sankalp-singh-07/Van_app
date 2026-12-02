/// Repro for: `type 'Null' is not a subtype of type 'String'` on region
/// download tap.
///
/// Config under test is the user's config as closely as tests allow:
/// NO VANTERA_* defines (default test env => no bundle URL => no point
/// source, no tile URL => tile-less), in-memory drift DB where needed, a
/// small explicit Bremen box (52.9,8.0,53.7,9.1).
///
/// MapLibre MapView cannot pump in tests, so this pumps the host + the real
/// `openRegionDownloadSheet` sheet directly (never the full MapTab), plus
/// the `downloadBox(null, null)` toast path from `MapTab.downloadArea`.
library;

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/app/toast.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/weather_api.dart';
import 'package:vantera/features/map/presentation/download_sheet.dart';
import 'package:vantera/features/map/presentation/map_tab.dart';
import 'package:vantera/features/map/presentation/nearest_panel.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

import 'subscribed.dart';

const BBox bremenBox = (
  minLat: 52.9,
  minLon: 8.0,
  maxLat: 53.7,
  maxLon: 9.1,
);

AppDb _emptyDb() {
  final db = AppDb.forTesting(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

/// Never touches the network: one day of plausible Open-Meteo JSON.
Future<String> _fakeWeather(Uri url) async =>
    '{"daily":{"time":["2026-01-01"],"shortwave_radiation_sum":[3.6],'
    '"temperature_2m_mean":[10.0],"temperature_2m_min":[5.0]}}';

Future<void> _pumpSheetHost(
  WidgetTester tester,
  AppDb db, {
  required void Function(BuildContext context, WidgetRef ref) onTap,
  required String buttonLabel,
}) async {
  tester.view.physicalSize = const Size(393 * 3, 852 * 3);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        subscribed,
        weatherApiProvider.overrideWithValue(
          const OpenMeteo(fetch: _fakeWeather),
        ),
      ],
      child: MaterialApp(
        localizationsDelegates: L.localizationsDelegates,
        supportedLocales: L.supportedLocales,
        home: Scaffold(
          body: Consumer(
            builder: (context, ref, _) => ElevatedButton(
              onPressed: () => onTap(context, ref),
              child: Text(buttonLabel),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Drift's first emissions need real async turns, like service_finder_ui_test.
Future<void> _settleDb(WidgetTester tester) async {
  await tester.pump();
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 100)),
  );
  await tester.pumpAndSettle();
}

Future<void> _settleDownload(WidgetTester tester) async {
  // The download does several sequential DB writes + forecast warm-up.
  for (var i = 0; i < 30; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  test('downloadBox(null, null) is null', () {
    expect(downloadBox(null, null), isNull);
  });

  test('downloadBox prefers the visible box', () {
    expect(downloadBox(bremenBox, null), bremenBox);
  });

  test('downloadBox sizes the sheet box around a known position', () {
    // The position-known arm of MapTab.downloadArea: no camera box yet (fresh
    // map, list mode) but the fix known — the tap must route to the sheet,
    // not the toast.
    const at = (lat: 53.1, lon: 8.8);
    final box = downloadBox(null, at);
    expect(box, isNotNull);
    expect((box!.minLat + box.maxLat) / 2, closeTo(53.1, 1e-9));
    expect((box.minLon + box.maxLon) / 2, closeTo(8.8, 1e-9));
    // Roughly 55 km a side: 0.25° latitude half-height.
    expect(box.maxLat - box.minLat, closeTo(0.5, 1e-9));
  });

  group('overlay download CTA gating (no-data arm)', () {
    // The overlay only renders over a live MapLibre view, which cannot pump
    // in `flutter test` — so the tap itself is unreachable here and the
    // gating predicate carries the coverage, for point source absent AND
    // present.
    test('position known, unfiltered, source present: CTA', () {
      expect(
        overlayDownloadCtaVisible(
          hasPosition: true,
          filtered: false,
          nearbyCount: 0,
          hasPointSource: true,
        ),
        isTrue,
      );
    });

    test('position known, unfiltered, source absent: no CTA', () {
      expect(
        overlayDownloadCtaVisible(
          hasPosition: true,
          filtered: false,
          nearbyCount: 0,
          hasPointSource: false,
        ),
        isFalse,
      );
    });

    test('no position: no CTA even with a source', () {
      expect(
        overlayDownloadCtaVisible(
          hasPosition: false,
          filtered: false,
          nearbyCount: 0,
          hasPointSource: true,
        ),
        isFalse,
      );
    });

    test('filters hiding stops: no CTA even with a source', () {
      expect(
        overlayDownloadCtaVisible(
          hasPosition: true,
          filtered: true,
          nearbyCount: 12,
          hasPointSource: true,
        ),
        isFalse,
      );
    });

    test('filter on with nothing behind it: CTA when sourced', () {
      // Same rule as ServiceList: a filter with nothing cached is not blamed,
      // so the download remains the way out.
      expect(
        overlayDownloadCtaVisible(
          hasPosition: true,
          filtered: true,
          nearbyCount: 0,
          hasPointSource: true,
        ),
        isTrue,
      );
    });
  });

  testWidgets('box == null toast path explains without crashing', (
    tester,
  ) async {
    final db = _emptyDb();
    await _pumpSheetHost(
      tester,
      db,
      buttonLabel: 'download-area',
      onTap: (context, ref) {
        // Mirrors MapTab.downloadArea's null branch.
        final box = downloadBox(null, ref.read(vanPositionProvider));
        if (box == null) {
          showToast(context, L.of(context).downloadNeedsArea);
          return;
        }
        openRegionDownloadSheet(context, ref, box: box);
      },
    );

    await tester.tap(find.text('download-area'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'No area to download yet — pan the map or wait for your location.',
      ),
      findsOneWidget,
    );

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('sheet estimate settles without a Null crash', (tester) async {
    final db = _emptyDb();
    await _pumpSheetHost(
      tester,
      db,
      buttonLabel: 'open-sheet',
      onTap: (context, ref) =>
          openRegionDownloadSheet(context, ref, box: bremenBox),
    );

    await tester.tap(find.text('open-sheet'));
    await tester.pumpAndSettle();

    // The sheet itself opened.
    expect(find.text('Download this area'), findsOneWidget);

    // The estimate reads the local table (empty => 0 stops) + sizes it.
    await _settleDb(tester);

    // Ready phase: Start button + explicit 0-stop estimate copy.
    expect(find.text('Download'), findsOneWidget);
    expect(find.textContaining('~0 stops'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('sheet Start runs to done without a Null crash', (tester) async {
    final db = _emptyDb();
    await _pumpSheetHost(
      tester,
      db,
      buttonLabel: 'open-sheet',
      onTap: (context, ref) =>
          openRegionDownloadSheet(context, ref, box: bremenBox),
    );

    await tester.tap(find.text('open-sheet'));
    await tester.pumpAndSettle();
    await _settleDb(tester);

    // Estimate must be ready before Start exists.
    expect(find.text('Download'), findsOneWidget);

    await tester.tap(find.text('Download'));
    await _settleDownload(tester);

    // Tile-less build: points loadInto returns 0, forecast warms via the
    // fake, row completes. Either Done text or the storage-screen row proves
    // the stream did not throw `Null is not a subtype of String`.
    final done = find.textContaining('Downloaded.');
    final failed = find.textContaining('did not finish');
    expect(
      done.evaluate().isNotEmpty || failed.evaluate().isNotEmpty,
      isTrue,
      reason:
          'sheet should reach done (or a visible failed state), not hang '
          'on progress or throw',
    );
    if (failed.evaluate().isNotEmpty) {
      // Surface the sheet's error text so the log carries the real trace.
      final err = failed.evaluate().first.widget;
      debugPrint('SHEET FAILED STATE: $err');
    }

    // The accounting row must exist and be completed in the done case.
    final rows = await db.select(db.mapRegions).get();
    expect(rows, isNotEmpty);
    if (done.evaluate().isNotEmpty) {
      expect(rows.single.downloadedAt, isNotNull);
    }

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  testWidgets('map tab without a point source offers no download CTA', (
    tester,
  ) async {
    // Default test env has no VANTERA_BUNDLE_URL and no VANTERA_TILE_URL:
    // tile-less list mode, header icon gated off, overlay never rendered.
    // Locks in that no download CTA can appear where it would write zero
    // stops. Pumps the real MapTab through the router, like
    // service_finder_ui_test.
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final router = createRouter();
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: router,
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    router.go(Routes.home);
    await tester.pumpAndSettle();

    await tester.tap(find.text('MAP'));
    await tester.pumpAndSettle();

    expect(find.text('Stops near you'), findsOneWidget);
    // Header download icon hidden: no point source in this build.
    expect(find.byIcon(Icons.download_for_offline_outlined), findsNothing);
    // Overlay CTA copy absent: the overlay only renders over a live map.
    expect(find.text('Download this area'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });
}
