/// The dark vector style, and where its tiles come from.
///
/// Built in Dart rather than shipped as a 2,000-line JSON asset. The style is
/// eight layers over the OpenMapTiles schema; a hand-maintained JSON file of
/// that size is a file nobody edits and everybody copies, and the tile URL has
/// to be substituted at runtime anyway.
///
/// **The tile URL is a build-time setting, not a constant.** Vector tiles are
/// the one part of P15 that cannot be free and self-hosted at the same time,
/// and the choice has a licence and a bill attached — see ADR 0013. Supply it
/// with:
///
///     flutter run --dart-define=VANTERA_TILE_URL=https://tiles.example/{z}/{x}/{y}.pbf
///
/// With no URL configured the map does not silently render an empty grey
/// rectangle. [tileUrl] is empty, `MapTab` renders the ranked list instead, and
/// says why.
library;

import 'dart:convert';

import 'package:flutter/painting.dart' show Color;
import 'package:vantera_ui/vantera_ui.dart';

/// Where vector tiles come from. Empty when this build has no tile source.
const tileUrl = String.fromEnvironment('VANTERA_TILE_URL');

/// Whether this build can draw a map at all.
bool get hasTiles => tileUrl.isNotEmpty;

/// Credit lines the map must display. ODbL requires the attribution to reach
/// the user; the bundle manifest carries the data half and this is the tile
/// half (provider TileJSON attribution adds the OpenFreeMap credit).
const tileAttribution =
    '© OpenFreeMap © OpenMapTiles © OpenStreetMap contributors';

/// The style document, as JSON.
///
/// Colours come from the design tokens rather than being retyped as hex here,
/// so the map cannot drift away from the rest of the app the first time a
/// token changes.
String darkStyleJson({String url = tileUrl}) => jsonEncode({
  'version': 8,
  'name': 'VANTERA Dark',
  'sources': {
    'omt': {
      'type': 'vector',
      'tiles': [url],
      'minzoom': 0,
      'maxzoom': 14,
      'attribution': tileAttribution,
    },
  },
  // No glyph or sprite URL. Both are network fetches, and a label that cannot
  // render offline is worse than no label: it renders as nothing, silently,
  // in exactly the situation the whole feature exists for. Place names come
  // from the tiles' own geometry layers and the markers are drawn by Flutter.
  'layers': [
    _fill('background', null, _hex(C.bg)),
    _fill('water', 'water', _hex(C.panel)),
    _fill('landuse', 'landcover', _hex(C.bg), opacity: 0.5),
    _line(
      'road-minor',
      'transportation',
      _hex(C.border),
      width: 0.6,
      maxZoom: 24,
    ),
    _line(
      'road-major',
      'transportation',
      _hex(C.dim),
      width: 1.6,
      classes: ['motorway', 'trunk', 'primary'],
    ),
    _line('boundary', 'boundary', _hex(C.borderLit), width: 0.8, dashed: true),
  ],
});

Map<String, Object?> _fill(
  String id,
  String? sourceLayer,
  String colour, {
  double opacity = 1,
}) => {
  'id': id,
  'type': sourceLayer == null ? 'background' : 'fill',
  if (sourceLayer != null) ...{'source': 'omt', 'source-layer': sourceLayer},
  'paint': {
    if (sourceLayer == null)
      'background-color': colour
    else
      'fill-color': colour,
    if (sourceLayer != null) 'fill-opacity': opacity,
  },
};

Map<String, Object?> _line(
  String id,
  String sourceLayer,
  String colour, {
  required double width,
  List<String>? classes,
  bool dashed = false,
  int maxZoom = 24,
}) => {
  'id': id,
  'type': 'line',
  'source': 'omt',
  'source-layer': sourceLayer,
  'maxzoom': maxZoom,
  if (classes != null) 'filter': ['in', 'class', ...classes],
  'paint': {
    'line-color': colour,
    // Roads thicken with zoom rather than being one width at every scale,
    // which is what makes a map at z8 readable and a map at z15 usable.
    'line-width': [
      'interpolate',
      ['linear'],
      ['zoom'],
      6,
      width * 0.5,
      14,
      width * 3,
    ],
    if (dashed) 'line-dasharray': [2.0, 2.0],
  },
};

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';
