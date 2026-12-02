// Publishes ETL bundles to R2 without anyone hand-uploading files.
//
//   dart run tool/ingest_services.dart --region NAME --bbox a,b,c,d \
//       --out build/services/
//   dart run tool/publish_bundles.dart --dir build/services --out build/r2
//
// Verifies every bundle (manifest first line parses, record count matches,
// every record decodes), copies the verified files next to a versioned
// `manifest.json` index, and prints ONE shell loop that uploads the lot.
// The loop is printed rather than executed: publishing must be unable to
// destroy, so this tool never creates buckets and never deletes objects —
// `wrangler r2 object put` only ever overwrites the key it names, and its
// own errors (missing bucket, bad login) surface as wrangler's, not ours.
//
// Compatibility: file names are the pipeline's `<slug>.ndjson` names,
// preserved byte for byte — the client resolves them through `manifest.json`
// (see `bundle_index.dart`), so published bundles keep working as the index
// grows.
import 'dart:convert';
import 'dart:io';

import 'package:vantera_domain/vantera_domain.dart';

/// The manifest index version. Bumped when the index shape changes; readers
/// that do not recognise the version refuse it rather than guessing — the
/// same rule as the bundle format itself.
const kManifestFormat = 1;

Future<int> main(List<String> argv) async {
  final args = _parseArgs(argv);
  final dir = args['dir'];
  final out = args['out'];
  if (dir == null || out == null) {
    stderr.writeln(
      'usage: publish_bundles.dart --dir build/services '
      '--out build/r2',
    );
    return 2;
  }

  final inputs =
      Directory(dir)
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.ndjson'))
          .toList()
        ..sort((a, b) => a.path.compareTo(b.path));
  if (inputs.isEmpty) {
    stderr.writeln('no .ndjson bundles in $dir — run ingest_services first');
    return 1;
  }

  final staged = Directory(out)..createSync(recursive: true);
  final files = <Map<String, Object?>>[];
  for (final input in inputs) {
    final lines = input.readAsLinesSync();
    final BundleManifest manifest;
    final List<ServiceRecord> records;
    try {
      final bundle = decodeBundle(lines);
      manifest = bundle.manifest;
      records = bundle.records;
      if (bundle.skipped > 0) {
        stderr.writeln('${input.path}: ${bundle.skipped} bad rows skipped');
      }
    } on Object catch (e) {
      // A corrupt bundle must not publish. Fail loudly here, in the tool,
      // rather than shipping a region that downloads as nothing.
      stderr.writeln('${input.path}: unpublishable ($e)');
      return 1;
    }
    if (manifest.count != records.length) {
      stderr.writeln(
        '${input.path}: manifest says ${manifest.count} but holds '
        '${records.length} — refusing to publish a lying index',
      );
      return 1;
    }

    final name = input.uri.pathSegments.last;
    File('${staged.path}/$name').writeAsBytesSync(input.readAsBytesSync());
    files.add({
      'name': name,
      'region': manifest.region,
      'count': records.length,
      'bbox': [
        manifest.bbox.minLat,
        manifest.bbox.minLon,
        manifest.bbox.maxLat,
        manifest.bbox.maxLon,
      ],
      'bytes': input.lengthSync(),
    });
    stderr.writeln('$name: ${records.length} stops verified');
  }

  File('${staged.path}/manifest.json').writeAsStringSync(
    '${jsonEncode({'format': kManifestFormat, 'builtAt': DateTime.now().toUtc().toIso8601String(), 'files': files})}\n',
  );

  // One paste, not hundreds of uploads. The bucket is a human step (see
  // docs/qa/cloudflare-deployment.md) — if it does not exist this fails
  // with wrangler's error, having changed nothing. `--remote` is required:
  // without it wrangler writes to local dev storage and the Worker keeps
  // serving the old remote objects.
  stdout.writeln(
    'BUCKET=vantera-bundles-staging; '
    'for f in $out/manifest.json $out/*.ndjson; do '
    'wrangler r2 object put \$BUCKET/bundles/v1/\$(basename \$f) '
    '--file \$f --remote; done',
  );
  return 0;
}

Map<String, String> _parseArgs(List<String> argv) {
  final out = <String, String>{};
  for (var i = 0; i < argv.length - 1; i++) {
    if (argv[i].startsWith('--')) out[argv[i].substring(2)] = argv[i + 1];
  }
  return out;
}
