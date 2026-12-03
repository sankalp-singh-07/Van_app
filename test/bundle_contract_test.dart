/// The client half of the bundle contract: lookup resolves through the R2
/// index to slug URLs, and same-name geographies stay on distinct keys.
///
/// The resolution semantics themselves are pinned in
/// `packages/vantera_domain/test/bundle_index_test.dart`; this file pins
/// that `HttpServiceBundleSource` builds exactly those canonical URLs —
/// a bundle URL can never silently point at another geography.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/features/map/bundle_source.dart';
import 'package:vantera_domain/vantera_domain.dart';

const _base = 'https://staging-worker.example/bundles/v1';

List<BundleIndexEntry> _index() => parseBundleIndex({
  'format': 1,
  'files': [
    {
      'name': 'georgia.ndjson',
      'region': 'Georgia (Europe tree, Caucasus)',
      'bbox': [41.05117, 39.88093, 43.5899, 46.73959],
    },
    {
      'name': 'us-georgia.ndjson',
      'region': 'us-georgia',
      'bbox': [30.35365, -85.6068, 35.00356, -80.74313],
    },
  ],
});

String _urlFor(BBox box, List<BundleIndexEntry> index) {
  final name = resolveBundleName(box, index);
  assert(name != null, 'fixture box must be covered');
  return HttpServiceBundleSource.fileUrl(_base, name!).toString();
}

void main() {
  group('bundle lookup URLs', () {
    test('the index lives at manifest.json under the base URL', () {
      expect(
        HttpServiceBundleSource.indexUrl(_base).toString(),
        '$_base/manifest.json',
      );
    });

    test('a resolved name becomes the exact slug URL', () {
      expect(
        HttpServiceBundleSource.fileUrl(_base, 'colorado.ndjson').toString(),
        '$_base/colorado.ndjson',
      );
    });

    test('country Georgia resolves to the georgia.ndjson URL', () {
      expect(
        _urlFor((
          minLat: 41.5,
          minLon: 40.5,
          maxLat: 43.0,
          maxLon: 46.0,
        ), _index()),
        '$_base/georgia.ndjson',
      );
    });

    test('the US state resolves to the us-georgia.ndjson URL', () {
      expect(
        _urlFor((
          minLat: 31.0,
          minLon: -84.5,
          maxLat: 34.0,
          maxLon: -81.5,
        ), _index()),
        '$_base/us-georgia.ndjson',
      );
    });

    test('the two Georgia URLs are distinct keys', () {
      final country = HttpServiceBundleSource.fileUrl(
        _base,
        'georgia.ndjson',
      ).toString();
      final state = HttpServiceBundleSource.fileUrl(
        _base,
        'us-georgia.ndjson',
      ).toString();
      expect(country, isNot(state));
      expect(country.endsWith('/georgia.ndjson'), isTrue);
      expect(state.endsWith('/us-georgia.ndjson'), isTrue);
    });

    test('an uncovered box resolves to nothing, never to a neighbour', () {
      expect(
        resolveBundleName((
          minLat: 0.0,
          minLon: 0.0,
          maxLat: 1.0,
          maxLon: 1.0,
        ), _index()),
        isNull,
      );
    });

    test('a trailing slash on the base never doubles the slash', () {
      const slashed = 'https://staging-worker.example/bundles/v1/';
      expect(
        HttpServiceBundleSource.indexUrl(slashed).toString(),
        '$_base/manifest.json',
      );
      expect(
        HttpServiceBundleSource.fileUrl(slashed, 'georgia.ndjson').toString(),
        '$_base/georgia.ndjson',
      );
    });
  });
}
