/// Hand the user off to the navigation app they already use.
///
/// Deliberately a handoff and not turn-by-turn. Nobody wants a fifth navigation
/// app, everybody already has a favourite, and building one would be the single
/// largest thing in this codebase for a feature that is already solved on every
/// phone.
///
/// The order below is the order the platform prefers, not a ranking:
/// `geo:` and `maps:` are the OS-level intents that let *the user's* default
/// win, and the named URLs are only tried when nothing claimed the intent.
library;

import 'dart:io';

import 'package:url_launcher/url_launcher.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Open directions to [point] in whatever the user navigates with.
///
/// Returns false if nothing on the device would take it, which the caller shows
/// as a copyable coordinate rather than as an error — a coordinate the user can
/// paste is a working fallback, and a "could not open maps" toast is not.
Future<bool> openDirections(
  ServicePoint point, {
  Future<bool> Function(Uri, {LaunchMode mode})? launch,
}) async {
  final go =
      launch ??
      (u, {mode = LaunchMode.platformDefault}) => launchUrl(u, mode: mode);

  for (final uri in directionUris(point)) {
    // `canLaunchUrl` is not consulted first: on Android it needs a package
    // visibility declaration for every scheme and answers "no" for schemes that
    // would in fact have opened. Trying and catching is the honest test.
    try {
      if (await go(uri, mode: LaunchMode.externalApplication)) return true;
    } on Object {
      // Next candidate.
    }
  }
  return false;
}

/// The candidate URIs, in order. Separated from the launching so it can be
/// asserted without a platform.
List<Uri> directionUris(ServicePoint point) {
  // Six decimals, ~10 cm: more than enough to find a dump station, and the
  // same precision the bundle stores.
  final lat = point.lat.toStringAsFixed(6);
  final lon = point.lon.toStringAsFixed(6);
  final label = Uri.encodeComponent(point.name);

  return [
    if (Platform.isAndroid)
      // The Android intent. `q=` with a label makes the destination show the
      // stop's name rather than a bare pin, and every navigation app on the
      // platform registers for it.
      Uri.parse('geo:$lat,$lon?q=$lat,$lon($label)'),
    if (Platform.isIOS) ...[
      // Apple Maps' scheme, then Google Maps' — in that order because the
      // former is guaranteed present.
      Uri.parse('maps://?daddr=$lat,$lon&dirflg=d'),
      Uri.parse('comgooglemaps://?daddr=$lat,$lon&directionsmode=driving'),
    ],
    // The universal fallback: a URL, which will open in a browser if nothing
    // else claims it. Never the first choice — it takes the user out of their
    // navigation app and into a web page.
    Uri.parse(
      'https://www.openstreetmap.org/directions?engine=fossgis_osrm_car'
      '&route=;$lat,$lon',
    ),
  ];
}

/// What to show when nothing would take the handoff. A coordinate the user can
/// copy is a working answer; a failure toast is not.
String coordinateFor(ServicePoint point) =>
    '${point.lat.toStringAsFixed(5)}, ${point.lon.toStringAsFixed(5)}';
// x
