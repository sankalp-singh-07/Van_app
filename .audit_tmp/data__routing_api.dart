/// Real routed detour times, and the honest absence of them.
///
/// P16 ranks on **added minutes on roads**, not on crow flight. That number
/// comes from a routing engine, and a routing engine needs a network — which is
/// exactly what a van dweller does not have when they most need this screen.
///
/// So there are two answers, and the app says which one it is showing:
///
///  * **Routed.** One request, one matrix, real driving durations.
///  * **Estimated.** No network, or the engine did not answer in time. The
///    geometry in `rankByDetour` stands, the UI marks the number as an
///    estimate, and nothing pretends otherwise. See ADR 0014.
///
/// There is no HTTP package here for the same reason `weather_api.dart` has
/// none: this makes one GET and parses one JSON object. [RouteFetch] is the
/// seam; nothing in the test suite reaches the network.
library;

import 'dart:convert';
import 'dart:io';

import 'package:vantera_domain/vantera_domain.dart';

typedef RouteFetch = Future<String> Function(Uri url);

/// The engine had nothing for us. Not an error the user sees — it demotes the
/// ranking to its estimate and that is the whole recovery.
class RoutingUnavailable implements Exception {
  const RoutingUnavailable(this.reason);
  final String reason;
  @override
  String toString() => 'RoutingUnavailable: $reason';
}

/// OSRM's public demo server routes cars and is explicitly not for production
/// use. It is the development default; the launch configuration points at a
/// self-hosted instance. Recorded here rather than in a config file because the
/// choice has a licence and a cost attached — see ADR 0014.
const _defaultHost = 'router.project-osrm.org';

class Osrm {
  const Osrm({this.fetch = _get, this.host = _defaultHost});

  final RouteFetch fetch;
  final String host;

  /// The most candidates worth routing in one request.
  ///
  /// The table service is O(n²) in the engine, and the user is choosing between
  /// the top handful whatever the list length. Pre-ranking by geometry and
  /// routing only the leaders is what keeps this one small request instead of
  /// one enormous one.
  static const maxCandidates = 24;

  /// Added minutes for each of [candidates], keyed by point id.
  ///
  /// [towardLat]/[towardLon] is where the user is heading. Without it there is
  /// nothing to be "on the way to" and the detour is there-and-back — the same
  /// definition `rankByDetour` uses, so the two numbers stay comparable.
  ///
  /// Partial results are normal and supported: a candidate the engine cannot
  /// reach is simply absent from the map, and [reRankWithRouting] keeps it with
  /// its estimate rather than dropping it.
  Future<Map<String, int>> addedMinutes(
    List<RankedService> candidates, {
    required double lat,
    required double lon,
    double? towardLat,
    double? towardLon,
  }) async {
    final take = candidates.take(maxCandidates).toList();
    if (take.isEmpty) return const {};

    // Coordinate order: origin, then each candidate, then the destination if
    // there is one. The indices below depend on this and nothing else does.
    final coords = <String>[
      _coord(lon, lat),
      for (final c in take) _coord(c.point.lon, c.point.lat),
      if (towardLat != null && towardLon != null) _coord(towardLon, towardLat),
    ];
    final destinationIndex = towardLat != null && towardLon != null
        ? coords.length - 1
        : null;

    final body = await fetch(_url(coords, destinationIndex));

    final Map<String, Object?> json;
    try {
      json = jsonDecode(body) as Map<String, Object?>;
    } on Object catch (e) {
      throw RoutingUnavailable('unreadable response: $e');
    }
    if (json['code'] != 'Ok') {
      throw RoutingUnavailable('engine said ${json['code']}');
    }

    final durations = (json['durations'] as List?)?.cast<List<Object?>?>();
    if (durations == null || durations.isEmpty) {
      throw const RoutingUnavailable('no duration matrix');
    }

    // Row 0 is "from the origin to everything".
    final fromOrigin = durations.first?.cast<num?>();
    if (fromOrigin == null) throw const RoutingUnavailable('empty matrix');

    // With a destination, the leg you were driving anyway is origin →
    // destination, and it is the baseline every detour is measured against.
    final baseline = destinationIndex == null
        ? null
        : (fromOrigin.length > destinationIndex
              ? fromOrigin[destinationIndex]?.toDouble()
              : null);

    final out = <String, int>{};
    for (var i = 0; i < take.length; i++) {
      final toStop = i + 1 < fromOrigin.length
          ? fromOrigin[i + 1]?.toDouble()
          : null;
      if (toStop == null) continue;

      double addedSeconds;
      if (baseline == null || destinationIndex == null) {
        // There and back, matching the geometric fallback's definition.
        addedSeconds = toStop * 2;
      } else {
        final onward = i + 1 < durations.length
            ? (durations[i + 1]?.cast<num?>())
            : null;
        final stopToDestination =
            onward != null && onward.length > destinationIndex
            ? onward[destinationIndex]?.toDouble()
            : null;
        if (stopToDestination == null) continue;
        // Clamped at zero: a stop directly on the route costs nothing, never
        // less than nothing.
        addedSeconds = (toStop + stopToDestination - baseline).clamp(
          0.0,
          double.infinity,
        );
      }
      out[take[i].point.id] = (addedSeconds / 60).round();
    }
    return out;
  }

  Uri _url(List<String> coords, int? destinationIndex) =>
      Uri.https(host, '/table/v1/driving/${coords.join(';')}', {
        // Only the rows we read. Asking for the full n² matrix when we use two
        // rows of it is the difference between a request that completes on a
        // 3G tether and one that does not.
        'sources': destinationIndex == null
            ? '0'
            : [0, for (var i = 1; i < destinationIndex; i++) i].join(';'),
        'annotations': 'duration',
      });

  /// OSRM takes `lon,lat` — the opposite order to everything else in this
  /// codebase, and the single most common way to get a routing request
  /// silently, plausibly wrong.
  static String _coord(double lon, double lat) =>
      '${lon.toStringAsFixed(5)},${lat.toStringAsFixed(5)}';
}

/// One GET, with a timeout short enough that a captive portal cannot hold the
/// map's ranking open. The ranking already has an answer; this is only ever an
/// improvement on it, so it is never worth waiting long for.
Future<String> _get(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final request = await client.getUrl(url);
    final response = await request.close().timeout(const Duration(seconds: 8));
    if (response.statusCode != HttpStatus.ok) {
      throw RoutingUnavailable('HTTP ${response.statusCode}');
    }
    return response.transform(utf8.decoder).join();
  } finally {
    client.close(force: true);
  }
}
// x
