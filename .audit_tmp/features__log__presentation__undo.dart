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
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message, style: sans(size: 14)),
        backgroundColor: C.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: C.borderLit),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: undoLabel,
          textColor: C.accent,
          // The tombstone and the level recompute are one transaction in the
          // repository, so a failure here cannot half-undo anything. But it
          // *can* whole-fail: the row then never comes back, and a user who
          // tapped Undo and sees nothing reappear has been lied to by
          // omission. The failure toast goes through the messenger because
          // this context is long dead by the time the tap lands.
          onPressed: () => unawaited(
            onUndo().then(
              // Success needs no toast — the row reappearing is visible.
              (_) {},
              onError: (_) =>
                  showToastVia(messenger, undoFailedMessage, direction),
            ),
          ),
        ),
      ),
    );
}
// x
