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
import '../../diagnostics/reporter.dart';
import '../../repo/map_region_repo.dart';
import 'bundle_source.dart';
import 'map_style.dart';

/// Style document URL for the NATIVE offline packager, or empty when this
/// build has none hosted.
///
/// The packager needs a URL: iOS `URL(string:)` rejects the inline style JSON
/// (`{`, `"`, spaces), the guard prints "unexpected arguments", the setup
/// future yields nil, and `json.decode` on it throws `Null is not a subtype
/// of String`. Rendering keeps the inline document regardless — this URL is
/// only ever handed to the packager.
const packStyleUrlValue = String.fromEnvironment('VANTERA_STYLE_URL');

/// Which style document the native packager resolves: the hosted URL when the
/// build has one, the inline document otherwise (today's behavior, kept for
/// builds with nothing hosted — the pack then fails visibly, as before).
String packStyleUrlFor(String configured) =>
    configured.isNotEmpty ? configured : darkStyleJson();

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

  /// Set by [cancel]; checked between stages. Cancelling the *stream* stops
  /// the progress reporting but not the generator — without this flag, backing
  /// out of the sheet left the points fetch and forecast warm-up running to
  /// completion after the sheet had promised deletion.
  bool _cancelled = false;

  /// Stop at the next stage boundary. One download runs at a time (P15 keeps
  /// the screen on), so one field per controller is enough.
  void cancel() => _cancelled = true;

  /// Download [box] as [name]. Yields progress until done or failed.
  Stream<RegionProgress> download({
    required String name,
    required BBox box,
    int minZoom = MapRegionRepo.defaultMinZoom,
    int maxZoom = MapRegionRepo.defaultMaxZoom,
  }) async* {
    // A fresh job resets whatever the previous cancel asked for.
    _cancelled = false;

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
          if (_cancelled) break; // cancels the pack, deleting it (onCancel)
          tileBytes = p.bytes;
          tileRegionId ??= p.regionId;
          // Persisted the moment MapLibre hands the id over, not at
          // completion: completion can lose the race with the stream closing,
          // and a region whose pack id was never recorded frees no bytes when
          // deleted.
          final packId = p.regionId;
          if (packId != null) {
            await regions.attachTileRegion(id, packId);
          }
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

      if (_cancelled) {
        // The row stays with a null `downloadedAt`: an interrupted download
        // the regions screen shows (with its delete affordance) rather than
        // orphaned bytes nobody can account for. Deleting the row here would
        // strand whatever the finished stages already wrote.
        return;
      }

      fraction = tileFraction + (1 - tileFraction) * 0.5;
      yield RegionProgress(
        stage: RegionStage.points,
        fraction: fraction,
        bytes: tileBytes,
      );
      final written = await points.loadInto(box);
      if (_cancelled) {
        // Same as above: the points this stage just wrote stay accounted
        // under the interrupted row instead of orphaned by a delete.
        return;
      }

      fraction = tileFraction + (1 - tileFraction) * 0.9;
      yield RegionProgress(
        stage: RegionStage.forecast,
        fraction: fraction,
        bytes: tileBytes,
        stops: written,
      );
      await points.warmForecast(box);
      if (_cancelled) {
        // Interrupted, not gone — see above.
        return;
      }

      // The tile pack id arrives on a future that can settle after the event
      // stream closed (or never). Completing without it records a "done"
      // region whose tiles cannot be freed — fail visibly instead and keep
      // the interrupted row deletable. Tile-less builds skip this: null is
      // the normal state there.
      if (hasTiles && tileRegionId == null) {
        yield RegionProgress(
          stage: RegionStage.tiles,
          fraction: fraction,
          bytes: tileBytes,
          stops: written,
          error: 'tile pack id missing: tiles downloaded but not deletable',
        );
        return;
      }

      yield await _finishDownload(
        regions: regions,
        id: id,
        tileBytes: tileBytes,
        written: written,
        forecastBytes: estimate.forecastBytes,
        tileRegionId: tileRegionId,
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

/// Record what a finished download actually cost and report completion.
///
/// A stage-boundary helper rather than inline code so [RegionDownloader]
/// stays a readable list of stages. Takes the numbers, not the objects.
Future<RegionProgress> _finishDownload({
  required MapRegionRepo regions,
  required String id,
  required int tileBytes,
  required int written,
  required int forecastBytes,
  required int? tileRegionId,
}) async {
  // ponytail: the forecast term is still the estimate, but it is now the
  // bounded one (`maxRegionForecastCells`), so it is within a cell or two
  // of what `warmForecast` actually wrote instead of ~29× over. Have
  // `warmForecast` return its fetched-cell count if that stops being true.
  final actualBytes = tileBytes + pointBytes(written) + forecastBytes;
  await regions.complete(
    id,
    actualBytes: actualBytes,
    pointCount: written,
    tileRegionId: tileRegionId,
  );
  return RegionProgress(
    stage: RegionStage.done,
    fraction: 1,
    // The completed total, not just the tiles: the "Downloaded. 0 B"
    // reading on tile-less builds came from quoting tile bytes alone.
    bytes: actualBytes,
    stops: written,
  );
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
///
/// The plugin's own `Success` event usually arrives *before* the setup future
/// resolves, so closing the stream on `Success` closed it before any event had
/// carried the id — and the caller recorded a completed region whose
/// `tileRegionId` stayed null forever, which is how deleting a region came to
/// free no tile bytes. `Success` now starts a short grace timer instead of
/// closing outright, and the close happens once the id has landed.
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

  /// Whether the plugin's `Success` event has run. The stream closes when both
  /// this and [regionId] are settled — whichever lands last closes.
  var successSeen = false;

  void closeIfSettled() {
    if (successSeen && regionId != null && !controller.isClosed) {
      controller.close();
    }
  }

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
            // A URL the packager can fetch, never the inline document: iOS
            // `URL(string:)` rejects inline JSON, which fails the whole pack
            // with an inscrutable cast error. Rendering still uses the inline
            // document; only the packager reads this URL.
            mapStyleUrl: packStyleUrlFor(packStyleUrlValue),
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
                controller.add((fraction: 1, bytes: bytes, regionId: null));
                // Not closed here — see the header comment.
                successSeen = true;
                closeIfSettled();
                // If the setup future never answers at all, this closes
                // anyway so a hung id cannot hang the sheet at 100 %.
                Future<void>.delayed(const Duration(seconds: 10)).then((_) {
                  if (!controller.isClosed) controller.close();
                });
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
              closeIfSettled();
            }
            return null;
          },
          onError: (Object e) {
            // A malformed native result decodes inside the plugin
            // (`OfflineRegion.fromMap` reads `definition.mapStyleUrl` as a
            // bare String), surfacing as `type 'Null' is not a subtype of
            // type 'String'` — unactionable where the user reads it. Name the
            // stage and keep the underlying text for diagnostics.
            final human = e is TypeError
                ? StateError(
                    'tile pack returned an unreadable response '
                    '(tile service unreachable or misconfigured). '
                    'Underlying error: $e',
                  )
                : e;
            if (!controller.isClosed) {
              controller
                ..addError(human)
                ..close();
            }
          },
        ),
  );

  return controller.stream;
}

/// Deletes the native offline pack for [tileRegionId]. False means the pack
/// refused to go — the caller must then keep the accounting row and say so,
/// or it would report bytes freed that were not.
///
/// A null id is not a failure: tile-less builds and point-only regions have
/// nothing native to delete. A real failure is reported, not just returned,
/// so orphaned packs are visible in diagnostics instead of silent disk use.
Future<bool> deleteTilePack(int? tileRegionId) async {
  if (tileRegionId == null) return true;
  try {
    await ml.deleteOfflineRegion(tileRegionId);
    return true;
  } on Object catch (e, s) {
    Reporter.instance.report(e, stack: s);
    return false;
  }
}

final regionDownloaderProvider = Provider<RegionDownloader>(
  (ref) => RegionDownloader(
    regions: ref.watch(mapRegionRepoProvider),
    points: ref.watch(serviceBundleSourceProvider),
  ),
);
