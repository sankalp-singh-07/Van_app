// The map's machinery, split out of `map_view.dart` purely for size: the
// memoised features, the platform-controller event handlers, the layer
// setup, and the two chrome widgets.
//
// One mixin, not a helper class, because every one of these answers with
// `setState`, reads `widget.*` or touches the controller the state owns —
// a separate object would need all three plumbed through. Same split as
// `log_sheet.dart`'s `_LogSheetCommit` and the paywall's part files: same
// state object, lines that live elsewhere.
part of 'map_view.dart';

/// The state class's other half: memoised features plus everything that
/// answers the native controller (style load, taps, camera moves, re-centre).
mixin _MapViewLogic on State<ServiceMapView> {
  // ponytail: cache serialized features by length+ids hash
  int _featuresHash = 0;
  Map<String, Object?>? _featuresCache;

  int _pointsHash(List<ServicePoint> pts, String? sel) {
    var h = pts.length.hashCode ^ (sel?.hashCode ?? 0);
    for (final p in pts) {
      h = Object.hash(
        h,
        p.id,
        p.lat,
        p.lon,
        p.blockedAt,
        p.lastConfirmedAt,
        p.kind,
        p.id == sel,
      );
    }
    return h;
  }

  Map<String, Object?> _cachedFeatures() {
    final h = _pointsHash(widget.points, widget.selectedId);
    if (_featuresCache != null && h == _featuresHash) return _featuresCache!;
    _featuresHash = h;
    return _featuresCache = serviceFeatures(
      widget.points,
      selectedId: widget.selectedId,
    );
  }

  // ponytail: same length+ids hash cache as the service points above
  int _fillsHash = 0;
  Map<String, Object?>? _fillsCache;

  int _fillsHashOf(List<FillFix> fills) {
    var h = fills.length.hashCode;
    for (final f in fills) {
      h = Object.hash(h, f.id, f.lat, f.lon);
    }
    return h;
  }

  Map<String, Object?> _cachedFills() {
    final h = _fillsHashOf(widget.fills);
    if (_fillsCache != null && h == _fillsHash) return _fillsCache!;
    _fillsHash = h;
    return _fillsCache = fillsFeatures(widget.fills);
  }

  MapLibreMapController? _controller;
  bool _styleReady = false;

  /// Bumped to force a fresh platform view after a failed style load. Using it
  /// as the map's key is what makes the retry actually retry: the old view may
  /// have half its layers added, and re-running [_onStyleLoaded] against it
  /// would throw on the first id collision.
  int _attempt = 0;
  bool _styleFailed = false;

  /// Put the camera back on the van.
  ///
  /// The map opens centred and then the user pans, and there was no way back:
  /// `myLocationTrackingMode` is deliberately `none` (P15 — the map shows where
  /// you are, it does not follow you), so nothing ever re-centres on its own.
  /// Finding your own dot again meant pinching around until you saw it.
  ///
  /// Animated rather than jumped, so it reads as the camera moving rather than
  /// as the map being replaced — the same call `_scrollToOffer` makes on the
  /// paywall for the same reason.
  Future<void> _recentre() async {
    final c = _controller;
    final at = widget.centre;
    if (c == null || at == null) return;
    await c.animateCamera(
      CameraUpdate.newLatLngZoom(LatLng(at.lat, at.lon), 11),
    );
  }

  /// Whether the camera has flown to the live fix once. Set only when a fly
  /// actually issues (controller present), so a fix that beats the controller
  /// retries at style-ready instead of being marked done and stranded.
  bool _flownToFix = false;

  /// Open on the van the once, on the first fix. The initial camera was built
  /// while the position was still resolving (fallback region or Europe), so
  /// without this the map greets a located user with the wrong continent.
  /// Never re-fires: panning after that belongs to the user.
  void _flyToFixIfFirst() {
    if (_flownToFix || widget.centre == null || _controller == null) return;
    _flownToFix = true;
    unawaited(_recentre());
  }

  void _retryStyle() => setState(() {
    _attempt++;
    _styleFailed = false;
    _styleReady = false;
    _controller = null;
  });

  /// Adds the source and the three layers.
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
    // Style and controller both exist from here: if the fix beat them here,
    // open on the van rather than the fallback behind it.
    _flyToFixIfFirst();
  }

  Future<void> _pushPoints({
    bool pushPoints = true,
    bool pushFills = true,
  }) async {
    final c = _controller;
    if (c == null) return;
    // One payload, one channel crossing per changed source. An unchanged
    // source is not re-sent: its cached payload is already on the native side.
    if (pushPoints) {
      await c.setGeoJsonSource(
        kServiceSourceId,
        // One payload, one channel crossing, however many points. Cached by hash.
        _cachedFeatures(),
      );
    }
    if (pushFills) {
      await c.setGeoJsonSource(kFillsSourceId, _cachedFills());
    }
  }

  Future<void> _onClick(Point<double> screen, LatLng coordinate) async {
    try {
      final c = _controller;
      if (c == null) return;

      // Points first: a lone stop at a cluster edge stays tappable.
      // Fills are markers only (personal log dots, not shared stops): kFillsLayerId is never queried, so tapping one does nothing and never enters selection/ranking.
      final hits = await c.queryRenderedFeatures(screen, [kPointLayerId], null);
      if (hits.isNotEmpty) {
        final id =
            ((hits.first as Map?)?['properties'] as Map?)?['id'] as String?;
        if (id != null) widget.onSelected(id);
        return;
      }
      // Then clusters: zoom in rather than dead-end. Querying every layer
      // would also hit roads and water; these two are the only tappables.
      final clusters = await c.queryRenderedFeatures(screen, [
        kClusterLayerId,
      ], null);
      if (clusters.isEmpty) return;
      try {
        final zoom = (await c.queryCameraPosition())?.zoom ?? 8;
        await c.animateCamera(
          CameraUpdate.newLatLngZoom(coordinate, (zoom + 2).clamp(0, 16)),
        );
      } on Object {
        return;
      }
    } on Object {
      return;
    }
  }

  Future<void> _onCameraIdle() async {
    try {
      final c = _controller;
      if (c == null) return;
      final bounds = await c.getVisibleRegion();
      widget.onCameraIdle((
        minLat: bounds.southwest.latitude,
        minLon: bounds.southwest.longitude,
        maxLat: bounds.northeast.latitude,
        maxLon: bounds.northeast.longitude,
      ));
    } on Object {
      return;
    }
  }

  /// The two sources and the four layers.
  ///
  /// `data` is the decoded map, never the JSON string: iOS feeds a string to
  /// `URL(string:)` first and a GeoJSON document is not a URL, so it falls
  /// through to a JSON write of a top-level string and the process dies with
  /// `NSInvalidArgumentException` and no Dart stack. Same shape as
  /// `setGeoJsonSource`, which always took the map.
  Future<void> _addLayers(MapLibreMapController c) async {
    await c.addSource(
      kServiceSourceId,
      GeojsonSourceProperties(
        data: _cachedFeatures(),
        cluster: true,
        clusterMaxZoom: kClusterMaxZoom.toDouble(),
        clusterRadius: kClusterRadius.toDouble(),
      ),
    );
    // Unclustered: personal fills are dozens, not thousands, and every one
    // deserves its own dot. Same one-source-one-payload shape as above, so
    // panning still never touches Dart.
    await c.addSource(
      kFillsSourceId,
      GeojsonSourceProperties(data: _cachedFills()),
    );

    // Order matters — later layers draw on top. Individual points above
    // clusters so a lone stop at the edge of a cluster is still tappable.
    // No count labels: text needs a glyph source and the style ships none
    // (see `service_layers.dart`).
    await c.addCircleLayer(
      kServiceSourceId,
      kClusterLayerId,
      CircleLayerProperties.fromJson(clusterCirclePaint()),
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
    // Fills above the shared points so a personal dot is never buried in the
    // texture underneath, below the selection ring so selection stays on top.
    await c.addCircleLayer(
      kFillsSourceId,
      kFillsLayerId,
      CircleLayerProperties.fromJson(fillsCirclePaint()),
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

/// The one piece of chrome on the map.
///
/// Bottom-right, above the attribution button rather than over it — MapLibre
/// draws that at `bottomRight` and ODbL requires it to stay legible.
class _RecentreButton extends StatelessWidget {
  const _RecentreButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    // Clears MapLibre's own attribution row.
    padding: const EdgeInsets.only(bottom: 24),
    child: Pressable(
      onTap: onTap,
      label: L.of(context).mapRecentre,
      focusRadius: 22,
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          color: C.panel,
          shape: BoxShape.circle,
          border: Border.all(color: C.borderLit),
        ),
        child: const Icon(Icons.my_location, size: 20, color: C.text),
      ),
    ),
  );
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

/// Location dead-end, made actionable.
///
/// Previously a denied-forever grant or disabled services left a silent map:
/// no blue dot, no explanation, no way back. This card names the state and
/// hands over the two Settings switches plus a retry for the resume path.
class _LocationBlockedCard extends StatelessWidget {
  const _LocationBlockedCard({
    required this.serviceDisabled,
    required this.onOpenAppSettings,
    required this.onOpenLocationSettings,
    required this.onRetry,
  });

  final bool serviceDisabled;
  final VoidCallback onOpenAppSettings;
  final VoidCallback onOpenLocationSettings;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            serviceDisabled
                ? l.locationServiceOffTitle
                : l.locationBlockedTitle,
            style: sans(size: 14, weight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(
            serviceDisabled ? l.locationServiceOffBody : l.locationBlockedBody,
            style: sans(size: 13, color: C.muted, height: 1.45),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: QuietButton(
                  l.locationOpenAppSettings,
                  onTap: onOpenAppSettings,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: QuietButton(
                  l.locationOpenDeviceSettings,
                  onTap: onOpenLocationSettings,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          QuietButton(l.retry, onTap: onRetry),
        ],
      ),
    );
  }
}
