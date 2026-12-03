/// Step-11 regression: the Faroe pilot failed with `{"error":"not_found"}`
/// because tool/worldwide_process.ps1 called `$StagingWorker/api/points`
/// (not a Worker route) with no identity header.
///
/// Static pin on the script itself; the live half of the contract
/// (legacy path 404s, versioned path resolves) is pinned by
/// workers/test/api-path-regression.test.ts.
///
/// Large-region hardening: the Worker contract (`workers/src/service.ts`,
/// `MAX_SPAN_DEG = 3`) rejects bboxes wider than 3°. Ingestion keeps the
/// full regional bbox; Step 11 verification derives a deterministic <=3°
/// tile from the ACTUAL IMPORTED DATA (anchor = first id-sorted record in
/// the NDJSON bundle, clamped inside the source bbox), and records the
/// verification bbox + mode in provenance (apiVerifyBbox/apiVerifyMode).
/// A geometric center tile is only the explicit `spot-check-no-point`
/// fallback when no imported point is available, and proves nothing about
/// data availability.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Mirrors the Step 11 fallback tile logic in tool/worldwide_process.ps1:
/// full bbox when both spans <= 3°, else a center tile clamped to just under
/// 3° (2.998°, half-span 1.499) on each oversized axis. The 0.002° margin is
/// load-bearing: binary floating point makes an "exactly 3°" tile re-parse
/// as 3.000000000000004 for some anchors, and the Worker strictly rejects
/// span > 3 (UK/Portugal longitudes failed this way). Used ONLY when no
/// imported point is available (recorded as `spot-check-no-point`).
/// Returns (south, west, north, east, isSpotCheck).
({double south, double west, double north, double east, bool spotCheck})
verificationTile(double south, double west, double north, double east) {
  const maxSpanDeg = 3.0;
  const tileHalf = 1.499;
  final latSpan = north - south;
  final lonSpan = east - west;
  if (latSpan <= maxSpanDeg && lonSpan <= maxSpanDeg) {
    return (
      south: south,
      west: west,
      north: north,
      east: east,
      spotCheck: false,
    );
  }
  final cLat = (south + north) / 2;
  final cLon = (west + east) / 2;
  final vSouth = latSpan > maxSpanDeg ? cLat - tileHalf : south;
  final vNorth = latSpan > maxSpanDeg ? cLat + tileHalf : north;
  final vWest = lonSpan > maxSpanDeg ? cLon - tileHalf : west;
  final vEast = lonSpan > maxSpanDeg ? cLon + tileHalf : east;
  return (
    south: vSouth,
    west: vWest,
    north: vNorth,
    east: vEast,
    spotCheck: true,
  );
}

/// Mirrors the Step 11 data-derived tile in tool/worldwide_process.ps1:
/// a 2.998° window (half-span 1.499) around the anchor (first imported
/// record), clamped inside the source bbox on each oversized axis; fitting
/// axes keep full extent.
({double south, double west, double north, double east}) dataTileForAnchor(
  double south,
  double west,
  double north,
  double east,
  double anchorLat,
  double anchorLon,
) {
  const maxSpanDeg = 3.0;
  const tileHalf = 1.499;
  final latSpan = north - south;
  final lonSpan = east - west;
  double vSouth, vNorth, vWest, vEast;
  if (latSpan > maxSpanDeg) {
    vSouth = anchorLat - tileHalf;
    vNorth = anchorLat + tileHalf;
    if (vSouth < south) {
      vSouth = south;
      vNorth = south + tileHalf * 2;
    }
    if (vNorth > north) {
      vNorth = north;
      vSouth = north - tileHalf * 2;
    }
  } else {
    vSouth = south;
    vNorth = north;
  }
  if (lonSpan > maxSpanDeg) {
    vWest = anchorLon - tileHalf;
    vEast = anchorLon + tileHalf;
    if (vWest < west) {
      vWest = west;
      vEast = west + tileHalf * 2;
    }
    if (vEast > east) {
      vEast = east;
      vWest = east - tileHalf * 2;
    }
  } else {
    vWest = west;
    vEast = east;
  }
  return (south: vSouth, west: vWest, north: vNorth, east: vEast);
}

void main() {
  test('step 11 calls the versioned service route, identified', () {
    final ps1 = File('tool/worldwide_process.ps1').readAsStringSync();

    expect(ps1, contains('/v1/service/points'));
    expect(ps1, isNot(contains(r'$StagingWorker/api/points')));
    expect(ps1, contains('x-anonymous-id'));
  });

  test('step 11 adapts to MAX_SPAN_DEG without weakening it', () {
    final ps1 = File('tool/worldwide_process.ps1').readAsStringSync();

    // Limit mirrored, not changed: script clamps verification to 3°.
    expect(ps1, contains(r'$MaxSpanDeg = 3'));
    // Ingestion bbox unchanged.
    expect(ps1, contains(r'--bbox $Bbox'));
    // Data-derived tile + provenance plumbing present.
    expect(ps1, contains('apiVerifyBbox'));
    expect(ps1, contains('apiVerifyMode'));
    expect(ps1, contains('apiVerifyAnchor'));
    expect(ps1, contains('spot-check'));
    expect(ps1, contains('spot-check-no-point'));
    expect(ps1, contains('verification bbox'));
    // Honest marking: never claim a full region was API-tested from a tile.
    expect(
      ps1,
      contains('API full-bbox not applicable because of MAX_SPAN_DEG'),
    );
    expect(ps1, contains('API spot-check, not a full-region API test'));
    expect(ps1, contains('regional import validated'));
    expect(ps1, contains('API spot-check validated'));
    // Data-anchored tile must contain its anchor point.
    expect(ps1, contains('does not contain its anchor point'));
    // Licence/attribution checks retained.
    expect(ps1, contains('licence'));
    expect(ps1, contains('OpenStreetMap'));
  });

  test(
    'steps 12-15 execute R2/HTTP/parser verification, never print-and-continue',
    () {
      final ps1 = File('tool/worldwide_process.ps1').readAsStringSync();

      // Upload executes with --remote against the staging bucket, fail-closed.
      expect(ps1, contains('wrangler r2 object put'));
      expect(ps1, contains('--remote'));
      expect(ps1, contains('vantera-bundles-staging'));
      expect(ps1, contains('R2 upload failed'));
      // HTTP + parser verification executes and gates cleanup.
      expect(ps1, contains('bundle parser ok'));
      expect(ps1, contains('byte mismatch'));
      expect(ps1, contains('malformed'));
    },
  );

  test('step 13 uses one-positional {bucket}/{key} R2 syntax with --remote', () {
    final ps1 = File('tool/worldwide_process.ps1').readAsStringSync();
    final publisher = File('tool/publish_bundles.dart').readAsStringSync();

    // 1. One-positional form: bucket and key joined by slash.
    expect(
      ps1,
      contains(r'wrangler r2 object put $r2Bucket/$key --file $f --remote'),
    );
    // 2. --remote stays (local dev storage would silently shadow staging).
    expect(ps1, contains('--remote'));
    // 3. Two-positional `bucket key` form must not exist anywhere in the script.
    expect(ps1, isNot(contains(r'object put $r2Bucket $key')));
    expect(ps1, isNot(contains(r'object put $BUCKET ')));
    // 4. Deterministic current-unit scope: exactly manifest + this unit's
    // bundle, each existence-gated; no wildcard upload in the pipeline.
    // (tool/publish_bundles.dart rebuilds build/r2/manifest.json as an
    // accumulated index over build/services by design; the pipeline uploads
    // only the regenerated manifest plus the current unit's NDJSON.)
    expect(ps1, contains(r'$toUpload = @($r2Manifest, $r2Region)'));
    expect(ps1, contains(r'foreach ($f in $toUpload)'));
    expect(ps1, contains(r'step 13: missing $r2Region'));
    expect(ps1, isNot(contains(r'build/r2/*.ndjson; do')));
    expect(ps1, isNot(contains(r'Get-ChildItem -LiteralPath "build/r2"')));
    // Staging-only guard + fail-closed behavior retained.
    expect(ps1, contains('vantera-bundles-staging'));
    expect(ps1, contains('refusing non-staging R2 bucket'));
    expect(ps1, contains('R2 upload failed'));
    // The informational shell hint printed by publish_bundles.dart (never
    // executed by the pipeline) uses the same one-positional form.
    expect(
      publisher,
      contains(r'wrangler r2 object put \$BUCKET/bundles/v1/\$(basename \$f)'),
    );
    expect(publisher, contains('--remote'));
  });

  test('step 11 tiles keep a float margin strictly under MAX_SPAN_DEG', () {
    // UK/Portugal regression: an "exactly 3°" tile re-parses as
    // 3.000000000000004 for some anchors (UK lon -3.230489, Portugal lon
    // -9.030855) and the Worker strictly rejects span > 3. The script must
    // build 2.998° tiles (half-span 1.499) with no exact-3° offsets left.
    final ps1 = File('tool/worldwide_process.ps1').readAsStringSync();
    expect(ps1, contains(r'$TileHalf = 1.499'));
    expect(ps1, isNot(contains('- 1.5')));
    expect(ps1, isNot(contains('+ 1.5')));
    expect(ps1, contains(r'$MaxSpanDeg = 3'));

    // Real failing inputs: spans must hold with orders of magnitude more
    // margin than binary-float error (~1e-12).
    const margin = 1e-6;
    final uk = dataTileForAnchor(
      49.4192,
      -14.8585,
      61.13564,
      2.641786,
      55.93893,
      -3.230489,
    );
    expect(uk.north - uk.south, lessThan(3.0 - margin));
    expect(uk.east - uk.west, lessThan(3.0 - margin));
    final pt = dataTileForAnchor(
      29.7,
      -31.6,
      42.1639,
      -6.179513,
      38.654376,
      -9.030855,
    );
    expect(pt.north - pt.south, lessThan(3.0 - margin));
    expect(pt.east - pt.west, lessThan(3.0 - margin));
    // Tiles still contain their anchors (margin did not break containment).
    expect(55.93893, greaterThanOrEqualTo(uk.south));
    expect(55.93893, lessThanOrEqualTo(uk.north));
    expect(-3.230489, greaterThanOrEqualTo(uk.west));
    expect(-3.230489, lessThanOrEqualTo(uk.east));
    expect(38.654376, greaterThanOrEqualTo(pt.south));
    expect(38.654376, lessThanOrEqualTo(pt.north));
    expect(-9.030855, greaterThanOrEqualTo(pt.west));
    expect(-9.030855, lessThanOrEqualTo(pt.east));
    // No-point fallback tiles carry the same margin.
    final fb = verificationTile(49.4192, -14.8585, 61.13564, 2.641786);
    expect(fb.north - fb.south, lessThan(3.0 - margin));
    expect(fb.east - fb.west, lessThan(3.0 - margin));
  });

  test('small bbox uses the full bbox', () {
    // Faroe Islands: 61.3,-7.6,62.4,-6.0 (spans 1.1 x 1.6).
    final t = verificationTile(61.3, -7.6, 62.4, -6.0);
    expect(t.spotCheck, isFalse);
    expect(t.south, 61.3);
    expect(t.west, -7.6);
    expect(t.north, 62.4);
    expect(t.east, -6.0);
  });

  test('latitude span > 3 clamps only latitude to a 3-degree center tile', () {
    // 5° lat x 2° lon.
    final t = verificationTile(60.0, 0.0, 65.0, 2.0);
    expect(t.spotCheck, isTrue);
    expect(t.north - t.south, lessThanOrEqualTo(3.0 + 1e-9));
    expect(t.east - t.west, 2.0);
    // Centered: source center lat 62.5 -> tile 61.001..63.999.
    expect(t.south, closeTo(61.001, 1e-9));
    expect(t.north, closeTo(63.999, 1e-9));
    expect(t.west, 0.0);
    expect(t.east, 2.0);
    // Inside the source bbox.
    expect(t.south, greaterThanOrEqualTo(60.0));
    expect(t.north, lessThanOrEqualTo(65.0));
  });

  test(
    'longitude span > 3 clamps only longitude to a 3-degree center tile',
    () {
      // 2° lat x 10° lon.
      final t = verificationTile(60.0, 0.0, 62.0, 10.0);
      expect(t.spotCheck, isTrue);
      expect(t.north - t.south, 2.0);
      expect(t.east - t.west, lessThanOrEqualTo(3.0 + 1e-9));
      // Centered: source center lon 5.0 -> tile 3.501..6.499.
      expect(t.west, closeTo(3.501, 1e-9));
      expect(t.east, closeTo(6.499, 1e-9));
      expect(t.south, 60.0);
      expect(t.north, 62.0);
      expect(t.west, greaterThanOrEqualTo(0.0));
      expect(t.east, lessThanOrEqualTo(10.0));
    },
  );

  test('both spans > 3 clamp to a single 3x3 center tile', () {
    // Norway-like large bbox: 57.9,4.5,71.2,31.0 (spans 13.3 x 26.5).
    // This is the explicit no-point fallback only; the live path anchors
    // on imported data (see next test).
    final t = verificationTile(57.9, 4.5, 71.2, 31.0);
    expect(t.spotCheck, isTrue);
    expect(t.north - t.south, lessThanOrEqualTo(3.0 + 1e-9));
    expect(t.east - t.west, lessThanOrEqualTo(3.0 + 1e-9));
    // Centered: lat center 64.55 -> 63.051..66.049; lon center 17.75 -> 16.251..19.249.
    expect(t.south, closeTo(63.051, 1e-9));
    expect(t.north, closeTo(66.049, 1e-9));
    expect(t.west, closeTo(16.251, 1e-9));
    expect(t.east, closeTo(19.249, 1e-9));
    // Inside the source bbox.
    expect(t.south, greaterThanOrEqualTo(57.9));
    expect(t.north, lessThanOrEqualTo(71.2));
    expect(t.west, greaterThanOrEqualTo(4.5));
    expect(t.east, lessThanOrEqualTo(31.0));
  });

  test('large region: geometric center empty but data tile holds points', () {
    // Norway regression: source bbox 57.9,4.5,71.2,31.2. The geometric
    // center tile 63.05,16.35,66.05,19.35 contains 0 of the 5,427 imported
    // stops (mountainous interior), so a center-only spot-check proves
    // nothing. The data-anchored tile must be <=3° per axis, stay inside
    // the source bbox, contain its anchor, and differ from the empty
    // center tile.
    const south = 57.9;
    const west = 4.5;
    const north = 71.2;
    const east = 31.2;
    // First id-sorted Norway record (deterministic anchor).
    const anchorLat = 59.417753;
    const anchorLon = 5.26639;

    final center = verificationTile(south, west, north, east);
    final data = dataTileForAnchor(
      south,
      west,
      north,
      east,
      anchorLat,
      anchorLon,
    );

    // The empty center tile the old logic used.
    expect(center.south, closeTo(63.051, 1e-9));
    expect(center.north, closeTo(66.049, 1e-9));
    // Anchor is NOT in the center tile (hence the 0-point Norway result).
    expect(
      anchorLat >= center.south &&
          anchorLat <= center.north &&
          anchorLon >= center.west &&
          anchorLon <= center.east,
      isFalse,
      reason: 'anchor must lie outside the empty center tile',
    );

    // Data tile: <=3° per axis, inside source, contains anchor.
    expect(data.north - data.south, lessThanOrEqualTo(3.0 + 1e-9));
    expect(data.east - data.west, lessThanOrEqualTo(3.0 + 1e-9));
    expect(data.south, greaterThanOrEqualTo(south));
    expect(data.north, lessThanOrEqualTo(north));
    expect(data.west, greaterThanOrEqualTo(west));
    expect(data.east, lessThanOrEqualTo(east));
    expect(anchorLat, greaterThanOrEqualTo(data.south));
    expect(anchorLat, lessThanOrEqualTo(data.north));
    expect(anchorLon, greaterThanOrEqualTo(data.west));
    expect(anchorLon, lessThanOrEqualTo(data.east));
    // Data tile: 2.998° window around the anchor (no edge clamp on latitude;
    // longitude clamps at the western edge): 57.918753..60.916753 x 4.5..7.498.
    expect(data.south, closeTo(57.918753, 1e-9));
    expect(data.north, closeTo(60.916753, 1e-9));
    expect(data.west, closeTo(4.5, 1e-9));
    expect(data.east, closeTo(7.498, 1e-9));
  });
}
