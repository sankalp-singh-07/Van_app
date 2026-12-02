// The history list's sections, split out of `log_history_screen.dart` purely
// for size.
//
// A `part`, not a separate library: every widget here is private to the log
// history and none of it is reusable.
part of 'log_history_screen.dart';

/// Resource filter. "All" first, and it is a real option rather than a
/// deselect — a filter row with no visible selected state reads as broken.
class _FilterRow extends StatelessWidget {
  const _FilterRow({required this.selected, required this.onPick});

  final ResourceKind? selected;
  final ValueChanged<ResourceKind?> onPick;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final options = <(String, ResourceKind?)>[
      (l.filterAll, null),
      (l.filterFresh, ResourceKind.fresh),
      (l.grey, ResourceKind.grey),
      (l.propane, ResourceKind.propane),
      (l.power, ResourceKind.power),
    ];
    // Clamped rather than scrolled: the five options share the row's width via
    // `Expanded`, which a horizontal scroll view (unbounded width) cannot
    // contain without rebuilding the layout. At accessibility XXL "Propane" is
    // unbreakable and overflowed; the same information is spoken at full size
    // by each option's semantics — the same trade the onboarding nav chrome
    // makes.
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.6,
      child: LayoutBuilder(
        builder: (context, c) {
          if (c.maxWidth < 380) {
            return Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final (label, kind) in options)
                  SizedBox(
                    width: (c.maxWidth - 12) / 3,
                    child: SegOption(
                      label,
                      selected: kind == selected,
                      onTap: () => onPick(kind),
                    ),
                  ),
              ],
            );
          }
          return Row(
            children: [
              for (final (i, (label, kind)) in options.indexed) ...[
                if (i > 0) const SizedBox(width: 6),
                Expanded(
                  child: SegOption(
                    label,
                    selected: kind == selected,
                    onTap: () => onPick(kind),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.filtered});

  /// A filter that matched nothing is a different message from a log that has
  /// never had anything in it — telling a user with 200 entries that they have
  /// never logged anything is how a filter gets reported as data loss.
  final bool filtered;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              filtered ? l.logEmptyFilteredTitle : l.logEmptyTitle,
              style: sans(size: 18, weight: FontWeight.w600),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              filtered ? l.logEmptyFilteredBody : l.logEmptyBody,
              style: sans(size: 14, color: C.muted, height: 1.5),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

/// Rows, grouped by local day. One flat list with headers rather than nested
/// lists — a nested scroll view here would break the 60 fps target at 1,500
/// entries, which is the whole reason this is a `ListView.builder`.
class _Grouped extends ConsumerWidget {
  const _Grouped({required this.rows, required this.formats});

  final List<LogEntryRow> rows;
  final Formats formats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // rows are newest first; the group boundary is a change of local day.
    final items = <Object>[];
    DateTime? day;
    for (final r in rows) {
      final d = dayOf(r.occurredAt.toLocal());
      if (d != day) {
        day = d;
        items.add(d);
      }
      items.add(r);
    }

    return RefreshIndicator(
      color: C.accent,
      backgroundColor: C.panel,
      // Local re-read: the entries are a watched stream, so invalidating
      // re-issues the query. No network refresh exists on this path.
      onRefresh: () async {
        ref.invalidate(logEntriesProvider);
      },
      child: ListView.builder(
        // Always scrollable so pull-to-refresh works on short logs too.
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final item = items[i];
          if (item is DateTime) {
            return Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 18, bottom: 8),
              child: Text(
                formats.date(item),
                style: mono(size: 11, spacing: 2, color: C.muted),
              ),
            );
          }
          return _LogRow(row: item as LogEntryRow, formats: formats);
        },
      ),
    );
  }
}

/// A row's face: dot, label, time, amount, pending mark.
///
/// Carved out of [_LogRow] so the row keeps the swipe, the semantics and the
/// delete while this owns only the layout. Strings in, pixels out — no refs,
/// no repo, nothing to mock.
class _LogRowBody extends StatelessWidget {
  const _LogRowBody({
    required this.label,
    required this.time,
    required this.amount,
    required this.resourceKey,
    required this.pending,
  });

  final String label;
  final String time;
  final String amount;
  final String resourceKey;
  final bool pending;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: C.panel,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: C.borderFaint),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              // `resourceColor` renders a neutral dot for any key it
              // does not recognise, so a future resource still reads as
              // a row rather than borrowing water's blue.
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
                  label,
                  style: sans(size: 15),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(time, style: mono(size: 11)),
              ],
            ),
          ),
          Flexible(
            child: Text(
              amount,
              style: monoTabular(size: 14),
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          if (pending) ...[
            const SizedBox(width: 8),
            // Per-row, and deliberately not a spinner: the entry is
            // already saved and already counted. Nothing is in progress
            // that the user should wait for.
            Text('·', style: mono(size: 16, color: C.dim)),
          ],
        ],
      ),
    );
  }
}
