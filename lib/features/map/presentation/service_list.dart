import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../bundle_source.dart';
import '../map_style.dart';

/// The ranked list.
///
/// Not the map's fallback — its equal. A map cannot show which of two markers
/// is the cheaper detour, and that is the question this tab exists to answer;
/// the list puts the cost next to the name, sorted. It is also what renders
/// when this build has no tile source and when nothing has been downloaded,
/// which is why it carries the empty states rather than the map doing so.
class ServiceList extends StatefulWidget {
  const ServiceList({
    required this.ranked,
    required this.resourceKey,
    required this.formats,
    required this.hasPosition,
    required this.onSelected,
    required this.nearbyCount,
    required this.filtered,
    required this.onClearFilters,
    this.focusId,
    this.rankedAsync,
    this.onRetry,
    this.onRefresh,
    this.onAddLocation,
    super.key,
  });

  final List<RankedService> ranked;
  final AsyncValue<List<RankedService>>? rankedAsync;
  final String resourceKey;
  final Formats formats;
  final bool hasPosition;
  final String? focusId;
  final void Function(String id) onSelected;

  /// Stops cached around the van **before** the filter chips are applied.
  ///
  /// The empty state's whole job is telling three nothings apart, and this is
  /// the input for the fourth one it was missing: stops are downloaded, the
  /// user's own filters are hiding them.
  final int nearbyCount;

  /// Whether any filter chip is on. `ServiceFilter.isEmpty`, inverted.
  final bool filtered;

  final VoidCallback onClearFilters;

  /// Re-runs the failed read. Null hides the button; the map tab supplies it
  /// from the position it already holds.
  final VoidCallback? onRetry;

  /// Opens the location primer. Null hides the button; the map tab supplies
  /// a push to it. Without this the no-location empty state explains the
  /// problem but offers no way to fix it.
  final VoidCallback? onAddLocation;

  /// Pull-to-refresh. Null renders the plain list; the map tab supplies the
  /// forced service sync.
  final Future<void> Function()? onRefresh;

  /// Unbounded lists used to build every row up front in memory. Capped at
  /// 100 with an explicit opt-in to the rest.
  static const maxInitialRows = 100;

  @override
  State<ServiceList> createState() => _ServiceListState();
}

class _ServiceListState extends State<ServiceList> {
  bool _showAll = false;

  @override
  void didUpdateWidget(ServiceList old) {
    super.didUpdateWidget(old);
    if (old.ranked != widget.ranked) _showAll = false;
  }

  List<RankedService> get _ranked => widget.ranked;
  AsyncValue<List<RankedService>>? get _rankedAsync => widget.rankedAsync;

  @override
  Widget build(BuildContext context) {
    if (_rankedAsync != null) {
      return _rankedAsync!.when(
        data: (list) {
          if (list.isEmpty) {
            return _Empty(
              hasPosition: widget.hasPosition,
              hiddenByFilters:
                  widget.filtered && widget.nearbyCount > 0
                      ? widget.nearbyCount
                      : 0,
              onClearFilters: widget.onClearFilters,
              onAddLocation: widget.onAddLocation,
            );
          }
          return _buildList(list, context);
        },
        loading: () => Center(
          child: Text('…', style: mono(size: 14, color: C.dim)),
        ),
        error: (_, _) => Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  L.of(context).stopsLoadFailed,
                  style: sans(size: 14, color: C.muted, height: 1.5),
                  textAlign: TextAlign.center,
                ),
                if (widget.onRetry != null) ...[
                  const SizedBox(height: 8),
                  QuietButton(L.of(context).retry, onTap: widget.onRetry!),
                ],
              ],
            ),
          ),
        ),
      );
    }
    if (_ranked.isEmpty) {
      return _Empty(
        hasPosition: widget.hasPosition,
        hiddenByFilters:
            widget.filtered && widget.nearbyCount > 0
                ? widget.nearbyCount
                : 0,
        onClearFilters: widget.onClearFilters,
        onAddLocation: widget.onAddLocation,
      );
    }
    return _buildList(_ranked, context);
  }

  Widget _buildList(List<RankedService> list, BuildContext context) {
    final capped =
        !_showAll && list.length > ServiceList.maxInitialRows
            ? list.sublist(0, ServiceList.maxInitialRows)
            : list;
    final remaining = list.length - capped.length;
    final listView = ListView.builder(
      // Always scrollable so pull-to-refresh works on short lists too.
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      // +1 for the "Show all" row when capped.
      itemCount: capped.length + (remaining > 0 ? 1 : 0),
      addAutomaticKeepAlives: false,
      addRepaintBoundaries: true,
      // Rows are variable-height (optional freshness line), so no fixed
      // itemExtent — the 100-row cap above is the perf win.
      itemBuilder: (context, i) {
        if (i >= capped.length) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            // No l10n key for this new string (l10n is owned outside this
            // stream); plain English until the key lands.
            child: QuietButton(
              'Show all ${list.length} stops',
              onTap: () => setState(() => _showAll = true),
            ),
          );
        }
        return _Row(
          key: ValueKey(capped[i].point.id),
          ranked: capped[i],
          resourceKey: widget.resourceKey,
          formats: widget.formats,
          focused: capped[i].point.id == widget.focusId,
          onTap: () => widget.onSelected(capped[i].point.id),
        );
      },
    );
    final onRefresh = widget.onRefresh;
    final Widget content = onRefresh == null
        ? listView
        : RefreshIndicator(
            color: C.accent,
            backgroundColor: C.panel,
            onRefresh: onRefresh,
            child: listView,
          );
    // Duo/unfolded: readable column; phone (<600) returns identical pixels.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 600) return content;
        return Center(
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: kMaxContentWidth),
            child: content,
          ),
        );
      },
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.hasPosition,
    required this.hiddenByFilters,
    required this.onClearFilters,
    this.onAddLocation,
  });

  final bool hasPosition;

  /// How many cached stops the filter chips are hiding. Zero means the filters
  /// are not the reason this list is empty.
  final int hiddenByFilters;

  final VoidCallback onClearFilters;

  final VoidCallback? onAddLocation;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // **Four** different nothings now. Conflating them is how a user concludes
    // the app is broken rather than that this valley is not mapped — and the
    // fourth was the one that gave advice which could not possibly work:
    // someone who had switched on "Free only" was told to go and download a
    // region they had already downloaded. The log history screen has always
    // drawn this distinction (`_EmptyState(filtered:)`); the map never did.
    //
    // Filters are checked before the tiles/data branches because they are the
    // most recent thing the user did, and a cause they can undo in one tap
    // outranks one they cannot. Position is checked first regardless: with no
    // fix there is no ranking for a filter to have narrowed.
    final (title, body) = switch ((hasPosition, hiddenByFilters, hasTiles)) {
      (false, _, _) => (l.listEmptyNoLocationTitle, l.listEmptyNoLocationBody),
      (true, > 0, _) => (
        l.listEmptyFilteredTitle,
        l.listEmptyFilteredBody(hiddenByFilters),
      ),
      (true, _, false) => (l.listEmptyNoTilesTitle, l.listEmptyNoTilesBody),
      // No point source: a download writes zero stops (see bundle_source),
      // so name the build problem instead of prescribing the dead remedy.
      (true, _, true) => hasBundleSource
          ? (l.listEmptyNoDataTitle, l.listEmptyNoDataBody)
          : (l.listEmptyNoDataTitle, l.downloadNoPointSource),
    };

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: sans(size: 18, weight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              body,
              style: sans(size: 14, color: C.muted, height: 1.5),
              textAlign: TextAlign.center,
            ),
            // The way out, next to the explanation. `MapFilterNotifier.clear`
            // existed with no caller: the chips could be turned off one at a
            // time and there was nowhere that said so.
            if (hiddenByFilters > 0) ...[
              const SizedBox(height: 8),
              QuietButton(l.listClearFilters, onTap: onClearFilters),
            ],
            // Same rule for the no-location case: an explanation with no
            // action strands the user on this screen. Null hides the button
            // (tests, previews); the map tab pushes the location primer.
            // A full-bleed primary, not a quiet link: this is the screen's
            // one action, same weight as the paywall's buy button.
            // ponytail: plain English until the l10n key lands, same as the
            // Show-all row above.
            if (!hasPosition && onAddLocation != null) ...[
              const SizedBox(height: 12),
              AccentButton('Add location', onTap: onAddLocation!),
            ],
          ],
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    required this.ranked,
    required this.resourceKey,
    required this.formats,
    required this.focused,
    required this.onTap,
    super.key,
  });

  final RankedService ranked;
  final String resourceKey;
  final Formats formats;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final point = ranked.point;
    final blocked = point.blockedAt != null;

    // Kilometres in, the user's unit out — converted once via [Measure], the
    // same rule `formats.height` applies. Miles for imperial and US; the
    // hardcoded km this replaces was wrong for both.
    final distanceText = formatDistance(ranked.directKm, formats);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        label: [
          point.name,
          l.listSemanticDetour(ranked.detourMinutes()),
          if (!ranked.isRouted) l.listSemanticEstimated,
          l.listSemanticDistance(distanceText),
          if (blocked) l.listSemanticBlocked,
        ].join(', '),
        excludeSemantics: true,
        child: Panel(
          selected: focused,
          onTap: onTap,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: blocked ? C.dim : resourceColor(resourceKey),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      point.name,
                      style: sans(color: blocked ? C.muted : C.text),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (freshnessLine(l, point) case final line?) ...[
                      const SizedBox(height: 2),
                      Text(line, style: sans(size: 12, color: C.dim)),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    // The detour is the headline because it is the cost. The
                    // direct distance is there because people sanity-check it.
                    l.minutesShort(ranked.detourMinutes()),
                    style: monoTabular(size: 13, color: C.text),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    // "~" marks an estimate from geometry rather than a routed
                    // number from roads. The difference is a promise about
                    // roads versus a promise about crow flight, and the user is
                    // entitled to know which they are being given.
                    ranked.isRouted ? distanceText : '~$distanceText',
                    style: monoTabular(size: 12, color: C.dim),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "Confirmed by 3 vans · last 2 days ago" / "reported blocked 3 days ago" /
/// nothing.
///
/// Nothing is the common case and renders as nothing rather than as "never
/// confirmed" — most of the world's aires have never been confirmed by anyone,
/// and a row of grey disclaimers teaches the user to ignore the line entirely.
///
/// The count is a lifetime total, so the copy carries the recency alongside it
/// rather than claiming "this week": a stop last confirmed 14 months ago used
/// to read "3 vans this week", which is exactly the false reassurance a
/// freshness line exists to prevent.
String? freshnessLine(L l, ServicePoint point, {DateTime? now}) {
  final at = now ?? DateTime.now();

  if (point.blockedAt case final blocked?) {
    return l.freshnessBlocked(agoLabel(l, at.difference(blocked)));
  }
  if (point.lastConfirmedAt case final confirmed?) {
    final ago = agoLabel(l, at.difference(confirmed));
    return point.confirmations > 0
        ? l.freshnessVans(point.confirmations, ago)
        : l.freshnessConfirmed(ago);
  }
  return null;
}

/// Direct distance, formatted for the row.
///
/// Whole units above one, one decimal below it: "12 km" but "0.4 km".
/// A sub-unit distance rounded to whole units reads as "0 km", which is a
/// lie about a stop across the car park.
String formatDistance(double directKm, Formats formats) {
  final distance = Measure.kilometres(directKm).inSystem(formats.system);
  if (distance.value < 1) {
    return '${distance.value.toStringAsFixed(1)} ${distance.unit.symbol}';
  }
  return '${distance.value.round()} ${distance.unit.symbol}';
}

/// A duration as "2 days ago" / "3 h ago" / "just now".
///
/// A future duration (clock skew, backdated write) clamps to "just now":
/// "in 3 days" on a freshness line is nonsense. Top-level so the clamp is
/// unit-testable.
String agoLabel(L l, Duration d) {
  // Clock skew or a backdated write can hand us the future; "in 3 days"
  // on a freshness line is nonsense, so clamp to now.
  if (d.isNegative) return l.agoJustNow;
  if (d.inDays >= 60) return l.agoMonths((d.inDays / 30).round());
  if (d.inDays >= 14) return l.agoWeeks((d.inDays / 7).round());
  if (d.inDays >= 1) return l.agoDays(d.inDays);
  if (d.inHours >= 1) return l.agoHours(d.inHours);
  return l.agoJustNow;
}
