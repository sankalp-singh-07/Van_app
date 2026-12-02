import 'dart:async';

import 'package:flutter/material.dart';
// `CustomSemanticsAction` — the accessibility-tree equivalent of the swipe
// gesture on a log row. Not re-exported by material.dart.
import 'package:flutter/semantics.dart';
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

part 'log_history_parts.dart';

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

  /// The Grey chip covers black too.
  ///
  /// There is one waste-water constraint in the model and `ResourceKind.black`
  /// maps onto it, so a black dump belongs under the same chip — filtering it
  /// out would hide a user's dumps from the only filter that could match them,
  /// and a sixth chip for a distinction the model does not make is a sixth chip
  /// that does not fit.
  bool _matches(ResourceKind kind) =>
      kind == _filter ||
      (_filter == ResourceKind.grey && kind == ResourceKind.black);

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
                  : rows.where((r) => _matches(r.resource)).toList();
              return filtered.isEmpty
                  ? _EmptyState(filtered: _filter != null)
                  : _Grouped(rows: filtered, formats: f);
            },
            loading: () => const Center(
              child: CircularProgressIndicator(
                semanticsLabel: 'Loading',
                strokeWidth: 2,
              ),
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
        ResourceKind.grey => l.logRowGrey,
        // Its own word now that black is a real action rather than a row that
        // could only ever be described as grey.
        ResourceKind.black => l.logRowBlack,
        ResourceKind.propane => l.logRowPropane,
        ResourceKind.power => l.logRowPower,
      };

  /// Tombstone this entry, with the undo window and the failure toast.
  ///
  /// One implementation for the swipe and for the accessibility action.
  /// Returns whether the row should actually leave the list — false springs a
  /// `Dismissible` back, and is the honest answer when the write was rejected.
  ///
  /// The messenger and direction are captured up front because the undo toast
  /// outlives this row: the list rebuilds the moment the stream emits, and by
  /// the time Undo is tapped this `context` is gone.
  Future<bool> _delete(BuildContext context, WidgetRef ref) async {
    final l = L.of(context);
    final repo = ref.read(logRepoProvider);
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);
    try {
      await repo.softDelete(row.id);
    } on Object {
      showToastVia(messenger, l.deleteFailed, direction);
      return false;
    }
    showUndo(
      messenger,
      // Deleting from history gets the same undo as logging does. This is the
      // destructive direction, so it needs it more.
      message: l.entryDeleted,
      undoLabel: l.undo,
      undoFailedMessage: l.undoFailed,
      direction: direction,
      onUndo: () => repo.restore(row.id),
    );
    return true;
  }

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
      // **Delete, for everyone who cannot swipe.**
      //
      // `Dismissible` publishes its own dismiss action to the accessibility
      // tree — and `excludeSemantics: true` above drops it along with
      // everything else under this node. Swipe was therefore the *only* way to
      // remove an entry: unreachable with VoiceOver, TalkBack, Switch Control
      // or a keyboard. Re-publishing it here is what `excludeSemantics` takes
      // away, and it routes through the same `_delete` the swipe does, so the
      // confirm-fail-restore behaviour cannot drift between the two paths.
      customSemanticsActions: {
        CustomSemanticsAction(label: l.delete): () =>
            unawaited(_delete(context, ref)),
      },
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
        // `confirmDismiss` rather than `onDismissed`, because the delete can
        // fail: `onDismissed` runs *after* the row is already gone from the
        // list, so a rejected write left the screen claiming something the
        // database never agreed to until an unrelated rebuild put the row
        // back. Returning false here springs the row back where it was, and
        // the toast then explains a state the user can still see.
        confirmDismiss: (_) => _delete(context, ref),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _LogRowBody(
            label: _label(l),
            time: TimeOfDay.fromDateTime(
              row.occurredAt.toLocal(),
            ).format(context),
            amount: _amountText(l),
            resourceKey: _resourceKey,
            pending: pending,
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
  Widget build(BuildContext context, WidgetRef ref) {
    // Hoisted so both branches return the same column: phones (<772) get the
    // exact tree below, tablets the same tree held to 720.
    final content = Column(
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
    // iPad (>=772): the same single column, held to [kWideContentWidth]
    // rather than 560. A chronological list cannot flow into two columns —
    // the day-grouped order would read down the left then down the right,
    // and splitting [_Grouped]'s builder would cost the 60 fps it exists
    // for — so this widens instead of flowing. Phones keep the tree above.
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < kTwoColumnWidth) return content;
        return Readable(maxWidth: kWideContentWidth, child: content);
      },
    );
  }
}
