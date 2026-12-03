/// The bundle contract: one slug per region, resolved through the R2 index.
///
/// Every case uses real staging bboxes from `data/worldwide-coverage.json`,
/// and most of them are cases where the naive reading is wrong: two
/// geographies named Georgia that must never share a key, and border bboxes
/// that overlap so resolution has to prefer the most specific container.
library;

import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The R2 `manifest.json` shape `tool/publish_bundles.dart` writes, with the
/// real staging rows for the collision pair and three more regions.
Map<String, Object?> _indexJson() => {
  'format': 1,
  'builtAt': '2026-09-17T00:00:00.000Z',
  'files': [
    {
      'name': 'georgia.ndjson',
      'region': 'Georgia (Europe tree, Caucasus)',
      'count': 3583,
      'bbox': [41.05117, 39.88093, 43.5899, 46.73959],
      'bytes': 727997,
    },
    {
      'name': 'us-georgia.ndjson',
      'region': 'us-georgia',
      'count': 1001,
      'bbox': [30.35365, -85.6068, 35.00356, -80.74313],
      'bytes': 219883,
    },
    {
      'name': 'colorado.ndjson',
      'region': 'colorado',
      'count': 1834,
      'bbox': [36.98943, -109.0631, 41.00388, -102.0355],
      'bytes': 399498,
    },
    {
      'name': 'turkey.ndjson',
      'region': 'turkey',
      'count': 8837,
      'bbox': [35.717, 25.52398, 43.07481, 44.85992],
      'bytes': 1000000,
    },
    {
      'name': 'armenia.ndjson',
      'region': 'armenia',
      'count': 3154,
      'bbox': [38.83743, 43.43821, 41.31029, 46.64262],
      'bytes': 500000,
    },
  ],
};

BundleManifest _manifestFor(String name, BBox bbox) => BundleManifest(
  region: name,
  builtAt: DateTime.utc(2026, 9, 17),
  count: 1,
  bbox: bbox,
  attribution: const {},
);

void main() {
  group('parseBundleIndex', () {
    test('maps the R2 index shape to entries', () {
      final entries = parseBundleIndex(_indexJson());
      expect(entries.map((e) => e.name), [
        'georgia.ndjson',
        'us-georgia.ndjson',
        'colorado.ndjson',
        'turkey.ndjson',
        'armenia.ndjson',
      ]);
      expect(entries.first.region, 'Georgia (Europe tree, Caucasus)');
      expect(entries.first.bbox.minLat, 41.05117);
    });

    test('refuses an unrecognised index format rather than guessing', () {
      expect(
        () => parseBundleIndex({'format': 2, 'files': <Object?>[]}),
        throwsA(isA<BundleFormatError>()),
      );
    });

    test('skips a malformed entry without sinking the index', () {
      final entries = parseBundleIndex({
        'format': 1,
        'files': <Object?>[
          {'name': 'broken.ndjson', 'region': 'broken'},
          ...(_indexJson()['files'] as List<Object?>).take(1),
        ],
      });
      expect(entries.map((e) => e.name), ['georgia.ndjson']);
    });
  });

  group('resolveBundleName', () {
    late final List<BundleIndexEntry> index;
    setUpAll(() => index = parseBundleIndex(_indexJson()));

    test('representative regions resolve to their canonical bundles', () {
      expect(
        resolveBundleName((
          minLat: 38.5,
          minLon: -106.0,
          maxLat: 40.5,
          maxLon: -103.0,
        ), index),
        'colorado.ndjson',
      );
      expect(
        resolveBundleName((
          minLat: 37.0,
          minLon: 28.0,
          maxLat: 41.0,
          maxLon: 42.0,
        ), index),
        'turkey.ndjson',
      );
    });

    test('country Georgia resolves to georgia.ndjson', () {
      expect(
        resolveBundleName((
          minLat: 41.5,
          minLon: 40.5,
          maxLat: 43.0,
          maxLon: 46.0,
        ), index),
        'georgia.ndjson',
      );
    });

    test(
      'the US state resolves to us-georgia.ndjson, never georgia.ndjson',
      () {
        expect(
          resolveBundleName((
            minLat: 31.0,
            minLon: -84.5,
            maxLat: 34.0,
            maxLon: -81.5,
          ), index),
          'us-georgia.ndjson',
        );
      },
    );

    test('overlapping bboxes resolve to the most specific container', () {
      // Inside both the Turkey and Armenia bboxes; Armenia is far smaller.
      expect(
        resolveBundleName((
          minLat: 39.5,
          minLon: 43.8,
          maxLat: 40.5,
          maxLon: 44.5,
        ), index),
        'armenia.ndjson',
      );
    });

    test('equal-area containers break ties on the object name', () {
      // Identical bboxes: the lexicographically smaller key wins whatever
      // the index order, so resolution is deterministic across runs.
      BundleIndexEntry entry(String name) => (
        name: name,
        region: name,
        bbox: (minLat: -10.0, minLon: -10.0, maxLat: 20.0, maxLon: 20.0),
      );
      const box = (minLat: 0.0, minLon: 0.0, maxLat: 10.0, maxLon: 10.0);
      expect(
        resolveBundleName(box, [
          entry('b-second.ndjson'),
          entry('a-first.ndjson'),
        ]),
        'a-first.ndjson',
      );
      expect(
        resolveBundleName(box, [
          entry('a-first.ndjson'),
          entry('b-second.ndjson'),
        ]),
        'a-first.ndjson',
      );
    });

    test('a box no bundle covers resolves to null, not to a neighbour', () {
      expect(
        resolveBundleName((
          minLat: 0.0,
          minLon: 0.0,
          maxLat: 1.0,
          maxLon: 1.0,
        ), index),
        isNull,
      );
    });

    test('a box spanning both Georgias matches neither', () {
      expect(
        resolveBundleName((
          minLat: 30.0,
          minLon: -86.0,
          maxLat: 44.0,
          maxLon: 47.0,
        ), index),
        isNull,
      );
    });
  });

  group('checkBundleCovers', () {
    test('accepts a bundle whose bbox contains the request', () {
      checkBundleCovers(
        want: (minLat: 41.5, minLon: 40.5, maxLat: 43.0, maxLon: 46.0),
        got: _manifestFor('georgia', (
          minLat: 41.05117,
          minLon: 39.88093,
          maxLat: 43.5899,
          maxLon: 46.73959,
        )),
      );
    });

    test('rejects the US bundle for a Caucasus request and vice versa', () {
      const caucasus = (minLat: 41.5, minLon: 40.5, maxLat: 43.0, maxLon: 46.0);
      const usSouth = (
        minLat: 31.0,
        minLon: -84.5,
        maxLat: 34.0,
        maxLon: -81.5,
      );
      final countryManifest = _manifestFor('georgia', (
        minLat: 41.05117,
        minLon: 39.88093,
        maxLat: 43.5899,
        maxLon: 46.73959,
      ));
      final usManifest = _manifestFor('us-georgia', (
        minLat: 30.35365,
        minLon: -85.6068,
        maxLat: 35.00356,
        maxLon: -80.74313,
      ));
      expect(
        () => checkBundleCovers(want: caucasus, got: usManifest),
        throwsA(isA<BundleFormatError>()),
      );
      expect(
        () => checkBundleCovers(want: usSouth, got: countryManifest),
        throwsA(isA<BundleFormatError>()),
      );
    });
  });
}
