/// Worldwide online service lookup: the client half of
/// `GET /v1/service/points`.
///
/// The offline repository (`ServiceRepo`) stays exactly as it is — every query
/// answerable in a Faraday cage. This class is the additive online path: the
/// same bounding-box question, asked of the Worker's `service_points` table
/// instead of the phone's. It knows the wire shape and nothing else; merge
/// policy (overlay vs upsert, community columns) is a future decision
/// documented in `docs/qa/environments.md`, not something this class does.
///
/// The one privacy property that matters here: the bbox goes to our own
/// Worker only (same precedent as the forecast proxy, ADR 0012), as
/// `south/west/north/east` — never as `lat/lon` keys, which is what
/// `tool/check_no_position_egress.dart` watches for.
library;

import 'package:vantera_domain/vantera_domain.dart' show dominantKind;

import '../repo/service_bundle_repo.dart' show decodeServices;
import 'api_client.dart';
import 'sync_api.dart' show SyncTransientFailure;

/// The subset of [ApiClient.send] this class needs, injected so tests assert
/// the contract without a socket. Failures pass through untouched — the
/// client's 2xx/5xx/429/401 classification already is the retry policy.
typedef ServiceSender =
    Future<Map<String, Object?>> Function(
      String method,
      String path, {
      bool authenticated,
    });

/// One public-infrastructure stop as the server returns it.
///
/// `kind` is derived client-side via [dominantKind] because the server
/// intentionally stores services, not kinds (production decision, see
/// `docs/service-staging.md`); the marker never affects filtering/ranking,
/// which read `services` — which is why the future ingestion must write
/// `services` in the client's `encodeServices` encoding (see
/// `docs/qa/environments.md`); any other encoding mis-kinds every stop.
typedef RemoteServicePoint = ({
  String id,
  String name,
  String kind,
  double lat,
  double lon,
  Set<String> services,
  bool? isFree,
  int? heightBarrierCm,
  DateTime? lastConfirmedAt,
  int confirmations,
  DateTime? blockedAt,
  String source,
  String licence,
});

typedef RemoteServicePoints = ({
  List<RemoteServicePoint> points,
  int skipped,
  String licence,
  String attribution,
});

class HttpServiceApi {
  HttpServiceApi({required this.send});

  /// Production wiring: the one HTTP client, anonymous-or-bearer.
  ///
  /// The route is identified, not authenticated — the server accepts the
  /// anonymous id — so this works signed-out, which is when a traveller
  /// needs it most.
  factory HttpServiceApi.fromClient(ApiClient client) => HttpServiceApi(
    send: (method, path, {authenticated = true}) =>
        client.send(method, path, authenticated: authenticated),
  );

  final ServiceSender send;

  /// Must mirror the server's `MAX_SPAN_DEG` (`workers/src/service.ts`): a
  /// box bigger than this is a scrape, and asking anyway costs a 400 that
  /// teaches nothing. Validated here so the failure is local and legible.
  static const maxSpanDeg = 3;

  Future<RemoteServicePoints> pointsInBox({
    required double south,
    required double west,
    required double north,
    required double east,
  }) async {
    for (final v in [south, west, north, east]) {
      if (!v.isFinite) throw ArgumentError('bbox must be finite, got $v');
    }
    if (south >= north || west >= east) {
      throw ArgumentError('bbox is inverted: [$south,$west,$north,$east]');
    }
    if (north - south > maxSpanDeg || east - west > maxSpanDeg) {
      throw ArgumentError('bbox span exceeds $maxSpanDeg° — tile the request');
    }

    final json = await send(
      'GET',
      '/service/points?south=$south&west=$west&north=$north&east=$east',
      authenticated: true,
    );

    final raw = json['points'];
    if (raw != null && raw is! List) {
      // A 2xx whose shape is not the contract is the same captive portal the
      // sync client already treats as transient: retry, never crash.
      throw const SyncTransientFailure('service points: unexpected shape');
    }

    final points = <RemoteServicePoint>[];
    var skipped = 0;
    for (final r in (raw as List? ?? const []).cast<Object?>()) {
      final p = _point(r);
      if (p == null) {
        skipped++;
      } else {
        points.add(p);
      }
    }

    return (
      points: points,
      skipped: skipped,
      licence: json['licence'] as String? ?? '',
      attribution: json['attribution'] as String? ?? '',
    );
  }
}

/// One row, or null when it is not worth the user's attention.
///
/// A row missing its id, name or coordinates is structurally bad. A row with
/// no services is skipped too: the app ranks and filters on services, and a
/// serviceless point can only render as a dot nobody can act on. Either way
/// the row costs its counter, never the request — one bad row in 500 must
/// not cost the other 499.
RemoteServicePoint? _point(Object? raw) {
  if (raw is! Map) return null;
  final m = raw.cast<String, Object?>();
  final id = m['id'];
  final name = m['name'];
  final lat = m['lat'];
  final lon = m['lon'];
  if (id is! String || name is! String || lat is! num || lon is! num) {
    return null;
  }

  // The ingestion contract: comma-delimited `,a,b,` encoding. Anything else
  // decodes to whatever it decodes to rather than throwing — a strict reader
  // turns one odd row into zero results.
  final services = decodeServices(m['services'] as String? ?? '');
  if (services.isEmpty) return null;

  final free = m['is_free'];
  return (
    id: id,
    name: name,
    kind: dominantKind(services),
    lat: lat.toDouble(),
    lon: lon.toDouble(),
    services: services,
    isFree: free == null ? null : free != 0,
    heightBarrierCm: (m['height_barrier_cm'] as num?)?.toInt(),
    lastConfirmedAt: _time(m['last_confirmed_at']),
    confirmations: (m['confirmations'] as num?)?.toInt() ?? 0,
    blockedAt: _time(m['blocked_at']),
    source: m['source'] as String? ?? 'osm',
    licence: m['licence'] as String? ?? 'ODbL-1.0',
  );
}

DateTime? _time(Object? raw) =>
    raw == null ? null : DateTime.tryParse(raw as String);
