/// Malta-pilot query source layer (§9, pilot ONLY).
///
/// Static pins on tool/malta_query_source.ps1 plus pure-Dart mirrors of the
/// safety-critical logic (deterministic tiling, completeness gate, merge
/// policy, query parity with ingest_services.dart). In-memory/temp only:
/// these tests NEVER touch the network, NEVER write
/// data/worldwide-coverage.json, NEVER touch D1/R2, NEVER touch production.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String get _q => File('tool/malta_query_source.ps1').readAsStringSync();
String get _batch => File('tool/worldwide_batch.ps1').readAsStringSync();
String get _single => File('tool/worldwide_process.ps1').readAsStringSync();
String get _ingest => File('tool/ingest_services.dart').readAsStringSync();
String get _worker => File('workers/src/service.ts').readAsStringSync();
String get _extract => File('tool/pbf_extract/extract.js').readAsStringSync();

// --- pure-Dart mirror of Split-Tiles (row-major, exact cover) ---------------

class Tile {
  final double south, west, north, east;
  const Tile(this.south, this.west, this.north, this.east);
  String get bbox =>
      '${south.toStringAsFixed(6)},${west.toStringAsFixed(6)},'
      '${north.toStringAsFixed(6)},${east.toStringAsFixed(6)}';
}

List<Tile> splitTiles(double s, double w, double n, double e, double max) {
  if (max <= 0) throw ArgumentError('max must be > 0');
  if (s < -90 || n > 90 || s >= n) throw ArgumentError('latitude range');
  if (w < -180 || e > 180 || w >= e) {
    throw ArgumentError('longitude range (dateline-crossing unsupported)');
  }
  var rows = ((n - s) / max).ceil();
  var cols = ((e - w) / max).ceil();
  if (rows < 1) rows = 1;
  if (cols < 1) cols = 1;
  final tiles = <Tile>[];
  for (var r = 0; r < rows; r++) {
    final tS = s + (n - s) * r / rows;
    final tN = r == rows - 1 ? n : s + (n - s) * (r + 1) / rows;
    for (var c = 0; c < cols; c++) {
      final tW = w + (e - w) * c / cols;
      final tE = c == cols - 1 ? e : w + (e - w) * (c + 1) / cols;
      tiles.add(Tile(tS, tW, tN, tE));
    }
  }
  return tiles;
}

/// No-partial-publish gate mirror: publish only when every required tile
/// succeeded.
bool complete({required int required, required int ok}) => ok == required;

// --- pure-Dart mirror of the merge policy (first-wins, type-then-id) --------

List<Map<String, Object?>> mergeTiles(List<List<Map<String, Object?>>> tiles) {
  final merged = <String, Map<String, Object?>>{};
  for (final t in tiles) {
    for (final e in t) {
      merged.putIfAbsent('${e['type']}/${e['id']}', () => e);
    }
  }
  final all = merged.values.toList()
    ..sort((a, b) {
      final c = (a['type'] as String).compareTo(b['type'] as String);
      if (c != 0) return c;
      return (a['id'] as int).compareTo(b['id'] as int);
    });
  return all;
}

Set<String> nwrClauses(String source) => RegExp(r'nwr\[([^\]]+)\]')
    .allMatches(source)
    .map(
      (m) => m
          .group(1)!
          .replaceAll('`', '')
          .replaceAll('"', '')
          .replaceAll(RegExp(r'\$\{TileBbox\}|\(\$bbox\)'), ''),
    )
    .toSet();

void main() {
  test('malta-only: refuses any other slug', () {
    expect(_q, contains('malta'));
    expect(_q, contains(r'refusing slug'));
    expect(_q, contains(r'$Slug -ne "malta"'));
  });

  test('pilot does not rewire existing runners', () {
    expect(_batch, isNot(contains('malta_query_source')));
    expect(_single, isNot(contains('malta_query_source')));
    expect(_batch, isNot(contains('malta-elements')));
  });

  test('sequential: one tile and one request at a time', () {
    expect(_q, contains(r'foreach ($tile in $tiles)'));
    expect(_q, isNot(contains('Start-Job')));
    expect(_q, isNot(contains('-Parallel')));
    expect(_q, isNot(contains('Runspace')));
  });

  test('retry/backoff/429/5xx/timeout/cooldown/circuit-breaker present', () {
    for (final s in [
      'BaseDelaySec',
      'BackoffFactor',
      'MaxRetries',
      '429',
      'backoff',
      'TimeoutSec',
      'cooldown',
      'circuit breaker',
      'CircuitBreakerThreshold',
      'CooldownSec',
      'SimulatePrimaryFailure',
    ]) {
      expect(_q, contains(s));
    }
  });

  test('per-tile cache with revalidation, corrupt cache never trusted', () {
    expect(_q, contains('tile-'));
    expect(_q, contains('.meta.json'));
    expect(_q, contains('cache reuse'));
    expect(_q, contains('RefreshCache'));
    expect(_q, contains(r'querySha256 -ne $QueryHash'));
    expect(_q, contains(r'tileBbox -ne $Tile.bbox'));
  });

  test('no-partial-publish: tmp+rename only on full success, exit 1 else', () {
    expect(_q, contains('.tmp'));
    expect(_q, contains('Move-Item'));
    expect(_q, contains('INCOMPLETE'));
    expect(_q, contains('No canonical bundle published'));
    expect(_q, contains('exit 1'));
  });

  test('never writes manifest, never fabricates MD5', () {
    expect(_q, isNot(contains('worldwide-coverage.json')));
    expect(_q, isNot(contains('.md5')));
    expect(_q, contains('checksumNote'));
    expect(_q, contains('no MD5'));
  });

  test('provenance records every required field', () {
    for (final s in [
      'querySha256',
      'fallbackLevel',
      'retryCount',
      'retrievedAtUtc',
      'tileBbox',
      'returnedObjects',
      'rejectedByReason',
      'mergedArtifactSha256',
      'sourceMethod',
    ]) {
      expect(_q, contains(s));
    }
  });

  test('empty/incomplete responses are tile failures, not success', () {
    expect(_q, contains('empty elements array'));
    expect(_q, contains('zero valid elements'));
    expect(_q, contains('HTTP 200 is not success'));
  });

  test('downstream pipeline reused unchanged (elements shape -> ingest)', () {
    expect(_q, contains('ingest_services.dart --region malta'));
    expect(_q, contains(r'--from $OutElements'));
    // The Overpass element shape is preserved, never reshaped.
    expect(_q, contains('.center'));
    expect(_extract, contains('center: { lat:'));
    expect(_extract, contains('tags: n.tags'));
  });

  test('frozen contracts untouched', () {
    expect(_worker, contains('MAX_SPAN_DEG = 3'));
    expect(_q, isNot(contains('MAX_SPAN_DEG')));
    expect(_q, isNot(contains('wrangler')));
    expect(_q, isNot(contains('production')));
  });

  test('tiling: Malta .poly bbox is exactly 1 tile', () {
    final tiles = splitTiles(35.51985, 14.0, 36.33296, 14.8561, 1.0);
    expect(tiles, hasLength(1));
    expect(tiles.single.bbox, '35.519850,14.000000,36.332960,14.856100');
  });

  test('tiling: larger bbox tiles deterministically with exact cover', () {
    final a = splitTiles(0, 0, 2.5, 1.5, 1.0);
    final b = splitTiles(0, 0, 2.5, 1.5, 1.0);
    expect(a, hasLength(6)); // 3 rows x 2 cols
    expect(a.map((t) => t.bbox).toList(), b.map((t) => t.bbox).toList());
    for (final t in a) {
      expect(t.north - t.south, lessThanOrEqualTo(1.0 + 1e-9));
      expect(t.east - t.west, lessThanOrEqualTo(1.0 + 1e-9));
    }
    expect(a.first.south, 0);
    expect(a.first.west, 0);
    expect(a.last.north, 2.5);
    expect(a.last.east, 1.5);
    // Row-major contiguity: no gaps between rows.
    expect(a[2].north, a[4].south);
  });

  test('tiling: dateline-crossing bbox fails closed', () {
    expect(() => splitTiles(0, 170, 1, -170, 1.0), throwsArgumentError);
    expect(_q.toLowerCase(), contains('dateline'));
  });

  test('single-tile regions stay single (no array unwrapping)', () {
    // PowerShell unwraps single-element arrays on function return: without
    // the @() wrapper Malta (1 tile, 6 hashtable keys) reported "6 tiles".
    expect(_q, contains('@(Split-Tiles'));
  });

  test('query parity: tile template matches ingest_services _query', () {
    expect(nwrClauses(_q), nwrClauses(_ingest));
    expect(nwrClauses(_ingest), hasLength(17));
    // Structural: the tile bbox must sit AFTER each filter's closing
    // bracket (Overpass 400s it inside). The clause-set comparison above
    // normalises placeholders away, so pin the placement explicitly here:
    // every clause is a complete literal (nwr["..." closed before the bbox
    // is concatenated) and the single construction site appends the bbox
    // after the clause variable.
    expect(RegExp('nwr\\["').allMatches(_q), hasLength(17));
    expect(_q, contains(r'$c$TileBbox;'));
    expect(_q, isNot(contains('TileBbox}]')));
  });

  test(
    'query covers every VANTERA service category (Malta gap regression)',
    () {
      // 2026-09 Malta reconciliation: 44 electric + 3 propane PBF-only records
      // because the query lacked the charging/socket and propane clauses that
      // keep() (tool/pbf_extract/extract.js) admits and servicesFromTags
      // (packages/vantera_domain/lib/src/osm.dart) normalises. Every
      // keep()-admitted tag class must have a clause in BOTH query layers
      // (the parity test above pins the two layers together, so asserting
      // both here fails loudly whichever side loses a category next time).
      const dump = {
        'amenity=sanitary_dump_station',
        'sanitary_dump_station',
        'waste_disposal=chemical_toilet',
        'tourism=caravan_site',
      };
      const water = {
        'amenity=drinking_water',
        'amenity=water_point',
        'man_made=water_tap',
        'man_made=water_well',
        'amenity=fountain',
      };
      const propane = {
        'fuel:lpg=yes',
        'amenity=gas',
        'shop=gas',
        'fuel:propane=yes',
      };
      const electric = {
        'amenity=charging_station',
        'power_supply=yes',
        'socket:schuko',
        'socket:cee_blue',
      };
      final all = {...dump, ...water, ...propane, ...electric};
      expect(all, hasLength(17));
      expect(nwrClauses(_q), containsAll(all));
      expect(nwrClauses(_ingest), containsAll(all));
    },
  );

  test('merge: first-wins dedupe, type-then-id sort', () {
    final merged = mergeTiles([
      [
        {'type': 'way', 'id': 3, 'v': 'a'},
        {'type': 'node', 'id': 10, 'v': 'a'},
      ],
      [
        {'type': 'way', 'id': 3, 'v': 'b'},
        {'type': 'way', 'id': 2, 'v': 'a'},
      ],
    ]);
    expect(merged.map((e) => '${e['type']}/${e['id']}').toList(), [
      'node/10',
      'way/2',
      'way/3',
    ]);
    expect(merged.last['v'], 'a'); // first wins, partial repeat cannot clobber
  });

  test('completeness gate: 19/20 tiles is not complete', () {
    expect(complete(required: 20, ok: 20), isTrue);
    expect(complete(required: 20, ok: 19), isFalse);
    expect(complete(required: 1, ok: 0), isFalse);
  });
}
