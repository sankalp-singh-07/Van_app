import 'package:flutter/material.dart';

import 'duo.dart';
import 'tokens.dart';

/// The widest the product is ever drawn, in dp.
///
/// Every screen in VANTERA is one column: a headline, a number, a stack of
/// cards, one full-bleed button at the foot. That shape has a width past which
/// it stops being a layout and starts being a stretched one — the button spans
/// an arm's length, the body text runs to 180 characters a line, and the gauge
/// row drifts so far apart that the four resources stop reading as a set.
///
/// 560 rather than a typographic ~70ch measure, because the constraint has to
/// hold the *controls* as well as the prose, and it is chosen to sit above
/// every phone the design targets — the widest is 440 dp (iPhone Pro Max in
/// portrait) — so this changes nothing on a phone, in any orientation, and
/// every existing layout test and golden stays valid by construction.
const kMaxContentWidth = 560.0;

/// Wide column for tablet Log/Build when they cannot yet use [CardFlow].
///
/// 720 dp at >= 772 dp viewport: two 354 dp columns + gutter, or one readable
/// column that does not stretch to arm's length. Phones never reach it.
const kWideContentWidth = 720.0;

/// Holds the app to a readable column and centres it.
///
/// Wrapped once, around `MaterialApp`'s child, rather than around the content
/// of twenty-five screens: one place cannot drift, and being above the
/// `Navigator` means it catches the modal sheets and dialogs too — which are
/// otherwise the widest thing on the screen, since a bottom sheet is
/// full-bleed by definition.
///
/// The letterbox is painted [C.bg] rather than left transparent. The area
/// outside the column is not covered by any `Scaffold`, so without this it
/// shows the bare window and the app renders as a dark card floating on black.
///
/// ponytail: one width for the whole app, including the map. A map is the one
/// screen in here that genuinely wants a 1366 dp iPad — if that becomes worth
/// doing, the move is to hoist this wrapper from `MaterialApp.builder` down to
/// the individual routes and leave `MapTab` unwrapped, not to add a knob here.
class Readable extends StatelessWidget {
  const Readable({required this.child, this.maxWidth, super.key});

  final Widget child;

  /// Overrides [kMaxContentWidth] for tablet Log/Build. Null keeps 560.
  /// Pass [kWideContentWidth] when the viewport is >= 772 dp; otherwise keep
  /// the default. Prefer [CardFlow] for card stacks — this is for screens
  /// that cannot flow yet.
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final box = ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth ?? kMaxContentWidth),
      child: child,
    );
    // Phones (<600) stay pixel-identical: same ColoredBox>Center tree.
    if (isNarrow(MediaQuery.sizeOf(context).width)) {
      return ColoredBox(
        color: C.bg,
        child: Center(child: box),
      );
    }
    if (hingeGap(context) <= 0) {
      return ColoredBox(
        color: C.bg,
        child: Center(child: box),
      );
    }
    // Unfolded Duo: leading pane dodges the center hinge, C.bg letterbox kept.
    return ColoredBox(
      color: C.bg,
      child: Align(alignment: AlignmentDirectional.centerStart, child: box),
    );
  }
}
