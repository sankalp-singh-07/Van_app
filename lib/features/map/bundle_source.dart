/// Where a region's service points come from.
///
/// **This build has no server.** Bundles are produced by
/// `tool/ingest_services.dart` and served from wherever they are hosted, given
/// at build time exactly as the tile URL is:
///
///     flutter run --dart-define=VANTERA_BUNDLE_URL=https://data.example/regions
///
/// With none configured, [HttpServiceBundleSource] does not pretend: a download
/// still records the region and still caches the forecast, `loadInto` writes
/// nothing, and the download screen says the region has no point source. That
/// is a build configuration problem shown as a build configuration problem,
/// which is far better than an empty map the user thinks is an empty country.
library;

import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../../app/data_providers.dart';
import '../../data/geohash.dart';
import '../../data/weather_api.dart';
import '../../repo/forecast_repo.dart';
import '../../repo/map_region_repo.dart';
import '../../repo/service_bundle_repo.dart';
import '../../repo/service_repo.dart';

/// Base URL for region bundles. Empty when this build has no point source.
const bundleBaseUrl = String.fromEnvironment('VANTERA_BUNDLE_URL');

bool get hasBundleSource => bundleBaseUrl.isNotEmpty;

/// What the downloader needs from the service-point side, as one seam.
///
/// An interface with one implementation, which this codebase does not normally
/// allow — it earns it the same way `SyncApi` does: the download orchestration
/// has real branching logic (interrupted rows, partial tiles, the no-tile-URL
/// path) that has to be testable, and none of it is testable against a real
/// bundle fetch.
abstract interface class ServiceBundleSource {
  /// How many stops a region would contain, for the size estimate.
  Future<int> countIn(BBox box);

  /// Fetch and store the region's stops. Returns how many were written.
  Future<int> loadInto(BBox box);

  /// Pre-fetch the forecast cells the region covers, so the plan screen works
  /// offline inside it too.
  Future<void> warmForecast(BBox box);
}

class HttpServiceBundleSource implements ServiceBundleSource {
  HttpServiceBundleSource({
    required this.bundles,
    required this.services,
    required this.forecast,
    required this.weather,
    this.fetchLines = _getLines,
    this.fetchIndex = _getIndex,
    this.baseUrl = bundleBaseUrl,
  });

  final ServiceBundleRepo bundles;
  final ServiceRepo services;
  final ForecastRepo forecast;
  final OpenMeteo weather;
  final Stream<String> Function(Uri url) fetchLines;
  final Future<List<BundleIndexEntry>> Function(Uri url) fetchIndex;
  final String baseUrl;

  /// The index cache. Bundles refresh on publish, not on view — one fetch
  /// per source lifetime is enough, and a second download must not pay for
  /// a second index read that cannot have changed its answer.
  List<BundleIndexEntry>? _index;

  /// How many forecast cells a single region download will fetch.
  ///
  /// Bounded, and low. A region the size of France is thousands of ~5 km cells,
  /// and fetching them all would be thousands of requests against a free
  /// weather API for a forecast that expires in six hours. The corners and the
  /// centre are enough for a plan sentence; the rest fill in as the van
  /// actually moves, which is what `WeatherSync` already does.
  static const maxForecastCells = maxRegionForecastCells;

  @override
  Future<int> countIn(BBox box) async {
    // What is already stored. Before a download there is usually nothing, and
    // zero is the honest estimate — the alternative is guessing a density and
    // showing the user a size built on it.
    final existing = await services.inBox(
      minLat: box.minLat,
      minLon: box.minLon,
      maxLat: box.maxLat,
      maxLon: box.maxLon,
    );
    return existing.length;
  }

  @override
  Future<int> loadInto(BBox box) async {
    if (!hasBundleSource) return 0;

    _index ??= await fetchIndex(indexUrl(baseUrl));
    final name = resolveBundleName(box, _index!);
    if (name == null) {
      // Honest, like the no-point-source path above: a box no published
      // bundle covers is a build-coverage problem shown as one, not an
      // empty map the user thinks is an empty country.
      throw StateError('no published bundle covers the selected area');
    }
    final result = await bundles.load(fetchLines(fileUrl(baseUrl, name)));
    // The index may be stale. A bundle for another geography must fail the
    // download, visibly, rather than land its stops in this region's rows.
    checkBundleCovers(want: box, got: result.manifest);
    return result.written;
  }

  @override
  Future<void> warmForecast(BBox box) async {
    final midLat = (box.minLat + box.maxLat) / 2;
    final midLon = (box.minLon + box.maxLon) / 2;

    // Centre first, so an interrupted warm-up still leaves the most useful
    // cell cached.
    final targets = [
      (lat: midLat, lon: midLon),
      (lat: box.minLat, lon: box.minLon),
      (lat: box.maxLat, lon: box.maxLon),
      (lat: box.minLat, lon: box.maxLon),
      (lat: box.maxLat, lon: box.minLon),
    ].take(maxForecastCells);

    for (final t in targets) {
      // Coarsened before it is sent, same as everywhere else the app names a
      // position to a third party — ADR 0012.
      final lat = coarsen(t.lat);
      final lon = coarsen(t.lon);
      final cell = forecastCell(lat, lon);
      if (await forecast.freshDays(cell) > 0) continue;

      try {
        await forecast.save(cell, await weather.fetchDays(lat: lat, lon: lon));
      } on Object {
        // A region is worth downloading without its weather. The forecast
        // ladder already knows how to fall back to climatology, and failing
        // the whole download over a rate-limited weather API would be absurd.
      }
    }
  }

  /// The R2 bundle index: the one canonical bundle contract. Every published
  /// region is one `<slug>.ndjson` object (US subunits namespaced `us-<slug>`
  /// so same-name geographies never share a key), and this index says which
  /// ground each object holds. Resolving through it — never through the box
  /// rounded to whole degrees — is what keeps a Caucasus download from
  /// fetching the US state it happens to be named like.
  static Uri indexUrl(String base) => Uri.parse(_join(base, 'manifest.json'));

  /// The download URL for one published object. The name always comes from
  /// [resolveBundleName]: building it from coordinates is how every region
  /// silently downloaded nothing.
  static Uri fileUrl(String base, String name) => Uri.parse(_join(base, name));

  /// One join for every bundle URL: a trailing slash on the configured base
  /// (an easy `--dart-define` typo) must not double the slash — `//slug`
  /// 404s on the Worker, failing every download at once.
  static String _join(String base, String tail) =>
      '${base.replaceAll(RegExp(r'/+$'), '')}/$tail';
}

/// Streams a bundle line by line, so a 40,000-stop region never exists in
/// memory as one string.
///
/// Every phase is bounded — connect, response header, body — because a stalled
/// download must fail rather than hang the sheet forever. The same shape as
/// `weather_api.dart`'s `httpGet`, with a generous read timeout since a bundle
/// is megabytes where a forecast is kilobytes.
Stream<String> _getLines(Uri url) async* {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final request = await client.getUrl(url);
    final response = await request.close().timeout(const Duration(seconds: 60));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    yield* response
        .transform(utf8.decoder)
        .transform(const LineSplitter())
        .timeout(const Duration(seconds: 60));
  } finally {
    client.close(force: true);
  }
}

/// Fetches and parses the R2 bundle index. Bounded like [_getLines]: a
/// stalled index fetch must fail rather than hang the sheet, and a missing
/// index is "no point source here", surfaced by the caller — never an
/// empty map the user thinks is an empty country.
Future<List<BundleIndexEntry>> _getIndex(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
  try {
    final request = await client.getUrl(url);
    final response = await request.close().timeout(const Duration(seconds: 60));
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 60));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    return parseBundleIndex(jsonDecode(body));
  } finally {
    client.close(force: true);
  }
}

final serviceBundleSourceProvider = Provider<ServiceBundleSource>(
  (ref) => HttpServiceBundleSource(
    bundles: ref.watch(serviceBundleRepoProvider),
    services: ref.watch(serviceRepoProvider),
    forecast: ref.watch(forecastRepoProvider),
    weather: ref.watch(weatherApiProvider),
  ),
);
