// P16's ETL: OpenStreetMap → a versioned service-point bundle.
//
//   dart run tool/ingest_services.dart --region "Nouvelle-Aquitaine" \
//       --bbox 44.0,-1.5,46.0,1.5 --out build/services/nouvelle-aquitaine.ndjson
//
//   dart run tool/ingest_services.dart --region test --bbox 0,0,1,1 \
//       --from test/fixtures/overpass_sample.json --out /dev/stdout
//
// `--from` reads a saved Overpass response instead of the network. That is how
// CI runs it — the build must not depend on a public API being up, and the
// normalisation is the part worth testing anyway.
//
// **Licence compliance is not optional and not deferred.** Every record carries
// its licence, the manifest carries the attribution line the UI must show, and
// `docs/data/service-sources.md` records the obligations per source and the
// refresh cadence. Overpass is rate limited and asks to be treated gently: this
// makes one request per run and identifies itself.
import 'dart:convert';
import 'dart:io';

import 'package:vantera_domain/vantera_domain.dart';

/// Overpass mirrors. Tried in order — the main instance is frequently at
/// capacity, and a failed refresh is a stale map.
const _endpoints = [
  'https://overpass-api.de/api/interpreter',
  'https://overpass.kumi.systems/api/interpreter',
];

const _userAgent = 'vantera-etl/1 (+https://github.com/vantera/van_app)';

/// What the attribution control and every detail screen must say.
const _attribution = {'ODbL-1.0': '© OpenStreetMap contributors'};

/// Over-fetch deliberately: the query stays readable and stable, and
/// `servicesFromTags` decides what actually counts. An Overpass query tuned to
/// return exactly the right elements is a query that silently stops returning
/// a category the day someone retags it.
String _query(String bbox) =>
    '''
[out:json][timeout:180];
(
  nwr["amenity"="sanitary_dump_station"]($bbox);
  nwr["sanitary_dump_station"]($bbox);
  nwr["waste_disposal"="chemical_toilet"]($bbox);
  nwr["amenity"="drinking_water"]($bbox);
  nwr["amenity"="water_point"]($bbox);
  nwr["man_made"="water_tap"]($bbox);
  nwr["man_made"="water_well"]($bbox);
  nwr["amenity"="fountain"]($bbox);
  nwr["fuel:lpg"="yes"]($bbox);
  nwr["amenity"="gas"]($bbox);
  nwr["shop"="gas"]($bbox);
  nwr["fuel:propane"="yes"]($bbox);
  nwr["amenity"="charging_station"]($bbox);
  nwr["power_supply"="yes"]($bbox);
  nwr["socket:schuko"]($bbox);
  nwr["socket:cee_blue"]($bbox);
  nwr["tourism"="caravan_site"]($bbox);
);
out center tags;
''';

Future<int> main(List<String> argv) async {
  final args = _parseArgs(argv);
  final region = args['region'];
  final bbox = args['bbox'];
  final out = args['out'];

  if (region == null || bbox == null || out == null) {
    stderr.writeln(
      'usage: ingest_services.dart --region NAME '
      '--bbox minLat,minLon,maxLat,maxLon --out FILE [--from RESPONSE.json]',
    );
    return 2;
  }

  final box = _parseBbox(bbox);
  if (box == null) {
    stderr.writeln('--bbox must be minLat,minLon,maxLat,maxLon');
    return 2;
  }

  final String body;
  if (args['from'] case final path?) {
    body = File(path).readAsStringSync();
  } else {
    final fetched = await _fetch(box);
    if (fetched == null) return 1;
    body = fetched;
  }

  // The build stamp, not `DateTime.now()` scattered through the loop: every
  // record in one bundle must carry one timestamp, or "updated since" queries
  // against it straddle the run.
  final builtAt = DateTime.now().toUtc();

  final elements =
      (jsonDecode(body) as Map<String, Object?>)['elements'] as List? ??
      const [];

  final records = <String, ServiceRecord>{};
  var skipped = 0;
  for (final raw in elements) {
    final e = raw as Map<String, Object?>;
    // Ways and relations come back with a `center`; nodes with lat/lon.
    final centre = e['center'] as Map<String, Object?>?;
    final lat = (e['lat'] ?? centre?['lat']) as num?;
    final lon = (e['lon'] ?? centre?['lon']) as num?;
    final tags = (e['tags'] as Map?)?.cast<String, String>();
    if (lat == null || lon == null || tags == null) {
      skipped++;
      continue;
    }

    final record = recordFromElement(
      type: e['type'] as String? ?? 'node',
      id: (e['id']! as num).toInt(),
      lat: lat.toDouble(),
      lon: lon.toDouble(),
      tags: tags,
      builtAt: builtAt,
    );
    if (record == null) {
      skipped++;
      continue;
    }
    // Keyed, not appended: Overpass returns an element once per matching
    // clause, and the query above overlaps on purpose.
    //
    // First wins, rather than last. The repeats carry the same tags in
    // practice, but "first" is the only policy under which a truncated or
    // partial repeat cannot silently overwrite a complete record.
    records.putIfAbsent(record.id, () => record);
  }

  final sorted = records.values.toList()..sort((a, b) => a.id.compareTo(b.id));

  final manifest = BundleManifest(
    region: region,
    builtAt: builtAt,
    count: sorted.length,
    bbox: box,
    attribution: _attribution,
  );

  final sink = StringBuffer(encodeBundleLine(manifest));
  for (final r in sorted) {
    sink.write(encodeBundleLine(r));
  }

  if (out == '-' || out == '/dev/stdout') {
    stdout.write(sink);
  } else {
    File(out)
      ..createSync(recursive: true)
      ..writeAsStringSync(sink.toString());
  }

  stderr.writeln(
    '$region: ${sorted.length} stops, $skipped elements ignored '
    '(${_histogram(sorted)})',
  );
  return 0;
}

String _histogram(List<ServiceRecord> records) {
  final counts = <String, int>{};
  for (final r in records) {
    for (final s in r.services) {
      counts.update(s, (n) => n + 1, ifAbsent: () => 1);
    }
  }
  final keys = counts.keys.toList()..sort();
  return keys.map((k) => '$k ${counts[k]}').join(', ');
}

Future<String?> _fetch(
  ({double minLat, double minLon, double maxLat, double maxLon}) box,
) async {
  final bbox = '${box.minLat},${box.minLon},${box.maxLat},${box.maxLon}';
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    for (final endpoint in _endpoints) {
      try {
        final request = await client.postUrl(Uri.parse(endpoint));
        request.headers
          ..set(HttpHeaders.userAgentHeader, _userAgent)
          ..contentType = ContentType(
            'application',
            'x-www-form-urlencoded',
            charset: 'utf-8',
          );
        request.write('data=${Uri.encodeQueryComponent(_query(bbox))}');

        final response = await request.close().timeout(
          const Duration(minutes: 4),
        );
        if (response.statusCode != HttpStatus.ok) {
          stderr.writeln('$endpoint: HTTP ${response.statusCode}');
          await response.drain<void>();
          continue;
        }
        return await response.transform(utf8.decoder).join();
      } on Object catch (e) {
        stderr.writeln('$endpoint: $e');
      }
    }
    stderr.writeln('every Overpass mirror failed; nothing was written');
    return null;
  } finally {
    client.close(force: true);
  }
}

({double minLat, double minLon, double maxLat, double maxLon})? _parseBbox(
  String s,
) {
  final parts = s.split(',').map((p) => double.tryParse(p.trim())).toList();
  if (parts.length != 4 || parts.any((p) => p == null)) return null;
  final [a, b, c, d] = parts.cast<double>();
  // Normalised rather than rejected: a bbox typed corner-first is a typo, and
  // the fix is obvious and safe.
  return (
    minLat: a < c ? a : c,
    minLon: b < d ? b : d,
    maxLat: a < c ? c : a,
    maxLon: b < d ? d : b,
  );
}

Map<String, String> _parseArgs(List<String> argv) {
  final out = <String, String>{};
  for (var i = 0; i < argv.length - 1; i++) {
    if (argv[i].startsWith('--')) out[argv[i].substring(2)] = argv[i + 1];
  }
  return out;
}
