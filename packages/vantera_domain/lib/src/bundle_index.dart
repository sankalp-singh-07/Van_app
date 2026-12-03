/// The R2 bundle index: the one canonical bundle contract.
///
/// Every published region is one `<slug>.ndjson` object under `bundles/v1/`,
/// and `manifest.json` beside them is the index:
/// `{format: 1, builtAt, files: [{name, region, count, bbox, bytes}]}` —
/// the shape `tool/publish_bundles.dart` writes.
///
/// Slugs are namespaced where geography collides: country Georgia is
/// `georgia.ndjson`, the US state is `us-georgia.ndjson`, and the two never
/// share a key. The app resolves a download box through this index and then
/// verifies the bundle's own first-line manifest before writing a row, so a
/// stale index can fail a download but never fill a region with another
/// geography's stops.
///
/// Pure Dart, like `osm.dart`: `dart test` covers it without a Flutter SDK.
library;

import 'osm.dart';
import 'tiles.dart';

/// The index format's version. Same rule as the bundle format itself: a
/// reader that does not recognise the version refuses the index rather
/// than guessing.
const kBundleIndexFormat = 1;

/// One row of the index's `files`: the object name and the ground it holds.
typedef BundleIndexEntry = ({String name, String region, BBox bbox});

/// Parse an R2 `manifest.json` into its entries.
///
/// An entry missing its name or bbox is skipped, not fatal — one bad row
/// must cost that row, not the index — but a missing `files` list or an
/// unrecognised `format` refuses the whole index: guessing at either would
/// let a download silently resolve against the wrong world.
List<BundleIndexEntry> parseBundleIndex(Object? json) {
  final root = json as Map<String, Object?>?;
  if (root == null) throw const BundleFormatError('bundle index is empty');
  final format = (root['format'] as num?)?.toInt() ?? 0;
  if (format != kBundleIndexFormat) {
    throw BundleFormatError('unsupported bundle index format $format');
  }
  final files = root['files'] as List?;
  if (files == null) throw const BundleFormatError('bundle index has no files');

  final out = <BundleIndexEntry>[];
  for (final raw in files) {
    final entry = raw as Map<String, Object?>?;
    final name = entry?['name'] as String?;
    final box = (entry?['bbox'] as List?)?.cast<num>();
    if (entry == null || name == null || name.isEmpty || box == null) continue;
    if (box.length != 4) continue;
    out.add((
      name: name,
      region: entry['region'] as String? ?? '',
      bbox: (
        minLat: box[0].toDouble(),
        minLon: box[1].toDouble(),
        maxLat: box[2].toDouble(),
        maxLon: box[3].toDouble(),
      ),
    ));
  }
  return out;
}

/// Which published bundle holds [box]: the smallest indexed bbox containing
/// it, or null when no published bundle covers the box.
///
/// Smallest-container, not first match: border country bboxes overlap (the
/// Armenia corner sits inside the Turkey bbox), and the most specific
/// container is the honest one. Ties break on the object name so resolution
/// is deterministic across runs. Null is an answer, not an error — the
/// caller reports "no published bundle covers this area" rather than
/// downloading the wrong geography.
String? resolveBundleName(BBox box, List<BundleIndexEntry> index) {
  String? best;
  var bestArea = double.infinity;
  for (final entry in index) {
    if (!_contains(entry.bbox, box)) continue;
    final area = _area(entry.bbox);
    if (area < bestArea ||
        (area == bestArea &&
            (best == null || entry.name.compareTo(best) < 0))) {
      best = entry.name;
      bestArea = area;
    }
  }
  return best;
}

/// Refuse a bundle whose own manifest does not cover what was asked for.
///
/// The last line of defence against a stale index: even if resolution
/// handed over the wrong object, its embedded bbox gives it away, and the
/// download fails visibly instead of landing another geography's stops.
void checkBundleCovers({required BBox want, required BundleManifest got}) {
  if (!_contains(got.bbox, want)) {
    throw BundleFormatError(
      'bundle "${got.region}" does not cover the requested area',
    );
  }
}

bool _contains(BBox outer, BBox inner) =>
    outer.minLat <= inner.minLat &&
    outer.minLon <= inner.minLon &&
    outer.maxLat >= inner.maxLat &&
    outer.maxLon >= inner.maxLon;

double _area(BBox box) => (box.maxLat - box.minLat) * (box.maxLon - box.minLon);
