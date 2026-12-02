import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import '../fills_layer.dart';
import '../map_style.dart';
import '../service_sync.dart';
import 'download_sheet.dart';
import 'filter_bar.dart';
import 'map_view.dart';
import 'nearest_panel.dart';
import 'service_card.dart';
import 'service_list.dart';

part 'map_tab_parts.dart';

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

class _MapTabState extends ConsumerState<MapTab> with ServiceWarmth {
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
    // Refill when the van moved, not when the GPS jittered — see
    // `ServiceWarmth`. The local stream stays the only read path.
    listenForVanMoves();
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
    final selectedRanked = selected == null
        ? null
        : ranked.firstWhere((r) => r.point.id == selected.id);
    final formats = ref.watch(formatsProvider);
    // Cached stops *before* the chips, so the empty state can tell "your
    // filters hid these" from "nothing is downloaded here" — advice the user
    // can act on versus advice that cannot work.
    final nearbyCount = at == null
        ? 0
        : (ref.watch(nearbyServicesProvider(at)).asData?.value ?? const [])
              .length;
    final filtered = !ref.watch(mapFilterProvider).isEmpty;
    // Personal trail: the user's own fills with coordinates, drawn as a
    // separate layer. Gated on the filter-bar toggle; the view takes plain
    // records so it stays testable without a database.
    final fills = ref.watch(fillsVisibleProvider)
        ? ref.watch(visibleFillsProvider)
        : const <FillFix>[];
    // Forced refill for the error card — see `ServiceWarmth`.
    final retryNearby = retryNearbyFor(at);

    // One download entry point for the header icon and the map overlay's CTA:
    // same box, same toast, same sheet. Two closures here would drift apart.
    void downloadArea() {
      final box = downloadBox(_visible, ref.read(vanPositionProvider));
      if (box == null) {
        showToast(context, L.of(context).downloadNeedsArea);
        return;
      }
      unawaited(openRegionDownloadSheet(context, ref, box: box));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _MapColumnHead(
          listMode: _listMode,
          canShowMap: hasTiles,
          resourceKey: key,
          onToggle: () => setState(() => _listMode = !_listMode),
          onDownload: downloadArea,
        ),
        Expanded(
          // Duo/unfolded (>=kTwoColumnWidth): map + 360 panel; phone identical overlay.
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < kTwoColumnWidth || !showMap) {
                return Stack(
                  children: [
                    _MapSurface(
                      showMap: showMap,
                      ranked: ranked,
                      selectedId: _selectedId,
                      at: at,
                      fallbackCentre: fallbackCentre,
                      rankedAsync: rankedAsync,
                      resourceKey: key,
                      formats: formats,
                      hasPosition: at != null,
                      nearbyCount: nearbyCount,
                      filtered: filtered,
                      fills: fills,
                      onDownload: downloadArea,
                      onSelected: (id) => setState(() => _selectedId = id),
                      // The camera warms the cache — see `ServiceWarmth`. The
                      // download sheet still reads `_visible` on demand, which is
                      // why later boxes skip the rebuild.
                      onCameraIdle: (box) {
                        final first = _visible == null;
                        _visible = box;
                        warmViewport(box);
                        // Only the first box changes anything on screen — it
                        // is what enables the download control. Every later
                        // one is read on demand, because rebuilding on every
                        // camera stop is the cost this callback exists to
                        // avoid.
                        if (first) setState(() {});
                      },
                      onClearFilters:
                          ref.read(mapFilterProvider.notifier).clear,
                      onRetry: retryNearby,
                      onAddLocation: () =>
                          context.push(Routes.location),
                      // Pull-to-refresh: forced sync, then re-read so the list
                      // picks up the new rows. Same two halves as `retryNearbyFor`.
                      onRefresh: () async {
                        await ref
                            .read(serviceSyncProvider)
                            .refresh(force: true);
                        if (!mounted) return;
                        final pos = ref.read(vanPositionProvider);
                        if (pos != null) {
                          ref.invalidate(nearbyServicesProvider(pos));
                        }
                      },
                    ),
                    if (rankedAsync.hasError)
                      _StopsErrorCard(onRetry: retryNearby),
                    if (selected != null && selectedRanked != null)
                      _SelectedCard(
                        point: selected,
                        detourMinutes: selectedRanked.detourMinutes(),
                        routed: selectedRanked.isRouted,
                        formats: formats,
                        onDismiss: () => setState(() => _selectedId = null),
                        onOpen: () => context.push(
                            Routes.serviceDetailFor(selected.id)),
                      ),
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(
                    child: Stack(
                      children: [
                        ServiceMapView(
                          points: [for (final r in ranked) r.point],
                          selectedId: _selectedId,
                          centre: at,
                          fallbackCentre: fallbackCentre,
                          fills: fills,
                          onSelected: (id) =>
                              setState(() => _selectedId = id),
                          onCameraIdle: (box) {
                            final first = _visible == null;
                            _visible = box;
                            warmViewport(box);
                            if (first) setState(() {});
                          },
                        ),
                        if (rankedAsync.hasError)
                          _StopsErrorCard(onRetry: retryNearby),
                        if (selected != null && selectedRanked != null)
                          _SelectedCard(
                            point: selected,
                            detourMinutes:
                                selectedRanked.detourMinutes(),
                            routed: selectedRanked.isRouted,
                            formats: formats,
                            onDismiss: () =>
                                setState(() => _selectedId = null),
                            onOpen: () => context.push(
                                Routes.serviceDetailFor(selected.id)),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 360,
                    child: ServiceList(
                      ranked: const [],
                      rankedAsync: rankedAsync,
                      resourceKey: key,
                      formats: formats,
                      focusId: _selectedId,
                      hasPosition: at != null,
                      nearbyCount: nearbyCount,
                      filtered: filtered,
                      onClearFilters:
                          ref.read(mapFilterProvider.notifier).clear,
                      onRetry: retryNearby,
                      onAddLocation: () =>
                          context.push(Routes.location),
                      onRefresh: () async {
                        await ref
                            .read(serviceSyncProvider)
                            .refresh(force: true);
                        if (!mounted) return;
                        final pos = ref.read(vanPositionProvider);
                        if (pos != null) {
                          ref.invalidate(nearbyServicesProvider(pos));
                        }
                      },
                      onSelected: (id) =>
                          setState(() => _selectedId = id),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
