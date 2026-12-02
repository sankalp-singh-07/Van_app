// Projects an ETL bundle into D1 SQL for `service_points`.
//
//   dart run tool/bundle_to_d1.dart --in build/services/ci.ndjson \
//       --out build/d1/ci.sql
//   wrangler d1 execute vantera-staging --remote --file=build/d1/ci-1.sql
//
// `--out` names the stem: one file is written per `--chunk` rows of input
// (`ci-1.sql`, `ci-2.sql`, …), each a single D1 batch the operator loads and
// row-count-checks independently.
//
// The same bundle the app downloads from R2 is the input here, decoded with
// the same `decodeBundle` the app reads — one normalisation, two sinks, so
// the staging import proves the planet pipeline's shape on five rows before
// anybody runs it on five million.
//
// Idempotent and resumable by construction: rows upsert on the stable
// `osm:*` id, re-running a file converges rather than duplicates, and each
// emitted file is bounded (`--chunk`, default 500) so a failed file is
// retried alone. A re-import never touches the community's
// columns (`confirmations`, `last_confirmed_at`, `blocked_at`) — those
// arrive via `service_reports`, and a refresh resetting them would silently
// un-confirm every stop on the map.
//
// Explicit `BEGIN`/`COMMIT` is deliberately NOT emitted: `wrangler d1
// execute --remote --file` rejects transaction-control statements, and each
// file already executes as one D1 batch.
//
// This tool writes SQL and verifies bundles. It never touches the network
// and never touches a database: the `wrangler d1 execute` above stays a
// human step, one chunk file at a time with a row-count check after each.
import 'dart:io';

import 'package:vantera/data/geohash.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Server `service_points` rows per emitted file. Small enough that one
/// `wrangler d1 execute` stays well under D1's per-request limits, large
/// enough that a region is a handful of files rather than thousands.
const _defaultChunk = 500;

Future<int> main(List<String> argv) async {
  final args = _parseArgs(argv);
  final input = args['in'];
  final out = args['out'];
  if (input == null || out == null) {
    stderr.writeln(
      'usage: bundle_to_d1.dart --in build/services/REGION.ndjson '
      '--out build/d1/REGION.sql [--chunk 500]',
    );
    return 2;
  }
  final chunk = int.tryParse(args['chunk'] ?? '$_defaultChunk');
  if (chunk == null || chunk <= 0) {
    stderr.writeln('--chunk must be a positive integer');
    return 2;
  }

  final lines = File(input).readAsLinesSync();
  late final BundleManifest manifest;
  late final List<ServiceRecord> records;
  try {
    final bundle = decodeBundle(lines);
    manifest = bundle.manifest;
    records = bundle.records;
    if (bundle.skipped > 0) {
      stderr.writeln('$input: ${bundle.skipped} bad rows skipped');
    }
  } on Object catch (e) {
    stderr.writeln('$input: unpublishable ($e)');
    return 1;
  }
  if (manifest.count != records.length) {
    stderr.writeln(
      '$input: manifest says ${manifest.count} but holds '
      '${records.length} — refusing to project a lying index',
    );
    return 1;
  }

  // Pre-commit validation: every row the SQL touches is checked before any
  // statement is emitted, so a malformed bundle fails here, in the tool,
  // rather than halfway through a `wrangler d1 execute`. Counts are reported
  // on stderr — the operator compares them against the previous load before
  // running each chunk file (see docs/service-staging.md).
  final ids = <String>{};
  final serviceCounts = <String, int>{};
  for (final r in records) {
    if (!RegExp(r'^osm:(node|way|relation)/\d+$').hasMatch(r.id)) {
      stderr.writeln('$input: bad id ${r.id} — refusing to project');
      return 1;
    }
    if (r.lat < -90 || r.lat > 90 || r.lon < -180 || r.lon > 180) {
      stderr.writeln('$input: ${r.id} out of range (${r.lat},${r.lon})');
      return 1;
    }
    if (r.name.isEmpty || r.services.isEmpty) {
      stderr.writeln('$input: ${r.id} missing name/services — refusing');
      return 1;
    }
    // ingest_services.dart dedups by id upstream; a duplicate here means a
    // hand-built bundle, and silently emitting two upserts for one id would
    // hide whichever row loses.
    if (!ids.add(r.id)) {
      stderr.writeln('$input: duplicate id ${r.id} — refusing to project');
      return 1;
    }
    for (final s in r.services) {
      serviceCounts.update(s, (n) => n + 1, ifAbsent: () => 1);
    }
  }

  // One file per chunk: `wrangler d1 execute --remote --file` rejects
  // explicit BEGIN/COMMIT, so each file is one D1 batch — bounded in size by
  // --chunk, loaded and row-count-checked independently, retried alone on
  // failure. `--out` is the stem; files are `<stem>-1.sql`, `<stem>-2.sql`, …
  final dot = out.lastIndexOf('.');
  final stem = dot < 0 ? out : out.substring(0, dot);
  final ext = dot < 0 ? '.sql' : out.substring(dot);
  final chunks = (records.length / chunk).ceil();
  for (var c = 0; c < chunks; c++) {
    final rows = records.skip(c * chunk).take(chunk).toList();
    final buf = StringBuffer()
      ..writeln(
        '-- ${manifest.region} chunk ${c + 1}/$chunks: '
        '${rows.length} service_points rows',
      )
      ..writeln(
        '-- from $input, built ${manifest.builtAt.toUtc().toIso8601String()}',
      )
      ..writeln('-- Idempotent: re-running converges (stable osm:* ids).')
      ..writeln(
        '-- Safe: community columns are never written, only preserved.',
      );
    for (final r in rows) {
      buf.writeln('${_upsert(r)};');
    }
    // The check the operator runs after every chunk file (see
    // docs/service-staging.md): the count must grow by exactly the chunk's
    // rows on first load and stay put on re-runs.
    buf.writeln('-- verify: SELECT COUNT(*) FROM service_points;');

    final name = '$stem-${c + 1}$ext';
    File(name)
      ..createSync(recursive: true)
      ..writeAsStringSync(buf.toString());
  }
  final services = serviceCounts.keys.toList()..sort();
  stderr.writeln(
    '${manifest.region}: ${records.length} rows -> $stem-1$ext'
    '${chunks > 1 ? ' … $stem-$chunks$ext' : ''} '
    '($chunks file${chunks == 1 ? '' : 's'}; '
    '${services.map((k) => '$k ${serviceCounts[k]}').join(', ')})',
  );
  return 0;
}

/// One row, or an update of the OSM-owned columns when the id exists.
///
/// `ON CONFLICT DO UPDATE` lists every column the bundle owns and none it
/// does not: `confirmations`, `last_confirmed_at` and `blocked_at` keep
/// whatever the community reported, even across a full refresh.
String _upsert(ServiceRecord r) {
  String lit(String s) => "'${s.replaceAll("'", "''")}'";
  String num(Object? v) => v == null ? 'NULL' : '$v';
  final services = r.services.isEmpty
      ? ''
      // Must match `ServiceBundleRepo.encodeServices` byte for byte:
      // sorted, comma-delimited on both ends, so the client's filters read
      // server rows and bundle rows identically.
      : ',${(r.services.toList()..sort()).join(',')},';
  final values = [
    lit(r.id),
    lit(r.name),
    num(r.lat),
    num(r.lon),
    // Same 3-character prefix the staging fixture uses (`u09`, `dr5`):
    // an index range scan, not a table scan with arithmetic.
    lit(geohash(r.lat, r.lon, precision: 3)),
    lit(services),
    num(r.isFree ? 1 : 0),
    num(r.heightBarrierCm),
    'NULL', // last_confirmed_at: reports own this, not bundles.
    '0', // confirmations: counted up from reports, never reset here.
    'NULL', // blocked_at: moderation state, never a refresh artefact.
    lit(r.source),
    lit(r.licence),
    lit(r.updatedAt.toUtc().toIso8601String()),
  ].join(', ');
  return 'INSERT INTO service_points (id, name, lat, lon, cell, services, '
      'is_free, height_barrier_cm, last_confirmed_at, confirmations, '
      'blocked_at, source, licence, updated_at) VALUES ($values) '
      'ON CONFLICT(id) DO UPDATE SET '
      'name=excluded.name, lat=excluded.lat, lon=excluded.lon, '
      'cell=excluded.cell, services=excluded.services, '
      'is_free=excluded.is_free, '
      'height_barrier_cm=excluded.height_barrier_cm, '
      'source=excluded.source, licence=excluded.licence, '
      'updated_at=excluded.updated_at';
}

Map<String, String> _parseArgs(List<String> argv) {
  final out = <String, String>{};
  for (var i = 0; i < argv.length - 1; i++) {
    if (argv[i].startsWith('--')) out[argv[i].substring(2)] = argv[i + 1];
  }
  return out;
}
