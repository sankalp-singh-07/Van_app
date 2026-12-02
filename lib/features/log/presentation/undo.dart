import 'dart:async';

import 'package:flutter/material.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/toast.dart';

/// The five-second undo window.
///
/// A mis-tapped log does not just show a wrong row — it feeds the estimator,
/// which moves the hero number and keeps moving it. So undo is not a courtesy
/// here, it is the guard on the learned model, and it exists twice over: this
/// window for the tap you noticed immediately, and delete-from-history for the
/// one you noticed on Thursday.
///
/// A [ScaffoldMessengerState] rather than a [BuildContext] because the sheet
/// that triggered the write is already gone by the time this is called — the
/// context is dead, the messenger is not.
void showUndo(
  ScaffoldMessengerState messenger, {
  required String message,
  required String undoLabel,
  required String undoFailedMessage,
  required TextDirection direction,
  required Future<void> Function() onUndo,
}) {
  // Queued, not stacked-killed: the old `hideCurrentSnackBar` discarded a
  // pending undo the moment a second write landed, silently revoking the
  // first one. Each request shows in turn, chained on `closed`.
  _undoQueue.add(
    _UndoRequest(
      messenger: messenger,
      message: message,
      undoLabel: undoLabel,
      undoFailedMessage: undoFailedMessage,
      direction: direction,
      onUndo: onUndo,
    ),
  );
  _pumpUndoQueue();
}

class _UndoRequest {
  const _UndoRequest({
    required this.messenger,
    required this.message,
    required this.undoLabel,
    required this.undoFailedMessage,
    required this.direction,
    required this.onUndo,
  });

  final ScaffoldMessengerState messenger;
  final String message;
  final String undoLabel;
  final String undoFailedMessage;
  final TextDirection direction;
  final Future<void> Function() onUndo;
}

final _undoQueue = <_UndoRequest>[];
bool _undoShowing = false;

void _pumpUndoQueue() {
  if (_undoShowing || _undoQueue.isEmpty) return;
  _undoShowing = true;
  final r = _undoQueue.removeAt(0);
  // Like `showToast`: clear the tab bar + gesture bar, floor 90 so a phone
  // with no gesture bar still clears it. Dead context here, so read the
  // padding off the view rather than a MediaQuery.
  final views = WidgetsBinding.instance.platformDispatcher.views;
  final pad = views.isNotEmpty
      ? MediaQueryData.fromView(views.first).viewPadding.bottom
      : 0.0;
  final bottom = (pad + 74).clamp(90.0, 160.0);
  final controller = r.messenger.showSnackBar(
    SnackBar(
      content: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Text(r.message, style: sans(size: 14)),
        ),
      ),
      backgroundColor: C.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: C.borderLit),
      ),
      behavior: SnackBarBehavior.floating,
      margin: EdgeInsets.fromLTRB(20, 0, 20, bottom),
      // Five seconds is the *floor*, not the window: a long message at an
      // accessibility text size is still being read when a fixed five
      // seconds has taken the Undo button away. Same per-word arithmetic
      // every toast uses, and the label counts because it has to be read too.
      duration: readingTime('${r.message} ${r.undoLabel}', floorMs: 5000),
      action: SnackBarAction(
        label: r.undoLabel,
        textColor: C.accent,
        // The tombstone and the level recompute are one transaction in the
        // repository, so a failure here cannot half-undo anything. But it
        // *can* whole-fail: the row then never comes back, and a user who
        // tapped Undo and sees nothing reappear has been lied to by
        // omission. The failure toast goes through the messenger because
        // this context is long dead by the time the tap lands.
        onPressed: () => unawaited(
          r.onUndo().then(
            // Success needs no toast — the row reappearing is visible.
            (_) {},
            onError: (_) =>
                showToastVia(r.messenger, r.undoFailedMessage, r.direction),
          ),
        ),
      ),
    ),
  );
  controller.closed.then((_) {
    _undoShowing = false;
    _pumpUndoQueue();
  });
}
