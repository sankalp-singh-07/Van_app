import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:vantera_ui/vantera_ui.dart';

/// The one notification surface in the product.
///
/// Every transient message the app has goes through here: undo, restore
/// results, purchase failures, "nothing was charged". Two things follow from
/// that, and neither used to happen.
///
/// **It has to be announced.** A `SnackBar` is not a live region, so a screen
/// reader user got no notification at all that a purchase had failed — the one
/// message on the list where silence is worst. `SemanticsService.announce` is
/// what actually reaches VoiceOver and TalkBack.
///
/// **It has to be readable at any text size.** The duration was a flat 2.6 s,
/// which is under the time it takes to read the longer messages here at
/// default size and nowhere near it at accessibility sizes. It now scales with
/// the length of what is being said, the way the platform guidelines ask.
void showToast(BuildContext context, String msg) => showToastVia(
  ScaffoldMessenger.of(context),
  msg,
  Directionality.of(context),
);

/// The same toast, for call sites whose [BuildContext] is already gone.
///
/// A modal sheet that pops before its write finishes still has to be able to
/// report that the write failed, and by then its own context is dead. The
/// messenger is not — see [showUndo], which exists for the same reason.
void showToastVia(
  ScaffoldMessengerState messenger,
  String msg,
  TextDirection direction,
) {
  // `sendAnnouncement` is the replacement, but it requires a `FlutterView`
  // this call site has no reason to know about — and the app declares
  // `UIApplicationSupportsMultipleScenes: false`, which is the case the new
  // API exists for. Revisit if the app ever opens a second window.
  // ignore: deprecated_member_use
  SemanticsService.announce(msg, direction);

  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(msg, textAlign: TextAlign.center, style: sans(size: 14)),
        backgroundColor: C.panel,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: C.borderLit),
        ),
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 90),
        duration: _readingTime(msg),
      ),
    );
}

/// Roughly 200 ms per word on top of a 2 s floor, capped at 8 s.
///
/// The floor is the shortest a message should ever flash for; the cap is where
/// a toast stops being transient and should have been a card.
Duration _readingTime(String msg) {
  final words = msg.trim().split(RegExp(r'\s+')).length;
  final ms = (2000 + words * 200).clamp(2000, 8000);
  return Duration(milliseconds: ms);
}
// x
