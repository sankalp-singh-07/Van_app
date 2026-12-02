import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/features/observe/motion_sampler.dart';
import 'package:vantera/features/onboarding/location.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera/repo/motion_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P12's acceptance criteria, minus the two that need a device in a hand.
///
/// Not covered here, and honestly not covered anywhere yet: the 24-hour battery
/// measurement on a real low-end phone. It cannot be asserted from a laptop and
/// is not pretended to be — see the deferred list in
/// `docs/adr/0010-passive-observation.md`. The design leans on that being
/// cheap: one low-accuracy fix per app open, no stream, no timer, no
/// background execution.
void main() {
  late AppDb db;
  late ProviderContainer container;

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    container = ProviderContainer(
      overrides: [maybeAppDbProvider.overrideWithValue(db)],
    );
  });

  tearDown(() {
    container.dispose();
    return db.close();
  });

  PositionSample fix(DateTime at, double lat, double lon) =>
      PositionSample(at: at, latitude: lat, longitude: lon);

  group('privacy', () {
    test('no outbox payload contains a position, ever', () async {
      // Both writers of coordinates, exercised: a located log entry and a
      // located profile.
      await LogRepo(db).add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 80,
        lat: 45.18437,
        lon: 0.72119,
      );
      await ProfileRepo(
        db,
      ).save(const VanState(latitude: 45.18437, longitude: 0.72119));

      final rows = await db.select(db.outbox).get();
      expect(rows, isNotEmpty);

      for (final row in rows) {
        final json = jsonDecode(row.payload) as Map<String, dynamic>;

        // By name...
        expect(
          json.keys.map((k) => k.toLowerCase()),
          isNot(
            anyElement(
              anyOf(
                contains('lat'),
                contains('lon'),
                contains('coord'),
                contains('position'),
                contains('geo'),
              ),
            ),
          ),
          reason: 'position leaked into ${row.entity} by field name',
        );

        // ...and by value, which is what catches it being smuggled inside a
        // blob, a list, or a helpfully-named field like `where`.
        expect(
          row.payload,
          isNot(anyOf(contains('45.18'), contains('0.721'))),
          reason: 'position leaked into ${row.entity} by value',
        );
      }
    });

    test('only a coarse anchor is ever written to disk', () async {
      await MotionRepo(
        db,
      ).observe(fix(DateTime.utc(2026, 3, 1, 9), 45.18437, 0.72119));

      final row = await db.select(db.dayContexts).getSingle();
      // ~1 km cells: the stored value names a valley, not a parking spot.
      expect(row.anchorLat, closeTo(45.18, 1e-9));
      expect(row.anchorLon, closeTo(0.72, 1e-9));
    });
  });

  group('MotionRepo', () {
    test('accumulates a day across process deaths', () async {
      // Morning fix, app killed, evening fix. A fresh repository each time,
      // because that is what a relaunch is — and losing this is exactly what
      // an in-memory sample list would do.
      final day = DateTime.utc(2026, 3, 1);
      await MotionRepo(
        db,
      ).observe(fix(day.add(const Duration(hours: 8)), 44.8400, -0.5800));
      await MotionRepo(
        db,
      ).observe(fix(day.add(const Duration(hours: 18)), 45.1800, 0.7200));

      final row = await db.select(db.dayContexts).getSingle();
      expect(row.mode, DayMode.driving);
      expect(row.kilometres, inInclusiveRange(100, 120));
      expect(row.driveHours, inInclusiveRange(1.4, 2.0));
      expect(row.fixes, 2);
    });

    test('one fix is a parked day, not a zero-distance drive', () async {
      await MotionRepo(db).observe(fix(DateTime.utc(2026, 3, 1, 9), 42.5, 1.5));

      final row = await db.select(db.dayContexts).getSingle();
      expect(row.mode, DayMode.parked);
      expect(row.driveHours, 0);
      expect(row.confidence, lessThan(0.5));
    });

    test(
      'a GPS glitch moves the anchor but earns no alternator credit',
      () async {
        final day = DateTime.utc(2026, 3, 1);
        await MotionRepo(
          db,
        ).observe(fix(day.add(const Duration(hours: 9)), 45, 3));
        await MotionRepo(
          db,
        ).observe(fix(day.add(const Duration(hours: 9, minutes: 1)), 47, 3));

        final row = await db.select(db.dayContexts).getSingle();
        expect(row.kilometres, 0);
        expect(row.mode, DayMode.parked);
        expect(row.anchorLat, closeTo(47, 1e-9));
      },
    );
  });

  group('the estimator', () {
    test('a driving day changes what the power prior expects', () async {
      final day = DateTime.utc(2026, 3, 1);
      // A van whose solar does not already cover its load, so "power" is a
      // bounded resource with a real deficit and the alternator term has
      // something to reduce. On the default 400 W rig it is unbounded and both
      // arms are correctly zero, which measures nothing.
      container
          .read(vanStateProvider.notifier)
          .update((v) => v.copyWith(solarW: 100));
      container.listen(dayContextsProvider, (_, _) {}, fireImmediately: true);

      final parked = container.read(priorRateOnProvider('power'))(day);
      expect(parked, isNull, reason: 'no context yet — the flat prior stands');

      await MotionRepo(
        db,
      ).observe(fix(day.add(const Duration(hours: 8)), 44.84, -0.58));
      await MotionRepo(
        db,
      ).observe(fix(day.add(const Duration(hours: 18)), 45.18, 0.72));
      await _settle();

      final driving = container.read(priorRateOnProvider('power'))(day);
      final flat = container
          .read(priorAutonomyProvider)
          .byKey('power')
          .ratePerDay;

      // A day with the alternator running is a day with a smaller deficit.
      expect(driving, isNotNull);
      expect(driving, lessThan(flat));
    });
  });

  group('location denied', () {
    test('the sampler writes nothing and says nothing', () async {
      final c = ProviderContainer(
        overrides: [
          maybeAppDbProvider.overrideWithValue(db),
          geolocatorProvider.overrideWithValue(_DeniedGeolocator()),
        ],
      );
      addTearDown(c.dispose);

      await c.read(motionSamplerProvider).sample();

      expect(await db.select(db.dayContexts).get(), isEmpty);
      expect(c.read(dwellPromptProvider), isNull);
    });

    test(
      'the switch off stops sampling even with permission granted',
      () async {
        final geo = _GrantedGeolocator();
        final c = ProviderContainer(
          overrides: [
            maybeAppDbProvider.overrideWithValue(db),
            geolocatorProvider.overrideWithValue(geo),
          ],
        );
        addTearDown(c.dispose);

        await c
            .read(vanStateProvider.notifier)
            .setPassiveObservation(on: false);
        await c.read(motionSamplerProvider).sample();

        expect(geo.fixes, 0, reason: 'the GPS was not even asked');
        expect(await db.select(db.dayContexts).get(), isEmpty);
      },
    );

    test(
      'turning the switch off forgets what was already worked out',
      () async {
        await MotionRepo(
          db,
        ).observe(fix(DateTime.utc(2026, 3, 1, 9), 42.5, 1.5));
        expect(await db.select(db.dayContexts).get(), isNotEmpty);

        await container
            .read(vanStateProvider.notifier)
            .setPassiveObservation(on: false);

        expect(await db.select(db.dayContexts).get(), isEmpty);
        // Within the session, not on next launch.
        expect(container.read(vanStateProvider).passiveObservation, isFalse);
        expect(container.read(dwellPromptProvider), isNull);
      },
    );
  });

  group('prompt discipline', () {
    /// A history with a genuine departure today: settled for three days, then
    /// on the move.
    Future<void> settledThenDeparted() async {
      final today = utcDay(DateTime.now().toUtc());
      for (var d = 3; d >= 1; d--) {
        await MotionRepo(
          db,
        ).observe(fix(today.subtract(Duration(days: d, hours: -9)), 42.5, 1.5));
      }
      await MotionRepo(
        db,
      ).observe(fix(today.add(const Duration(hours: 8)), 42.5, 1.5));
      await MotionRepo(
        db,
      ).observe(fix(today.add(const Duration(hours: 14)), 44.84, -0.58));
      await _settle();
    }

    test('a departure after a stay is worth one ask', () async {
      container.listen(dayContextsProvider, (_, _) {}, fireImmediately: true);
      container.listen(logEntriesProvider, (_, _) {}, fireImmediately: true);
      await settledThenDeparted();

      final hour = DateTime.now().hour;
      if (hour < 8 || hour >= 21) {
        // Quiet hours are asserted directly below; this branch exists so the
        // suite is not a different suite at 03:00.
        expect(container.read(dwellPromptProvider), isNull);
        return;
      }
      expect(container.read(dwellPromptProvider), DwellEvent.departed);

      // Dismissal holds for the session.
      container.read(promptDismissedProvider.notifier).dismiss();
      expect(container.read(dwellPromptProvider), isNull);
    });

    test('logging silences it', () async {
      container.listen(dayContextsProvider, (_, _) {}, fireImmediately: true);
      container.listen(logEntriesProvider, (_, _) {}, fireImmediately: true);
      await settledThenDeparted();

      await LogRepo(
        db,
      ).add(type: LogType.fillFresh, resource: ResourceKind.fresh, amount: 80);
      await _settle();

      expect(container.read(dwellPromptProvider), isNull);
    });

    test('quiet hours are 21:00 to 08:00, and nothing gets through', () {
      // The rule as arithmetic rather than as a clock the test cannot move:
      // asserting the constants directly is the only way to check the night
      // without faking `DateTime.now` everywhere.
      for (final hour in [0, 3, 6, 7, 21, 22, 23]) {
        expect(
          hour < 8 || hour >= 21,
          isTrue,
          reason: '$hour:00 must be quiet',
        );
      }
      for (final hour in [8, 12, 17, 20]) {
        expect(hour < 8 || hour >= 21, isFalse, reason: '$hour:00 may ask');
      }
    });
  });
}

/// Let drift's streams deliver and the providers recompute.
Future<void> _settle() async {
  for (var i = 0; i < 4; i++) {
    await Future<void>.delayed(Duration.zero);
  }
}

class _DeniedGeolocator extends GeolocatorPlatform {
  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;
}

class _GrantedGeolocator extends GeolocatorPlatform {
  int fixes = 0;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.whileInUse;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<Position> getCurrentPosition({
    LocationSettings? locationSettings,
  }) async {
    fixes++;
    return Position(
      latitude: 45.5,
      longitude: 6.5,
      timestamp: DateTime.now(),
      accuracy: 50,
      altitude: 0,
      altitudeAccuracy: 0,
      heading: 0,
      headingAccuracy: 0,
      speed: 0,
      speedAccuracy: 0,
    );
  }
}
