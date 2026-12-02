import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../fills_layer.dart';

/// The map's filter state.
///
/// A notifier rather than screen state because three things read it — the map
/// source, the ranked list and the plan sentence — and the moment it is
/// `setState` in one widget, the other two disagree about what is showing.
class MapFilterNotifier extends Notifier<ServiceFilter> {
  @override
  ServiceFilter build() => const ServiceFilter();

  void toggleService(String kind) {
    final next = {...state.services};
    if (!next.remove(kind)) next.add(kind);
    state = state.copyWith(services: next);
  }

  void setFreeOnly({required bool value}) =>
      state = state.copyWith(freeOnly: value);

  void setHideBlocked({required bool value}) =>
      state = state.copyWith(hideBlocked: value);

  /// Only stops the van fits under. Cleared rather than set to zero — the
  /// difference between "I did not say" and "I am 0 cm tall" is the difference
  /// between seeing every unmeasured stop and seeing none.
  void setVanHeight(int? cm) => cm == null
      ? state = state.copyWith(clearHeight: true)
      : state = state.copyWith(vanHeightCm: cm);

  void setCorridor(RouteCorridor? corridor) => corridor == null
      ? state = state.copyWith(clearCorridor: true)
      : state = state.copyWith(corridor: corridor);

  void clear() => state = const ServiceFilter();
}

final mapFilterProvider = NotifierProvider<MapFilterNotifier, ServiceFilter>(
  MapFilterNotifier.new,
);

/// Which resource the map is showing.
///
/// **Pre-selected to the binding constraint**, which is the design's call and
/// the right one: the reason someone opens this tab is almost always the thing
/// about to run out, and making them pick it again is making them tell the app
/// something it already knows.
class MapResourceNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void select(String? key) => state = key;
}

final mapResourceProvider = NotifierProvider<MapResourceNotifier, String?>(
  MapResourceNotifier.new,
);

/// Resource chips plus the filters that change what is on the map.
class MapFilterBar extends ConsumerWidget {
  const MapFilterBar({required this.resourceKey, super.key});

  final String resourceKey;

  static const _keys = ['water', 'grey', 'propane', 'power'];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final filter = ref.watch(mapFilterProvider);
    final notifier = ref.read(mapFilterProvider.notifier);
    final corridor = ref.watch(routeCorridorProvider).value;
    final fillsVisible = ref.watch(fillsVisibleProvider);

    final bar = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SegRow(
            labels: [l.water, l.grey, l.propane, l.power],
            selectedIndex: _keys.indexOf(resourceKey).clamp(0, 3),
            onPick: (i) =>
                ref.read(mapResourceProvider.notifier).select(_keys[i]),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: [
              // Offered only when there is a route to be on. Hidden rather than
              // disabled: a permanently greyed chip is indistinguishable from a
              // broken one, and until the van has moved there is nothing to
              // explain.
              if (corridor != null)
                _Chip(
                  label: l.filterOnRoute,
                  on: filter.corridor != null,
                  onTap: () => notifier.setCorridor(
                    filter.corridor == null ? corridor : null,
                  ),
                ),
              _Chip(
                label: l.filterFree,
                on: filter.freeOnly,
                onTap: () => notifier.setFreeOnly(value: !filter.freeOnly),
              ),
              // "Fits my van" is gone rather than disabled. Nothing in the app
              // asks for a van height, so the chip could never enable — it was
              // a promise of a feature that does not exist. `setVanHeight` and
              // the filter behind it stay; add the chip back with the question
              // that feeds it, not before.
              _Chip(
                label: l.filterHideBlocked,
                on: filter.hideBlocked,
                onTap: () =>
                    notifier.setHideBlocked(value: !filter.hideBlocked),
              ),
              _Chip(
                // ponytail: plain English until an l10n key exists — no new ARB keys on this stream.
                label: 'My fills',
                on: fillsVisible,
                onTap: () =>
                    ref.read(fillsVisibleProvider.notifier).toggle(),
              ),
            ],
          ),
        ),
      ],
    );
    // Duo: readable bar centered; phone (<600) identical via early return.
    // Horizontal ListView stays scroll-safe inside the 560 cap.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) return bar;
        return Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: kMaxContentWidth),
            child: bar,
          ),
        );
      },
    );
  }
}

/// The corridor the van is travelling along, from the last few day anchors.
///
/// This used to be `Provider((ref) => null)` — a hardcoded null behind a chip
/// that was therefore permanently greyed out, in every build, for every user.
/// [MotionRepo.recentAnchors] already returns exactly the shape a corridor
/// needs and its own comment says it exists to give a heading; it simply had no
/// second caller. Now it does.
///
/// Still null, correctly, when the phone has not seen enough movement to know a
/// direction: [RouteCorridor] treats fewer than two points as "everything is on
/// route", which as a *filter* would be a control that appears to do something
/// and does nothing. A parked van sits in this state and that is fine.
final routeCorridorProvider = FutureProvider<RouteCorridor?>((ref) async {
  final anchors = await ref.watch(motionRepoProvider).recentAnchors(limit: 4);
  if (anchors.length < 2) return null;
  // `recentAnchors` is newest-first; a corridor is a path, so it is walked the
  // way the van drove it.
  return RouteCorridor([
    for (final a in anchors.reversed) (lat: a.lat, lon: a.lon),
  ]);
});

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.on, required this.onTap});

  final String label;
  final bool on;
  final VoidCallback onTap;

  // The `enabled` flag is gone with the two chips that were permanently off.
  // A chip that is offered is a chip that works.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8),
    child: Pressable(
      onTap: onTap,
      label: label,
      selected: on,
      // The bar is a fixed 34 px tall, so the target cannot grow vertically
      // without pushing the map down; it is above the 24 px WCAG 2.2 AA floor,
      // and what [Pressable] adds here that the bare detector never had is
      // focus, keyboard activation and the spoken selected state.
      minTarget: 34,
      focusRadius: 17,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? C.accent.withValues(alpha: 0.12) : C.panel,
          border: Border.all(color: on ? C.accent : C.border),
          borderRadius: BorderRadius.circular(17),
        ),
        child: Text(
          label,
          style: sans(size: 13, color: on ? C.accent : C.muted),
        ),
      ),
    ),
  );
}
