/// Ranking service points by what they actually cost you.
///
/// The obvious ranking is distance, and it is wrong. A dump station 3 km back
/// down the road you just drove costs you 6 km; one 5 km ahead on your route
/// costs you nothing you were not already going to drive. Van dwellers rank by
/// detour, so the app ranks by detour.
///
/// With no destination there is nothing to be "on the way to", and the detour
/// collapses to there-and-back — which is still not distance, it is twice
/// distance, and it still orders correctly against a point you would pass
/// anyway once a destination exists.
library;

import 'dart:math';

import 'service_filter.dart';

/// Mean Earth radius, km (IUGG). Haversine on a sphere is good to ~0.5 % at
/// these ranges, which is far inside the error on "40 min" anyway.
const _earthRadiusKm = 6371.0088;

double _rad(double deg) => deg * pi / 180;

/// Great-circle distance in kilometres.
double haversineKm(double lat1, double lon1, double lat2, double lon2) {
  final dLat = _rad(lat2 - lat1);
  final dLon = _rad(lon2 - lon1);
  final a =
      sin(dLat / 2) * sin(dLat / 2) +
      cos(_rad(lat1)) * cos(_rad(lat2)) * sin(dLon / 2) * sin(dLon / 2);
  return 2 * _earthRadiusKm * asin(min(1, sqrt(a)));
}

/// Initial great-circle bearing from one point to another, degrees clockwise
/// from north.
///
/// Here rather than in the app layer because it is the same spherical geometry
/// as [haversineKm] and splitting a coordinate system across two packages is
/// how a sign error survives review.
double bearingDeg(double lat1, double lon1, double lat2, double lon2) {
  final dLon = _rad(lon2 - lon1);
  final y = sin(dLon) * cos(_rad(lat2));
  final x =
      cos(_rad(lat1)) * sin(_rad(lat2)) -
      sin(_rad(lat1)) * cos(_rad(lat2)) * cos(dLon);
  return (atan2(y, x) * 180 / pi + 360) % 360;
}

/// The point [km] along [bearing] from ([lat], [lon]).
///
/// P13's "cached 200 km ahead": the app pre-fetches the weather for where the
/// van is *going*, and where it is going is the last leg extended. Spherical
/// rather than a flat-earth offset — 200 km of northing at 60°N is 3.6° of
/// longitude at the far end and 1.8° at the near, and the difference is more
/// than a forecast cell.
({double lat, double lon}) destination(
  double lat,
  double lon,
  double bearing,
  double km,
) {
  final d = km / _earthRadiusKm;
  final b = _rad(bearing);
  final phi1 = _rad(lat);
  final lambda1 = _rad(lon);

  final phi2 = asin(sin(phi1) * cos(d) + cos(phi1) * sin(d) * cos(b));
  final lambda2 =
      lambda1 +
      atan2(sin(b) * sin(d) * cos(phi1), cos(d) - sin(phi1) * sin(phi2));

  return (
    lat: phi2 * 180 / pi,
    // Normalise into −180..180 so a crossing of the antimeridian does not
    // produce a longitude no cache key will ever match.
    lon: (lambda2 * 180 / pi + 540) % 360 - 180,
  );
}

/// A candidate stop, narrowed to what the ranking and the filters need. Kept
/// free of drift so `vantera_domain` stays pure Dart.
class ServicePoint {
  const ServicePoint({
    required this.id,
    required this.name,
    required this.kind,
    required this.lat,
    required this.lon,
    this.services = const {},
    this.isFree = false,
    this.heightBarrierCm,
    this.lastConfirmedAt,
    this.confirmations = 0,
    this.blockedAt,
  });

  final String id;
  final String name;

  /// water | greyDump | blackDump | propane | electric — matches the
  /// `ServiceKind` enum in the data layer, as a string for the same reason
  /// `Resource.key` is a string.
  ///
  /// The *dominant* service, which is what colours the marker. What the stop
  /// actually offers is [services].
  final String kind;

  final double lat;
  final double lon;

  /// Every service offered. Empty means "only what [kind] says" — the shape a
  /// pre-P16 row has, and the shape a hand-built test fixture has.
  final Set<String> services;

  /// Free at the point of use.
  final bool isFree;

  /// Height limit in centimetres, or null for **unknown**. Never conflate the
  /// two: a filter that treats unknown as "fits" sends a 3 m van under a 2.1 m
  /// gantry, and one that treats it as "does not fit" hides most of Europe.
  final int? heightBarrierCm;

  /// When someone last stood here and said it worked, and how many did so in
  /// the trailing week.
  final DateTime? lastConfirmedAt;
  final int confirmations;

  /// Reported unusable. Shown, greyed, rather than hidden — the alternative is
  /// the user driving here again next month.
  final DateTime? blockedAt;

  /// Does this stop relieve [resourceKey]?
  ///
  /// Reads [services] when it has one and falls back to [kind]. A real aire
  /// offers water *and* a grey drain; ranking it only under its dominant kind
  /// is how the water filter loses half its results.
  bool serves(String resourceKey) => services.isEmpty
      ? servesResource(kind, resourceKey)
      : services.any((s) => servesResource(s, resourceKey));

  /// Does a van [heightCm] tall get in? Unknown barriers return true — see
  /// [heightBarrierCm] — and the UI says the barrier is unknown rather than
  /// implying it was checked.
  bool admits(int? heightCm) =>
      heightCm == null ||
      heightBarrierCm == null ||
      heightBarrierCm! >= heightCm;
}

/// A candidate with its cost worked out.
class RankedService {
  const RankedService({
    required this.point,
    required this.directKm,
    required this.detourKm,
    this.routedMinutes,
  });

  final ServicePoint point;

  /// Straight-line distance from the user. Shown, not ranked on.
  final double directKm;

  /// Extra kilometres this stop adds to the journey. The sort key when there is
  /// no routing engine to ask.
  final double detourKm;

  /// Added minutes from a real routing engine, or null when the ranking fell
  /// back to geometry.
  ///
  /// Nullable rather than defaulted because the difference is user-visible: a
  /// routed number is a promise about roads, an estimated one is a promise
  /// about crow flight, and the UI has to be able to say which it is showing.
  final int? routedMinutes;

  /// Whether [detourMinutes] came from roads rather than from geometry.
  bool get isRouted => routedMinutes != null;

  /// The detour cost in minutes. Deliberately a detour time, not a travel time:
  /// "40 min" must mean "this costs you 40 minutes", which is the only number
  /// worth putting on the home screen.
  ///
  /// [kmPerHour] is the fallback's assumed average and is ignored once routing
  /// has answered.
  int detourMinutes({double kmPerHour = 50}) =>
      routedMinutes ?? (detourKm / kmPerHour * 60).round();

  RankedService withRouting(int minutes) => RankedService(
    point: point,
    directKm: directKm,
    detourKm: detourKm,
    routedMinutes: minutes,
  );
}

/// Re-sort [ranked] on real routed minutes.
///
/// [minutesById] is what the routing engine answered, and it is allowed to be
/// partial: a stop the engine could not reach — an island, a private track,
/// a request that timed out half way down the list — keeps its geometric
/// estimate and is sorted after every routed stop rather than being dropped.
/// Silently dropping unreachable candidates would turn a routing hiccup into
/// "there is nothing near you", which is the worst possible lie here.
List<RankedService> reRankWithRouting(
  List<RankedService> ranked,
  Map<String, int> minutesById,
) {
  final out = [
    for (final r in ranked)
      if (minutesById[r.point.id] case final m?) r.withRouting(m) else r,
  ];
  out.sort((a, b) {
    // Routed first: an estimate cannot be compared with a measurement, and
    // interleaving them produces an order that is wrong in both units.
    if (a.isRouted != b.isRouted) return a.isRouted ? -1 : 1;
    final c = a.detourMinutes().compareTo(b.detourMinutes());
    if (c != 0) return c;
    return a.point.id.compareTo(b.point.id);
  });
  return out;
}

/// The resources a service point can actually relieve.
///
/// The home panel is filtered to the *binding* resource — offering a fresh
/// water tap to someone whose grey tank is what is stopping them is the exact
/// failure the filter exists to prevent.
const _kindsForResource = {
  'water': {'water'},
  'grey': {'greyDump', 'blackDump'},
  'propane': {'propane'},
  'power': {'electric'},
};

bool servesResource(String kind, String resourceKey) =>
    _kindsForResource[resourceKey]?.contains(kind) ?? false;

/// Rank [points] by detour cost from ([lat], [lon]).
///
/// [towardLat]/[towardLon] are where the user is heading. Null — the normal
/// case, because the app does not ask for a destination — makes every detour a
/// there-and-back, which preserves ordering by distance while keeping the
/// displayed cost honest.
///
/// [resourceKey] filters to points that relieve that resource. Null keeps all.
///
/// [filter] applies the user's own constraints — height, cost, freshness. It
/// runs before the geometry so a van that cannot fit under a barrier never pays
/// for the trigonometry.
List<RankedService> rankByDetour(
  List<ServicePoint> points, {
  required double lat,
  required double lon,
  double? towardLat,
  double? towardLon,
  String? resourceKey,
  ServiceFilter filter = const ServiceFilter(),
  double maxDetourKm = 120,
}) {
  final onward = towardLat != null && towardLon != null
      ? haversineKm(lat, lon, towardLat, towardLon)
      : null;

  final out = <RankedService>[];
  for (final p in points) {
    if (resourceKey != null && !p.serves(resourceKey)) continue;
    if (!filter.admits(p)) continue;

    final direct = haversineKm(lat, lon, p.lat, p.lon);
    final detour = onward == null
        // There and back.
        ? direct * 2
        // Via the stop, minus the leg you were driving anyway. Clamped at zero:
        // a point directly on the route costs nothing, never less than nothing.
        : max(
            0.0,
            direct + haversineKm(p.lat, p.lon, towardLat!, towardLon!) - onward,
          );

    if (detour > maxDetourKm) continue;
    out.add(RankedService(point: p, directKm: direct, detourKm: detour));
  }

  // Ties break on id so the same inputs always produce the same first row —
  // a "nearest dump" that reshuffles between frames is a bug report.
  out.sort((a, b) {
    final c = a.detourKm.compareTo(b.detourKm);
    return c != 0 ? c : a.point.id.compareTo(b.point.id);
  });
  return out;
}
