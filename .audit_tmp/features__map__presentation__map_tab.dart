import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart' show BBox;
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../map_style.dart';
import 'download_sheet.dart';
import 'filter_bar.dart';
import 'map_view.dart';
import 'nearest_panel.dart';
import 'service_card.dart';
import 'service_list.dart';

/// The MAP tab.
///
/// Two renderings of one data set, and which one appears is not a preference:
///
///  * **The map**, when this build has a tile source and the user is somewhere
///    covered by one. Markers, clustering, tap to select.
///  * **The ranked list**, otherwise. Not a degraded fallback — it is the same
///    ranking, in the form that actually answers "what does this stop cost me",
///    and it is the form that works with no tiles downloaded at all.
///
/// The list is always reachable from the map, because on a map you cannot see
/// which of two markers is the cheaper detour and that is the question.
class MapTab extends ConsumerStatefulWidget {
  const MapTab({this.focusId, super.key});

  /// From the `vantera://service/<id>` deep link.
  final String? focusId;

  @override
  ConsumerState<MapTab> createState() => _MapTabState();
}

class _MapTabState extends ConsumerState<MapTab> {
  String? _selectedId;
  bool _listMode = false;

  /// The last box the camera came to rest on. What "this area" means when the
  /// user asks to download it.
  BBox? _visible;

  @override
  void initState() {
    super.initState();
    _selectedId = widget.focusId;
  }

  /// A deep link arriving at a shell that is already alive. The shell survives
  /// across links on purpose (shared page key), so `initState` only covers the
  /// cold start; without this, `vantera://service/<id>` on a running app
  /// switched to the map tab and never selected the point.
  @override
  void didUpdateWidget(MapTab old) {
    super.didUpdateWidget(old);
    if (widget.focusId != old.focusId && widget.focusId != null) {
      setState(() => _selectedId = widget.focusId);
    }
  }

  /// What a download would cover.
  ///
  /// The visible box when there is a map to read one off, otherwise a box
  /// around the van — in list mode there is no camera, and "download around
  /// me" is still the thing the user is asking for. Roughly 55 km a side, which
  /// is a day's driving rather than a country.
  BBox? _downloadBox(({double lat, double lon})? at) {
    if (_visible != null) return _visible;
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

  @override
  Widget build(BuildContext context) {
    final autonomy = ref.watch(autonomyProvider);
    // Pre-selected to the constraint that is actually binding. See
    // `MapResourceNotifier` — the reason someone opens this tab is almost
    // always the thing about to run out.
    final key = ref.watch(mapResourceProvider) ?? autonomy.binding.key;
    final rankedAsync = ref.watch(rankedServicesProvider(key));
    // Markers, the selected card and the list all read the settled value; the
    // list is the only surface that must distinguish loading and error from
    // "nothing here", so only its branch switches on the AsyncValue below.
    final ranked = rankedAsync.asData?.value ?? const [];
    final at = ref.watch(vanPositionProvider);
    final showMap = hasTiles && !_listMode;

    // With no fix, open on the last downloaded region — the place the user
    // told us they care about — which is what `ServiceMapView`'s doc always
    // promised. The hardcoded central-France fallback it actually had put a
    // user in Norway on a foreign country with no stops.
    final regions = ref.watch(mapRegionsProvider).asData?.value ?? const [];
    final fallbackCentre = regions.isEmpty
        ? null
        : (
            lat: (regions.first.minLat + regions.first.maxLat) / 2,
            lon: (regions.first.minLon + regions.first.maxLon) / 2,
          );

    final selected = _selectedId == null
        ? null
        : ranked
              .where((r) => r.point.id == _selectedId)
              .map((r) => r.point)
              .firstOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _Header(
          listMode: _listMode,
          canShowMap: hasTiles,
          onToggle: () => setState(() => _listMode = !_listMode),
          // Null disables rather than hides: a build with no tile source can
          // still download stops and the forecast, and a control that vanishes
          // is one the user cannot ask about.
          onDownload: _downloadBox(at) == null
              ? null
              : () => unawaited(
                  openRegionDownloadSheet(context, box: _downloadBox(at)!),
                ),
        ),
        const SizedBox(height: 12),
        MapFilterBar(resourceKey: key),
        const SizedBox(height: 12),
        Expanded(
          child: Stack(
            children: [
              Positioned.fill(
                child: showMap
                    ? ServiceMapView(
                        points: [for (final r in ranked) r.point],
                        selectedId: _selectedId,
                        centre: at,
                        fallbackCentre: fallbackCentre,
                        onSelected: (id) => setState(() => _selectedId = id),
                        // The camera drives nothing yet: every point for the
                        // selected resource is already in the source, and
                        // re-querying per viewport would trade a query for a
                        // frame drop. The hook does feed the download sheet,
                        // which needs to know what "this area" is, and will be
                        // needed for querying the moment a region is bigger
                        // than memory.
                        onCameraIdle: (box) {
                          final first = _visible == null;
                          _visible = box;
                          // Only the first box changes anything on screen — it
                          // is what enables the download control. Every later
                          // one is read on demand, because rebuilding on every
                          // camera stop is the cost this callback exists to
                          // avoid.
                          if (first) setState(() {});
                        },
                      )
                    : rankedAsync.when(
                        data: (r) => ServiceList(
                          ranked: r,
                          resourceKey: key,
                          focusId: _selectedId,
                          hasPosition: at != null,
                          onSelected: (id) => setState(() => _selectedId = id),
                        ),
                        // Never the "Nothing downloaded here" empty state
                        // while the answer is still pending or failed — that
                        // copy is a claim about the user's downloads.
                        // Static, not a spinner: this tab is alive inside
                        // the shell's IndexedStack, and an indeterminate
                        // animation would keep pumpAndSettle from ever
                        // settling anywhere in the app.
                        loading: () => Center(
                          child: Text('…', style: mono(size: 14, color: C.dim)),
                        ),
                        error: (_, _) => Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 40),
                            child: Text(
                              L.of(context).stopsLoadFailed,
                              style: sans(
                                size: 14,
                                color: C.muted,
                                height: 1.5,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ),
                        ),
                      ),
              ),
              if (selected != null)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ServiceCard(
                    point: selected,
                    formats: ref.watch(formatsProvider),
                    detourMinutes: ranked
                        .firstWhere((r) => r.point.id == selected.id)
                        .detourMinutes(),
                    routed: ranked
                        .firstWhere((r) => r.point.id == selected.id)
                        .isRouted,
                    onDismiss: () => setState(() => _selectedId = null),
                    onOpen: () =>
                        context.push(Routes.serviceDetailFor(selected.id)),
                  ),
                ),
            ],
          ),
        ),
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

  /// Null when there is no area to download — no camera box yet and no known
  /// position. Rendered inert rather than absent.
  final VoidCallback? onDownload;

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
          Pressable(
            onTap: onDownload,
            enabled: onDownload != null,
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
// x
