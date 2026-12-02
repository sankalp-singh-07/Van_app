/// Regression cover for the audit fixes that changed *behaviour* on the map
/// and forecast surfaces:
///
///  * **frozen position** — every consumer reads the derived
///    `currentLocationProvider` (fresh anchor, else the onboarding fix), so a
///    van that moved after onboarding is ranked, centred and forecast where it
///    *is*.
///  * **midnight freeze** — the forecast window re-cuts when the day rolls
///    over, instead of serving yesterday's `[midnight, midnight+7)` forever.
///  * **units** — list distances convert through `Measure` (miles for imperial)
///    and forecast temperatures are not hardcoded °C.
///  * **glyphs contradiction** — no text layer ships against a style with no
///    glyph source.
///  * **cancel** — cancelling a download stops the stages, and a completed
///    region records its MapLibre pack id.
library;

import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/clock.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/forecast_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/geohash.dart';
import 'package:vantera/data/weather_api.dart' show OpenMeteo;
import 'package:vantera/features/forecast/presentation/forecast_screen.dart';
import 'package:vantera/features/map/bundle_source.dart';
import 'package:vantera/features/map/presentation/service_list.dart';
import 'package:vantera/features/map/region_download.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/forecast_repo.dart';
import 'package:vantera/repo/map_region_repo.dart';
import 'package:vantera/repo/motion_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'subscribed.dart';

const _lat = 45.1841;
const _lon = 0.7211;
const _movedLat = 44.84;
const _movedLon = -0.58;

void main() {
  // The deleteTilePack probe goes through the maplibre method channel, which
  // needs a binding to answer MissingPluginException instead of hanging.
  TestWidgetsFlutterBinding.ensureInitialized();

  group('the derived position', () {
    late AppDb db;
    late ProviderContainer c;

    setUp(() {
      db = AppDb.forTesting(NativeDatabase.memory());
      c = ProviderContainer(
        overrides: [
          maybeAppDbProvider.overrideWithValue(db),
          subscribed,
          weatherApiProvider.overrideWithValue(const OpenMeteo()),
        ],
      );
      // The onboarding seed, as the location primer writes it.
      c
          .read(vanStateProvider.notifier)
          .update((v) => v.copyWith(latitude: _lat, longitude: _lon));
    });

    tearDown(() {
      c.dispose();
      return db.close();
    });

    /// Keeps the motion table's first read settled while [body] runs — the
    /// same guarantee a live UI has by watching continuously.
    Future<T> withMotionTableSettled<T>(Future<T> Function() body) async {
      final sub = c.listen(
        dayContextsProvider,
        (_, _) {},
        fireImmediately: true,
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      try {
        return await body();
      } finally {
        sub.close();
      }
    }

    test('a fresh motion anchor beats the onboarding fix', () async {
      await MotionRepo(db).observe(
        PositionSample(
          at: DateTime.now().toUtc(),
          latitude: _movedLat,
          longitude: _movedLon,
        ),
      );

      final at = await withMotionTableSettled(
        () => c.read(currentLocationProvider.future),
      );

      // Anchors leave the repo already coarsened; the provider must hand on
      // exactly that, not the seed.
      expect(at?.lat, coarsen(_movedLat));
      expect(at?.lon, coarsen(_movedLon));
    });

    test('an anchor past the window falls back to the seed', () async {
      await MotionRepo(db).observe(
        PositionSample(
          at: DateTime.now().toUtc().subtract(const Duration(hours: 25)),
          latitude: _movedLat,
          longitude: _movedLon,
        ),
      );

      final at = await withMotionTableSettled(
        () => c.read(currentLocationProvider.future),
      );

      expect(at?.lat, _lat);
      expect(at?.lon, _lon);
    });

    test(
      'no database means the seed, without touching motion at all',
      () async {
        final bare = ProviderContainer(overrides: [subscribed]);
        addTearDown(bare.dispose);
        bare
            .read(vanStateProvider.notifier)
            .update((v) => v.copyWith(latitude: _lat, longitude: _lon));

        final at = await bare.read(currentLocationProvider.future);

        expect(at?.lat, _lat);
        expect(at?.lon, _lon);
      },
    );
  });

  group('the forecast window', () {
    late AppDb db;
    late ProviderContainer c;

    setUp(() {
      db = AppDb.forTesting(NativeDatabase.memory());
      c = ProviderContainer(
        overrides: [
          maybeAppDbProvider.overrideWithValue(db),
          subscribed,
          weatherApiProvider.overrideWithValue(const OpenMeteo()),
        ],
      );
      c
          .read(vanStateProvider.notifier)
          .update((v) => v.copyWith(latitude: _lat, longitude: _lon));
    });

    tearDown(() {
      c.dispose();
      return db.close();
    });

    test('rolls over at midnight instead of freezing on yesterday', () async {
      final today = utcDay(DateTime.now().toUtc());
      await ForecastRepo(db).save(forecastCell(_lat, _lon), [
        for (var i = 0; i < 7; i++)
          DayForecast(
            day: today.add(Duration(days: i)),
            peakSunHours: 4.2,
            ambientC: 12,
            rung: ForecastRung.live,
            fetchedAt: DateTime.now().toUtc(),
          ),
      ]);

      // One continuous listen holds the provider graph live across the
      // rollover — exactly what the open forecast screen does in production.
      final received = <List<DayForecast>>[];
      var arrived = Completer<void>();
      final sub = c.listen(forecastProvider, (_, next) {
        final v = next.value;
        if (v == null || v.isEmpty) return;
        received.add(v);
        if (!arrived.isCompleted) arrived.complete();
      }, fireImmediately: true);

      Future<List<DayForecast>> next() async {
        while (received.isEmpty) {
          await arrived.future.timeout(const Duration(seconds: 5));
          arrived = Completer<void>();
        }
        return received.removeAt(0);
      }

      final before = await next();
      expect(before.first.day, today);

      // Midnight passes while the app sits open.
      c
          .read(nowProvider.notifier)
          .setForTesting(today.add(const Duration(hours: 26)));

      // Skip re-emissions that still start on the old day.
      List<DayForecast> after;
      do {
        after = await next();
      } while (after.first.day == today);
      expect(after.first.day, today.add(const Duration(days: 1)));
      sub.close();
    });
  });

  group('units on screen', () {
    testWidgets('list distances speak the user’s units, miles included', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      const point = ServicePoint(
        id: 'osm:node/1',
        name: 'Aire de Test',
        lat: 45.0,
        lon: 0.0,
        kind: 'water',
      );

      Future<void> pump(UnitSystem system) => tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          theme: ThemeData(brightness: Brightness.dark),
          home: Scaffold(
            body: ServiceList(
              ranked: const [
                RankedService(point: point, directKm: 12.3, detourKm: 15),
              ],
              resourceKey: 'water',
              formats: Formats(system: system),
              hasPosition: true,
              nearbyCount: 1,
              filtered: false,
              onClearFilters: () {},
              onSelected: (_) {},
            ),
          ),
        ),
      );

      await pump(UnitSystem.metric);
      // Unrouted rows are estimates: "~" in front of either unit.
      expect(find.text('~12 km'), findsOneWidget);

      await pump(UnitSystem.usCustomary);
      expect(find.text('~8 mi'), findsOneWidget);

      await pump(UnitSystem.imperial);
      expect(find.text('~8 mi'), findsOneWidget);
    });

    testWidgets('forecast temperatures follow the unit system too', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 6);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      final db = AppDb.forTesting(NativeDatabase.memory());
      addTearDown(db.close);
      final c = ProviderContainer(
        overrides: [
          maybeAppDbProvider.overrideWithValue(db),
          subscribed,
          weatherApiProvider.overrideWithValue(const OpenMeteo()),
        ],
      );
      addTearDown(c.dispose);
      c
          .read(vanStateProvider.notifier)
          .update(
            (v) => v.copyWith(
              system: UnitSystem.usCustomary,
              latitude: _lat,
              longitude: _lon,
            ),
          );
      await ForecastRepo(db).save(forecastCell(_lat, _lon), [
        for (var i = 0; i < 7; i++)
          DayForecast(
            day: utcDay(DateTime.now().toUtc()).add(Duration(days: i)),
            peakSunHours: 4.2,
            ambientC: 12,
            minC: 5,
            ghiWhM2: 4200,
            rung: ForecastRung.live,
            fetchedAt: DateTime.now().toUtc(),
          ),
      ]);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            theme: ThemeData(brightness: Brightness.dark),
            home: const ForecastScreen(),
          ),
        ),
      );
      // The vanState write debounce is a 400 ms timer; flush it or the test
      // harness fails on the pending timer.
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 450));

      // 12 °C is 54 °F; the point is that °F appears at all and °C does not.
      expect(find.textContaining('°F'), findsWidgets);
      expect(find.textContaining('°C'), findsNothing);

      // Unmount inside the test, as the other drift-backed suites do.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 450));
    });
  });

  test('no text layer ships against the glyph-less offline style', () {
    // The style deliberately names no glyph URL (see `map_style.dart`), so a
    // symbol layer with a `textField` renders nothing — silently. This was
    // the cluster counts. If it comes back, it comes back with a glyphs
    // decision first.
    final offenders = <String>[];
    final banned = RegExp(r'textField|addSymbolLayer|kClusterCountLayerId');
    for (final f in Directory('lib/features/map').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      if (banned.hasMatch(f.readAsStringSync())) offenders.add(f.path);
    }
    expect(offenders, isEmpty);
  });

  test(
    'the weekday label formats the stored UTC date, not the local shift',
    () {
      // Source pin: `.toLocal()` here shifted the weekday back a day west of
      // UTC. Behavioural coverage would depend on the host's timezone; this
      // only asserts the decision that was made. The row lives in
      // `forecast_day_row.dart` since the size split; the decision moved
      // with it, verbatim.
      final source = File(
        'lib/features/forecast/presentation/forecast_day_row.dart',
      ).readAsStringSync();
      expect(source.contains('weekday(d.day.toLocal())'), isFalse);
      expect(source.contains('weekday(d.day.toUtc())'), isTrue);
    },
  );

  group('cancelling a download', () {
    late AppDb db;
    late MapRegionRepo regions;

    setUp(() {
      db = AppDb.forTesting(NativeDatabase.memory());
      regions = MapRegionRepo(db);
    });

    tearDown(() => db.close());

    test(
      'stops the later stages instead of running them into the void',
      () async {
        final points = _StalledPoints();
        final downloader = RegionDownloader(regions: regions, points: points);

        final finished = Completer<void>();
        var sawPoints = false;
        const box = (minLat: 0.0, minLon: 0.0, maxLat: 1.0, maxLon: 1.0);
        downloader.download(name: 'test', box: box).listen((p) {
          // Backing out of the sheet cancels the controller's stages while
          // the points stage is parked mid-fetch.
          if (p.stage == RegionStage.points) {
            sawPoints = true;
            downloader.cancel();
          }
        }, onDone: finished.complete);

        // The sheet is gone; the bundle fetch it started still lands. Real
        // async, deliberately: drift's emissions need event-loop turns.
        while (!sawPoints) {
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
        points.release();
        await finished.future;

        expect(points.warmCalls, 0, reason: 'no forecast warm-up after cancel');
        final row = await (db.select(db.mapRegions)).getSingle();
        expect(row.downloadedAt, isNull, reason: 'cancelled stays interrupted');
      },
    );

    test('a fresh download after a cancel runs to completion', () async {
      final points = _StalledPoints()..release();
      final downloader = RegionDownloader(regions: regions, points: points);

      downloader.cancel(); // A stale request from a previous job.
      final stages = <RegionProgress>[];
      await downloader
          .download(
            name: 'test',
            box: (minLat: 0.0, minLon: 0.0, maxLat: 1.0, maxLon: 1.0),
          )
          .forEach(stages.add);

      expect(stages.last.isDone, isTrue);
      expect(points.warmCalls, 1);
    });

    test('the pack id persists when MapLibre hands it over', () async {
      final id = await regions.begin(
        name: 'test',
        box: (minLat: 0.0, minLon: 0.0, maxLat: 1.0, maxLon: 1.0),
        estimatedBytes: 100,
        pointCount: 0,
      );
      await regions.attachTileRegion(id, 42);

      final row = await (db.select(db.mapRegions)).getSingle();
      expect(row.tileRegionId, 42);
    });

    test(
      'deleting a pack with no plugin reports failure, not success',
      () async {
        // No maplibre platform in tests: the method channel throws, and the
        // honest answer is "it did not go", which keeps the accounting row.
        expect(await deleteTilePack(null), isTrue);
        expect(await deleteTilePack(7), isFalse);
      },
    );
  });
}

/// A [ServiceBundleSource] whose points stage blocks until released — the
/// stand-in for a bundle mid-download when the sheet goes away.
class _StalledPoints implements ServiceBundleSource {
  final _gate = Completer<void>();
  int warmCalls = 0;

  void release() => _gate.complete();

  @override
  Future<int> countIn(BBox box) async => 0;

  @override
  Future<int> loadInto(BBox box) async {
    await _gate.future;
    return 3;
  }

  @override
  Future<void> warmForecast(BBox box) async {
    warmCalls++;
  }
}
