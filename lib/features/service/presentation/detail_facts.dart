import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../data/app_db.dart';
import '../../../l10n/app_localizations.dart';
import 'report_sheet.dart';

/// The facts, each with its own row and its own silence when unknown.
class DetailFacts extends StatelessWidget {
  const DetailFacts({
    required this.attributes,
    required this.point,
    required this.formats,
    super.key,
  });

  final Map<String, String> attributes;
  final ServicePoint point;
  final Formats formats;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final rows = <(String, String)>[
      if (attributes['cost'] case final v?)
        (l.factCost, v)
      else if (point.isFree)
        (l.factCost, l.filterFree),
      if (attributes['hours'] case final v?) (l.factAccess, v),
      if (attributes['fitting'] case final v?) (l.factFitting, v),
      if (attributes['pressure'] case final v?) (l.factWaterPressure, v),
      if (attributes['operator'] case final v?) (l.factOperator, v),
      // The barrier always gets a row, because "unknown" is the answer that
      // changes a decision and silence would read as "no barrier". In the
      // user's units — this is the fact that decides whether a van fits.
      (
        l.factHeightBarrier,
        point.heightBarrierCm == null
            ? l.factNotKnown
            : formats.height(point.heightBarrierCm!),
      ),
    ];

    return Column(
      children: [
        for (final (label, value) in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 120,
                    maxWidth: 160,
                  ),
                  child: Text(
                    label,
                    style: sans(size: 14, color: C.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(child: Text(value, style: sans(size: 14))),
              ],
            ),
          ),
      ],
    );
  }
}

/// When contributors disagree, say so.
///
/// The UI shows the disagreement rather than resolving it silently — "3 say
/// working, 2 say blocked" is more useful to someone deciding whether to drive
/// there than a confident wrong answer, and it is the honest rendering of what
/// is actually known.
class DetailDisagreement extends StatelessWidget {
  const DetailDisagreement({
    required this.consensus,
    required this.reports,
    super.key,
  });

  final Consensus consensus;
  final List<ServiceReportRow> reports;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final counts = <String, int>{};
    for (final r in reports) {
      counts.update(r.verdict.name, (n) => n + 1, ifAbsent: () => 1);
    }
    final parts = counts.entries.map(
      (e) => l.disagreementCount(e.value, verdictLabel(l, e.key)),
    );

    return Panel(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l.disagreementTitle,
            style: sans(size: 14, weight: FontWeight.w600),
          ),
          const SizedBox(height: 4),
          Text(switch (consensus.verdict) {
            final v? => l.disagreementBody(
              parts.join(', '),
              verdictLabel(l, v),
            ),
            null => l.disagreementBodyNoConsensus(parts.join(', ')),
          }, style: sans(size: 13, color: C.muted, height: 1.4)),
        ],
      ),
    );
  }
}
