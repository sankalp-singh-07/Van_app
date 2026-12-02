import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/notify_providers.dart';
import '../../../app/providers.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
// Directly, not through `data_providers`: `softDelete` is an extension method,
// and Dart only puts an extension in scope for libraries that import the one
// declaring it.
import '../../../repo/log_repo.dart';
import '../../paywall/presentation/pro_gate.dart';
import 'log_actions.dart';
import 'log_amount.dart';
import 'undo.dart';

/// F3 · quick log sheet.
///
/// A modal over whatever screen invoked it, never a route of its own. Deep
/// links reach it by landing on home with `openLogOnEntry`.
///
/// The design constraint that decides everything here: this is used one-handed,
/// in a moving vehicle, often in the dark. So the four primary actions are
/// 56 pt, they sit at the bottom of the sheet where a thumb reaches, the common
/// case commits in two taps, and precision is available without being in the
/// way.
/// [action] skips the first step.
///
/// P20's system surfaces are specific — "log a grey dump" names the action, so
/// arriving on a four-way picker would spend the tap the intent just saved.
/// The amount step is still shown: an intent is a request to log something, not
/// a claim about how much, and committing a capacity the user never saw is how
/// the estimator learns from an entry nobody made.
Future<void> openLogSheet(
  BuildContext context,
  WidgetRef ref, {
  LogAction? action,
}) async {
  // The gate lives here rather than at the five call sites. Logging is what
  // makes the estimate this van's rather than the average van's, so it is the
  // thing the subscription is actually for — and a guard on four entrances is
  // a bypass on the fifth.
  if (!requirePro(context, ref, from: 'log')) return;

  // Start the fix now, so it has the length of the interaction to land. The
  // commit reads whatever arrived and never waits.
  unawaited(ref.read(positionCacheProvider.notifier).refresh());

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: C.panel,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      side: BorderSide(color: C.borderLit),
    ),
    builder: (_) => _LogSheet(initial: action),
  );
}

class _LogSheet extends ConsumerStatefulWidget {
  const _LogSheet({this.initial});

  final LogAction? initial;

  @override
  ConsumerState<_LogSheet> createState() => _LogSheetState();
}

class _LogSheetState extends ConsumerState<_LogSheet> {
  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    // After the first frame: `_pick` reads providers and, for shore power,
    // commits — neither is safe from `initState`, and the commit shows a toast
    // that needs a mounted route to attach to.
    if (initial != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _pick(initial);
      });
    }
  }

  /// Null on the first step (pick an action), set on the second (how much).
  LogAction? _action;

  /// The amount, in the action's canonical unit. Seeded from the remembered
  /// default the moment an action is picked.
  double _amount = 0;
  EntryMode _mode = EntryMode.toFull;

  void _pick(LogAction action) {
    final van = ref.read(vanStateProvider);
    final autonomy = ref.read(autonomyProvider);
    final remembered = ref.read(rememberedAmountProvider(action.type));

    setState(() {
      _action = action;
      // Always the "filled it up / emptied it" default: it is what the button
      // on the previous step already said, and it is right most of the time.
      _mode = EntryMode.toFull;
      _amount = remembered ?? action.capacity(van, autonomy);
    });

    // A tile tap is a commitment for the instant actions — shore power has no
    // amount to enter, so making the user confirm one would be a tap spent on
    // nothing.
    if (action.instant) unawaited(_commit());
  }

  @override
  Widget build(BuildContext context) {
    final f = ref.watch(formatsProvider);
    final van = ref.watch(vanStateProvider);
    final autonomy = ref.watch(autonomyProvider);
    final action = _action;

    // Scrollable, and capped below the full height. At accessibility text
    // sizes four 56 pt rows plus the header are taller than a phone, and
    // without the scroll view the bottom actions are simply cut off — the same
    // failure the trial sheet documents and guards against.
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: C.borderLit,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  if (action != null)
                    _BackButton(onTap: () => setState(() => _action = null)),
                  Expanded(
                    child: Text(
                      action?.label(L.of(context)) ?? L.of(context).quickLog,
                      style: sans(size: 17, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (action == null)
                _ActionList(onPick: _pick)
              else
                AmountStep(
                  action: action,
                  capacity: action.capacity(van, autonomy),
                  mode: _mode,
                  value: _amount,
                  formats: f,
                  onMode: (m) => setState(() {
                    _mode = m;
                    _amount = m.seed(
                      action: action,
                      capacity: action.capacity(van, autonomy),
                      previous: _amount,
                    );
                  }),
                  onValue: (v) => setState(() => _amount = v),
                  onCommit: _commit,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Writing the entry.
///
/// Split from the layout above because this is the part with consequences —
/// a database write, an undo window, and the app's one permission ask — and
/// a reader looking for any of those should not have to scroll past a
/// keypad to find them.
extension _LogSheetCommit on _LogSheetState {
  Future<void> _commit() async {
    final action = _action;
    if (action == null) return;

    final van = ref.read(vanStateProvider);
    final autonomy = ref.read(autonomyProvider);
    final capacity = action.capacity(van, autonomy);
    final (:amount, :isAbsolute) = _mode.resolve(
      action: action,
      value: _amount,
      capacity: capacity,
    );

    // Close first. The write is fast, but "the sheet stayed open for 40 ms" is
    // how an interaction starts feeling unreliable, and the undo affordance
    // belongs over the screen underneath.
    //
    // Both of these are captured *before* the pop: this context dies with the
    // sheet, and the failure path below still has to be able to speak.
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);
    final failed = L.of(context).logNotSaved;
    final undoLabel = L.of(context).undo;
    final undoFailed = L.of(context).undoFailed;
    final confirmation = action.confirmation(L.of(context));
    Navigator.of(context).pop();
    unawaited(HapticFeedback.lightImpact());

    final repo = ref.read(logRepoProvider);

    // Whatever the fix started at sheet-open has produced by now. Read, never
    // awaited — see [PositionCache]. An entry must reach the disk on the next
    // tick whether or not the GPS ever answers.
    final at = ref.read(positionCacheProvider);

    // The sheet is already gone and the success haptic has already fired, so a
    // throw here would look exactly like a successful log that silently wrote
    // nothing — the estimator never sees the fill, and the user has no reason
    // to suspect it. The undo toast is the only confirmation there is, so its
    // absence has to be replaced by something, not by silence.
    final String id;
    try {
      id = await repo.add(
        type: action.type,
        resource: action.resource,
        amount: amount,
        isAbsolute: isAbsolute,
        lat: at.latitude,
        lon: at.longitude,
      );
    } catch (_) {
      showToastVia(messenger, failed, direction);
      return;
    }

    showUndo(
      messenger,
      message: confirmation,
      undoLabel: undoLabel,
      undoFailedMessage: undoFailed,
      direction: direction,
      onUndo: () => repo.softDelete(id),
    );

    // **P18's permission choreography.** The first logged fill is the first
    // moment the app has done the thing it promised — the estimate has become
    // *your* number — and it is therefore the first moment asking to notify you
    // is a request rather than an interruption. Never on launch, and never
    // before onboarding has paid off.
    //
    // After the undo toast, so the ask does not land on top of it, and
    // unawaited because the sheet is closing and nothing here depends on the
    // answer.
    unawaited(ref.read(notificationSchedulerProvider).askPermission());
  }
}

class _BackButton extends StatelessWidget {
  const _BackButton({required this.onTap});

  final VoidCallback onTap;

  // [Pressable] rather than a bare `GestureDetector`: the old target was about
  // 30 x 46, under the 48 dp floor, on a sheet whose whole brief is one-handed
  // use in a moving vehicle. It also brings the focus ring and keyboard
  // activation the raw detector never had.
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 4),
    child: Pressable(
      onTap: onTap,
      label: L.of(context).backToActions,
      child: const Icon(Icons.chevron_left, color: C.muted, size: 22),
    ),
  );
}

/// Step one: the four things people actually log.
class _ActionList extends StatelessWidget {
  const _ActionList({required this.onPick});

  final ValueChanged<LogAction> onPick;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      for (final action in kLogActions)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          // [Pressable], like the back button above: a bare GestureDetector
          // has no focus, no keyboard activation and no ring, on the four
          // controls this sheet exists for.
          child: Pressable(
            onTap: () => onPick(action),
            label: action.label(L.of(context)),
            hint: action.instant ? null : L.of(context).opensAmountEntry,
            child: Container(
              // The design's 56 is a floor, not a box: at accessibility text
              // sizes a fixed 56 clips the label.
              constraints: const BoxConstraints(minHeight: 56),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: C.sunken,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: C.border),
              ),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: resourceColor(action.resourceKey),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      action.label(L.of(context)),
                      style: sans(size: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
    ],
  );
}
// x
