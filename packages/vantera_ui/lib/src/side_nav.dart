import 'package:flutter/material.dart';

import 'pressable.dart';
import 'tokens.dart';
import 'type.dart';

/// The width at which the primary navigation moves off the bottom edge.
///
/// A tab bar is a thumb control. Stretched across a 13-inch tablet its four
/// targets sit at the far bottom of a screen held in two hands, a foot apart
/// from each other and from everything they switch between — which is why a
/// full-width tab bar is the single clearest signal that an app is a phone
/// build being run large, before a user has read one word of it.
///
/// 900 rather than [kTwoColumnWidth]: navigation should move before the content
/// reflows, so a resized window in Split View gets the sidebar while its content
/// is still one column. No phone reaches it in either orientation.
const kSideNavWidth = 900.0;

/// [TabBarNav]'s four destinations, down the leading edge.
///
/// Deliberately the same labels, order, indices and callback as the tab bar, so
/// the shell picks one on width and nothing else in the app knows which it got.
class SideNav extends StatelessWidget {
  const SideNav({
    required this.onTap,
    this.activeIndex = 0,
    this.labels = defaultLabels,
    super.key,
  }) : assert(
         !identical(labels, defaultLabels),
         'Pass ARB labels explicitly (tabLabels); '
         'defaultLabels is a standalone/test fallback.',
       );

  final ValueChanged<int> onTap;
  final int activeIndex;

  /// Same contract as [TabBarNav.labels]: app passes localized tab labels.
  final List<String> labels;

  static const defaultLabels = ['HOME', 'LOG', 'MAP', 'BUILD'];

  @override
  Widget build(BuildContext context) => Container(
    width: 200,
    decoration: const BoxDecoration(
      color: C.sunken,
      // Leading-edge nav: border on the trailing side, RTL-aware.
      border: BorderDirectional(end: BorderSide(color: C.border)),
    ),
    // Symmetric horizontal (16,16) — RTL-safe as-is.
    padding: const EdgeInsets.fromLTRB(16, 28, 16, 20),
    child: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, label) in labels.indexed)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Pressable(
                selected: i == activeIndex,
                inMutuallyExclusiveGroup: true,
                label: label,
                onTap: () => onTap(i),
                focusRadius: 12,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: i == activeIndex ? C.panel : null,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    // Upper-cased here so translators write natural case.
                    // Note Turkish i: no tr locale is supported, so the
                    // default Unicode mapping is safe.
                    label.toUpperCase(),
                    style: mono(
                      size: 12,
                      spacing: 1.5,
                      color: i == activeIndex ? C.accent : C.dim,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
