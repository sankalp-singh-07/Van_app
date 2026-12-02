// The commit-bar paths, split out of `build_tab.dart` purely for size:
// `tool/check_sizes.dart` caps a class at 150 lines and `_BuildTabState` was
// over it.
//
// A `part`, not a separate library, because both paths are private to the
// BUILD tab and neither is reusable.
part of 'build_tab.dart';

/// What the pinned save/discard bar does: commit the draft or throw it away.
extension _BuildTabActions on _BuildTabState {
  void _saveDraft(L l) {
    // `update` applies the draft synchronously and debounces the
    // disk write — it throws only on a programming error, but
    // clearing the draft past it would read as a save that never
    // lands. So the draft clears only on the success path, and the
    // failure path says so instead of going quiet.
    try {
      ref.read(vanStateProvider.notifier).update((_) => _draft!);
    } on Object {
      if (!mounted) return;
      showToast(context, l.buildSaveFailed);
      return;
    }
    if (!mounted) return;
    _clearDraft();
    // Saving is otherwise silent — the bar just vanishes, which
    // reads as a tap that did nothing. Same reason the rig form
    // toasts on save.
    showToast(context, l.buildSaved);
  }

  Future<void> _discardDraft(L l) async {
    // Every difference that reaches this bar is a real edit — the
    // sliders move in fixed steps, so there is no trivial kind —
    // and an accidental tap would throw it all away without a word.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AlertDialog(
            backgroundColor: C.panel,
            title: Text(l.buildDiscardTitle, style: sans(size: 17)),
            content: Text(
              l.buildDiscardBody,
              style: sans(size: 14, color: C.muted, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.cancel, style: sans(size: 14)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  l.buildDiscard,
                  style: sans(size: 14, color: C.lpg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    _clearDraft();
  }
}
