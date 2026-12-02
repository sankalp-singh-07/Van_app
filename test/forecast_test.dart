import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/forecast_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/geohash.dart';
import 'package:vantera/data/weather_api.dart';
import 'package:vantera/features/forecast/weather_sync.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/forecast_repo.dart';
import 'package:vantera/repo/motion_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'subscribed.dart';

/// P13 and P14's acceptance criteria, the ones a laptop can assert.
///
/// The one they all share: **nothing in this file reaches the network.**
/// [_CountingFetch] is the only fetcher any test installs, and the
/// zero-request criterion is asserted by reading its counter rather than by
/// trusting a comment about caching.
void main() {
  // Périgueux. A real place with a real latitude, because latitude is what the
  // climatology rung is made of.
  const lat = 45.1841;
  const lon = 0.7211;

  late AppDb db;
  late ProviderContainer container;
  late _CountingFetch fetch;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    fetch = _CountingFetch();
    container = ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        subscribed,
        weatherApiProvider.overrideWithValue(OpenMeteo(fetch: fetch.call)),
      ],
    );
    // Onboarding's answer, as the app would have it after the location primer.
    container
        .read(vanStateProvider.notifier)
        .update((v) => v.copyWith(latitude: lat, longitude: lon));
  });

  tearDown(() {
    container.dispose();
    return db.close();
  });

  /// A week of cached days for the van's cell, fetched [ago] ago.
  Future<void> seedCache({
    Duration ago = Duration.zero,
    int days = 7,
    double peakSunHours = 4.2,
  }) async {
    final fetchedAt = DateTime.now().toUtc().subtract(ago);
    final today = utcDay(DateTime.now().toUtc());
    await ForecastRepo(db).save(forecastCell(lat, lon), [
      for (var i = 0; i < days; i++)
        DayForecast(
          day: today.add(Duration(days: i)),
          peakSunHours: peakSunHours,
          ambientC: 12,
          minC: 5,
          ghiWhM2: peakSunHours * 1000,
          rung: ForecastRung.live,
          fetchedAt: fetchedAt,
        ),
    ]);
  }

  group('geohash', () {
    test('encodes the reference point every implementation is checked on', () {
      expect(geohash(57.64911, 10.40744), 'u4pru');
    });

    test('a cell is a cell — the same valley twice is one cache key', () {
      // ~1 km apart. If these produced different keys the cache would never
      // hit, which is the entire reason the table is keyed on a cell.
      expect(forecastCell(lat, lon), geohash(lat + 0.008, lon + 0.008));
    });

    test('somewhere else is somewhere else', () {
      expect(forecastCell(lat, lon), isNot(geohash(48.85, 2.35)));
    });
  });

  group('the provider response', () {
    test('MJ/m² becomes peak sun hours, and a null day is dropped', () async {
      final api = OpenMeteo(
        fetch: (_) async => jsonEncode({
          'daily': {
            'time': ['2026-03-10', '2026-03-11', '2026-03-12'],
            // 3.6 MJ/m² is exactly 1 kWh/m², which is exactly one peak sun
            // hour on a flat roof.
            'shortwave_radiation_sum': [3.6, 18.0, null],
            'temperature_2m_mean': [11.0, 14.0, 15.0],
            'temperature_2m_min': [4.0, 6.0, 7.0],
          },
        }),
      );

      final days = await api.fetchDays(lat: lat, lon: lon);

      expect(days, hasLength(2));
      expect(days.first.peakSunHours, closeTo(1.0, 1e-9));
      expect(days.first.ambientC, 11);
      expect(days.first.minC, 4);
      expect(days.first.rung, ForecastRung.live);
      expect(days[1].peakSunHours, closeTo(5.0, 1e-9));
    });

    test('a response we cannot read is an exception, not a guess', () {
      expect(
        OpenMeteo(fetch: (_) async => 'not json').fetchDays(lat: 0, lon: 0),
        throwsA(isA<WeatherUnavailable>()),
      );
      expect(
        OpenMeteo(
          fetch: (_) async => jsonEncode({'daily': <String, Object>{}}),
        ).fetchDays(lat: 0, lon: 0),
        throwsA(isA<WeatherUnavailable>()),
      );
    });

    test('the request carries a valley, not a parking spot', () async {
      // The one place the app has to tell a third party roughly where it is.
      // Two decimal places is ~1.1 km — the same rounding `coarsen` applies to
      // stored anchors, and finer than the weather model's own grid, so the
      // location primer's promise survives the only request that could break
      // it.
      fetch.reply = _sevenDays();
      await container.read(weatherSyncProvider).refresh(force: true);

      final sent = fetch.urls.single.queryParameters;
      expect(sent['latitude'], '45.18');
      expect(sent['longitude'], '0.72');
      for (final v in [sent['latitude']!, sent['longitude']!]) {
        expect(v.split('.').last.length, lessThanOrEqualTo(2));
      }
    });

    test('the request asks for irradiance, not an icon', () {
      final url = const OpenMeteo().url(lat: lat, lon: lon, days: 7);
      expect(url.queryParameters['daily'], contains('shortwave_radiation_sum'));
      expect(url.queryParameters['timezone'], 'UTC');
      expect(url.queryParameters['forecast_days'], '7');
    });
  });

  group('zero requests on a fresh cache', () {
    test('a covered horizon makes no call at all', () async {
      await seedCache();

      await container.read(weatherSyncProvider).refresh();

      // P13's acceptance criterion, asserted rather than asserted-about.
      expect(fetch.calls, 0);
    });

    test('a stale cache makes exactly one', () async {
      await seedCache(ago: const Duration(days: 2));
      fetch.reply = _sevenDays();

      await container.read(weatherSyncProvider).refresh();

      expect(fetch.calls, 1);
      // And what came back is live, so the next refresh is free.
      expect(await ForecastRepo(db).freshDays(forecastCell(lat, lon)), 7);
      await container.read(weatherSyncProvider).refresh();
      expect(fetch.calls, 1);
    });

    test('pull-to-refresh may force one anyway', () async {
      await seedCache();
      fetch.reply = _sevenDays();

      await container.read(weatherSyncProvider).refresh(force: true);

      expect(fetch.calls, 1);
    });

    test(
      'a van with no position asks nothing, and that is not a failure',
      () async {
        final c = ProviderContainer(
          overrides: [
            maybeAppDbProvider.overrideWithValue(db),
            subscribed,
            weatherApiProvider.overrideWithValue(OpenMeteo(fetch: fetch.call)),
          ],
        );
        addTearDown(c.dispose);

        await c.read(weatherSyncProvider).refresh(force: true);

        expect(fetch.calls, 0);
        expect(c.read(forecastRungProvider), ForecastRung.prior);
      },
    );

    test('a provider outage leaves the cache exactly as it was', () async {
      await seedCache(ago: const Duration(days: 2));
      fetch.fail = true;

      // A forced refresh surfaces the failure (pull-to-refresh toasts
      // `forecastRefreshFailed` on it) while keeping the cache untouched —
      // the background contract "failure is silence" is unchanged.
      await expectLater(
        container.read(weatherSyncProvider).refresh(force: true),
        throwsA(isA<WeatherUnavailable>()),
      );

      final rows = await ForecastRepo(db).days(cell: forecastCell(lat, lon));
      expect(rows, hasLength(7));
      expect(rows.every((d) => d.rung == ForecastRung.cached), isTrue);
    });
  });

  group('predictive caching along the route', () {
    test('two anchors a day apart pre-cache the cell ahead', () async {
      // Bordeaux → Périgueux, which is a bearing. The van is presumed to keep
      // going, so the cell 200 km further on is fetched too.
      final motion = MotionRepo(db);
      await motion.observe(
        PositionSample(
          at: DateTime.now().toUtc().subtract(const Duration(days: 1)),
          latitude: 44.84,
          longitude: -0.58,
        ),
      );
      await motion.observe(
        PositionSample(
          at: DateTime.now().toUtc(),
          latitude: lat,
          longitude: lon,
        ),
      );
      fetch.reply = _sevenDays();

      await container.read(weatherSyncProvider).refresh();

      // Here, and 200 km along the same heading.
      expect(fetch.calls, 2);
      expect(
        fetch.urls.map((u) => u.queryParameters['latitude']).toSet(),
        hasLength(2),
      );
    });

    test('a van that has not moved has no heading to cache along', () async {
      await MotionRepo(db).observe(
        PositionSample(
          at: DateTime.now().toUtc(),
          latitude: lat,
          longitude: lon,
        ),
      );
      fetch.reply = _sevenDays();

      await container.read(weatherSyncProvider).refresh();

      expect(fetch.calls, 1);
    });
  });

  group('the ladder, on screen', () {
    Future<void> pumpForecast(WidgetTester tester) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 6);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            routerConfig: createRouter(initialLocation: Routes.forecast),
            theme: ThemeData(brightness: Brightness.dark),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> teardownTree(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    }

    testWidgets('five days in airplane mode still renders, and says so', (
      tester,
    ) async {
      // The criterion, literally: a forecast fetched five days ago, no network
      // since. Never blank, never presented as current.
      await seedCache(ago: const Duration(days: 5));
      await pumpForecast(tester);

      expect(find.text('Next 7 days'), findsOneWidget);
      expect(find.textContaining('Cached forecast.'), findsOneWidget);
      expect(find.textContaining('5 days ago'), findsOneWidget);
      // Seven days, all of them rendered.
      expect(find.textContaining(' · '), findsNWidgets(7));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(fetch.calls, 0);

      await teardownTree(tester);
    });

    testWidgets('with nothing cached it falls to the seasonal average', (
      tester,
    ) async {
      await pumpForecast(tester);

      expect(
        find.textContaining('No forecast for part of this week.'),
        findsOneWidget,
      );
      expect(find.textContaining('seasonal average'), findsOneWidget);
      // Still seven days. The screen is never blank.
      expect(find.textContaining('seasonal'), findsWidgets);

      await teardownTree(tester);
    });

    testWidgets('a day drills into the terms it was computed from', (
      tester,
    ) async {
      await seedCache();
      await pumpForecast(tester);

      expect(find.text('showers'), findsNothing);
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();

      // The breakdown is the model's own, for that day's conditions.
      expect(
        find.textContaining('runs out first on this day.'),
        findsOneWidget,
      );
      expect(find.textContaining('Between'), findsOneWidget);

      await teardownTree(tester);
    });

    testWidgets('an unlogged van says the plan assumes full tanks', (
      tester,
    ) async {
      await seedCache();
      await pumpForecast(tester);

      expect(find.textContaining('Assuming full tanks'), findsOneWidget);

      await teardownTree(tester);
    });
  });

  group('the plan sentence', () {
    test('names no service point, because none is cached', () async {
      await seedCache();
      // Force a stop today so there is a sentence at all.
      container
          .read(vanStateProvider.notifier)
          .update((v) => v.copyWith(greyLitres: 5));

      final sentence = container.read(planSentenceProvider);

      expect(sentence, isNotNull);
      // `service_points` is empty — P15 has not landed — so the sentence says
      // what to do and cannot say where.
      expect(sentence, isNot(contains(' at ')));
    });

    test(
      'the strip and the plan screen cannot disagree about the flip',
      () async {
        await seedCache();

        final outlook = container.read(forecastOutlookProvider);
        final plan = container.read(weekPlanProvider);

        expect(outlook, hasLength(plan.days.length));
        for (final (i, d) in outlook.indexed) {
          expect(d.bindingKey, plan.days[i].bindingKey);
        }
      },
    );
  });

  group('housekeeping', () {
    test('a sweep drops what no rung can use', () async {
      final repo = ForecastRepo(db);
      await seedCache();
      await repo.save(forecastCell(lat, lon), [
        DayForecast(
          day: utcDay(DateTime.now().toUtc()).subtract(const Duration(days: 3)),
          peakSunHours: 3,
          ambientC: 8,
          rung: ForecastRung.live,
          fetchedAt: DateTime.now().toUtc(),
        ),
      ]);

      expect(await repo.sweep(), 1);
      expect(await repo.days(cell: forecastCell(lat, lon)), hasLength(7));
    });
  });
}

/// The only fetcher any test installs. Counts, so "zero API calls" is a number
/// rather than a claim.
class _CountingFetch {
  int calls = 0;
  final urls = <Uri>[];
  String reply = '{}';
  bool fail = false;

  Future<String> call(Uri url) async {
    calls++;
    urls.add(url);
    if (fail) throw const WeatherUnavailable('test outage');
    return reply;
  }
}

String _sevenDays() {
  final today = utcDay(DateTime.now().toUtc());
  String iso(int i) =>
      today.add(Duration(days: i)).toIso8601String().substring(0, 10);
  return jsonEncode({
    'daily': {
      'time': [for (var i = 0; i < 7; i++) iso(i)],
      'shortwave_radiation_sum': [for (var i = 0; i < 7; i++) 15.0],
      'temperature_2m_mean': [for (var i = 0; i < 7; i++) 13.0],
      'temperature_2m_min': [for (var i = 0; i < 7; i++) 6.0],
    },
  });
}
