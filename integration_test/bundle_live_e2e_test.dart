// LIVE E2E — DB-path proof (manifest → resolve → fetch → parse → upsert →
// inBox) on device through the real app classes. Scope: the persistence path
// only (≤3-row sample per region); map render, download-sheet phases,
// forecast warm, and empty-state copy are NOT covered here.
//
// Chain proven per case: BBox selection -> HttpServiceBundleSource.loadInto
// (indexUrl -> parseBundleIndex -> resolveBundleName -> fileUrl) -> prod R2 ->
// NDJSON -> ServiceBundleRepo.load (decodeBundle -> upsert) -> ServiceRepo.inBox.
//
// Run on the emulator (Medium_Phone_API_36.0):
//   flutter test -d emulator-5554 integration_test/bundle_live_e2e_test.dart \
//     --dart-define=VANTERA_BUNDLE_URL=https://vantera-api.faides-sidd.workers.dev/bundles/v1
//
// The fetch wrappers below use real sockets (same timeouts as _getLines /
// _getIndex) and only add logging + byte counting; every URL, name and parse
// goes through the app's own statics and the domain's own functions.
library;

import 'dart:convert';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/weather_api.dart';
import 'package:vantera/features/map/bundle_source.dart';
import 'package:vantera/repo/forecast_repo.dart';
import 'package:vantera/repo/service_bundle_repo.dart';
import 'package:vantera/repo/service_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

const _prodBase = 'https://vantera-api.faides-sidd.workers.dev/bundles/v1';

String get _base {
  const defined = String.fromEnvironment('VANTERA_BUNDLE_URL');
  return defined.isEmpty ? _prodBase : defined;
}

// (label, box, expected slug or null, lat range, lon range)
const _cases = [
  (
    label: 'georgia-country',
    box: (minLat: 41.5, minLon: 40.5, maxLat: 43.0, maxLon: 46.0),
    slug: 'georgia.ndjson',
    lat: (41.0, 44.0),
    lon: (39.0, 47.0),
  ),
  (
    label: 'us-georgia',
    box: (minLat: 31.0, minLon: -84.5, maxLat: 34.0, maxLon: -81.5),
    slug: 'us-georgia.ndjson', // prod index row fixed 2026-09-20: US bbox, resolution succeeds
    lat: (30.0, 35.5),
    lon: (-86.0, -80.0),
  ),
  (
    label: 'rwanda',
    box: (minLat: -2.5, minLon: 29.0, maxLat: -1.5, maxLon: 30.5),
    slug: 'rwanda.ndjson',
    lat: (-3.0, -1.0),
    lon: (28.0, 31.0),
  ),
  (
    label: 'us-oregon',
    box: (minLat: 42.5, minLon: -124.0, maxLat: 45.5, maxLon: -117.0),
    slug: 'us-oregon.ndjson',
    lat: (41.0, 47.0),
    lon: (-127.0, -116.0),
  ),
  (
    label: 'seychelles',
    box: (minLat: -6.0, minLon: 46.0, maxLat: -4.0, maxLon: 56.0),
    slug: 'seychelles.ndjson',
    lat: (-13.0, -3.0),
    lon: (45.0, 58.0),
  ),
];

final _requestedFileUrls = <String>[];

Future<List<BundleIndexEntry>> _loggedIndex(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final req = await client.getUrl(url);
    final res = await req.close().timeout(const Duration(seconds: 60));
    final body = await res.transform(utf8.decoder).join().timeout(
      const Duration(seconds: 60),
    );
    // ignore: avoid_print
    print('E2E indexUrl=$url status=${res.statusCode} bytes=${body.length}');
    if (res.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${res.statusCode}', uri: url);
    }
    return parseBundleIndex(jsonDecode(body));
  } finally {
    client.close(force: true);
  }
}

final _firstLines = <String, List<String>>{};
final _fileBytes = <String, int>{};
final _fileStatus = <String, int>{};

Stream<String> _loggedLines(Uri url) async* {
  _requestedFileUrls.add(url.toString());
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final req = await client.getUrl(url);
    final res = await req.close().timeout(const Duration(seconds: 60));
    final bytes = <int>[];
    await for (final chunk in res.timeout(const Duration(seconds: 60))) {
      bytes.addAll(chunk);
    }
    _fileBytes[url.toString()] = bytes.length;
    _fileStatus[url.toString()] = res.statusCode;
    // ignore: avoid_print
    print('E2E fileUrl=$url status=${res.statusCode} bytes=${bytes.length}');
    if (res.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${res.statusCode}', uri: url);
    }
    final text = utf8.decode(bytes);
    final lines = const LineSplitter().convert(text);
    _firstLines[url.toString()] = lines.take(4).toList();
    for (final line in lines) {
      yield line;
    }
  } finally {
    client.close(force: true);
  }
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('live prod bundle E2E on device', (tester) async {
    // ignore: avoid_print
    print('E2E baseUrl=$_base');
    expect(_base, _prodBase, reason: 'must run production-configured');

    final db = AppDb.forTesting(NativeDatabase.memory());
    addTearDown(db.close);
    final source = HttpServiceBundleSource(
      bundles: ServiceBundleRepo(db),
      services: ServiceRepo(db),
      forecast: ForecastRepo(db),
      weather: const OpenMeteo(),
      fetchIndex: _loggedIndex,
      fetchLines: _loggedLines,
      baseUrl: _base,
    );
    final services = ServiceRepo(db);

    for (final c in _cases) {
      final BBox box = (
        minLat: c.box.minLat,
        minLon: c.box.minLon,
        maxLat: c.box.maxLat,
        maxLon: c.box.maxLon,
      );
      if (c.slug == null) {
        // Null-resolution path (historically US Georgia when prod index row
        // carried the Caucasus bbox; fixed 2026-09-20): canonical
        // resolution must answer null -> visible StateError, never a
        // neighbour's bundle.
        Object? error;
        try {
          await source.loadInto(box);
        } on Object catch (e) {
          error = e;
        }
        // ignore: avoid_print
        print('E2E case=${c.label} resolution=null error=$error');
        expect(error, isStateError, reason: '${c.label} must fail visibly');

        // The published file itself is correct: fetch it by canonical name.
        final direct = HttpServiceBundleSource.fileUrl(_base, 'us-georgia.ndjson');
        final lines = await _loggedLines(direct).toList();
        final bundle = decodeBundle(lines);
        final manifest = jsonDecode(lines.first) as Map<String, Object?>;
        // ignore: avoid_print
        print(
          'E2E case=${c.label} direct=$direct '
          'status=${_fileStatus[direct.toString()]} '
          'bytes=${_fileBytes[direct.toString()]} '
          'manifest=${lines.first}',
        );
        expect(bundle.records.length, 1001);
        final bbox = (manifest['bbox'] as List).cast<num>();
        expect(bbox[0].toDouble(), closeTo(30.35, 0.01));
        expect(bbox[1].toDouble(), closeTo(-85.6, 0.01));
        var inside = 0;
        for (final line in lines.skip(1).take(50)) {
          final r = jsonDecode(line) as Map<String, Object?>;
          final lat = (r['lat'] as num).toDouble();
          final lon = (r['lon'] as num).toDouble();
          if (lat >= c.lat.$1 && lat <= c.lat.$2 && lon >= c.lon.$1 && lon <= c.lon.$2) {
            inside++;
          }
        }
        // ignore: avoid_print
        print('E2E case=${c.label} sampled US-coords inside=$inside/50');
        expect(inside, 50);
        continue;
      }

      final written = await source.loadInto(box);
      final rows = await services.inBox(
        minLat: c.box.minLat,
        minLon: c.box.minLon,
        maxLat: c.box.maxLat,
        maxLon: c.box.maxLon,
      );
      final fileUrl = _requestedFileUrls.last;
      final first = _firstLines[fileUrl] ?? const <String>[];
      final manifestLine = first.isNotEmpty ? first.first : '{}';
      final manifest = jsonDecode(manifestLine) as Map<String, Object?>;
      var inside = 0;
      var sampled = 0;
      for (final line in first.skip(1)) {
        final r = jsonDecode(line) as Map<String, Object?>;
        final lat = (r['lat'] as num).toDouble();
        final lon = (r['lon'] as num).toDouble();
        sampled++;
        if (lat >= c.lat.$1 && lat <= c.lat.$2 && lon >= c.lon.$1 && lon <= c.lon.$2) {
          inside++;
        }
        if (sampled == 1) {
          // ignore: avoid_print
          print('E2E case=${c.label} sample lat=$lat lon=$lon');
        }
      }
      // ignore: avoid_print
      print(
        'E2E case=${c.label} fileUrl=$fileUrl '
        'status=${_fileStatus[fileUrl]} bytes=${_fileBytes[fileUrl]} '
        'manifest=$manifestLine parser=ok written=$written '
        'inBox=${rows.length} sampledInside=$inside/$sampled '
        'attribution=${manifest['attribution']}',
      );
      expect(fileUrl, endsWith('/${c.slug!}'));
      expect(written, greaterThan(0));
      expect(rows.length, greaterThan(0));
      expect(inside, sampled);
    }

    // The old bug built `<minLat>,<minLon>,...ndjson` from coordinates:
    // no requested file URL may ever contain a comma.
    for (final u in _requestedFileUrls) {
      expect(u.split('/').last.contains(','), isFalse, reason: u);
    }
    // ignore: avoid_print
    print('E2E requested=${_requestedFileUrls.join(' | ')}');
  }, timeout: const Timeout(Duration(minutes: 12)));
}
