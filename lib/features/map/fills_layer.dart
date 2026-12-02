/// The user's own logged fills as a MapLibre GeoJSON source, plus the layer
/// that draws them.
///
/// Log entries already carry optional lat/lon (`LogRepo.add` takes them and
/// the log sheet stamps the live fix), so a user with no downloaded region
/// and no backend still has dots after their first fills. This layer renders
/// those dots. It never touches the shared `service_points` table, sync, or
/// ranking: the coordinates are local-only by design (they are deliberately
/// absent from the outbox payload — see `LogRepo.add`), and this file only
/// reads them back onto the map.
///
/// **Same 60 fps pattern as `service_layers.dart`.** One GeoJSON source, one
/// style layer: the fills cross the channel once as one decoded map, drawing
/// happens inside the native renderer, and panning never touches Dart. No
/// clustering — personal fills are dozens, not thousands, and every one
/// deserves its own dot.
library;

import 'package:flutter/painting.dart' show Color;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../app/data_providers.dart';
import '../../data/app_db.dart';

/// A logged fill with coordinates, in the order [logEntriesProvider] gave it
/// (newest first). Plain data, not [LogEntryRow]: the map widget takes these
/// directly so it stays testable without a database.
typedef FillFix = ({String id, double lat, double lon});

/// The fills source id. Separate from the service-points source so the two
/// payloads push independently — a service-point update never re-sends the
/// fills.
const kFillsSourceId = 'own-fills';

/// The one fills layer. Exposed for symmetry with the service layer ids, not
/// because anything queries it: taps deliberately never ask about this layer.
const kFillsLayerId = 'own-fills-point';

/// How many fills ever reach the map. Personal fills are dozens, not
/// thousands, and the log table grows without bound — this bounds the GeoJSON
/// payload and the channel crossing while staying far above any real history.
const kMaxVisibleFills = 500;

/// [fills] as a GeoJSON `FeatureCollection`, decoded.
///
/// Same contract as `serviceFeatures`: the decoded map, never the JSON string
/// (iOS feeds a string to `URL(string:)` first — see `service_layers.dart`).
/// Properties carry only the id — the paint is a constant accent, so there is
/// nothing for the style to read per feature.
Map<String, Object?> fillsFeatures(Iterable<FillFix> fills) {
  return {
    'type': 'FeatureCollection',
    'features': [
      for (final f in fills)
        {
          'type': 'Feature',
          // Stable per log entry and namespaced, so a fill can never collide
          // with a service-point id in the renderer.
          'id': 'log:${f.id}',
          'geometry': {
            'type': 'Point',
            'coordinates': [f.lon, f.lat],
          },
          'properties': {
            'id': 'log:${f.id}',
          },
        },
    ],
  };
}

/// Paint for the fills dots: accent, smaller than service points at every
/// zoom (these are a personal trail, not the shared texture underneath).
Map<String, Object> fillsCirclePaint() => {
  'circle-color': _hex(C.accent),
  'circle-radius': <Object>[
    'interpolate',
    ['linear'],
    ['zoom'],
    8,
    2.0,
    14,
    5.0,
  ],
  'circle-opacity': 0.9,
  'circle-stroke-width': 1.0,
  'circle-stroke-color': _hex(C.bg),
};

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Whether the fills layer is drawn. Default on: the layer is the whole point
/// on day one, and hiding it is the exception, not the rule.
class FillsVisibleNotifier extends Notifier<bool> {
  @override
  bool build() => true;

  void toggle() => state = !state;
}

final fillsVisibleProvider =
    NotifierProvider<FillsVisibleNotifier, bool>(FillsVisibleNotifier.new);

/// The user's fills that have coordinates, newest first. Entries without a
/// fix are skipped — an entry with no coordinates is already fully supported
/// elsewhere, it just has no dot. The tab passes this gated on
/// [fillsVisibleProvider]; the widget itself takes plain [FillFix] records.
final visibleFillsProvider = Provider<List<FillFix>>((ref) {
  final entries =
      ref.watch(logEntriesProvider).asData?.value ?? const <LogEntryRow>[];
  final fills = <FillFix>[];
  for (final e in entries) {
    final lat = e.lat;
    final lon = e.lon;
    if (lat == null || lon == null) continue;
    fills.add((id: e.id, lat: lat, lon: lon));
    if (fills.length >= kMaxVisibleFills) break;
  }
  return fills;
});
