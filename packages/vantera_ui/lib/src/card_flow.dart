import 'package:flutter/material.dart';

import 'duo.dart';
import 'readable.dart';

/// The width at which one column stops being the right answer.
///
/// Derived from the *narrowest* column worth having, not from twice the widest:
/// 380 dp each plus a gutter. Two 380 dp columns are within a few points of the
/// phone the whole design was drawn for, so the cards render at a width they
/// have always rendered at.
///
/// It was 1140 — twice [kMaxContentWidth] — and that was wrong for the one
/// device this exists for. An iPad in portrait is 1032 dp, and 800 of that once
/// the sidebar has its share, so a threshold above 1032 meant two columns never
/// happened in portrait at all: the cards simply stretched to fill, which is
/// the arm's-length button [kMaxContentWidth] exists to prevent.
const kTwoColumnWidth = 772.0;

/// A scrolling stack of cards that becomes two columns when there is room.
///
/// This is the answer to the iPad problem, and it is deliberately not a knob on
/// [Readable]. The product is a column of cards; on a 1032 dp iPad one column
/// leaves two thirds of the screen empty and reads as a phone app that has been
/// stretched, which is what it is. Widening the column instead would give a
/// button an arm's length wide and body text at 180 characters a line — the
/// exact failure [kMaxContentWidth] exists to prevent. So the cards flow into a
/// second column rather than growing.
///
/// [header] and [footer] always span the full width. That is what keeps a hero
/// number and a primary action reading as the one thing on the screen rather
/// than as the first and last items in a list.
///
/// The split is **sequential, not alternating**: the first half of [children]
/// fills the left column and the rest fills the right. Alternating would be
/// easier to balance and would put Monday, Wednesday and Friday in one column
/// with Tuesday and Thursday in the other, which is unreadable for every list
/// in this app that is in an order.
class CardFlow extends StatelessWidget {
  const CardFlow({
    required this.children,
    this.header,
    this.footer,
    this.padding = const EdgeInsets.fromLTRB(20, 14, 20, 16),
    this.spacing = 12,
    this.physics,
    super.key,
  });

  final List<Widget> children;

  /// Spans both columns, above them. The hero.
  final Widget? header;

  /// Spans both columns, below them. The primary action.
  final Widget? footer;

  final EdgeInsets padding;
  final double spacing;
  final ScrollPhysics? physics;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final wide = constraints.maxWidth >= kTwoColumnWidth;
      // Phones (<772) untouched: hinge adds nothing. Wide: gutter += hinge.
      final gutter = wide ? spacing + hingeGap(context) : spacing;
      return SingleChildScrollView(
        physics: physics,
        padding: padding,
        child: ConstrainedBox(
          // **Centred when it does not fill, top-aligned when it does.**
          //
          // Two columns halve the height of the stack, so on an iPad the
          // content runs out well before the screen does — this app has a
          // dashboard, not a feed, and no amount of layout invents more of it.
          // Pinned to the top that reads as a page that stopped loading;
          // centred it reads as a page that is the size it meant to be. Once
          // the content is taller than the viewport the minimum stops binding
          // and this is an ordinary scrolling column again.
          constraints: BoxConstraints(
            minHeight: constraints.maxHeight - padding.vertical,
          ),
          child: Align(
            // Above centre, not on it. A short dashboard sitting exactly
            // halfway down a 1376 dp screen leaves a band of nothing above it
            // that reads as a mis-placed block, and pushes the hero below the
            // eye line. -0.45 keeps the top of the content near the top third
            // and puts the remaining slack underneath, where empty space in a
            // scrolling view is what a reader expects.
            alignment: const Alignment(0, -0.45),
            child: ConstrainedBox(
              // One column is held to the readable measure exactly as before.
              // Two are held to twice it, so a landscape iPad gets wider
              // gutters rather than two columns of 180-character prose.
              constraints: BoxConstraints(
                maxWidth: wide
                    ? kMaxContentWidth * 2 + gutter
                    : kMaxContentWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (header != null) ...[header!, SizedBox(height: spacing)],
                  if (wide) _columns(gutter) else ..._spaced(children),
                  if (footer != null) ...[SizedBox(height: spacing), footer!],
                ],
              ),
            ),
          ),
        ),
      );
    },
  );

  Widget _columns(double gutter) {
    // Rounded up, so an odd count leaves the longer column on the leading
    // side. Row flips automatically in RTL, so leading is left in LTR and
    // right in RTL — the split stays directionality-aware with no extra code.
    // The eye starts leading, and a short trailing column reads as the list
    // ending rather than as a gap.
    final split = (children.length + 1) ~/ 2;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _spaced(children.take(split).toList()),
          ),
        ),
        SizedBox(width: gutter),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: _spaced(children.skip(split).toList()),
          ),
        ),
      ],
    );
  }

  /// [spacing] between items and none after the last, so a column does not end
  /// with a gap the other column does not have.
  List<Widget> _spaced(List<Widget> items) => [
    for (final (i, item) in items.indexed) ...[
      item,
      if (i != items.length - 1) SizedBox(height: spacing),
    ],
  ];
}
