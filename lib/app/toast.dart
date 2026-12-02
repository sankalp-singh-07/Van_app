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
/// Bottom offset clearing the tab bar + system gesture bar.
///
/// The tab bar is ~68 dp + [MediaQuery.viewPadding.bottom]; 90 is the floor so
/// a phone with no gesture bar still clears it. Computed per-context in
/// [showToast]; [showToastVia] takes an explicit [margin] for dead-context
/// call sites.
const kToastBottomOffset = 90.0;

/// Serialises critical toasts so an undo window is never evicted.
///
/// Non-critical toasts keep the old hide-then-show behaviour. Critical ones
/// skip the hide and rely on [ScaffoldMessenger]'s built-in queue: `showSnackBar`
/// while one is showing queues behind it instead of evicting it, so an undo
/// window stays for its full duration and the critical message follows.


void showToast(
  BuildContext context,
  String msg, {
  bool critical = false,
}) {
  final mq = MediaQuery.of(context);
  // SideNav mode has no bottom nav: clear gesture bar only (+16), else +74.
  final hasBottomNav = mq.size.width < kSideNavWidth;
  final bottom = (mq.viewPadding.bottom + (hasBottomNav ? 74 : 16)).clamp(
    kToastBottomOffset,
    160.0,
  );
  showToastVia(
    ScaffoldMessenger.of(context),
    msg,
    Directionality.of(context),
    critical: critical,
    margin: EdgeInsets.fromLTRB(20, 0, 20, bottom.toDouble()),
    textScaler: mq.textScaler.scale(1),
  );
}

/// The same toast, for call sites whose [BuildContext] is already gone.
///
/// A modal sheet that pops before its write finishes still has to be able to
/// report that the write failed, and by then its own context is dead. The
/// messenger is not — see [showUndo], which exists for the same reason.
void showToastVia(
  ScaffoldMessengerState messenger,
  String msg,
  TextDirection direction, {
  bool critical = false,
  EdgeInsets? margin,
  double textScaler = 1.0,
}) {
  final view = WidgetsBinding.instance.platformDispatcher.implicitView;
  if (view != null) {
    SemanticsService.sendAnnouncement(view, msg, direction);
  } else {
    final views = WidgetsBinding.instance.platformDispatcher.views;
    if (views.isNotEmpty) {
      SemanticsService.sendAnnouncement(views.first, msg, direction);
    }
  }

  SnackBar bar() => SnackBar(
    content: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Text(msg, textAlign: TextAlign.center, style: sans(size: 14)),
      ),
    ),
    backgroundColor: C.panel,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: C.borderLit),
    ),
    behavior: SnackBarBehavior.floating,
    margin: margin ?? const EdgeInsets.fromLTRB(20, 0, 20, 90),
    duration: readingTime(msg, textScaler: textScaler),
  );

  if (!critical) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(bar());
    return;
  }
  // Queue behind whatever is showing (e.g. an undo window) instead of
  // evicting it: hideCurrentSnackBar would take the Undo button away, while
  // showSnackBar alone waits its turn in the messenger's queue.
  messenger.showSnackBar(bar());
}

/// Roughly 200 ms per word on top of a floor, capped at 8 s.
///
/// CJK scripts have no spaces to split on, so for messages containing Han,
/// Hiragana, Katakana or Hangul the cost is per-character (rune): 120 ms each.
/// The cap rises to 12 s when [textScaler] > 1.3 so an accessibility size can
/// still finish the sentence.
///
/// The floor is the shortest a message should ever flash for; the cap is where
/// a toast stops being transient and should have been a card. [floorMs] is
/// raised by the undo snackbar, whose floor is the length of the undo window
/// rather than of the sentence.
Duration readingTime(String msg, {int floorMs = 2000, double textScaler = 1.0}) {
  const cjk = r'[\u3040-\u30FF\u3400-\u4DBF\u4E00-\u9FFF\uAC00-\uD7AF]';
  final isCjk = RegExp(cjk).hasMatch(msg);
  final cap = textScaler > 1.3 ? 12000 : 8000;
  final int ms;
  if (isCjk) {
    final chars = msg.runes.length;
    ms = floorMs + chars * 120;
  } else {
    final words = msg.trim().isEmpty
        ? 0
        : msg.trim().split(RegExp(r'\s+')).length;
    ms = floorMs + words * 200;
  }
  return Duration(milliseconds: ms.clamp(floorMs, cap));
}
