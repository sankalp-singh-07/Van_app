/// The tile arithmetic behind P15's size estimate.
///
/// The counts are exact and are asserted against hand-worked values — this is
/// the half of the estimate that has a right answer, and getting it wrong is
/// how a "40 MB" download turns out to be 600 MB.
library;

import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

void main() {
  group('tile indices', () {
    test('the origin', () {
      // z0 is one tile; the whole world is (0, 0).
      expect(tileX(-180, 0), 0);
      expect(tileY(85.0511, 0), 0);
      expect(
        tilesAtZoom((minLat: -85, minLon: -180, maxLat: 85, maxLon: 180), 0),
        1,
      );
    });

    test('z1 quarters the world', () {
      expect(tileX(-90, 1), 0);
      expect(tileX(90, 1), 1);
      // North is y=0. This is the axis that is easy to invert.
      expect(tileY(45, 1), 0);
      expect(tileY(-45, 1), 1);
    });

    test('a known coordinate lands on a known tile', () {
      // Greenwich at z12 — checkable against any slippy-map calculator.
      //   y = ⌊(1 − ln(tan φ + sec φ)/π) / 2 × 2¹²⌋
      //     = ⌊(1 − ln(2.8617)/π) / 2 × 4096⌋ = ⌊1362.5⌋
      expect(tileX(0, 12), 2048);
      expect(tileY(51.4778, 12), 1362);
    });

    test('beyond the Mercator limit clamps rather than diverging', () {
      const n = (1 << 5) - 1;
      expect(tileY(89.9, 5), 0);
      expect(tileY(-89.9, 5), n);
      expect(tileY(90, 5).isFinite, isTrue);
    });

    test('longitudes at the antimeridian stay in range', () {
      expect(tileX(180, 4), 15);
      expect(tileX(-180, 4), 0);
    });
  });

  group('region counts', () {
    // Roughly Nouvelle-Aquitaine.
    const region = (minLat: 44.0, minLon: -1.5, maxLat: 46.0, maxLon: 1.5);

    test('the count roughly quadruples per zoom', () {
      final z10 = tilesAtZoom(region, 10);
      final z11 = tilesAtZoom(region, 11);
      // "Roughly", and the slack is not sloppiness: a region 10 tiles wide at
      // z10 is 18 or 20 wide at z11 depending on where its edges fall inside
      // the parent tiles, so the ratio lands anywhere from ~3.2 to 4.
      expect(z11 / z10, inInclusiveRange(3, 4.2));
    });

    test('the range is inclusive at both ends', () {
      expect(
        tilesForRegion(region, minZoom: 8, maxZoom: 8),
        tilesAtZoom(region, 8),
      );
      expect(
        tilesForRegion(region, minZoom: 8, maxZoom: 10),
        tilesAtZoom(region, 8) +
            tilesAtZoom(region, 9) +
            tilesAtZoom(region, 10),
      );
    });

    test('a point region is one tile per zoom, not zero', () {
      const pin = (minLat: 44.84, minLon: -0.58, maxLat: 44.84, maxLon: -0.58);
      expect(tilesForRegion(pin, minZoom: 5, maxZoom: 14), 10);
    });

    test('the maximum zoom is what decides the size', () {
      final to12 = tilesForRegion(region, minZoom: 5, maxZoom: 12);
      final to14 = tilesForRegion(region, minZoom: 5, maxZoom: 14);
      // Two more zoom levels is more than an order of magnitude more tiles,
      // which is exactly why the download screen shows the detail level.
      expect(to14 / to12, greaterThan(10));
    });
  });

  group('size estimate', () {
    const region = (minLat: 44.0, minLon: -1.5, maxLat: 46.0, maxLon: 1.5);
    const model = TileSizeModel();

    test('a region estimate is the sum of its bands', () {
      var expected = 0;
      for (var z = 5; z <= 14; z++) {
        expected += tilesAtZoom(region, z) * model.bytesAtZoom(z);
      }
      expect(model.estimate(region, minZoom: 5, maxZoom: 14), expected);
    });

    test('the bands are ordered — detail is never cheaper than coastline', () {
      expect(model.bytesAtZoom(4), lessThan(model.bytesAtZoom(10)));
      expect(model.bytesAtZoom(10), lessThan(model.bytesAtZoom(14)));
    });

    test('error is signed, so an over-estimate is distinguishable', () {
      expect(
        TileSizeModel.error(estimated: 100, actual: 105),
        closeTo(0.05, 1e-9),
      );
      expect(
        TileSizeModel.error(estimated: 100, actual: 95),
        closeTo(-0.05, 1e-9),
      );
      expect(TileSizeModel.error(estimated: 0, actual: 5), isNull);
    });

    test('points and forecast are counted, not hand-waved', () {
      // The storage screen has to be able to answer "why is this 400 MB", and
      // "everything except tiles" is not an answer.
      expect(pointBytes(10000), greaterThan(0));
      expect(forecastBytes(cells: 400, days: 7), greaterThan(0));
    });
  });
}
