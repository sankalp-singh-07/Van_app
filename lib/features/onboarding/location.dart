/// Asking for location, and every answer the OS can give back.
///
/// The app is fully functional without a position — the solar model falls back
/// to `ModelParameters.solarYieldFallbackWhPerWDay`, which is a decent
/// shoulder-season day. So this file's job is not to *get* a location. It is
/// to make every refusal a state the UI can say something honest about,
/// instead of the usual two-branch `if (granted)` that leaves "you turned
/// location off two years ago in Settings" looking identical to "you just
/// tapped Don't Allow".
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

/// The plugin, behind a provider so tests can hand in a fake.
///
/// `GeolocatorPlatform` is already the plugin's own seam for this; wrapping it
/// in a bespoke `LocationService` interface would add an abstraction with one
/// real implementation and no extra expressiveness.
final geolocatorProvider = Provider<GeolocatorPlatform>(
  (ref) => GeolocatorPlatform.instance,
);

enum LocationOutcome {
  /// We have a position, at the accuracy we asked for.
  granted,

  /// iOS 14+ reduced accuracy, or Android coarse. ~1–5 km, which is *better*
  /// than the solar model needs — this is a success, not a degraded state, and
  /// the copy must not apologise for it.
  approximate,

  /// Declined this time. Asking again later is allowed and not rude.
  denied,

  /// Declined permanently, or blocked by policy. The system dialog will never
  /// appear again; only Settings can change it.
  deniedForever,

  /// Location services are off for the whole device. Nothing app-specific is
  /// wrong, and sending the user to *app* settings here is the classic bug —
  /// the switch they need is one level up.
  serviceDisabled,

  /// Permission granted, no fix. Underground car park, airplane mode, a cold
  /// GPS on a cheap phone. Retrying later usually works.
  unavailable,
}

typedef LocationResult = ({
  LocationOutcome outcome,
  double? latitude,
  double? longitude,
});

/// How long to wait for a fix before falling back to the last known position.
///
/// Ten seconds is long enough for a warm start and far too short for a cold
/// one, which is the intended trade: this runs inside a 60-second onboarding
/// flow, and a stale fix from this morning is worth more to a solar model than
/// a precise one that arrives after the user has given up.
const _fixTimeout = Duration(seconds: 10);

/// Ask for `whileInUse` location and try to get a coarse fix.
///
/// Never throws: every failure path is a [LocationOutcome].
Future<LocationResult> requestLocation(GeolocatorPlatform geo) async {
  try {
    return await _requestLocation(geo);
  } on Object {
    // A dead platform channel anywhere before the fix (the store sheet
    // dismissing under the system dialog, a channel error on a cheap phone)
    // is a failed fix, not a crash. `unavailable` offers a retry and no
    // settings jump, which is the honest answer when the OS never answered.
    return (
      outcome: LocationOutcome.unavailable,
      latitude: null,
      longitude: null,
    );
  }
}

Future<LocationResult> _requestLocation(GeolocatorPlatform geo) async {
  if (!await geo.isLocationServiceEnabled()) {
    return (
      outcome: LocationOutcome.serviceDisabled,
      latitude: null,
      longitude: null,
    );
  }

  var permission = await geo.checkPermission();
  if (permission == LocationPermission.denied) {
    // The only place the system dialog is triggered, and it happens after the
    // primer screen has explained why — never on launch.
    permission = await geo.requestPermission();
  }

  switch (permission) {
    case LocationPermission.denied:
    case LocationPermission.unableToDetermine:
      return (outcome: LocationOutcome.denied, latitude: null, longitude: null);
    case LocationPermission.deniedForever:
      return (
        outcome: LocationOutcome.deniedForever,
        latitude: null,
        longitude: null,
      );
    case LocationPermission.whileInUse:
    case LocationPermission.always:
      break;
  }

  // Ask the OS what accuracy it actually gave us. On iOS 14+ the user can
  // grant "Approximate"; on Android, granting only COARSE has the same effect.
  final precise =
      await geo.getLocationAccuracy() == LocationAccuracyStatus.precise;
  final outcome = precise
      ? LocationOutcome.granted
      : LocationOutcome.approximate;

  Position? position;
  try {
    position = await geo.getCurrentPosition(
      // Deliberately the *lowest* useful accuracy. Solar yield varies on the
      // scale of degrees of latitude; a 5 km fix is three decimal places more
      // than the model can use, and asking for `best` would spin the GPS for
      // seconds and burn battery to compute the same number.
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.low,
        timeLimit: _fixTimeout,
      ),
    );
  } on Object {
    // TimeoutException, PositionUpdateException, a platform channel error — a
    // failed fix is a failed fix, and none of them should reach the UI as a
    // crash during onboarding.
    position = await _lastKnown(geo);
  }

  if (position == null) {
    return (
      outcome: LocationOutcome.unavailable,
      latitude: null,
      longitude: null,
    );
  }
  return (
    outcome: outcome,
    latitude: position.latitude,
    longitude: position.longitude,
  );
}

/// A position, but only if we already have permission. Never prompts.
///
/// This is what the quick-log sheet calls. Logging a dump is a two-tap
/// interaction done one-handed in a moving vehicle; putting a system permission
/// dialog in front of it would be the fastest way to teach people not to log.
/// No permission, no fix, or a slow one — all of them mean the entry is saved
/// without coordinates, which is a fully supported state.
Future<({double? latitude, double? longitude})> silentPosition(
  GeolocatorPlatform geo, {
  Duration timeout = const Duration(seconds: 3),
}) async {
  const none = (latitude: null, longitude: null);
  try {
    final permission = await geo.checkPermission();
    if (permission != LocationPermission.whileInUse &&
        permission != LocationPermission.always) {
      return none;
    }
    if (!await geo.isLocationServiceEnabled()) return none;

    Position? position;
    try {
      position = await geo.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: timeout,
        ),
      );
    } on Object {
      // A three-second budget expires often in a moving vehicle. This morning's
      // fix is plenty for a log entry, and waiting longer is not.
      position = await _lastKnown(geo);
    }
    return position == null
        ? none
        : (latitude: position.latitude, longitude: position.longitude);
  } on Object {
    // A log entry must never fail because the GPS did.
    return none;
  }
}

Future<Position?> _lastKnown(GeolocatorPlatform geo) async {
  try {
    return await geo.getLastKnownPosition();
  } on Object {
    return null;
  }
}

/// Where the "fix this" button should send the user, or null when there is
/// nothing for them to fix.
///
/// Getting this wrong is the most common mistake in permission UI: app
/// settings cannot turn location services back on, and the device settings
/// screen has no per-app permission toggle.
Future<bool> Function(GeolocatorPlatform)? settingsFor(
  LocationOutcome outcome,
) => switch (outcome) {
  LocationOutcome.serviceDisabled => (geo) => geo.openLocationSettings(),
  LocationOutcome.deniedForever => (geo) => geo.openAppSettings(),
  _ => null,
};
