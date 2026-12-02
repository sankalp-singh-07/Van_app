import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/forecast_providers.dart';
import '../../../l10n/app_localizations.dart';
import 'filter_bar.dart';

/// Where the van is, or null. One name for the check so five screens do not
/// each spell out `latitude != null && longitude != null`.
///
/// Delegates to the app's one derived position source — a fresh motion anchor
/// when there is one, the onboarding fix otherwise — instead of reading the
/// frozen `vanStateProvider` latitude directly.
final vanPositionProvider = Provider<({double lat, double lon})?>(
  (ref) => ref.watch(currentPositionProvider),
);

/// Service points near the van, ranked by what they cost you, filtered to the
/// resource that is actually binding.
///
/// Empty until the service finder (P15/P16) populates `service_points`. Empty
/// is rendered as empty — the string this replaced was "Aire de Périgueux ·
/// 40 min", hardcoded, next to a toast.
///
/// An [AsyncValue] rather than a bare list: collapsing the underlying stream's
/// loading and error states to `const []` made both this panel and the map's
/// list claim "nothing cached here" during the first read and after a repo
/// failure — the exact conflation the empty copy was written to avoid.
final rankedServicesProvider =
    Provider.family<AsyncValue<List<RankedService>>, String>((
      ref,
      resourceKey,
    ) {
      final at = ref.watch(vanPositionProvider);
      // No position is a settled answer, not a pending one.
      if (at == null) return const AsyncData([]);

      return ref
          .watch(nearbyServicesProvider(at))
          .whenData(
            (points) => points.isEmpty
                ? const []
                : rankByDetour(
                    points,
                    lat: at.lat,
                    lon: at.lon,
                    resourceKey: resourceKey,
                    // The map's filters and the home panel's "nearest" read the
                    // same ranking, deliberately. A user who filtered out stops
                    // their van does not fit under must not be offered one on
                    // the home screen thirty seconds later.
                    filter: ref.watch(mapFilterProvider),
                  ),
          );
    });

/// The map tab's index in the shell's tab bar. One definition, shared with
/// `_HomeShellState` — this panel used to hand the user to `select(2)` while
/// the shell separately declared `_map = 2`, a pair free to drift apart.
const kMapTabIndex = 2;

/// Which tab the shell is showing. A provider rather than a callback chain so
/// that a panel four levels deep can hand the user to the map without every
/// widget between them carrying an `onOpenMap`.
class HomeTabNotifier extends Notifier<int> {
  @override
  int build() => 0;

  void select(int index) => state = index;
}

final homeTabProvider = NotifierProvider<HomeTabNotifier, int>(
  HomeTabNotifier.new,
);

/// The home panel: the single best stop for whatever is about to run out.
class NearestServicePanel extends ConsumerWidget {
  const NearestServicePanel({required this.resourceKey, super.key});

  final String resourceKey;

  static String title(L l, String resourceKey) => switch (resourceKey) {
    'water' => l.nearestWater,
    'grey' => l.nearestGrey,
    'propane' => l.nearestPropane,
    _ => l.nearestHookup,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final at = ref.watch(vanPositionProvider);
    final rankedAsync = ref.watch(rankedServicesProvider(resourceKey));
    final ranked = rankedAsync.asData?.value ?? const <RankedService>[];
    final best = ranked.isEmpty ? null : ranked.first;

    return Panel(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      onTap: best == null
          ? null
          : () => ref.read(homeTabProvider.notifier).select(kMapTabIndex),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: resourceColor(resourceKey),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title(l, resourceKey),
                  style: sans(size: 13, color: C.muted),
                ),
                const SizedBox(height: 2),
                Text(
                  at == null
                      // No position: the app still works, and the reason it
                      // cannot answer is not a failure worth an error card.
                      ? l.nearestNoLocation
                      : rankedAsync.when(
                          // Position but nothing cached: honest, and specific
                          // enough that the user knows it is about *this* area.
                          data: (r) => r.isEmpty
                              ? l.nearestNoStops
                              : l.nearestBest(
                                  r.first.point.name,
                                  r.first.detourMinutes(),
                                ),
                          // The stream's first read. "No stops cached" here
                          // would be a claim, and a false one for the moment
                          // the database takes to answer; an ellipsis is not.
                          loading: () => '…',
                          error: (_, _) => l.nearestUnavailable,
                        ),
                  style: sans(),
                ),
              ],
            ),
          ),
          if (best != null)
            const Icon(Icons.chevron_right, color: C.dim, size: 18),
        ],
      ),
    );
  }
}
