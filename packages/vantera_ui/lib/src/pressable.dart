/// The one thing every control in this product is built from.
///
/// # Why this exists
///
/// Every interactive element in the app was a bare `GestureDetector`. A
/// `GestureDetector` is not focusable — it has no `Focus` node, takes no part
/// in traversal, and receives no keyboard events — so the app had:
///
///  * no keyboard operation at all, which on an iPad with a Magic Keyboard
///    means the app cannot be used;
///  * no Full Keyboard Access on iOS and no keyboard navigation on Android;
///  * nothing for Switch Control or Voice Control to step between, because both
///    drive the focus tree;
///  * and no focus ring for anyone, because there was no focus.
///
/// Semantics were already good — labels, `inMutuallyExclusiveGroup`, hints —
/// so screen readers worked. Everything that navigates by *focus* rather than
/// by the accessibility tree did not.
///
/// [Pressable] is the fix, in one place: a focusable, keyboard-activatable,
/// correctly-sized tap target with a visible focus ring, wrapped in the
/// semantics the caller describes. The four primitives in `widgets.dart` are
/// built on it, which is why fixing it once fixed the app.
///
/// # The minimum target
///
/// [kMinTarget] is 48, not 44. Apple's HIG says 44 pt and WCAG 2.2 AA's
/// Target Size (Minimum) says 24 CSS px, but Material's guideline and the Play
/// Console's pre-launch accessibility report both want 48 dp — and taking the
/// larger of the two costs nothing, because the target is grown with padding
/// that does not move the paint.
library;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'tokens.dart';

/// The floor for anything a finger has to hit.
const kMinTarget = 48.0;

/// A focusable, keyboard-activatable, screen-reader-labelled tap target.
///
/// The child is painted exactly as given; the target is grown around it and
/// the focus ring is drawn outside it, so adding this to an existing widget
/// changes no pixel of the resting state.
class Pressable extends StatefulWidget {
  const Pressable({
    required this.child,
    required this.onTap,
    this.label,
    this.hint,
    this.enabled = true,
    this.selected,
    this.inMutuallyExclusiveGroup = false,
    this.excludeSemantics = true,
    this.minTarget = kMinTarget,
    this.focusRadius = 12,
    this.autofocus = false,
    super.key,
  });

  final Widget child;

  /// Null renders the child inert but still focusable when [enabled] is true —
  /// which is deliberate: a control that is present and does nothing should
  /// still be reachable so a screen reader can say why.
  final VoidCallback? onTap;

  /// What a screen reader announces. Required in practice — an unlabelled
  /// button announces itself as "button" and nothing else — but nullable so a
  /// caller whose child is already a single piece of text can let the child
  /// speak by passing [excludeSemantics] false.
  final String? label;

  /// Spoken after [label], for when the visible text is not the whole story:
  /// "Continue" → "goes to your systems".
  final String? hint;

  /// False renders inert and tells the screen reader so. A button that
  /// silently ignores taps is worse than one that says why.
  final bool enabled;

  /// Null when the control is not selectable. Non-null renders the selected
  /// state to assistive technology, which is what makes VoiceOver say
  /// "selected" rather than leaving the user to infer it from a border colour.
  final bool? selected;

  /// Makes VoiceOver and TalkBack say "selected, 2 of 3" instead of reading
  /// three unrelated buttons.
  final bool inMutuallyExclusiveGroup;

  final bool excludeSemantics;

  /// The smallest this control may be in either axis.
  final double minTarget;

  final double focusRadius;

  final bool autofocus;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _focused = false;

  bool get _live => widget.enabled && widget.onTap != null;

  void _activate() {
    if (_live) widget.onTap!.call();
  }

  @override
  Widget build(BuildContext context) {
    // Space and Enter both activate, which is what every platform's keyboard
    // conventions expect of a button and what Switch Control synthesises.
    final target = ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: widget.minTarget,
        minHeight: widget.minTarget,
      ),
      child: Padding(
        padding: EdgeInsets.zero,
        child: Center(child: widget.child),
      ),
    );

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      hint: widget.hint,
      selected: widget.selected,
      inMutuallyExclusiveGroup: widget.inMutuallyExclusiveGroup,
      excludeSemantics: widget.excludeSemantics && widget.label != null,
      child: FocusableActionDetector(
        enabled: true,
        autofocus: widget.autofocus,
        onFocusChange: (has) {
          if (has != _focused) setState(() => _focused = has);
        },
        actions: <Type, Action<Intent>>{
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
          ButtonActivateIntent: CallbackAction<ButtonActivateIntent>(
            onInvoke: (_) {
              _activate();
              return null;
            },
          ),
        },
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.numpadEnter): ActivateIntent(),
        },
        mouseCursor: _live
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _live ? widget.onTap : null,
          child: _focused
              ? DecoratedBox(
                  // Drawn outside the child's own box so the ring never
                  // reflows the layout it appears in — the one thing that
                  // makes a focus ring feel bolted on.
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.focusRadius),
                    border: Border.all(color: C.accent, width: 2),
                  ),
                  position: DecorationPosition.foreground,
                  child: target,
                )
              : target,
        ),
      ),
    );
  }
}
