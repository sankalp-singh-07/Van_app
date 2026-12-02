// The map tab's sections, split out of `map_tab.dart` purely for size.
//
// A `part`, not a separate library: everything here is private to the map tab
// and none of it is reusable.
part of 'map_tab.dart';

/// Mirrors `hasBundleSource` in `bundle_source.dart`: part files cannot import,
/// so the build flag is read here rather than imported. Canonical decision
/// lives there.
bool get _hasPointSource =>
    const String.fromEnvironment('VANTERA_BUNDLE_URL').isNotEmpty;

/// Cache-warming triggers: the viewport and the van both fill the local
/// table; the streams do the showing.
///
/// Split from [_MapTabState] for size, same pattern as `_MapViewLogic` in the
/// map view: behaviour that would push the state past the size gate lives in
/// the mixin, selection and camera state stay in the class.
mixin ServiceWarmth on ConsumerState<MapTab> {
  final _moveGate = _MoveGate();

  /// Refill when the van meaningfully moved, not when the GPS jittered.
  /// Called from build: fixes arrive far more often than the van moves 5 km.
  void listenForVanMoves() {
    ref.listen<({double lat, double lon})?>(vanPositionProvider, (_, next) {
      if (next != null && _moveGate.pass(next)) {
        unawaited(ref.read(serviceSyncProvider).refresh());
      }
    });
  }

  /// Forced refill for the error card's retry: online first, then re-read.
  /// Either half alone would leave a stale error card over fresh rows, or
  /// fresh rows unread.
  VoidCallback? retryNearbyFor(({double lat, double lon})? at) {
    if (at == null) return null;
    return () {
      unawaited(ref.read(serviceSyncProvider).refresh(force: true));
      ref.invalidate(nearbyServicesProvider(at));
    };
  }

  /// Fetch the visible box, then re-read the stream so the markers and the
  /// list pick up the new rows. Fire-and-forget — panning never waits on the
  /// network. The drift watch usually fires on the write by itself; the
  /// invalidation is the backstop for a coalesced event.
  void warmViewport(BBox box) {
    unawaited(
      ref
          .read(serviceSyncProvider)
          .refreshBox(
            minLat: box.minLat,
            minLon: box.minLon,
            maxLat: box.maxLat,
            maxLon: box.maxLon,
          )
          .then((_) {
            if (!mounted) return;
            final at = ref.read(vanPositionProvider);
            if (at != null) ref.invalidate(nearbyServicesProvider(at));
          }),
    );
  }
}

/// Passes only moves worth refilling the cache for: ~5 km, latitude-corrected.
///
/// A fixed 0.05° longitude gate is ~5 km at the equator but ~2.5 km at 60°N,
/// refetching twice as often where vans actually winter. The threshold scales
/// with cos(lat) like [downloadBox] does, and sub-5 km hops still pass when
/// the haversine says they moved.
class _MoveGate {
  ({double lat, double lon})? _last;

  bool pass(({double lat, double lon}) next) {
    final last = _last;
    if (last != null) {
      if ((next.lat - last.lat).abs() < 0.05 &&
          (next.lon - last.lon).abs() < moveGateLonThreshold(next.lat)) {
        return false;
      }
      // ponytail: haversine guard so diagonal ~4 km moves don't slip the gate
      if (haversineKm(last.lat, last.lon, next.lat, next.lon) < 5) {
        return false;
      }
    }
    _last = next;
    return true;
  }
}

/// Longitude gate for [_MoveGate], in degrees.
///
/// A fixed 0.05° is ~5 km at the equator but ~2.5 km at 60°N, refetching
/// twice as often where vans actually winter. Scales with cos(lat) like
/// [downloadBox] does. Top-level so the correction is unit-testable.
double moveGateLonThreshold(double lat) =>
    0.05 / (cosDeg(lat).clamp(0.2, 1.0));

/// Cosine of degrees, for longitude correction.
double cosDeg(double deg) {
  // math imported as math in map_tab.dart
  return math.cos(deg * math.pi / 180);
}

/// What a download would cover.
///
/// The visible box when there is a map to read one off, otherwise a box
/// around the van — in list mode there is no camera, and "download around
/// me" is still the thing the user is asking for. Roughly 55 km a side, which
/// is a day's driving rather than a country.
///
/// A top-level function of its inputs rather than a state method so the state
/// class stays about selection, camera box and watches: the only state it
/// reads is passed in.
BBox? downloadBox(BBox? visible, ({double lat, double lon})? at) {
  if (visible != null) return visible;
  if (at == null) return null;
  const half = 0.25;
  // Longitude degrees shrink with latitude; without the cosine the box was
  // ~28 km wide at 60°N, half the "roughly 55 km a side" promised here.
  final lonHalf = half / math.cos(at.lat * math.pi / 180).clamp(0.2, 1.0);
  return (
    minLat: at.lat - half,
    minLon: at.lon - lonHalf,
    maxLat: at.lat + half,
    maxLon: at.lon + lonHalf,
  );
}

/// The tab's head: title row, download control, filter bar.
///
/// Split out of [_MapTabState.build] with the stretch preserved: the parent
/// column stretches its children, so this nests a stretching column rather
/// than inlining the widgets — same constraints, same pixels.
class _MapColumnHead extends StatelessWidget {
  const _MapColumnHead({
    required this.listMode,
    required this.canShowMap,
    required this.resourceKey,
    required this.onToggle,
    required this.onDownload,
  });

  final bool listMode;
  final bool canShowMap;
  final String resourceKey;
  final VoidCallback onToggle;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          listMode: listMode,
          canShowMap: canShowMap,
          onToggle: onToggle,
          // Hidden when the build has no point source (a download would write
          // zero stops); otherwise always enabled, never absent. With no area
          // yet the tap says so instead of going dead. The box is read at tap
          // time, not build time: the camera keeps moving without rebuilding
          // (see `onCameraIdle`), so a box captured here would be stale by
          // the tap.
          onDownload: onDownload,
        ),
        const SizedBox(height: 12),
        MapFilterBar(resourceKey: resourceKey),
        const SizedBox(height: 12),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.listMode,
    required this.canShowMap,
    required this.onToggle,
    required this.onDownload,
  });

  final bool listMode;
  final bool canShowMap;
  final VoidCallback onToggle;

  /// Always enabled when shown: with no area yet the tap explains why rather
  /// than going dead. Hidden entirely when the build has no point source.
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l.stopsNearYou,
                  style: sans(size: 24, weight: FontWeight.w600, spacing: -0.5),
                ),
                const SizedBox(height: 4),
                Text(l.rankedByDetour, style: sans(size: 13, color: C.muted)),
              ],
            ),
          ),
          // [Pressable] rather than a bare detector: 8 px around a 20 px icon
          // is a 36 dp target, under the floor, and a `GestureDetector` is not
          // focusable so neither control was reachable by keyboard or Switch
          // Control.
          // Hidden when the build has no point source: a download would write
          // zero stops, and a permanently dead button reads as broken.
          if (_hasPointSource)
            Pressable(
              onTap: onDownload,
              label: l.downloadThisArea,
              child: const Icon(
                Icons.download_for_offline_outlined,
                color: C.muted,
                size: 20,
              ),
            ),
          if (canShowMap)
            Pressable(
              onTap: onToggle,
              label: listMode ? l.showMap : l.showList,
              child: Icon(
                listMode ? Icons.map_outlined : Icons.list,
                color: C.muted,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}

/// The map-or-list surface: markers and clustering with tiles, the same
/// ranking as a list without.
///
/// Split out of [_MapTabState.build] so the state keeps the selection, the
/// camera box and the watches while this owns only the layout. Values in,
/// pixels out — every watch stays in the parent, where reactivity lives.
class _MapSurface extends StatelessWidget {
  const _MapSurface({
    required this.showMap,
    required this.ranked,
    required this.selectedId,
    required this.at,
    required this.fallbackCentre,
    required this.rankedAsync,
    required this.resourceKey,
    required this.formats,
    required this.hasPosition,
    required this.nearbyCount,
    required this.filtered,
    required this.onSelected,
    required this.onCameraIdle,
    required this.onClearFilters,
    required this.onRetry,
    required this.onDownload,
    this.fills = const [],
    this.onRefresh,
    this.onAddLocation,
  });

  final bool showMap;
  final List<RankedService> ranked;
  final String? selectedId;
  final ({double lat, double lon})? at;
  final ({double lat, double lon})? fallbackCentre;
  final AsyncValue<List<RankedService>> rankedAsync;
  final String resourceKey;
  final Formats formats;
  final bool hasPosition;
  final int nearbyCount;
  final bool filtered;
  final ValueChanged<String> onSelected;
  final ValueChanged<BBox> onCameraIdle;
  final VoidCallback onClearFilters;
  final VoidCallback? onRetry;

  /// Opens the region download sheet for the current box. Shared with the
  /// header icon: one entry point, so the two never disagree.
  final VoidCallback onDownload;

  /// The user's own fills with coordinates, drawn as a separate layer.
  /// Plain records (not a provider read) so this stays values-in/pixels-out.
  final List<FillFix> fills;

  /// Pull-to-refresh for the list surface. Null renders the plain list.
  final Future<void> Function()? onRefresh;

  final VoidCallback? onAddLocation;

  @override
  Widget build(BuildContext context) {
    if (!showMap) {
      return Positioned.fill(
        child: ServiceList(
          ranked: const [],
          rankedAsync: rankedAsync,
          resourceKey: resourceKey,
          formats: formats,
          focusId: selectedId,
          hasPosition: hasPosition,
          nearbyCount: nearbyCount,
          filtered: filtered,
          onClearFilters: onClearFilters,
          onRetry: onRetry,
          onRefresh: onRefresh,
          onAddLocation: onAddLocation,
          onSelected: onSelected,
        ),
      );
    }
    // Map visible but no markers: previously a silent empty canvas. Overlay
    // the same four-state explanation the list uses so panning/loading/filter
    // states are knowable without switching to list mode.
    final isLoading = rankedAsync.isLoading;
    final hasError = rankedAsync.hasError;
    final isEmpty = ranked.isEmpty && !isLoading && !hasError;
    return Positioned.fill(
      child: Stack(
        children: [
          ServiceMapView(
            points: [for (final r in ranked) r.point],
            selectedId: selectedId,
            centre: at,
            fallbackCentre: fallbackCentre,
            fills: fills,
            onSelected: onSelected,
            onCameraIdle: onCameraIdle,
          ),
          if (isLoading)
            const Positioned(
              left: 0,
              right: 0,
              top: 16,
              child: Center(child: Text('…')),
            ),
          if (isEmpty)
            _MapEmptyOverlay(
              hasPosition: hasPosition,
              nearbyCount: nearbyCount,
              filtered: filtered,
              onClearFilters: onClearFilters,
              onDownload: onDownload,
              onAddLocation: onAddLocation,
            ),
        ],
      ),
    );
  }
}

/// Whether the map's empty-state overlay offers the download CTA.
///
/// Only where a download can actually land stops: position known (there is an
/// area to size the box from), filters not hiding cached stops (the way out
/// there is clearing them, not downloading), and a point source in this build
/// (a download would otherwise write zero stops).
///
/// A top-level function of its inputs rather than an inline `if` so the
/// no-data arm's gating is unit-testable: the overlay itself only renders over
/// a live MapLibre view, which cannot pump in `flutter test`.
bool overlayDownloadCtaVisible({
  required bool hasPosition,
  required bool filtered,
  required int nearbyCount,
  required bool hasPointSource,
}) {
  final hiddenByFilters = filtered && nearbyCount > 0 ? nearbyCount : 0;
  return hasPosition && hiddenByFilters == 0 && hasPointSource;
}

/// Compact empty-state over the live map. Same inputs and same copy as
/// `ServiceList._Empty` — diverging the wording here is how the map and the
/// list end up disagreeing about why there is nothing to show.
class _MapEmptyOverlay extends StatelessWidget {
  const _MapEmptyOverlay({
    required this.hasPosition,
    required this.nearbyCount,
    required this.filtered,
    required this.onClearFilters,
    required this.onDownload,
    this.onAddLocation,
  });

  final bool hasPosition;
  final int nearbyCount;
  final bool filtered;
  final VoidCallback onClearFilters;
  final VoidCallback onDownload;
  final VoidCallback? onAddLocation;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final hiddenByFilters = filtered && nearbyCount > 0 ? nearbyCount : 0;
    // showMap implies hasTiles, so only three nothings are reachable here.
    // With no point source the no-data branch is a build-configuration
    // problem, not an empty country: say so with the download sheet's copy.
    final (title, body) = switch ((hasPosition, hiddenByFilters)) {
      (false, _) => (l.listEmptyNoLocationTitle, l.listEmptyNoLocationBody),
      (true, > 0) => (
        l.listEmptyFilteredTitle,
        l.listEmptyFilteredBody(hiddenByFilters),
      ),
      (true, _) => _hasPointSource
          ? (l.listEmptyNoDataTitle, l.listEmptyNoDataBody)
          : (l.listEmptyNoDataTitle, l.downloadNoPointSource),
    };
    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: Panel(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: sans(size: 14, weight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              body,
              style: sans(size: 13, color: C.muted, height: 1.45),
              textAlign: TextAlign.center,
            ),
            if (hiddenByFilters > 0) ...[
              const SizedBox(height: 8),
              QuietButton(l.listClearFilters, onTap: onClearFilters),
            ],
            if (!hasPosition && onAddLocation != null) ...[
              const SizedBox(height: 8),
              AccentButton('Add location', onTap: onAddLocation!),
            ],
            // The properly-sized way onto the download the header icon also
            // offers: the icon is a 20 px target, this is the screen's action.
            // Gated by [overlayDownloadCtaVisible]: same rule, one place.
            if (overlayDownloadCtaVisible(
              hasPosition: hasPosition,
              filtered: filtered,
              nearbyCount: nearbyCount,
              hasPointSource: _hasPointSource,
            )) ...[
              const SizedBox(height: 8),
              AccentButton(l.downloadThisArea, onTap: onDownload),
            ],
          ],
        ),
      ),
    );
  }
}

/// The ranked load failing, over whatever surface is underneath.
class _StopsErrorCard extends StatelessWidget {
  const _StopsErrorCard({required this.onRetry});

  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      top: 16,
      child: InlineErrorCard(
        what: L.of(context).stopsLoadFailed,
        known: '',
        retryLabel: L.of(context).retry,
        onRetry: onRetry,
      ),
    );
  }
}

/// The selected stop, pinned to the foot of the stack.
class _SelectedCard extends StatelessWidget {
  const _SelectedCard({
    required this.point,
    required this.detourMinutes,
    required this.routed,
    required this.formats,
    required this.onDismiss,
    required this.onOpen,
  });

  final ServicePoint point;
  final int detourMinutes;
  final bool routed;
  final Formats formats;
  final VoidCallback onDismiss;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      // Duo: readable card centered; phone (<600) identical via early return.
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth < 600) {
            return ServiceCard(
              point: point,
              formats: formats,
              detourMinutes: detourMinutes,
              routed: routed,
              onDismiss: onDismiss,
              onOpen: onOpen,
            );
          }
          return Center(
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: kMaxContentWidth),
              child: ServiceCard(
                point: point,
                formats: formats,
                detourMinutes: detourMinutes,
                routed: routed,
                onDismiss: onDismiss,
                onOpen: onOpen,
              ),
            ),
          );
        },
      ),
    );
  }
}
