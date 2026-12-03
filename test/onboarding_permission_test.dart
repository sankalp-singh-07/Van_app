import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/features/onboarding/location.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P7 acceptance: "Every permission state has a screenshot test and a manual QA
/// script."
///
/// This is the behavioural half — every state the OS can return, driven end to
/// end through the real screen, asserting on what the user is told and where
/// the fix-it button sends them. (The pixel half lives in
/// `onboarding_golden_test.dart`; the manual script is in
/// `docs/qa/location-permissions.md`.)
///
/// The states matter because they are not interchangeable: sending someone to
/// app settings when location services are off device-wide shows them a screen
/// with no switch on it, and that is the single most common way this feature
/// ships broken.
void main() {
  Future<void> pump(WidgetTester tester, GeolocatorPlatform geo) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    // The real router, started on the location step: "moves on" has to mean
    // it actually lands on the summary, not that a callback fired.
    // Finished onboarding: the router's cold-guard falls back to cold for
    // funnel arrivals with no in-flow signal — driving the permission flow
    // without a profile asserts the guard, not the screen (see
    // router_test.dart).
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          geolocatorProvider.overrideWithValue(geo),
          resumedProfileProvider.overrideWithValue((
            van: const VanState(rigIdx: 0),
            step: null,
          )),
        ],
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: Routes.location),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> allow(WidgetTester tester) async {
    await tester.tap(find.text('Allow location'));
    await tester.pumpAndSettle();
  }

  testWidgets('the primer explains before it asks', (tester) async {
    final geo = _FakeGeolocator();
    await pump(tester, geo);

    expect(find.textContaining('sunlight'), findsOneWidget);
    expect(
      find.text('Nothing is uploaded. Your position never leaves the phone.'),
      findsOneWidget,
    );
    // Nothing has been requested yet — the system dialog fires on the tap, not
    // on arrival.
    expect(geo.requests, 0);
    expect(find.text('Not now'), findsOneWidget);
  });

  testWidgets('granted: position captured, flow moves on', (tester) async {
    final geo = _FakeGeolocator(
      permission: LocationPermission.whileInUse,
      accuracy: LocationAccuracyStatus.precise,
    );
    await pump(tester, geo);
    await allow(tester);

    expect(geo.requests, 1);
    expect(find.text('YOU CAN STAY OUT'), findsOneWidget);
    // `LocationAccuracy.low` — a solar model does not need a GPS lock, and
    // asking for one burns battery for no extra information.
    expect(geo.lastAccuracy, LocationAccuracy.low);
  });

  testWidgets('an already-granted permission shows no second dialog', (
    tester,
  ) async {
    final geo = _FakeGeolocator(
      permission: LocationPermission.whileInUse,
      alreadyGranted: true,
    );
    await pump(tester, geo);
    await allow(tester);

    expect(geo.requests, 0);
    expect(find.text('YOU CAN STAY OUT'), findsOneWidget);
  });

  testWidgets('approximate accuracy is a success, not an apology', (
    tester,
  ) async {
    final geo = _FakeGeolocator(
      permission: LocationPermission.whileInUse,
      accuracy: LocationAccuracyStatus.reduced,
    );

    final result = await requestLocation(geo);
    expect(result.outcome, LocationOutcome.approximate);
    expect(result.latitude, 45.5);
  });

  testWidgets('denied: says so, offers a retry, never blocks', (tester) async {
    final geo = _FakeGeolocator(permission: LocationPermission.denied);
    await pump(tester, geo);
    await allow(tester);

    expect(find.text('No problem — everything still works.'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Continue without it'), findsOneWidget);
    // A retry is allowed: this permission can still be granted.
    expect(geo.appSettingsOpened, 0);
  });

  testWidgets('denied forever: sends the user to APP settings', (tester) async {
    final geo = _FakeGeolocator(permission: LocationPermission.deniedForever);
    await pump(tester, geo);
    await allow(tester);

    expect(find.text('Location is blocked for this app.'), findsOneWidget);
    // **Both, not either.** This used to assert `findsNothing` for the retry,
    // which codified a dead end: with a hard denial the settings button was the
    // *only* control, and nothing on the screen — or in the screen's lifecycle
    // — ever looked again. A user could open Settings, grant the permission,
    // come back, and find an app that would never notice.
    expect(find.text('Try again'), findsOneWidget);

    await tester.tap(find.text('Open app settings'));
    await tester.pumpAndSettle();
    expect(geo.appSettingsOpened, 1);
    expect(geo.locationSettingsOpened, 0);
  });

  testWidgets('services disabled: sends the user to DEVICE settings', (
    tester,
  ) async {
    final geo = _FakeGeolocator(serviceEnabled: false);
    await pump(tester, geo);
    await allow(tester);

    expect(find.text('Location services are off.'), findsOneWidget);
    // Never asks for a permission that cannot be granted while the service is
    // off — that is a dialog the user cannot act on.
    expect(geo.requests, 0);

    await tester.tap(find.text('Open device settings'));
    await tester.pumpAndSettle();
    expect(geo.locationSettingsOpened, 1);
    expect(geo.appSettingsOpened, 0);
  });

  testWidgets('granted but no fix: falls back to the last known position', (
    tester,
  ) async {
    final geo = _FakeGeolocator(
      permission: LocationPermission.whileInUse,
      accuracy: LocationAccuracyStatus.precise,
      currentThrows: TimeoutException('no fix'),
      lastKnown: _position(51.5, -0.1),
    );

    final result = await requestLocation(geo);
    expect(result.outcome, LocationOutcome.granted);
    expect(result.latitude, 51.5);
  });

  testWidgets('granted, no fix and no history: honest "unavailable"', (
    tester,
  ) async {
    final geo = _FakeGeolocator(
      permission: LocationPermission.whileInUse,
      accuracy: LocationAccuracyStatus.precise,
      currentThrows: TimeoutException('no fix'),
    );
    await pump(tester, geo);
    await allow(tester);

    expect(find.text("Couldn't get a fix."), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });

  testWidgets('"Not now" leaves the state untouched and moves on', (
    tester,
  ) async {
    final geo = _FakeGeolocator();
    late VanState state;

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          geolocatorProvider.overrideWithValue(geo),
          // Finished onboarding, same as [pump] above.
          resumedProfileProvider.overrideWithValue((
            van: const VanState(rigIdx: 0),
            step: null,
          )),
        ],
        child: Consumer(
          builder: (context, ref, _) {
            state = ref.watch(vanStateProvider);
            return MaterialApp.router(
              localizationsDelegates: L.localizationsDelegates,
              supportedLocales: L.supportedLocales,
              routerConfig: createRouter(initialLocation: Routes.location),
            );
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Not now'));
    await tester.pumpAndSettle();

    expect(geo.requests, 0);
    expect(state.hasLocation, isFalse);
  });

  test('every outcome routes to the right settings screen, or to none', () {
    // A `switch` with no default, so a new outcome cannot ship without a
    // decision — this asserts the decisions that exist today.
    expect(settingsFor(LocationOutcome.granted), isNull);
    expect(settingsFor(LocationOutcome.approximate), isNull);
    expect(settingsFor(LocationOutcome.denied), isNull);
    expect(settingsFor(LocationOutcome.unavailable), isNull);
    expect(settingsFor(LocationOutcome.deniedForever), isNotNull);
    expect(settingsFor(LocationOutcome.serviceDisabled), isNotNull);
  });

  test(
    'a platform throw anywhere before the fix is unavailable, not a crash',
    () async {
      // The store sheet dismissing under the system dialog, a channel error on
      // a cheap phone: every call before the fix can throw, and the docstring
      // promises none of them reach the UI.
      for (final t in _ThrowOn.values) {
        final result = await requestLocation(_ThrowingGeolocator(t));
        expect(result.outcome, LocationOutcome.unavailable, reason: '$t threw');
        expect(result.latitude, isNull);
      }
    },
  );
}

Position _position(double lat, double lon) => Position(
  latitude: lat,
  longitude: lon,
  timestamp: DateTime.utc(2026),
  accuracy: 1000,
  altitude: 0,
  altitudeAccuracy: 0,
  heading: 0,
  headingAccuracy: 0,
  speed: 0,
  speedAccuracy: 0,
);

/// A scriptable `GeolocatorPlatform`.
///
/// The plugin's own platform interface *is* the seam — no bespoke
/// `LocationService` abstraction is invented for testability, because there
/// would only ever be one real implementation of it.
class _FakeGeolocator extends GeolocatorPlatform {
  _FakeGeolocator({
    this.serviceEnabled = true,
    this.permission = LocationPermission.denied,
    this.accuracy = LocationAccuracyStatus.precise,
    this.currentThrows,
    this.lastKnown,
    this.alreadyGranted = false,
  });

  final bool serviceEnabled;
  final LocationPermission permission;
  final LocationAccuracyStatus accuracy;
  final Object? currentThrows;
  final Position? lastKnown;
  final bool alreadyGranted;

  int requests = 0;
  int appSettingsOpened = 0;
  int locationSettingsOpened = 0;
  LocationAccuracy? lastAccuracy;

  @override
  Future<bool> isLocationServiceEnabled() async => serviceEnabled;

  /// First run unless [alreadyGranted]: `checkPermission` reports the
  /// not-yet-asked state, and the answer arrives from `requestPermission`.
  /// This is the real sequence, and modelling it is what makes
  /// [requests] a meaningful assertion.
  @override
  Future<LocationPermission> checkPermission() async =>
      alreadyGranted ? permission : LocationPermission.denied;

  @override
  Future<LocationPermission> requestPermission() async {
    requests++;
    return permission;
  }

  @override
  Future<LocationAccuracyStatus> getLocationAccuracy() async => accuracy;

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => lastKnown;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) {
    lastAccuracy = locationSettings?.accuracy;
    if (currentThrows case final e?) return Future.error(e);
    return Future.value(_position(45.5, 6.5));
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened++;
    return true;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened++;
    return true;
  }
}

enum _ThrowOn { serviceCheck, check, request, accuracy }

/// A platform channel that dies mid-flow. `requestLocation` promises never to
/// throw; this is the fake that holds it to that.
class _ThrowingGeolocator extends GeolocatorPlatform {
  _ThrowingGeolocator(this.throwOn);

  final _ThrowOn throwOn;

  Object get _boom => Exception('platform channel died');

  @override
  Future<bool> isLocationServiceEnabled() async {
    if (throwOn == _ThrowOn.serviceCheck) throw _boom;
    return true;
  }

  @override
  Future<LocationPermission> checkPermission() async {
    if (throwOn == _ThrowOn.check) throw _boom;
    return LocationPermission.denied;
  }

  @override
  Future<LocationPermission> requestPermission() async {
    if (throwOn == _ThrowOn.request) throw _boom;
    return LocationPermission.whileInUse;
  }

  @override
  Future<LocationAccuracyStatus> getLocationAccuracy() async {
    if (throwOn == _ThrowOn.accuracy) throw _boom;
    return LocationAccuracyStatus.precise;
  }

  @override
  Future<Position?> getLastKnownPosition({
    bool forceLocationManager = false,
  }) async => null;

  @override
  Future<Position> getCurrentPosition({LocationSettings? locationSettings}) =>
      Future.value(_position(45.5, 6.5));
}
