import 'dart:async';
import 'dart:math' show Point;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../fills_layer.dart';
import '../map_style.dart';
import '../service_layers.dart';

part 'map_view_parts.dart';

/// The MapLibre surface.
///
/// Owns the controller and nothing else — no filtering, no ranking, no
/// database. It is handed a list of points, a list of the user's own fills
/// and a selection and it draws them; every decision about *which* points is
/// made above it, where it can be tested without a platform view.
///
/// See `service_layers.dart` for why the points arrive as one GeoJSON string
/// rather than as annotations. That is the difference between 60 fps at 2,000
/// markers and a slideshow.
class ServiceMapView extends StatefulWidget {
  const ServiceMapView({
    required this.points,
    required this.onSelected,
    required this.onCameraIdle,
    this.fills = const [],
    this.selectedId,
    this.centre,
    this.fallbackCentre,
    this.styleString,
    this.onEscape,
    super.key,
  });

  final List<ServicePoint> points;

  /// The user's own logged fills with coordinates (see `fills_layer.dart`).
  /// Plain records, so this widget stays testable without a database.
  /// Defaults to empty, so existing callers draw exactly what they drew.
  final List<FillFix> fills;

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

  /// Override for the base tiles. Null keeps the dark style (documented:
  /// no light tile JSON ships, so dark is retained and light theme stays out
  /// of scope). Stream C wires a light JSON here when one exists.
  final String? styleString;

  /// Escape clears selection/focus. Optional so existing callers do not change
  /// behaviour; the tab passes a deselect when it has one. Wrapper-only —
  /// core map logic stays with Stream C.
  final VoidCallback? onEscape;

  @override
  State<ServiceMapView> createState() => _ServiceMapViewState();
}

class _ServiceMapViewState extends State<ServiceMapView>
    with WidgetsBindingObserver, _MapViewLogic {
  /// Whether the blue dot may be drawn, decided by the *live* permission
  /// state rather than by "do we have a persisted centre". A persisted
  /// coordinate says nothing about the permission now: one revoked in Settings
  /// used to leave the map claiming a position it was not allowed to have,
  /// and a granted one never turned the dot on at all.
  bool _locationAllowed = false;
  bool _permissionDeniedForever = false;
  bool _serviceDisabled = false;
  bool _permissionAsked = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_ensurePermission());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // The cheap re-check: returning from Settings is exactly a resume.
    if (state == AppLifecycleState.resumed) {
      unawaited(_checkLocationPermission());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> _checkLocationPermission() async {
    final allowed = await _locationPermitted();
    if (mounted && allowed != _locationAllowed) {
      setState(() => _locationAllowed = allowed);
    }
  }

  /// First-entry prompt: check, then request once. Never loops — a denial
  /// stays a denial until the user returns from Settings (resume re-checks).
  Future<void> _ensurePermission() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        if (mounted) {
          setState(() {
            _serviceDisabled = true;
            _locationAllowed = false;
          });
        }
        return;
      }
      var p = await Geolocator.checkPermission();
      if ((p == LocationPermission.denied) && !_permissionAsked) {
        _permissionAsked = true;
        p = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      setState(() {
        _permissionDeniedForever = p == LocationPermission.deniedForever;
        _serviceDisabled = false;
        _locationAllowed =
            p == LocationPermission.whileInUse ||
            p == LocationPermission.always;
      });
    } on Object {
      return;
    }
  }

  Future<bool> _locationPermitted() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return false;
      final p = await Geolocator.checkPermission();
      // `whenInUse` is the only grant this app asks for; there is no `always`
      // anywhere in it. Never prompts.
      return p == LocationPermission.whileInUse ||
          p == LocationPermission.always;
    } on Object {
      return false;
    }
  }

  @override
  void didUpdateWidget(ServiceMapView old) {
    super.didUpdateWidget(old);
    // length+ids hash, not listEquals O(n) deep + JSON serialize per rebuild
    final pointsChanged =
        old.selectedId != widget.selectedId ||
        old.points.length != widget.points.length ||
        _pointsHash(old.points, old.selectedId) !=
            _pointsHash(widget.points, widget.selectedId);
    final fillsChanged =
        _fillsHashOf(old.fills) != _fillsHashOf(widget.fills);
    // First fix: the initial camera was built while the position was still
    // resolving, so fly from the fallback to the van once it lands.
    if (old.centre == null && widget.centre != null) _flyToFixIfFirst();
    if (_styleReady && (pointsChanged || fillsChanged)) {
      // Fire-and-forget into a platform channel: a throw here (disposed
      // controller, half-loaded style) must surface the retry card, not an
      // unhandled async error with stale markers on screen.
      unawaited(
        _pushPoints(
          pushPoints: pointsChanged,
          pushFills: fillsChanged,
        ).catchError((Object _) {
          if (mounted) setState(() => _styleFailed = true);
        }),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Wrappers only (Stream D): SafeArea + container Semantics + Escape.
    // Core controller/layers/style logic untouched (Stream C).
    //
    // ServiceList (in the tab beside this view) is the semantic equivalent:
    // every stop drawn here exists there as text, so a screen reader has a
    // full alternative to the canvas.
    final stack = Stack(
      children: [
        Positioned.fill(child: _map),
        // Only when there is a fix to go back to. Absent rather than disabled:
        // with no position it is not a control that is temporarily unavailable,
        // it is a control with no meaning — and `ServiceList`'s empty state
        // already explains the no-location case in words.
        if (widget.centre != null && !_styleFailed)
          Positioned.directional(
            textDirection: Directionality.of(context),
            end: 12,
            bottom: 12 + MediaQuery.of(context).viewPadding.bottom,
            child: _RecentreButton(onTap: () => unawaited(_recentre())),
          ),
        // Permission dead-end, made actionable: denied-forever or disabled
        // services previously left a silent map with no blue dot and no way
        // back. This card names the state and hands over the Settings switch.
        if ((_permissionDeniedForever || _serviceDisabled) && !_styleFailed)
          PositionedDirectional(
            start: 16,
            end: 16,
            bottom: 16 + MediaQuery.of(context).viewPadding.bottom,
            child: _LocationBlockedCard(
              serviceDisabled: _serviceDisabled,
              onOpenAppSettings: () => unawaited(Geolocator.openAppSettings()),
              onOpenLocationSettings: () =>
                  unawaited(Geolocator.openLocationSettings()),
              onRetry: () => unawaited(_ensurePermission()),
            ),
          ),
        // Only over a map that will never show a stop. The base tiles underneath
        // are still real, so this sits above them rather than replacing them.
        if (_styleFailed)
          Positioned.fill(child: _StyleFailed(onRetry: _retryStyle)),
      ],
    );
    final withSemantics = Semantics(
      container: true,
      label: L.of(context).mapSemantic,
      child: stack,
    );
    final withSafeArea = SafeArea(child: withSemantics);
    final onEscape = widget.onEscape;
    if (onEscape == null) return withSafeArea;
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): onEscape,
      },
      child: Focus(autofocus: false, child: withSafeArea),
    );
  }

  Widget get _map => MapLibreMap(
    key: ValueKey(_attempt),
    styleString: widget.styleString ?? darkStyleJson(),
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
    // Gated on the style too: enabling the native dot before a style exists
    // is a native NPE with no Dart stack (upstream maplibre_gl #534). The
    // dot lands one rebuild later; nothing else reads this flag.
    myLocationEnabled: _locationAllowed && _styleReady,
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
}
