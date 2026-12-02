/// The only thing in the app that fetches weather.
///
/// Two rules, and the file is mostly them:
///
///  * **A fresh cache costs nothing.** [refresh] counts live days for the cell
///    the van is in and returns without touching the network when the horizon
///    is covered. That is P13's "zero forecast API calls on a screen that has
///    fresh cache", and `test/forecast_test.dart` asserts it with a counting
///    fake rather than trusting this comment.
///  * **Failure is silence.** No connectivity, a captive portal, a provider
///    outage, a response we cannot parse — every one of them leaves the cache
///    exactly as it was and tells the user nothing. The ladder already renders
///    a correct, labelled screen from what is on disk; a red banner about an
///    endpoint would be noise on top of a working app.
///
/// The predictive half is the design's "cached 200 km ahead": the last leg the
/// van drove, extended, is where it is probably going, and that cell is fetched
/// too while there is connectivity to fetch it with.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../../app/data_providers.dart';
import '../../app/forecast_providers.dart';
import '../../app/providers.dart';
import '../../data/geohash.dart';
import '../../data/weather_api.dart';
import '../../diagnostics/reporter.dart';

class WeatherSync {
  WeatherSync(this._ref, {this.parameters = kForecastCacheParameters});

  final Ref _ref;
  final ForecastCacheParameters parameters;

  AppLifecycleListener? _lifecycle;

  /// Guards against two refreshes overlapping — a foreground event landing on
  /// top of a pull-to-refresh would otherwise fetch the same cell twice.
  Future<void>? _inFlight;

  /// Start refreshing on app foreground. Idempotent, and a no-op without a
  /// database. Same shape and the same lifecycle hook as `MotionSampler`,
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

  /// Bring the cache up to date, if it is not already.
  ///
  /// [force] skips the freshness check — what pull-to-refresh passes, and the
  /// only way to make a request when the cache is covered.
  Future<void> refresh({bool force = false}) {
    return _inFlight ??= _refresh(force: force).whenComplete(() {
      _inFlight = null;
    });
  }

  Future<void> _refresh({required bool force}) async {
    final db = _ref.read(maybeAppDbProvider);
    if (db == null) return;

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
    // No position means the prior rung, and there is nothing to ask about. The
    // app is fully functional here and this is not a failure — see the
    // location primer's promise.
    if (at == null) return;

    await _cache(at.lat, at.lon, force: force);

    // Predictive prefetch, bounded to exactly one cell: the route ahead, not
    // a radius. More than one cell per refresh is how a parked van spends a
    // request per foreground for weather it will never drive into; the region
    // download's own warm-up (capped at `maxRegionForecastCells`) covers
    // planned trips instead.
    final ahead = await _aheadOfRoute();
    if (ahead != null) {
      await _cache(ahead.lat, ahead.lon, force: false, prefetch: true);
    } else {
      Reporter.instance.leaveBreadcrumb('weather: no prefetch heading');
    }
  }

  /// Fetch and store one cell, unless it is already covered.
  ///
  /// The coordinate is rounded to ~1 km by [coarsen] *before* it is handed to
  /// the provider. This is the one place in the app that has to tell a third
  /// party roughly where the van is, and "roughly" is doing load-bearing work:
  /// a 1 km cell names a valley, not a parking spot, and it is finer than both
  /// the cache cell and the weather model's own grid, so nothing is given up
  /// for it. `OpenMeteo.url` rounds again as a floor.
  Future<void> _cache(
    double rawLat,
    double rawLon, {
    required bool force,
    bool prefetch = false,
  }) async {
    final lat = coarsen(rawLat);
    final lon = coarsen(rawLon);
    final repo = _ref.read(forecastRepoProvider);
    final cell = forecastCell(lat, lon);

    // The freshness probe: a covered horizon costs no request. Logged, not
    // silent — without the breadcrumb there is no way to tell "cache was
    // fresh" from "sync never ran" in the support bundle.
    final fresh = await repo.freshDays(cell);
    if (!force && fresh >= parameters.horizonDays) {
      Reporter.instance.leaveBreadcrumb(
        'weather: ${prefetch ? 'prefetch ' : ''}$cell fresh '
        '($fresh/${parameters.horizonDays} live days)',
      );
      return;
    }

    try {
      final days = await _ref
          .read(weatherApiProvider)
          .fetchDays(lat: lat, lon: lon, days: parameters.horizonDays);
      await repo.save(cell, days);
    } on WeatherUnavailable {
      // The provider said something we cannot use. Keep what we have —
      // unless this is a forced refresh, whose caller (pull-to-refresh)
      // toasts `forecastRefreshFailed` on a throw.
      if (force) rethrow;
    } on SocketException {
      // Offline, which is the normal state this app is designed around.
      if (force) rethrow;
    } on TimeoutException {
      // A captive portal that accepts the connection and answers nothing.
      if (force) rethrow;
    } on Object catch (e, s) {
      // Everything else — an HTTP error body, a malformed payload, a full
      // disk during the write. The file's contract is "failure is silence",
      // and these used to escape it: both pull-to-refresh call sites let the
      // throw reach the RefreshIndicator. Reported rather than swallowed
      // blind, because unlike the three above these are not normal operation.
      Reporter.instance.report(e, stack: s);
      if (force) rethrow;
    }
  }

  /// Where the van is heading, [ForecastCacheParameters.prefetchAheadKm] along
  /// the last leg it drove — or null when there is no leg to extend.
  ///
  /// Null is the common case and the correct one: a van that has been parked
  /// for a week has no heading, and pre-caching a cell it is not going to would
  /// spend a request to fill the disk with somewhere else's weather.
  Future<({double lat, double lon})?> _aheadOfRoute() async {
    final anchors = await _ref.read(motionRepoProvider).recentAnchors(limit: 2);
    if (anchors.length < 2) return null;

    final to = anchors.first;
    final from = anchors[1];
    // Two anchors in the same 1 km cell are a van that did not move; a bearing
    // off them would be rounding noise pointed at a random compass point.
    if (haversineKm(from.lat, from.lon, to.lat, to.lon) < 5) return null;

    return destination(
      to.lat,
      to.lon,
      bearingDeg(from.lat, from.lon, to.lat, to.lon),
      parameters.prefetchAheadKm,
    );
  }
}

final weatherSyncProvider = Provider<WeatherSync>((ref) {
  final sync = WeatherSync(ref);
  ref.onDispose(sync.dispose);
  return sync;
});
