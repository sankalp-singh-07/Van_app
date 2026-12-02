import 'dart:math' show Point;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../map_style.dart';
import '../service_layers.dart';

/// The MapLibre surface.
///
/// Owns the controller and nothing else — no filtering, no ranking, no
/// database. It is handed a list of points and a selection and it draws them;
/// every decision about *which* points is made above it, where it can be
/// tested without a platform view.
///
/// See `service_layers.dart` for why the points arrive as one GeoJSON string
/// rather than as annotations. That is the difference between 60 fps at 2,000
/// markers and a slideshow.
class ServiceMapView extends StatefulWidget {
  const ServiceMapView({
    required this.points,
    required this.onSelected,
    required this.onCameraIdle,
    this.selectedId,
    this.centre,
    this.fallbackCentre,
    super.key,
  });

  final List<ServicePoint> points;
  final String? selectedId;

  /// Where the van is. Null is supported and common — the map opens on
  /// [fallbackCentre] instead.
  final ({double lat, double lon})? centre;

  /// Where to open with no fix: the last downloaded region's centre, supplied
  /// by the tab. Null on a fresh install with no downloads, which falls back
  /// to a zoomed-out view of Europe.
  final ({double lat, double lon})? fallbackCentre;

  final void Function(String pointId) onSelected;

  /// Fired when the camera stops, with the visible box. The tab re-queries on
  /// this rather than on every frame of a pan.
  final void Function(BBox visible) onCameraIdle;

  @override
  State<ServiceMapView> createState() => _ServiceMapViewState();
}

class _ServiceMapViewState extends State<ServiceMapView> {
  MapLibreMapController? _controller;
  bool _styleReady = false;

  /// Bumped to force a fresh platform view after a failed style load. Using it
  /// as the map's key is what makes the retry actually retry: the old view may
  /// have half its layers added, and re-running [_onStyleLoaded] against it
  /// would throw on the first id collision.
  int _attempt = 0;
  bool _styleFailed = false;

  @override
  void didUpdateWidget(ServiceMapView old) {
    super.didUpdateWidget(old);
    // `listEquals`, not `!=`. `MapTab` builds `points:` as a fresh list literal
    // on every build, and `List`'s `==` is identity, so the old guard was
    // always true — every unrelated rebuild (a filter chip, a marker tap, an
    // autonomy tick) re-serialised and re-pushed the entire GeoJSON source
    // across the platform channel. That is the flicker and the dropped frames
    // this widget's whole design exists to avoid.
    if (_styleReady &&
        (!listEquals(old.points, widget.points) ||
            old.selectedId != widget.selectedId)) {
      _pushPoints();
    }
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Positioned.fill(child: _map),
      // Only over a map that will never show a stop. The base tiles underneath
      // are still real, so this sits above them rather than replacing them.
      if (_styleFailed)
        Positioned.fill(child: _StyleFailed(onRetry: _retryStyle)),
    ],
  );

  Widget get _map => MapLibreMap(
    key: ValueKey(_attempt),
    styleString: darkStyleJson(),
    initialCameraPosition: switch (widget.centre ?? widget.fallbackCentre) {
      final c? => CameraPosition(
        target: LatLng(c.lat, c.lon),
        // A downloaded region deserves a regional view, a live fix a local
        // one.
        zoom: widget.centre != null ? 11 : 8,
      ),
      null => const CameraPosition(target: LatLng(46.5, 2.5), zoom: 4.5),
    },
    // Foreground only, and only while this screen is on top. P15's location
    // budget: the map shows where you are, it does not follow you around in
    // the background. There is no `always` permission anywhere in this app.
    myLocationEnabled: widget.centre != null,
    myLocationTrackingMode: MyLocationTrackingMode.none,
    trackCameraPosition: true,
    // Tilt buys nothing on a 2D service map and costs fill rate.
    tiltGesturesEnabled: false,
    attributionButtonPosition: AttributionButtonPosition.bottomRight,
    onMapCreated: (c) => _controller = c,
    onStyleLoadedCallback: _onStyleLoaded,
    onMapClick: _onClick,
    onCameraIdle: _onCameraIdle,
  );

  void _retryStyle() => setState(() {
    _attempt++;
    _styleFailed = false;
    _styleReady = false;
    _controller = null;
  });

  /// Adds the source and the four layers.
  ///
  /// Every call here can throw — an id that already exists after a fast style
  /// reload, a plugin that answered before the native style was really ready.
  /// Unguarded, the throw escaped into a callback future nobody awaits,
  /// `_styleReady` stayed false, and `_pushPoints` is gated on it: the user got
  /// base tiles with zero stops, forever, with no error and no way to retry
  /// short of leaving the tab. It is now a visible, recoverable failure.
  Future<void> _onStyleLoaded() async {
    final c = _controller;
    if (c == null) return;

    try {
      await _addLayers(c);
    } catch (_) {
      if (mounted) setState(() => _styleFailed = true);
      return;
    }

    if (mounted) setState(() => _styleReady = true);
  }

  Future<void> _pushPoints() async {
    await _controller?.setGeoJsonSource(
      kServiceSourceId,
      // One payload, one channel crossing, however many points.
      serviceFeatures(widget.points, selectedId: widget.selectedId),
    );
  }

  Future<void> _onClick(Point<double> screen, LatLng coordinate) async {
    final c = _controller;
    if (c == null) return;

    // Query only the point layer. Querying every layer would also hit roads
    // and water, and a tap on a river is not a tap on a stop.
    final hits = await c.queryRenderedFeatures(screen, [kPointLayerId], null);
    if (hits.isEmpty) return;

    final id = ((hits.first as Map?)?['properties'] as Map?)?['id'] as String?;
    if (id != null) widget.onSelected(id);
  }

  Future<void> _onCameraIdle() async {
    final c = _controller;
    if (c == null) return;
    final bounds = await c.getVisibleRegion();
    widget.onCameraIdle((
      minLat: bounds.southwest.latitude,
      minLon: bounds.southwest.longitude,
      maxLat: bounds.northeast.latitude,
      maxLon: bounds.northeast.longitude,
    ));
  }
}

/// The source and the four layers, lifted out of the state class so the
/// widget's own file stays about the widget. Same split as `log_sheet.dart`.
extension _Layers on _ServiceMapViewState {
  Future<void> _addLayers(MapLibreMapController c) async {
    await c.addSource(
      kServiceSourceId,
      GeojsonSourceProperties(
        data: serviceGeoJson(widget.points, selectedId: widget.selectedId),
        cluster: true,
        clusterMaxZoom: kClusterMaxZoom.toDouble(),
        clusterRadius: kClusterRadius.toDouble(),
      ),
    );

    // Order matters — later layers draw on top. Individual points above
    // clusters so a lone stop at the edge of a cluster is still tappable.
    await c.addCircleLayer(
      kServiceSourceId,
      kClusterLayerId,
      CircleLayerProperties.fromJson(clusterCirclePaint()),
      filter: ['has', 'point_count'],
    );
    await c.addSymbolLayer(
      kServiceSourceId,
      kClusterCountLayerId,
      const SymbolLayerProperties(
        textField: [Expressions.get, 'point_count_abbreviated'],
        textSize: 12,
        textColor: '#F2F4F3',
        textIgnorePlacement: true,
        textAllowOverlap: true,
      ),
      filter: ['has', 'point_count'],
    );
    await c.addCircleLayer(
      kServiceSourceId,
      kPointLayerId,
      CircleLayerProperties.fromJson(pointCirclePaint()),
      filter: [
        '!',
        ['has', 'point_count'],
      ],
    );
    await c.addCircleLayer(
      kServiceSourceId,
      kSelectedLayerId,
      CircleLayerProperties.fromJson(selectedCirclePaint()),
      filter: [
        '==',
        ['get', 'selected'],
        true,
      ],
    );
  }
}

/// Shown over a map whose layers never loaded.
class _StyleFailed extends StatelessWidget {
  const _StyleFailed({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return ColoredBox(
      color: C.bg.withValues(alpha: 0.86),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.mapLayersFailed,
                textAlign: TextAlign.center,
                style: sans(size: 14, color: C.muted, height: 1.5),
              ),
              const SizedBox(height: 16),
              QuietButton(l.retry, onTap: onRetry),
            ],
          ),
        ),
      ),
    );
  }
}
// x
