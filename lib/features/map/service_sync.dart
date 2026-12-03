/// The map's network half: fetch the area around the van, cache it, and let
/// the local table do the showing.
///
/// The local table stays the single read path — `nearbyServicesProvider` and
/// `rankedServicesProvider` are untouched, so filtering, ranking and the
/// Faraday-cage case behave exactly as before. This only fills the cache:
/// [ServiceRepo.onlineInBox] fetches the viewport and writes it, falling back
/// to the rows already on disk when the network fails. A screen that renders
/// from the stream therefore upgrades from "nothing cached" to the server's
/// answer without changing what it reads.
///
/// Same shape and same lifecycle hook as `WeatherSync`: start past onboarding,
/// refresh on resume, silence on every routine failure. The bbox travels as
/// `south/west/north/east` to our own Worker only — the approved service-query
/// path `tool/check_no_position_egress.dart` watches for, never as `lat/lon`.
library;

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../../app/data_providers.dart';
import '../../app/forecast_providers.dart' show freshestPosition;
import '../../app/providers.dart';
import '../../diagnostics/reporter.dart';
import '../../repo/service_api.dart';

class ServiceSync {
  ServiceSync(this._ref);

  final Ref _ref;

  AppLifecycleListener? _lifecycle;

  /// Guards against two refreshes overlapping — a resume landing on top of the
  /// startup refresh would otherwise fetch the same box twice.
  Future<List<ServicePoint>>? _inFlight;

  /// The viewport's fetch lives in its own class so neither half outgrows
  /// the size gate; the last-box memory lives there with it.
  late final viewportFill = ServiceViewportFill(_ref);

  /// Start refreshing on app foreground. Idempotent, and a no-op without a
  /// database. Same shape and the same lifecycle hook as `WeatherSync`,
  /// because it is the same moment: the app came to the front, so this is the
  /// cheapest chance to be online.
  void start() {
    _lifecycle ??= AppLifecycleListener(onResume: () => unawaited(refresh()));
    unawaited(refresh());
  }

  void dispose() {
    _lifecycle?.dispose();
    _lifecycle = null;
  }

  /// The area's points: the server's answer when reachable, what is already
  /// cached when not. Returns what the map shows, so a test can assert the
  /// network was actually hit rather than trusting a mock.
  ///
  /// [force] skips the freshness check — what the map's retry passes, and the
  /// only way to make a request when the area is already cached.
  Future<List<ServicePoint>> refresh({bool force = false}) {
    return _inFlight ??= _refresh(
      force: force,
    ).whenComplete(() => _inFlight = null);
  }

  Future<List<ServicePoint>> _refresh({required bool force}) async {
    final db = _ref.read(maybeAppDbProvider);
    if (db == null) return const [];

    // One-shot resolution, not the provider's `.future`: a foreground refresh
    // must not answer from the onboarding seed while the motion table's first
    // read is still in flight, and it must not wait on a stream either. Same
    // picker [currentLocationProvider] uses.
    final van = _ref.read(vanStateProvider);
    final ({double lat, double lon})? seed = van.hasLocation
        ? (lat: van.latitude!, lon: van.longitude!)
        : null;
    final at = freshestPosition(
      await _ref.read(motionRepoProvider).recentAnchors(),
      seed,
    );
    // No position means there is no area to ask about. The app is fully
    // functional here and this is not a failure — see the location primer's
    // promise.
    if (at == null) return const [];

    final box = _boxAround(at.lat, at.lon);
    final repo = _ref.read(serviceRepoProvider);
    if (!force) {
      // Fresh enough: one indexed row proves the area was fetched before, and
      // re-asking on every foreground would spend a request per glance. The
      // server edge-caches the answer for a minute anyway, so this check is
      // about not asking at all rather than about saving the server work.
      final cached = await repo.inBox(
        minLat: box.minLat,
        minLon: box.minLon,
        maxLat: box.maxLat,
        maxLon: box.maxLon,
        limit: 1,
      );
      if (cached.isNotEmpty) {
        return repo.inBox(
          minLat: box.minLat,
          minLon: box.minLon,
          maxLat: box.maxLat,
          maxLon: box.maxLon,
        );
      }
    }

    try {
      final served = await repo.onlineInBoxWithStale(
        minLat: box.minLat,
        minLon: box.minLon,
        maxLat: box.maxLat,
        maxLon: box.maxLon,
      );
      if (served.stale) {
        // Offline cache, not the server: worth one breadcrumb with its age
        // so the support bundle can tell "no signal" from "stale for weeks".
        Reporter.instance.leaveBreadcrumb(
          'service: stale cache (${served.points.length} stops)',
        );
      }
      return served.points;
    } on ServiceBboxTooLarge catch (e, s) {
      // Cannot happen: [_boxAround] caps the span under the server's limit.
      // Reported rather than swallowed, because reaching here means the cap
      // above is wrong and every refresh is silently local-only.
      Reporter.instance.report(e, stack: s);
      return repo.inBox(
        minLat: box.minLat,
        minLon: box.minLon,
        maxLat: box.maxLat,
        maxLon: box.maxLon,
      );
    }
  }

  /// The visible viewport's fetch — same cache-filler as [refresh], but for
  /// the box the camera is showing rather than the box around the van. The
  /// map tab calls this from `onCameraIdle`; see [ServiceViewportFill].
  Future<List<ServicePoint>> refreshBox({
    required double minLat,
    required double minLon,
    required double maxLat,
    required double maxLon,
    bool force = false,
  }) => viewportFill.refreshBox(
    minLat: minLat,
    minLon: minLon,
    maxLat: maxLat,
    maxLon: maxLon,
    force: force,
  );
}

/// The viewport half of the map's network: fetch what the camera shows into
/// the local table and let the stream do the showing.
///
/// Split from [ServiceSync] — same guards, different trigger — so neither
/// half outgrows the size gate. Owns its own in-flight guard and last-box
/// memory: a resume-refresh and a camera-idle fetch may overlap, and the
/// freshness probe bounds the repeat.
class ServiceViewportFill {
  ServiceViewportFill(this._ref);

  final Ref _ref;

  Future<List<ServicePoint>>? _inFlight;

  /// The last box served. Tiny pans must not cost a request each — the
  /// freshness probe below would catch them anyway, but this skips even
  /// that probe.
  ({double minLat, double minLon, double maxLat, double maxLon})? _lastBox;

  /// The visible viewport's points: the server's answer when reachable and
  /// askable, what is already cached when not.
  ///
  /// Oversized viewports (zoomed-out past the server's 3° scrape limit) are
  /// served from the local table with no request — asking anyway costs a
  /// 400 that teaches nothing. [force] skips both skips, like [ServiceSync].
  Future<List<ServicePoint>> refreshBox({
    required double minLat,
    required double minLon,
    required double maxLat,
    required double maxLon,
    bool force = false,
  }) {
    return _inFlight ??= _refreshBox(
      minLat: minLat,
      minLon: minLon,
      maxLat: maxLat,
      maxLon: maxLon,
      force: force,
    ).whenComplete(() => _inFlight = null);
  }

  Future<List<ServicePoint>> _refreshBox({
    required double minLat,
    required double minLon,
    required double maxLat,
    required double maxLon,
    required bool force,
  }) async {
    final db = _ref.read(maybeAppDbProvider);
    if (db == null) return const [];
    final repo = _ref.read(serviceRepoProvider);

    Future<List<ServicePoint>> local() => repo.inBox(
      minLat: minLat,
      minLon: minLon,
      maxLat: maxLat,
      maxLon: maxLon,
    );

    // A zoomed-out viewport is not an error, just not askable. Serve local.
    if (maxLat - minLat > ServiceApi.maxSpanDeg ||
        maxLon - minLon > ServiceApi.maxSpanDeg) {
      return local();
    }

    if (!force && _sameArea(_lastBox, minLat, minLon, maxLat, maxLon)) {
      return local();
    }

    if (!force) {
      // Same freshness skip as [ServiceSync]: one indexed row proves the
      // area was fetched before.
      final cached = await repo.inBox(
        minLat: minLat,
        minLon: minLon,
        maxLat: maxLat,
        maxLon: maxLon,
        limit: 1,
      );
      if (cached.isNotEmpty) {
        _lastBox = (
          minLat: minLat,
          minLon: minLon,
          maxLat: maxLat,
          maxLon: maxLon,
        );
        return local();
      }
    }

    try {
      final served = await repo.onlineInBoxWithStale(
        minLat: minLat,
        minLon: minLon,
        maxLat: maxLat,
        maxLon: maxLon,
      );
      if (served.stale) {
        Reporter.instance.leaveBreadcrumb(
          'service: stale viewport cache (${served.points.length} stops)',
        );
      }
      _lastBox = (
        minLat: minLat,
        minLon: minLon,
        maxLat: maxLat,
        maxLon: maxLon,
      );
      return served.points;
    } on ServiceBboxTooLarge {
      // Pre-guarded above; reaching here means the cap drifted from the
      // server's. Serve local rather than fail the map.
      return local();
    }
  }
}

/// A move worth re-asking about, in degrees (~5 km latitude). Conservative
/// at high latitudes where a longitude degree is shorter — fewer requests,
/// never more.
const _moveDeg = 0.05;

/// True when [last] covers essentially the same area: centre moved less
/// than [_moveDeg] on both axes. Span changes are ignored — a zoom step
/// over cached ground is still cached ground, and the freshness probe is
/// the backstop when it is not.
bool _sameArea(
  ({double minLat, double minLon, double maxLat, double maxLon})? last,
  double minLat,
  double minLon,
  double maxLat,
  double maxLon,
) {
  if (last == null) return false;
  final lastLat = (last.minLat + last.maxLat) / 2;
  final lastLon = (last.minLon + last.maxLon) / 2;
  final lat = (minLat + maxLat) / 2;
  final lon = (minLon + maxLon) / 2;
  return (lat - lastLat).abs() < _moveDeg && (lon - lastLon).abs() < _moveDeg;
}

/// The viewport to ask about: roughly 55 km a side around the van, a day's
/// driving rather than a country — the same area [downloadBox] covers.
///
/// Capped two ways the download box is not, because this one is a server
/// query: the span stays under the server's 3° scrape limit at every latitude
/// (past ~67° the cosine would otherwise widen it past that), and the edges
/// are clipped to valid ranges rather than wrapping.
({double minLat, double minLon, double maxLat, double maxLon}) _boxAround(
  double lat,
  double lon,
) {
  const half = 0.5;
  // Longitude degrees shrink with latitude; without the cosine the box is half
  // as wide at 60°N as at the equator. Capped so the span never exceeds the
  // server's limit no matter how far north the van goes.
  final lonHalf = math.min(
    half / math.cos(lat * math.pi / 180).clamp(0.2, 1.0),
    1.4,
  );
  return (
    minLat: math.max(lat - half, -90),
    minLon: math.max(lon - lonHalf, -180),
    maxLat: math.min(lat + half, 90),
    maxLon: math.min(lon + lonHalf, 180),
  );
}

final serviceSyncProvider = Provider<ServiceSync>((ref) {
  final sync = ServiceSync(ref);
  ref.onDispose(sync.dispose);
  return sync;
});
