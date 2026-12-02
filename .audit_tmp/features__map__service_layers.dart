/// Service points as a MapLibre GeoJSON source, plus the layers that draw them.
///
/// **This is the 60 fps decision.** The obvious way to put 2,000 stops on a
/// MapLibre map is 2,000 `SymbolOptions` — platform annotations, each one a
/// round trip across the method channel, each one a view the renderer tracks
/// individually. That drops frames somewhere around the low hundreds and there
/// is no tuning that saves it.
///
/// The way that holds is one GeoJSON source and four style layers. The points
/// cross the channel once, as a string; clustering, hit-testing and drawing all
/// happen inside the native renderer on the GPU thread, and panning does not
/// touch Dart at all. Adding a stop is one `setGeoJsonSource` call, not 2,000
/// annotation updates.
library;

import 'dart:convert';

import 'package:flutter/painting.dart' show Color;
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

/// The one source id. Everything else keys off it.
const kServiceSourceId = 'service-points';

/// Layer ids, in draw order. Exposed because tapping the map asks MapLibre
/// which of *these* layers was hit — a query against every layer would also
/// match roads and water.
const kClusterLayerId = 'service-clusters';
const kClusterCountLayerId = 'service-cluster-count';
const kPointLayerId = 'service-point';
const kSelectedLayerId = 'service-selected';

/// [points] as a GeoJSON `FeatureCollection`.
///
/// Every property here is one the *style* reads — the marker colour, the
/// blocked state, the selection. Anything the style does not read stays in the
/// database: properties are copied per feature into the renderer, and padding
/// 10,000 features with a description nobody draws is 10,000 strings crossing
/// the channel for nothing.
String serviceGeoJson(
  Iterable<ServicePoint> points, {
  String? selectedId,
  DateTime? now,
}) => jsonEncode(serviceFeatures(points, selectedId: selectedId, now: now));

/// The same collection, undecoded.
///
/// Both shapes exist because MapLibre's two entry points disagree:
/// `addSource` takes the JSON string and `setGeoJsonSource` takes a decoded
/// map. Building each directly is cheaper than encoding and re-decoding on
/// every camera idle, which at 10,000 features is not a rounding error.
Map<String, Object?> serviceFeatures(
  Iterable<ServicePoint> points, {
  String? selectedId,
  DateTime? now,
}) {
  final at = now ?? DateTime.now();
  return {
    'type': 'FeatureCollection',
    'features': [
      for (final p in points)
        {
          'type': 'Feature',
          // MapLibre needs a feature id to do stateful styling; the point id is
          // already unique and stable.
          'id': p.id,
          'geometry': {
            'type': 'Point',
            'coordinates': [p.lon, p.lat],
          },
          'properties': {
            'id': p.id,
            'name': p.name,
            'kind': p.kind,
            'blocked': p.blockedAt != null,
            'stale': _isStale(p, at),
            'selected': p.id == selectedId,
          },
        },
    ],
  };
}

/// Nobody has confirmed this stop in three months.
///
/// Rendered as a dimmer marker, not a hidden one. Most of the world's aires
/// have never been confirmed by anyone, and hiding unconfirmed stops would
/// empty the map outside the launch markets.
bool _isStale(ServicePoint p, DateTime now) {
  final at = p.lastConfirmedAt;
  return at != null && now.difference(at) > const Duration(days: 90);
}

/// Per-kind marker colours, as a MapLibre `match` expression.
///
/// The same mapping as `resourceColor`, expressed once here for the renderer.
/// A stop that is blocked or stale is drawn from the same expression rather
/// than a separate layer, so a marker cannot be in two states at once.
List<Object> markerColourExpression() => [
  'case',
  ['get', 'blocked'],
  _hex(C.dim),
  [
    'match',
    ['get', 'kind'],
    'water',
    _hex(C.water),
    'greyDump',
    _hex(C.grey),
    'blackDump',
    _hex(C.grey),
    'electric',
    _hex(C.power),
    'propane',
    _hex(C.lpg),
    _hex(C.muted),
  ],
];

/// The source's clustering configuration.
///
/// `clusterMaxZoom` of 12 rather than the maximum: past it the user is looking
/// at a town and wants the individual taps, not a number. `clusterRadius` in
/// screen pixels, sized so two stops at opposite ends of an aire stay separate.
const kClusterMaxZoom = 12;
const kClusterRadius = 48;

/// Paint for the cluster circles — area proportional to the count, so a cluster
/// of 200 does not look like a cluster of 20.
Map<String, Object> clusterCirclePaint() => {
  'circle-color': _hex(C.panel),
  'circle-stroke-width': 1.0,
  'circle-stroke-color': _hex(C.borderLit),
  'circle-radius': <Object>[
    'interpolate',
    ['linear'],
    ['get', 'point_count'],
    2,
    14.0,
    25,
    20.0,
    200,
    28.0,
  ],
};

Map<String, Object> pointCirclePaint() => {
  'circle-color': markerColourExpression(),
  'circle-radius': <Object>[
    'interpolate',
    ['linear'],
    ['zoom'],
    // Small enough at low zoom that a dense region reads as texture rather
    // than as a solid block of colour.
    8,
    3.0,
    14,
    7.0,
  ],
  // Stale stops fade rather than vanish.
  'circle-opacity': <Object>[
    'case',
    ['get', 'stale'],
    0.45,
    1.0,
  ],
  'circle-stroke-width': 1.0,
  'circle-stroke-color': _hex(C.bg),
};

/// The selected stop gets a ring, drawn in its own layer above everything so it
/// cannot be hidden behind a neighbouring marker.
Map<String, Object> selectedCirclePaint() => {
  // A ring, not a disc: the marker underneath keeps its own colour, so the
  // selection does not hide which service the stop offers.
  'circle-color': _hex(C.accent),
  'circle-opacity': 0.0,
  'circle-radius': 11.0,
  'circle-stroke-width': 2.0,
  'circle-stroke-color': _hex(C.accent),
};

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
// x
