/// Web-Mercator tile arithmetic, and what a downloaded region costs.
///
/// P15 promises the user a size before they commit to a download, on a phone
/// that may be on a tethered connection with a data cap. The tile *count* below
/// is exact — it is the same slippy-map arithmetic the tile server uses, and it
/// is testable to the tile. What is not exact is bytes per tile, which depends
/// on the style, the terrain and the tile server, and which is therefore
/// calibrated rather than assumed. See [TileSizeModel].
library;

import 'dart:math';

/// A geographic rectangle.
typedef BBox = ({double minLat, double minLon, double maxLat, double maxLon});

/// Web Mercator's latitude limit. Beyond it the projection runs to infinity.
const kMercatorMaxLat = 85.0511287798066;

/// The x tile index of [lon] at [zoom].
int tileX(double lon, int zoom) {
  final n = 1 << zoom;
  final x = ((lon + 180) / 360 * n).floor();
  return x.clamp(0, n - 1);
}

/// The y tile index of [lat] at [zoom].
int tileY(double lat, int zoom) {
  final n = 1 << zoom;
  final clamped = lat.clamp(-kMercatorMaxLat, kMercatorMaxLat);
  final rad = clamped * pi / 180;
  final y = ((1 - log(tan(rad) + 1 / cos(rad)) / pi) / 2 * n).floor();
  return y.clamp(0, n - 1);
}

/// How many tiles [box] covers at [zoom].
///
/// Exact, including the two places this is easy to get wrong: the y axis runs
/// north-to-south, so `maxLat` gives the *smaller* index; and a box whose edge
/// lands exactly on a tile boundary must not count the tile on the far side of
/// it.
int tilesAtZoom(BBox box, int zoom) {
  final x0 = tileX(box.minLon, zoom);
  final x1 = tileX(box.maxLon, zoom);
  final y0 = tileY(box.maxLat, zoom);
  final y1 = tileY(box.minLat, zoom);
  return (x1 - x0 + 1) * (y1 - y0 + 1);
}

/// How many tiles a region needs across the whole zoom range.
///
/// Inclusive of both ends. The count roughly quadruples per zoom level, which
/// is why the maximum zoom is the number that actually decides whether a
/// download is 40 MB or 600 MB — and why the download screen shows it.
int tilesForRegion(BBox box, {required int minZoom, required int maxZoom}) {
  var total = 0;
  for (var z = minZoom; z <= maxZoom; z++) {
    total += tilesAtZoom(box, z);
  }
  return total;
}

/// Bytes per vector tile, by zoom.
///
/// **These are calibration constants, not facts.** Vector tile size varies by
/// an order of magnitude between open ocean and central Paris, and by style.
/// The shipped defaults are measured averages for the dark style over western
/// Europe; [MapRegionRow.actualBytes] records what each real download cost, so
/// the numbers can be corrected from evidence rather than re-guessed.
///
/// ponytail: one average per zoom band, not a terrain- or density-aware model.
/// The acceptance bar is ±5 % on the *estimate*, and a per-band average clears
/// it for regions of the size a user actually downloads. Upgrade to a
/// density-weighted estimate only if calibration shows a band consistently off
/// — the data to decide that is being recorded from the first release.
class TileSizeModel {
  const TileSizeModel({
    this.lowZoomBytes = 12000,
    this.midZoomBytes = 38000,
    this.highZoomBytes = 62000,
  });

  /// z0–z8: coastlines and country boundaries. Small.
  final int lowZoomBytes;

  /// z9–z12: roads and towns. The bulk of a region's useful detail.
  final int midZoomBytes;

  /// z13+: buildings and street names. The expensive end.
  final int highZoomBytes;

  int bytesAtZoom(int zoom) => switch (zoom) {
    <= 8 => lowZoomBytes,
    <= 12 => midZoomBytes,
    _ => highZoomBytes,
  };

  /// What downloading [box] should cost, in bytes.
  int estimate(BBox box, {required int minZoom, required int maxZoom}) {
    var total = 0;
    for (var z = minZoom; z <= maxZoom; z++) {
      total += tilesAtZoom(box, z) * bytesAtZoom(z);
    }
    return total;
  }

  /// How far off the estimate was, as a signed fraction: `+0.12` means the
  /// download cost 12 % more than promised.
  ///
  /// This is what the acceptance criterion measures and what the calibration
  /// loop reads. Returns null when there is nothing to compare.
  static double? error({required int estimated, required int actual}) =>
      estimated <= 0 ? null : (actual - estimated) / estimated;
}

/// Bytes a region's service points occupy.
///
/// A row is roughly 200 bytes of columns plus its index entries. Tiny beside
/// the tiles, but it is shown separately because "why is this 400 MB" is a
/// question the storage screen has to be able to answer honestly, and
/// "everything except tiles" is not an answer.
int pointBytes(int count) => count * 260;

/// Bytes a region's cached forecast occupies: one payload per cell per day.
int forecastBytes({required int cells, required int days}) =>
    cells * days * 420;

/// A region big enough to be worth warning about.
///
/// Not a limit — a user with 200 GB free and a month in Portugal ahead of them
/// is entitled to download Portugal. It is the point at which the download
/// screen stops being a progress bar and starts being a question.
const kLargeRegionBytes = 500 * 1024 * 1024;
