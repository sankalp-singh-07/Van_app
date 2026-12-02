@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/features/onboarding/location.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Pixel goldens for every onboarding step and every location permission
/// state — the "screenshot test" half of the P7 acceptance criteria.
///
/// **Tagged, and skipped by default** (see `dart_test.yaml`). Golden images
/// are host-specific: font rasterisation and antialiasing differ between
/// Windows, macOS and Linux, so baselines generated on one will fail on
/// another. Running them in the default suite would mean a CI that fails for
/// everyone whose laptop is not the machine that produced the images.
///
/// To generate baselines on your platform:
///
///     flutter test --tags golden --run-skipped --update-goldens
///
/// To check against them:
///
///     flutter test --tags golden --run-skipped
///
/// The behavioural coverage that *does* run everywhere lives in
/// `onboarding_a11y_test.dart` and `onboarding_permission_test.dart`; these
/// images are for catching a visual regression a human would notice and an
/// assertion would not.
void main() {
  Future<void> shoot(
    WidgetTester tester,
    String name, {
    required String route,
    TextScaler scaler = TextScaler.noScaling,
    VanState state = const VanState(rigIdx: 0),
    GeolocatorPlatform? geo,
  }) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          resumedProfileProvider.overrideWithValue((van: state, step: route)),
          if (geo != null) geolocatorProvider.overrideWithValue(geo),
        ],
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          debugShowCheckedModeBanner: false,
          theme: ThemeData(brightness: Brightness.dark),
          routerConfig: createRouter(initialLocation: route),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: scaler),
            child: child!,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$name.png'),
    );
  }

  const steps = {
    'cold': Routes.cold,
    'rig': Routes.rig,
    'systems': Routes.systems,
    'crew': Routes.crew,
    'location': Routes.location,
    'summary': Routes.summary,
  };

  group('steps', () {
    for (final entry in steps.entries) {
      testWidgets('${entry.key} at default text size', (tester) async {
        await shoot(tester, 'step_${entry.key}', route: entry.value);
      });

      testWidgets('${entry.key} at accessibility XXL', (tester) async {
        await shoot(
          tester,
          'step_${entry.key}_xxl',
          route: entry.value,
          scaler: const TextScaler.linear(3),
        );
      });
    }
  });

  testWidgets('the payload warning, on an overweight build', (tester) async {
    // The feature no competitor ships, in the state that makes it worth
    // shipping. Worth a picture: it is the only place the layout has to hold
    // several sentences of red text under five sliders.
    await shoot(
      tester,
      'systems_overweight',
      route: Routes.systems,
      state: const VanState(
        rigIdx: 0,
        freshLitres: 300,
        greyLitres: 150,
        batteryAh: 600,
        chem: 'agm',
        solarW: 1200,
        crew: 'kids',
        dog: true,
      ),
    );

    // The panel lives under five sliders, so the first shot is of the top of
    // the screen. Scroll to the thing the test is named after.
    await tester.scrollUntilVisible(find.text('Weight, everything full'), 300);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/systems_overweight_panel.png'),
    );
  });

  group('location permission states', () {
    const cases = {
      'granted': (
        service: true,
        permission: LocationPermission.whileInUse,
        accuracy: LocationAccuracyStatus.precise,
      ),
      'approximate': (
        service: true,
        permission: LocationPermission.whileInUse,
        accuracy: LocationAccuracyStatus.reduced,
      ),
      'denied': (
        service: true,
        permission: LocationPermission.denied,
        accuracy: LocationAccuracyStatus.precise,
      ),
      'denied_forever': (
        service: true,
        permission: LocationPermission.deniedForever,
        accuracy: LocationAccuracyStatus.precise,
      ),
      'service_disabled': (
        service: false,
        permission: LocationPermission.whileInUse,
        accuracy: LocationAccuracyStatus.precise,
      ),
    };

    for (final entry in cases.entries) {
      testWidgets('after ${entry.key}', (tester) async {
        final c = entry.value;
        // Two images per case, under different names: the primer as the user
        // first sees it, and the outcome after the OS answers. Reusing one
        // name would have the second write silently overwrite the first, and
        // the suite would then be comparing the primer against the outcome.
        await shoot(
          tester,
          'permission_${entry.key}_primer',
          route: Routes.location,
          geo: _ScriptedGeolocator(
            serviceEnabled: c.service,
            permission: c.permission,
            accuracy: c.accuracy,
          ),
        );

        await tester.tap(find.text('Allow location'));
        await tester.pumpAndSettle();

        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/permission_${entry.key}.png'),
        );
      });
    }

    testWidgets('granted but no fix available', (tester) async {
      await shoot(
        tester,
        'permission_unavailable_primer',
        route: Routes.location,
        geo: _ScriptedGeolocator(
          serviceEnabled: true,
          permission: LocationPermission.whileInUse,
          accuracy: LocationAccuracyStatus.precise,
          noFix: true,
        ),
      );

      await tester.tap(find.text('Allow location'));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/permission_unavailable.png'),
      );
    });
  });
}

class _ScriptedGeolocator extends GeolocatorPlatform {
  _ScriptedGeolocator({
    required this.serviceEnabled,
    required this.permission,
    required this.accuracy,
    this.noFix = false,
  });

  final bool serviceEnabled;
  final LocationPermission permission;
  final LocationAccuracyStatus accuracy;
  final bool noFix;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  @override
  Future<LocationPermission> checkPermission() async =>
      LocationPermission.denied;

  @override
  Future<LocationPermission> requestPermission() async => permission;

  @override
  Future<LocationAccuracyStatus> getLocationAccuracy() async => accuracy;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => null;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) =>
      noFix
      ? Future.error(StateError('no fix'))
      : Future.value(
          Position(
            latitude: 45.5,
            longitude: 6.5,
            timestamp: DateTime.utc(2026),
            accuracy: 1000,
            altitude: 0,
            altitudeAccuracy: 0,
            heading: 0,
            headingAccuracy: 0,
            speed: 0,
            speedAccuracy: 0,
          ),
        );

  @override
  Future<bool> openAppSettings() async => true;

  @override
  Future<bool> openLocationSettings() async => true;
}
