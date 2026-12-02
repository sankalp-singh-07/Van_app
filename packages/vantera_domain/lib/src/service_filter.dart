/// The user's own constraints on which stops are worth showing.
///
/// One value object rather than six optional arguments threaded through the
/// ranking, the map source, the list and the plan: the filter is UI state that
/// several screens read, and the moment it is arguments, two of those screens
/// disagree about the defaults.
///
/// Every default here is permissive. A filter is something the user chose;
/// a filter that hides results nobody asked to hide reads as missing data.
library;

import 'dart:math';

import 'service_finder.dart';

/// A route the user is on, as the points it passes through.
///
/// Two points — where you are and where you are going — is the normal case and
/// makes the corridor a single great-circle band. More points come from a
/// downloaded region built around a real route.
class RouteCorridor {
  const RouteCorridor(this.points, {this.widthKm = 15});

  /// In order. Fewer than two points is a corridor with no direction, which
  /// [contains] reports as "everything is on it" rather than "nothing is".
  final List<({double lat, double lon})> points;

  /// How far off the line still counts as "on route". 15 km is roughly the
  /// distance at which a detour stops feeling like part of the drive.
  final double widthKm;

  bool contains(double lat, double lon) =>
      points.length < 2 || distanceKm(lat, lon) <= widthKm;

  /// Shortest distance from ([lat], [lon]) to the corridor's centre line.
  double distanceKm(double lat, double lon) {
    if (points.isEmpty) return 0;
    if (points.length == 1) {
      return haversineKm(lat, lon, points.first.lat, points.first.lon);
    }
    var best = double.infinity;
    for (var i = 0; i < points.length - 1; i++) {
      final d = _toSegmentKm(lat, lon, points[i], points[i + 1]);
      if (d < best) best = d;
    }
    return best;
  }
}

/// Distance from a point to a great-circle *segment*.
///
/// Cross-track distance alone is the distance to the infinite great circle,
/// which is wrong past either end of the segment — a stop 300 km beyond your
/// destination sits almost exactly on the extended line and would score as "on
/// route". Clamping on along-track distance is what makes it a segment.
double _toSegmentKm(
  double lat,
  double lon,
  ({double lat, double lon}) a,
  ({double lat, double lon}) b,
) {
  const r = 6371.0088;
  final d13 = haversineKm(a.lat, a.lon, lat, lon);
  final segment = haversineKm(a.lat, a.lon, b.lat, b.lon);
  if (segment == 0) return d13;

  final t13 = bearingDeg(a.lat, a.lon, lat, lon) * pi / 180;
  final t12 = bearingDeg(a.lat, a.lon, b.lat, b.lon) * pi / 180;

  final dTheta = t13 - t12;
  final crossTrack = asin(sin(d13 / r) * sin(dTheta)) * r;

  // `acos` returns 0..π, so the along-track *magnitude* carries no sign — the
  // sign has to come from the bearing difference. Without this, a stop behind
  // the start projects onto the segment as if it were ahead of it, and a point
  // 100 km back up the road reads as "on route".
  if (cos(dTheta) < 0) return d13;

  final alongTrack =
      acos((cos(d13 / r) / cos(crossTrack / r)).clamp(-1.0, 1.0)) * r;
  if (alongTrack > segment) return haversineKm(b.lat, b.lon, lat, lon);
  return crossTrack.abs();
}

/// What the user is willing to consider.
class ServiceFilter {
  const ServiceFilter({
    this.services = const {},
    this.freeOnly = false,
    this.vanHeightCm,
    this.hideBlocked = false,
    this.staleAfter,
    this.corridor,
    this.now,
  });

  /// Required services, as `ServiceKind` names. A point must offer **all** of
  /// them — the useful query is "water *and* a grey drain in one stop", not
  /// "either", because either is what you get by not filtering.
  final Set<String> services;

  final bool freeOnly;

  /// The van's height. Points with a lower known barrier are dropped; points
  /// with an unknown barrier are kept and flagged in the UI. See
  /// [ServicePoint.heightBarrierCm].
  final int? vanHeightCm;

  /// Drop points reported blocked. Off by default: "reported blocked 3 days
  /// ago" is information, and hiding it means the user drives there again.
  final bool hideBlocked;

  /// Drop points not confirmed within this window. Null keeps everything —
  /// most of the world's aires have never been confirmed by anyone, and a
  /// freshness filter on by default would empty the map outside the launch
  /// markets.
  final Duration? staleAfter;

  /// Keep only points near the route. Null keeps all.
  final RouteCorridor? corridor;

  /// Injected clock, so [staleAfter] is testable.
  final DateTime? now;

  bool get isEmpty =>
      services.isEmpty &&
      !freeOnly &&
      vanHeightCm == null &&
      !hideBlocked &&
      staleAfter == null &&
      corridor == null;

  bool admits(ServicePoint p) {
    if (freeOnly && !p.isFree) return false;
    if (!p.admits(vanHeightCm)) return false;
    if (hideBlocked && p.blockedAt != null) return false;
    if (services.isNotEmpty && !services.every(_offers(p))) return false;
    if (corridor != null && !corridor!.contains(p.lat, p.lon)) return false;

    if (staleAfter case final window?) {
      final at = p.lastConfirmedAt;
      // Never confirmed fails a freshness filter. That is the filter working:
      // the user asked for stops somebody has stood at.
      if (at == null) return false;
      if ((now ?? DateTime.now()).difference(at) > window) return false;
    }
    return true;
  }

  bool Function(String) _offers(ServicePoint p) =>
      (s) => p.services.isEmpty ? p.kind == s : p.services.contains(s);

  ServiceFilter copyWith({
    Set<String>? services,
    bool? freeOnly,
    int? vanHeightCm,
    bool? hideBlocked,
    Duration? staleAfter,
    RouteCorridor? corridor,
    bool clearHeight = false,
    bool clearStale = false,
    bool clearCorridor = false,
  }) => ServiceFilter(
    services: services ?? this.services,
    freeOnly: freeOnly ?? this.freeOnly,
    vanHeightCm: clearHeight ? null : (vanHeightCm ?? this.vanHeightCm),
    hideBlocked: hideBlocked ?? this.hideBlocked,
    staleAfter: clearStale ? null : (staleAfter ?? this.staleAfter),
    corridor: clearCorridor ? null : (corridor ?? this.corridor),
    now: now,
  );
}
