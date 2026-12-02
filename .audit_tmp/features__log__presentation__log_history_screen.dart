import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../app/toast.dart';
import '../../../data/app_db.dart';
import '../../../data/tables.dart';
import '../../../l10n/app_localizations.dart';
// Directly: `softDelete` and `restore` are extension methods, which Dart only
// brings into scope for libraries that import the one declaring them.
import '../../../repo/log_repo.dart';
import 'log_actions.dart';
import 'log_sheet.dart';
import 'undo.dart';

/// H3 · log history.
///
/// Grouped by day because that is how people remember logging things ("I
/// dumped on Tuesday"), filterable by resource because the reason you open this
/// screen is usually to check one of them, and every row carries its own sync
/// state — one shared "syncing…" banner would be a lie the moment one row
/// succeeds and another does not.
class LogHistoryScreen extends ConsumerStatefulWidget {
  const LogHistoryScreen({super.key});

  @override
  ConsumerState<LogHistoryScreen> createState() => _LogHistoryScreenState();
}

class _LogHistoryScreenState extends ConsumerState<LogHistoryScreen> {
  /// Null is "everything".
  ResourceKind? _filter;

  @override
  Widget build(BuildContext context) {
    final f = ref.watch(formatsProvider);
    final l = L.of(context);
    final entries = ref.watch(logEntriesProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                L.of(context).yourLog,
                style: sans(size: 24, weight: FontWeight.w600, spacing: -0.5),
              ),
              // The offline affordance the brief asks for, stated as a
              // capability rather than as a warning.
              Text(L.of(context).worksOffline, style: mono(size: 10)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: _FilterRow(
            selected: _filter,
            onPick: (k) => setState(() => _filter = k),
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          // Loading, error and "genuinely nothing" are three different facts.
          // `.asData?.value ?? const []` collapsed all three into the empty
          // state, so a user with 200 entries was told "No entries yet" for
          // the duration of the first read — and permanently on a stream
          // error, which reads as data loss.
          child: entries.when(
            data: (rows) {
              final filtered = _filter == null
                  ? rows
                  : rows.where((r) => r.resource == _filter).toList();
              return filtered.isEmpty
                  ? _EmptyState(filtered: _filter != null)
                  : _Grouped(rows: filtered, formats: f);
            },
            // Static, not a spinner: this tab is alive inside the shell's
            // IndexedStack, and an indeterminate animation that outlives a
            // slow stream means no pumpAndSettle anywhere can ever settle.
            loading: () => Center(
              child: Text('…', style: mono(size: 14, color: C.dim)),
            ),
            error: (_, _) => Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: InlineErrorCard(
                  what: l.logLoadFailedWhat,
                  known: l.logLoadFailedKnown,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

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
      child: Row(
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

    return ListView.builder(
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
    );
  }
}

class _LogRow extends ConsumerWidget {
  const _LogRow({required this.row, required this.formats});

  final LogEntryRow row;
  final Formats formats;

  /// Null for a row whose type has no quick action — a `manualLevel` written
  /// by the resource detail screen, or a type from a future version. It used
  /// to fall back to `kLogActions.first`, which rendered a 1200 Wh power
  /// reading as "Fill water · reads 1200 L".
  LogAction? get _action {
    for (final a in kLogActions) {
      if (a.type == row.type) return a;
    }
    return null;
  }

  /// The row's own resource, as the domain's key — what the honest fallback
  /// renders from when [_action] is null.
  String get _resourceKey => switch (row.resource) {
    ResourceKind.fresh => 'water',
    ResourceKind.grey || ResourceKind.black => 'grey',
    ResourceKind.propane => 'propane',
    ResourceKind.power => 'power',
  };

  String _label(L l) =>
      _action?.label(l) ??
      switch (row.resource) {
        ResourceKind.fresh => l.logRowFresh,
        ResourceKind.grey || ResourceKind.black => l.logRowGrey,
        ResourceKind.propane => l.logRowPropane,
        ResourceKind.power => l.logRowPower,
      };

  String _amountText(L l) {
    // `canonicalMeasure` re-attaches the resource's own unit, so a power row
    // says watt-hours and a propane row kilograms even with no action to ask.
    final measure =
        _action?.measure(row.amount.abs()) ??
        canonicalMeasure(_resourceKey, row.amount.abs());
    return row.isAbsolute
        ? l.logReads(formats.measure(measure))
        : '${row.amount >= 0 ? '+' : '−'}${formats.measure(measure)}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = row.syncedAt == null;
    final l = L.of(context);

    return Semantics(
      label: [
        _label(l),
        _amountText(l),
        TimeOfDay.fromDateTime(row.occurredAt.toLocal()).format(context),
        // The visual for this state is a bare dot, so the spoken label is the
        // only place it is actually explained.
        if (pending) l.logWaitingToSync,
      ].join(', '),
      excludeSemantics: true,
      child: Dismissible(
        key: ValueKey(row.id),
        direction: DismissDirection.endToStart,
        background: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 18),
          decoration: BoxDecoration(
            color: C.sunken,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            L.of(context).delete,
            style: sans(size: 14, weight: FontWeight.w600, color: C.muted),
          ),
        ),
        onDismissed: (_) {
          final repo = ref.read(logRepoProvider);
          final messenger = ScaffoldMessenger.of(context);
          final direction = Directionality.of(context);
          // The row is already gone from the list by the time this runs, so a
          // failed delete leaves the UI claiming something the database never
          // agreed to. Say so rather than let the row silently return on the
          // next rebuild.
          unawaited(
            repo
                .softDelete(row.id)
                .then(
                  (_) => showUndo(
                    messenger,
                    // Deleting from history gets the same undo as logging does.
                    // This is the destructive direction, so it needs it more.
                    message: l.entryDeleted,
                    undoLabel: l.undo,
                    undoFailedMessage: l.undoFailed,
                    direction: direction,
                    onUndo: () => repo.restore(row.id),
                  ),
                  onError: (_) =>
                      showToastVia(messenger, l.deleteFailed, direction),
                ),
          );
        },
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Container(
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
                    color: resourceColor(_resourceKey),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_label(l), style: sans(size: 15)),
                      const SizedBox(height: 2),
                      Text(
                        TimeOfDay.fromDateTime(
                          row.occurredAt.toLocal(),
                        ).format(context),
                        style: mono(size: 11),
                      ),
                    ],
                  ),
                ),
                Text(_amountText(l), style: monoTabular(size: 14)),
                if (pending) ...[
                  const SizedBox(width: 8),
                  // Per-row, and deliberately not a spinner: the entry is
                  // already saved and already counted. Nothing is in progress
                  // that the user should wait for.
                  Text('·', style: mono(size: 16, color: C.dim)),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The log tab: history, with the quick-log sheet one tap away.
class LogTab extends ConsumerWidget {
  const LogTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    children: [
      const Expanded(child: LogHistoryScreen()),
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: AccentButton(
          L.of(context).logAFillOrDump,
          onTap: () => openLogSheet(context, ref),
        ),
      ),
    ],
  );
}
// x
