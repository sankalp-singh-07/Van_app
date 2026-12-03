/// Worldwide resilient source selection contract.
///
/// Static pins on tool/worldwide_process.ps1, tool/worldwide_batch.ps1 and
/// tool/worldwide_query_source.ps1 plus pure-Dart mirrors of the
/// safety-critical logic (preference order, completeness gate, merge
/// policy, query parity with ingest_services.dart). In-memory/temp only:
/// these tests NEVER touch the network, NEVER write
/// data/worldwide-coverage.json, NEVER touch D1/R2, NEVER touch production.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String get _query => File('tool/worldwide_query_source.ps1').readAsStringSync();
String get _single => File('tool/worldwide_process.ps1').readAsStringSync();
String get _batch => File('tool/worldwide_batch.ps1').readAsStringSync();
String get _ingest => File('tool/ingest_services.dart').readAsStringSync();
String get _worker => File('workers/src/service.ts').readAsStringSync();
String get _extract => File('tool/pbf_extract/extract.js').readAsStringSync();

// --- pure-Dart mirrors -------------------------------------------------------

class Tile {
  final double south, west, north, east;
  const Tile(this.south, this.west, this.north, this.east);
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

/// Preference-order mirror: query primary -> query fallback(s) -> PBF ->
/// fail closed (stay queued).
String selectSource({
  required bool queryPrimaryOk,
  required bool queryFallbackOk,
  required bool pbfOk,
}) {
  if (queryPrimaryOk) return 'overpass-tile-query:level-0';
  if (queryFallbackOk) return 'overpass-tile-query:level-1+';
  if (pbfOk) return 'geofabrik-pbf';
  return 'queued-fail-closed';
}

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
  test('1. primary query success is the normal path', () {
    // Query-first: the single-unit contract attempts the query layer
    // BEFORE any PBF download, and accepts it only on exit 0 + elements
    // + provenance (HTTP 200 alone is never success).
    final sel = _single.indexOf('source selection: query-first');
    expect(sel, isNot(-1));
    final dl = _single.indexOf('Step "1/18" "download');
    expect(dl, greaterThan(sel));
    expect(_single, contains('tool/worldwide_query_source.ps1'));
    expect(_single, contains('source selected: method='));
    expect(
      selectSource(queryPrimaryOk: true, queryFallbackOk: false, pbfOk: true),
      'overpass-tile-query:level-0',
    );
  });

  test('2. primary failure falls over to the alternate query endpoint', () {
    // Ordered endpoints: primaries at level 0, alternates at level 1+,
    // deterministic order, per-tile fallbackLevel recorded.
    expect(_query, contains('PrimaryEndpoints'));
    expect(_query, contains('FallbackEndpoints'));
    expect(_query, contains('level = 0'));
    expect(_query, contains(r'level = $lvl'));
    expect(_query, contains('SimulatePrimaryFailure'));
    expect(_query, contains('fallbackLevel'));
    expect(_query, contains('in cooldown, skipping'));
    expect(
      selectSource(queryPrimaryOk: false, queryFallbackOk: true, pbfOk: true),
      'overpass-tile-query:level-1+',
    );
  });

  test('3. all query sources failure falls back to the PBF pipeline', () {
    // The PBF path is retained, not removed: download + MD5 + size guard
    // + Drive archive + bounded-memory extract all still present, gated
    // behind query failure with a recorded fallback reason.
    expect(_single, contains('proceeding to PBF fallback'));
    expect(_single, contains('fallbackReason'));
    expect(_single, contains(r'Save-UrlRobust -Url $srcUrl -OutFile $pbf'));
    expect(_single, contains(r'Save-UrlRobust -Url "$srcUrl.md5"'));
    expect(_single, contains('checksum mismatch'));
    expect(
      _single,
      contains(r'node tool/pbf_extract/extract.js --in $pbf --out $elements'),
    );
    expect(
      selectSource(queryPrimaryOk: false, queryFallbackOk: false, pbfOk: true),
      'geofabrik-pbf',
    );
    expect(
      selectSource(queryPrimaryOk: false, queryFallbackOk: false, pbfOk: false),
      'queued-fail-closed',
    );
  });

  test('4. partial tile failure cannot publish', () {
    // Both layers gate on completeness: query requires every tile,
    // the unit requires the selected source to be fully valid.
    expect(_query, contains('INCOMPLETE'));
    expect(_query, contains('No canonical bundle published'));
    expect(_query, contains('exit 1'));
    expect(_query, contains('.tmp'));
    expect(_query, contains('Move-Item'));
    expect(_single, contains('query-source produced no'));
    expect(_single, contains('query-source elements empty'));
    expect(complete(required: 20, ok: 20), isTrue);
    expect(complete(required: 20, ok: 19), isFalse);
    expect(complete(required: 1, ok: 0), isFalse);
  });

  test(
    '5. successful per-tile cache is reused, corrupt cache never trusted',
    () {
      expect(_query, contains('tile-'));
      expect(_query, contains('.meta.json'));
      expect(_query, contains('cache reuse'));
      expect(_query, contains('RefreshCache'));
      expect(_query, contains(r'querySha256 -ne $QueryHash'));
      expect(_query, contains(r'tileBbox -ne $Tile.bbox'));
      // Valid-only writes: the tile body/meta move into place only after a
      // validated fetch; revalidation happens on every cache hit.
      expect(_query, contains('Read-ValidTileCache'));
      expect(_query, contains('Test-TileBody'));
      // The unit-level cleanup keeps the tile cache (reuse across reruns).
      expect(_single, contains('query tile cache'));
      expect(_single, contains('retained'));
    },
  );

  test('6. deterministic output: tiling, merge, ordering', () {
    // Deterministic tiling: row-major exact cover, clamped last row/col.
    final a = splitTiles(0, 0, 2.5, 1.5, 1.0);
    final b = splitTiles(0, 0, 2.5, 1.5, 1.0);
    expect(a, hasLength(6));
    expect(
      a.map((t) => '${t.south},${t.west},${t.north},${t.east}').toList(),
      b.map((t) => '${t.south},${t.west},${t.north},${t.east}').toList(),
    );
    expect(() => splitTiles(0, 170, 1, -170, 1.0), throwsArgumentError);
    // Deterministic merge: first-wins dedupe, type-then-id sort.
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
    expect(merged.last['v'], 'a');
    // Script pins: sequential tiles, @() single-tile guard, sorted merge.
    expect(_query, contains(r'foreach ($tile in $tiles)'));
    expect(_query, contains('@(Split-Tiles'));
    expect(_query, isNot(contains('Start-Job')));
    expect(_query, isNot(contains('-Parallel')));
    expect(_single, contains('sequential'));
  });

  test('7. provenance records the actual source and fallback', () {
    // Unit-level source-selection abstraction: every required field.
    for (final s in [
      'selectedSourceMethod',
      'endpoint',
      'fallbackLevel',
      'tileCount',
      'successfulTiles',
      'failedTiles',
      'queryHashes',
      'retrievalTimestamps',
      'artifactSha256',
      'fallbackReason',
      'source-selection.json',
    ]) {
      expect(_single, contains(s));
    }
    // Query-layer provenance: every required field.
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
      expect(_query, contains(s));
    }
    // Batch persists the selection into the manifest (never a bare MD5).
    for (final s in [
      'sourceMethod',
      'sourceEndpoint',
      'fallbackLevel',
      'fallbackReason',
      'queryArtifactSha256',
    ]) {
      expect(_batch, contains(s));
    }
    expect(_batch, contains('never fabricate an MD5'));
  });

  test('8. app-facing downstream consumption is identical', () {
    // Same elements shape -> same normalize -> same chunks -> same D1/API/
    // R2/HTTP/parser gates regardless of source. The query script must not
    // reshape elements; the unit must not fork downstream by source.
    expect(_query, contains('.center'));
    expect(_extract, contains('center: { lat:'));
    expect(
      _single,
      contains(
        r'dart run tool/ingest_services.dart --region $RegionLabel --bbox $Bbox --out $ndjson --from $elements',
      ),
    );
    expect(_single, contains('bundle_to_d1.dart'));
    expect(_single, contains('--remote'));
    expect(_single, contains('vantera-bundles-staging'));
    expect(_single, contains(r'$MaxSpanDeg = 3'));
    expect(_worker, contains('MAX_SPAN_DEG = 3'));
    expect(_single, contains('byte mismatch'));
    expect(_single, contains('ODbL'));
    // Query parity: tile template matches ingest_services _query (17 clauses,
    // bbox appended AFTER each filter's closing bracket).
    expect(nwrClauses(_query), nwrClauses(_ingest));
    expect(nwrClauses(_ingest), hasLength(17));
    expect(_query, contains(r'$c$TileBbox;'));
    // Verification reads tolerate staging cold starts (bounded retry, same
    // URL/assertions, fail-closed); success criteria never weakened.
    expect(_single, contains('API spot-check attempt'));
    expect(_single, contains('failed after 4 attempts'));
  });

  test('9. a PBF-sourced region behaves exactly as before', () {
    // Opt-out flags force the legacy path; the PBF steps keep their exact
    // legacy semantics including the extractor exit-code gate and the real
    // source checksum (query path never fabricates one).
    expect(_single, contains('SkipQuerySource'));
    expect(_single, contains('ForcePbfSource'));
    expect(_single, contains('PBF fallback path'));
    expect(_single, contains('not removed'));
    final call = _single.indexOf(
      r'node tool/pbf_extract/extract.js --in $pbf --out $elements',
    );
    expect(call, isNot(-1));
    expect(_single.indexOf(r'if ($LASTEXITCODE -ne 0)', call), isNot(-1));
    expect(_single, contains(r'md5=$actual'));
    expect(_single, contains('never fabricated'));
    expect(_single, contains(r'checksum ok: $actual'));
    expect(_single, contains('single PBF > 10 GB'));
    expect(_batch, contains('ForcePbfSource'));
    // D1 count reads are retried, never read as zero, fail closed.
    expect(_single, contains('Get-D1Count'));
    expect(_single, contains('never assuming zero'));
  });
}
