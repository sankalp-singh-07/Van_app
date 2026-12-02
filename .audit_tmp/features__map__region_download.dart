/// Downloading a region: tiles, points and forecast, as one thing the user
/// asked for and one thing they can cancel.
///
/// P15 requires the three to arrive **together**. A region whose tiles came down
/// but whose service points did not is a beautiful empty map, and it is worse
/// than no download at all because the user believes they are covered. So the
/// row is written first, progress is reported across all three, and the region
/// is only marked complete when every part has landed.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
// Prefixed: MapLibre exports `Error` and `Success`, and an unprefixed `Error`
// collides with `dart:core`'s in a file that also catches one.
import 'package:maplibre_gl/maplibre_gl.dart' as ml;
import 'package:vantera_domain/vantera_domain.dart';

import '../../app/data_providers.dart';
import '../../repo/map_region_repo.dart';
import 'bundle_source.dart';
import 'map_style.dart';

/// Where a download has got to. One value, so the UI has one thing to render.
class RegionProgress {
  const RegionProgress({
    required this.stage,
    required this.fraction,
    this.bytes = 0,
    this.stops,
    this.error,
  });

  final RegionStage stage;

  /// 0..1 across the whole job, not per stage — a bar that resets to zero
  /// twice is a bar that reads as a failure.
  final double fraction;

  final int bytes;

  /// Stops actually written, known once the points stage has run. This is what
  /// the completion copy quotes — the sheet used to quote the *pre-download*
  /// local count, which read "0 stops" after every first download.
  final int? stops;

  final String? error;

  bool get isDone => stage == RegionStage.done;
  bool get isFailed => error != null;
}

enum RegionStage { tiles, points, forecast, done }

/// Runs one region download.
///
/// Deliberately not a background service. P15 downloads happen with the screen
/// on and the user watching, because they are large, they are the user's data
/// allowance, and a silent 400 MB download is a support ticket. If that changes,
/// it changes in an ADR first.
class RegionDownloader {
  RegionDownloader({
    required this.regions,
    required this.points,
    this.tileFraction = 0.85,
  });

  final MapRegionRepo regions;
  final ServiceBundleSource points;

  /// How much of the progress bar the tiles own. They are the overwhelming
  /// majority of the bytes, so they are the overwhelming majority of the bar —
  /// a bar that spends 90 % of its time in the last 10 % is lying.
  final double tileFraction;

  /// Download [box] as [name]. Yields progress until done or failed.
  Stream<RegionProgress> download({
    required String name,
    required BBox box,
    int minZoom = MapRegionRepo.defaultMinZoom,
    int maxZoom = MapRegionRepo.defaultMaxZoom,
  }) async* {
    final pointCount = await points.countIn(box);
    final estimate = regions.estimate(
      box,
      pointCount: pointCount,
      minZoom: minZoom,
      maxZoom: maxZoom,
    );

    // The row goes in before a single byte does. A row with a null
    // `downloadedAt` is a download that was interrupted — visible on the
    // storage screen, and deletable. Writing it on success instead leaks every
    // cancelled download into space nobody can account for.
    final id = await regions.begin(
      name: name,
      box: box,
      estimatedBytes: estimate.total,
      pointCount: pointCount,
    );

    var tileBytes = 0;
    var fraction = 0.0;
    int? tileRegionId;
    try {
      if (hasTiles) {
        await for (final p in _tiles(
          box,
          name: name,
          minZoom: minZoom,
          maxZoom: maxZoom,
        )) {
          tileBytes = p.bytes;
          tileRegionId ??= p.regionId;
          fraction = p.fraction * tileFraction;
          yield RegionProgress(
            stage: RegionStage.tiles,
            fraction: fraction,
            bytes: tileBytes,
          );
        }
      } else {
        // No tile source configured for this build. The points and forecast
        // are still worth having — the ranked list works without a map — so
        // the download continues rather than failing.
        fraction = tileFraction;
        yield RegionProgress(stage: RegionStage.tiles, fraction: fraction);
      }

      fraction = tileFraction + (1 - tileFraction) * 0.5;
      yield RegionProgress(
        stage: RegionStage.points,
        fraction: fraction,
        bytes: tileBytes,
      );
      final written = await points.loadInto(box);

      fraction = tileFraction + (1 - tileFraction) * 0.9;
      yield RegionProgress(
        stage: RegionStage.forecast,
        fraction: fraction,
        bytes: tileBytes,
        stops: written,
      );
      await points.warmForecast(box);

      final actualBytes =
          tileBytes + pointBytes(written) + estimate.forecastBytes;
      await regions.complete(
        id,
        actualBytes: actualBytes,
        pointCount: written,
        tileRegionId: tileRegionId,
      );
      yield RegionProgress(
        stage: RegionStage.done,
        fraction: 1,
        // The completed total, not just the tiles: the "Downloaded. 0 B"
        // reading on tile-less builds came from quoting tile bytes alone.
        bytes: actualBytes,
        stops: written,
      );
    } on Object catch (e) {
      // The row stays. A half-downloaded region the user can see and delete is
      // strictly better than orphaned tiles they cannot.
      //
      // `fraction` holds its last value: a failure at 90% must not rewind the
      // bar to zero on its way to the failed view.
      yield RegionProgress(
        stage: RegionStage.tiles,
        fraction: fraction,
        bytes: tileBytes,
        error: '$e',
      );
    }
  }
}

/// MapLibre's own offline pack.
///
/// `InProgress.completedResourceSize` is the *measured* byte count, and it is
/// the only honest one available — a figure we computed ourselves would be
/// the estimate wearing a progress bar's clothes, and the whole point of
/// recording actual against estimated is that the two are independent.
///
/// # Cancelling
///
/// The plugin has no cancel call: once `downloadOfflineRegion` has started, the
/// native pack keeps fetching until it finishes, whatever this side does with
/// the stream. Deleting the region is therefore the only real stop, and it is
/// what [StreamController.onCancel] does here. Without it, backing out of the
/// download sheet left a pack quietly consuming the user's mobile data with no
/// progress bar, no cancel and no record — the exact thing this library's own
/// header promises cannot happen.
///
/// The region id arrives from the setup call rather than from the events, so
/// [cancelled] is latched and re-checked when it lands: a cancel that beats the
/// id still deletes, one instruction later.
Stream<({double fraction, int bytes, int? regionId})> _tiles(
  BBox box, {
  required String name,
  required int minZoom,
  required int maxZoom,
}) {
  late final StreamController<({double fraction, int bytes, int? regionId})>
  controller;
  var bytes = 0;
  int? regionId;
  var cancelled = false;

  Future<void> stop() async {
    cancelled = true;
    final id = regionId;
    if (id == null) return;
    // Best effort. A delete that fails leaves an orphaned pack, which is bad,
    // but throwing out of `onCancel` during a widget dispose is worse and does
    // not clean it up either.
    try {
      await ml.deleteOfflineRegion(id);
    } catch (_) {}
  }

  controller = StreamController(onCancel: stop);

  unawaited(
    ml
        .downloadOfflineRegion(
          ml.OfflineRegionDefinition(
            bounds: ml.LatLngBounds(
              southwest: ml.LatLng(box.minLat, box.minLon),
              northeast: ml.LatLng(box.maxLat, box.maxLon),
            ),
            minZoom: minZoom.toDouble(),
            maxZoom: maxZoom.toDouble(),
            // The style is passed as JSON rather than a URL: the offline
            // pack has to resolve every source the style names, and a style
            // behind a URL is one more thing that must be reachable at
            // download time.
            mapStyleUrl: darkStyleJson(),
          ),
          metadata: {'name': name},
          onEvent: (event) {
            if (cancelled || controller.isClosed) return;
            switch (event) {
              case ml.InProgress(:final progress, :final completedResourceSize):
                bytes = completedResourceSize;
                controller.add((
                  fraction: (progress / 100).clamp(0.0, 1.0),
                  bytes: bytes,
                  regionId: null,
                ));
              case ml.Success():
                controller
                  ..add((fraction: 1, bytes: bytes, regionId: null))
                  ..close();
              case ml.Error(:final cause):
                controller
                  ..addError(
                    StateError(cause.message ?? 'tile download failed'),
                  )
                  ..close();
            }
          },
        )
        .then(
          (region) {
            regionId = region.id;
            // The cancel beat the id here. Now that there is something to
            // delete, do what `onCancel` could not.
            if (cancelled) return stop();
            if (!controller.isClosed) {
              controller.add((fraction: 0, bytes: bytes, regionId: region.id));
            }
            return null;
          },
          onError: (Object e) {
            if (!controller.isClosed) {
              controller
                ..addError(e)
                ..close();
            }
          },
        ),
  );

  return controller.stream;
}

/// What the downloader needs from the service-point side, as one seam.
///
/// An interface with one implementation, which this codebase does not normally
/// allow — it earns it the same way `SyncApi` does: the download orchestration
/// has real branching logic (interrupted rows, partial tiles, the no-tile-URL
/// path) that has to be testable, and none of it is testable against a real
/// bundle fetch.
abstract interface class ServiceBundleSource {
  /// How many stops a region would contain, for the size estimate.
  Future<int> countIn(BBox box);

  /// Fetch and store the region's stops. Returns how many were written.
  Future<int> loadInto(BBox box);

  /// Pre-fetch the forecast cells the region covers, so the plan screen works
  /// offline inside it too.
  Future<void> warmForecast(BBox box);
}

final regionDownloaderProvider = Provider<RegionDownloader>(
  (ref) => RegionDownloader(
    regions: ref.watch(mapRegionRepoProvider),
    points: ref.watch(serviceBundleSourceProvider),
  ),
);
// x
