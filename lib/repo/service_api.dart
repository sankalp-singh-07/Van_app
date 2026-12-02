import 'package:vantera_domain/vantera_domain.dart';

import '../sync/api_client.dart';
import 'service_bundle_repo.dart' show decodeServices;

/// Online service lookup over the one HTTP client the app has.
///
/// Read-only viewport queries: the bbox travels as URL query parameters on a
/// GET, never in a request body, which is what keeps
/// `tool/check_no_position_egress.dart` green — the approved service-query
/// path sends a map viewport, not a position fix.
///
/// Malformed rows are skipped, never fatal: one bad row from the server must
/// not lose the rest of the viewport.
class ServiceApi {
  ServiceApi(this._client);

  final ApiClient _client;

  /// Mirrors the server's `MAX_SPAN_DEG` in `workers/src/service.ts`.
  /// Checked here so a programming error fails without a round trip.
  static const maxSpanDeg = 3;

  /// Stops inside a bounding box, with the licence credit lines the ODbL
  /// requires the app to show (map attribution control, detail screen).
  Future<ServicePointsPage> fetchBox({
    required double south,
    required double west,
    required double north,
    required double east,
  }) async {
    if ([south, west, north, east].any((v) => !v.isFinite)) {
      throw ServiceBboxRejected('bbox required');
    }
    if (north <= south || east <= west) {
      throw ServiceBboxRejected('bbox inverted');
    }
    if (north - south > maxSpanDeg || east - west > maxSpanDeg) {
      throw ServiceBboxTooLarge(
        'bbox span exceeds $maxSpanDeg degrees; tile the viewport',
      );
    }
    final reply = await _client.send(
      'GET',
      '/service/points?'
          'south=$south&west=$west&north=$north&east=$east',
    );
    final raw = reply['points'] is List
        ? reply['points'] as List
        : const <Object?>[];
    final points = <ServicePoint>[for (final r in raw) ?_pointFromRow(r)];
    final licence = reply['licence'];
    final credit = reply['attribution'];
    return (
      points: points,
      licence: licence is String ? licence : 'ODbL',
      attribution: credit is String ? credit : '© OpenStreetMap contributors',
    );
  }
}

/// One row of the server's `service_points` projection into the domain model,
/// or null when the row is not readable.
///
/// The server intentionally stores no `kind` column (production decision);
/// the marker kind is the first offered service, falling back to water.
/// Filters read [ServicePoint.services] first, so ranking is unaffected.
ServicePoint? _pointFromRow(Object? row) {
  if (row is! Map) return null;
  final id = row['id'];
  final name = row['name'];
  final latValue = row['lat'];
  final lonValue = row['lon'];
  final south = latValue is num ? latValue.toDouble() : null;
  final west = lonValue is num ? lonValue.toDouble() : null;
  if (id is! String || id.isEmpty || name is! String) return null;
  if (south == null || west == null || !south.isFinite || !west.isFinite) {
    return null;
  }
  final servicesRaw = row['services'];
  final services = decodeServices(servicesRaw is String ? servicesRaw : '');
  DateTime? moment(Object? v) =>
      v is String ? DateTime.tryParse(v)?.toUtc() : null;
  final freeValue = row['is_free'];
  final barrierValue = row['height_barrier_cm'];
  final confirmationsValue = row['confirmations'];
  return ServicePoint(
    id: id,
    name: name,
    kind: services.isEmpty ? 'water' : services.first,
    lat: south,
    lon: west,
    services: services,
    isFree: freeValue == 1 || freeValue == true,
    heightBarrierCm: barrierValue is num ? barrierValue.toInt() : null,
    lastConfirmedAt: moment(row['last_confirmed_at']),
    confirmations: confirmationsValue is num ? confirmationsValue.toInt() : 0,
    blockedAt: moment(row['blocked_at']),
  );
}

/// The bbox is unusable; thrown before any request is made.
class ServiceBboxRejected implements Exception {
  ServiceBboxRejected(this.message);
  final String message;
  @override
  String toString() => 'ServiceBboxRejected: $message';
}

/// The bbox spans more than [ServiceApi.maxSpanDeg]; tile and retry.
class ServiceBboxTooLarge implements Exception {
  ServiceBboxTooLarge(this.message);
  final String message;
  @override
  String toString() => 'ServiceBboxTooLarge: $message';
}

/// A fetched viewport with its licence credit lines.
typedef ServicePointsPage = ({
  List<ServicePoint> points,
  String licence,
  String attribution,
});
