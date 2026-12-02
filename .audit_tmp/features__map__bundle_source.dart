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
import '../../repo/service_bundle_repo.dart';
import '../../repo/service_repo.dart';
import 'region_download.dart';

/// Base URL for region bundles. Empty when this build has no point source.
const bundleBaseUrl = String.fromEnvironment('VANTERA_BUNDLE_URL');

bool get hasBundleSource => bundleBaseUrl.isNotEmpty;

class HttpServiceBundleSource implements ServiceBundleSource {
  HttpServiceBundleSource({
    required this.bundles,
    required this.services,
    required this.forecast,
    required this.weather,
    this.fetchLines = _getLines,
    this.baseUrl = bundleBaseUrl,
  });

  final ServiceBundleRepo bundles;
  final ServiceRepo services;
  final ForecastRepo forecast;
  final OpenMeteo weather;
  final Stream<String> Function(Uri url) fetchLines;
  final String baseUrl;

  /// How many forecast cells a single region download will fetch.
  ///
  /// Bounded, and low. A region the size of France is thousands of ~5 km cells,
  /// and fetching them all would be thousands of requests against a free
  /// weather API for a forecast that expires in six hours. The corners and the
  /// centre are enough for a plan sentence; the rest fill in as the van
  /// actually moves, which is what `WeatherSync` already does.
  static const maxForecastCells = 5;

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

    final result = await bundles.load(fetchLines(_urlFor(box)));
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

  Uri _urlFor(BBox box) => Uri.parse('$baseUrl/${_bbox(box)}.ndjson');

  /// The bundle naming scheme: the bounding box, rounded outwards to whole
  /// degrees. Outwards, so a request never asks for less ground than the user
  /// selected.
  static String _bbox(BBox box) =>
      '${box.minLat.floor()},${box.minLon.floor()},'
      '${box.maxLat.ceil()},${box.maxLon.ceil()}';
}

/// Streams a bundle line by line, so a 40,000-stop region never exists in
/// memory as one string.
Stream<String> _getLines(Uri url) async* {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
  try {
    final request = await client.getUrl(url);
    final response = await request.close();
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException('HTTP ${response.statusCode}', uri: url);
    }
    yield* response.transform(utf8.decoder).transform(const LineSplitter());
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
// x
