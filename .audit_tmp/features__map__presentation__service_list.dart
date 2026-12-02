import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../l10n/app_localizations.dart';
import '../map_style.dart';

/// The ranked list.
///
/// Not the map's fallback — its equal. A map cannot show which of two markers
/// is the cheaper detour, and that is the question this tab exists to answer;
/// the list puts the cost next to the name, sorted. It is also what renders
/// when this build has no tile source and when nothing has been downloaded,
/// which is why it carries the empty states rather than the map doing so.
class ServiceList extends StatelessWidget {
  const ServiceList({
    required this.ranked,
    required this.resourceKey,
    required this.hasPosition,
    required this.onSelected,
    this.focusId,
    super.key,
  });

  final List<RankedService> ranked;
  final String resourceKey;
  final bool hasPosition;
  final String? focusId;
  final void Function(String id) onSelected;

  @override
  Widget build(BuildContext context) {
    if (ranked.isEmpty) {
      return _Empty(hasPosition: hasPosition);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      itemCount: ranked.length,
      itemBuilder: (context, i) => _Row(
        ranked: ranked[i],
        resourceKey: resourceKey,
        focused: ranked[i].point.id == focusId,
        onTap: () => onSelected(ranked[i].point.id),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty({required this.hasPosition});

  final bool hasPosition;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // Three different nothings, and conflating them is how a user concludes the
    // app is broken rather than that this valley is not mapped.
    final (title, body) = switch ((hasPosition, hasTiles)) {
      (false, _) => (l.listEmptyNoLocationTitle, l.listEmptyNoLocationBody),
      (true, false) => (l.listEmptyNoTilesTitle, l.listEmptyNoTilesBody),
      (true, true) => (l.listEmptyNoDataTitle, l.listEmptyNoDataBody),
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
    required this.focused,
    required this.onTap,
  });

  final RankedService ranked;
  final String resourceKey;
  final bool focused;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final point = ranked.point;
    final blocked = point.blockedAt != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        button: true,
        label: [
          point.name,
          l.listSemanticDetour(ranked.detourMinutes()),
          if (!ranked.isRouted) l.listSemanticEstimated,
          l.listSemanticKilometres(ranked.directKm.round()),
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
                    ranked.isRouted
                        ? l.kilometresShort(ranked.directKm.round())
                        : l.kilometresApprox(ranked.directKm.round()),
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
    return l.freshnessBlocked(_ago(l, at.difference(blocked)));
  }
  if (point.lastConfirmedAt case final confirmed?) {
    final ago = _ago(l, at.difference(confirmed));
    return point.confirmations > 0
        ? l.freshnessVans(point.confirmations, ago)
        : l.freshnessConfirmed(ago);
  }
  return null;
}

String _ago(L l, Duration d) {
  if (d.inDays >= 60) return l.agoMonths((d.inDays / 30).round());
  if (d.inDays >= 14) return l.agoWeeks((d.inDays / 7).round());
  if (d.inDays >= 1) return l.agoDays(d.inDays);
  if (d.inHours >= 1) return l.agoHours(d.inHours);
  return l.agoJustNow;
}
// x
