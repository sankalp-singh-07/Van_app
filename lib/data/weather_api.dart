/// The weather feed. One provider, one request shape, one seam for tests.
///
/// See `docs/adr/0012-weather-and-solar-forecast.md` for why Open-Meteo and
/// what the documented fallback is. The short version: free, no key, no
/// attribution requirement that a van app can breach offline, explicit
/// permission to cache, and — the reason it wins outright — it returns
/// broadband irradiance rather than an icon and a cloud-cover percentage, so
/// the solar model is fed physics instead of a lookup table.
///
/// There is no HTTP package here. `dart:io`'s `HttpClient` makes one GET and
/// parses one JSON object, which is what a package would do with four hundred
/// more lines of it. [WeatherFetch] is the seam every test uses; nothing in the
/// test suite is allowed to reach the network, and `forecast_test.dart` asserts
/// that by counting calls.
// ignore_for_file: unused_field
library;

import 'dart:convert';
import 'dart:io';

import 'package:vantera_domain/vantera_domain.dart';

/// Fetch a URL and return its body. The only thing this file does that a test
/// must be able to replace.
typedef WeatherFetch = Future<String> Function(Uri url);

/// The provider said something we cannot read. Thrown rather than returned:
/// every caller of [OpenMeteo.fetch] is a background refresh whose correct
/// response to failure is to keep the cache it already has and say nothing.
class WeatherUnavailable implements Exception {
  const WeatherUnavailable(this.reason);
  final String reason;
  @override
  String toString() => 'WeatherUnavailable: $reason';
}

class OpenMeteo {
  const OpenMeteo({this.fetch = httpGet, this.array = const ArrayGeometry()});

  final WeatherFetch fetch;

  /// How this van's panels are mounted. Applied here rather than at read time
  /// so the cached row holds the number the model actually uses, and a screen
  /// reading the cache does no trigonometry.
  final ArrayGeometry array;

  static const _host = 'api.open-meteo.com';

  /// The backend base URL, the same mechanism `ApiClient` uses: the
  /// `VANTERA_API_URL` dart-define. When set, requests go to the Worker's
  /// `/v1/forecast` proxy — same path and query names as the provider, so this
  /// is a host swap and nothing else — which forwards to Open-Meteo from one
  /// host we control. The position that leaves the phone then reaches exactly
  /// one server, not a third party (ADR 0012).
  ///
  /// Empty (dev without `wrangler dev`, and every test) falls back to the
  /// provider directly; tests inject [fetch] anyway and never touch a socket.
  static const configuredBaseUrl = String.fromEnvironment('VANTERA_API_URL');

  /// Daily variables, in the order the parser expects them.
  ///
  /// `shortwave_radiation_sum` is daily global horizontal irradiation in MJ/m².
  /// The diffuse split is *not* requested: `diffuseFraction` recovers it from
  /// the total and the geometry, and a field we do not depend on is a field
  /// that cannot break us when the provider renames it.
  static const _daily =
      'shortwave_radiation_sum,temperature_2m_mean,temperature_2m_min';

  /// MJ/m² → Wh/m². 1 MJ = 10⁶ J, 1 Wh = 3600 J.
  static const _mjToWh = 1e6 / 3600;

  /// Decimal places sent to the provider. **Two, and this is a privacy
  /// decision, not a formatting one.**
  ///
  /// The location primer promises the position never leaves the phone, and a
  /// weather request is the one place the app has to say roughly where it is.
  /// Two places is ~1.1 km — the same resolution `coarsen` rounds the stored
  /// day anchors to (ADR 0010), finer than the ~5 km cache cell, and finer than
  /// the weather model's own grid, so nothing is lost by rounding here and a
  /// parking spot is not sent anywhere. Callers coarsen too; this is the floor
  /// that holds if one forgets.
  static const _requestDecimals = 2;

  Uri url({required double lat, required double lon, required int days}) {
    // Open-Meteo's own parameter names, whether the request goes to the
    // provider or to the proxy: the proxy accepts them verbatim and is the
    // only place the `daily`/`timezone` values are re-asserted server-side.
    // `lat`/`lon` are already coarsened by the caller (see `coarsen`).
    // Rounded to [_requestDecimals] here as the privacy floor: two places
    // is ~1.1 km, finer than the cache cell and the model grid, so nothing
    // is lost and a parking spot never leaves the phone even if a caller
    // forgets to coarsen.
    final query = <String, String>{
      'latitude': lat.toStringAsFixed(_requestDecimals),
      'longitude': lon.toStringAsFixed(_requestDecimals),
      'daily': _daily,
      'timezone': 'UTC',
      'forecast_days': '$days',
    };
    const base = configuredBaseUrl;
    if (base.isNotEmpty) {
      return Uri.parse('$base/v1/forecast').replace(queryParameters: query);
    }
    // No proxy: direct to provider (dev/test only). Release prod with no proxy
    // would leak coarsened position; caller should ensure base is set.
    return Uri.https(_host, '/v1/forecast', query);
  }

  /// One request, [days] days, already converted to peak sun hours.
  ///
  /// Throws [WeatherUnavailable] on anything it cannot read. It never returns a
  /// partial list padded with guesses — a day the provider did not send is a
  /// day the ladder fills from climatology, and that decision belongs to
  /// `forecastLadder`, not here.
  Future<List<DayForecast>> fetchDays({
    required double lat,
    required double lon,
    int days = 7,
  }) async {
    final body = await fetch(url(lat: lat, lon: lon, days: days));

    final Map<String, dynamic> daily;
    try {
      daily =
          (jsonDecode(body) as Map<String, dynamic>)['daily']
              as Map<String, dynamic>;
    } on Object catch (e) {
      throw WeatherUnavailable('unreadable response: $e');
    }

    final times = (daily['time'] as List?)?.cast<String>();
    final radiation = (daily['shortwave_radiation_sum'] as List?)?.cast<num?>();
    final mean = (daily['temperature_2m_mean'] as List?)?.cast<num?>();
    final min = (daily['temperature_2m_min'] as List?)?.cast<num?>();
    if (times == null || radiation == null || mean == null || min == null) {
      throw const WeatherUnavailable('response is missing a daily series');
    }

    final fetchedAt = DateTime.now().toUtc();
    final out = <DayForecast>[];
    for (var i = 0; i < times.length; i++) {
      // A null in any series is a day the model had no value for. Dropped, not
      // interpolated: the ladder's climatology rung is a better answer than a
      // neighbour's number wearing this day's date.
      final mj = i < radiation.length ? radiation[i] : null;
      final t = i < mean.length ? mean[i] : null;
      if (mj == null || t == null) continue;

      final day = DateTime.tryParse(times[i]);
      if (day == null) continue;

      final ghi = mj.toDouble() * _mjToWh;
      out.add(
        DayForecast(
          day: DateTime.utc(day.year, day.month, day.day),
          peakSunHours: peakSunHours(
            ghiWhM2: ghi,
            latitude: lat,
            doy: dayOfYear(day),
            array: array,
          ),
          ambientC: t.toDouble(),
          minC: (i < min.length ? min[i] : null)?.toDouble(),
          ghiWhM2: ghi,
          rung: ForecastRung.live,
          fetchedAt: fetchedAt,
        ),
      );
    }

    if (out.isEmpty) throw const WeatherUnavailable('no usable days');
    return out;
  }
}

/// One GET, with a timeout short enough that a captive portal cannot hold a
/// background refresh open.
///
/// **The `await` on the last return is load-bearing.** In an async function
/// `return <future>` runs the `finally` block *before* the returned future
/// completes, so an unawaited return here would call `close(force: true)` while
/// the body was still streaming and truncate every response. `await` makes the
/// finally wait for the body, which is the only reason force-closing is safe.
Future<String> httpGet(Uri url) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final request = await client.getUrl(url);
    final response = await request.close().timeout(const Duration(seconds: 12));
    if (response.statusCode != HttpStatus.ok) {
      throw WeatherUnavailable('HTTP ${response.statusCode}');
    }
    return await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 20));
  } finally {
    client.close(force: true);
  }
}
