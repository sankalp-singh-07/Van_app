import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/clock.dart';
import '../../../app/flags.dart';
import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';
import '../../../repo/notify_prefs_repo.dart';

/// **P19 called the widget "the retention feature". Nothing mentioned it.**
///
/// It is built, it is gated correctly, it updates within a minute of a log —
/// and a user could run the whole trial without ever learning it existed. The
/// number living outside the app is the difference between an app you remember
/// to open and one you do not have to.
///
/// Shown once, after the first logged entry, and dismissed forever. Same
/// discipline as the dwell prompt: one ask, no nag, no second chance to be
/// annoying. The dismissal is persisted rather than session-scoped precisely
/// because this one *is* permanent — "got it" means the user knows, and knowing
/// does not expire.
///
/// Instructions rather than a button on both platforms. iOS has no API to add a
/// widget on the user's behalf; Android has `requestPinAppWidget`, but shipping
/// one-tap on one platform and a paragraph on the other is a worse experience
/// than the same clear sentence everywhere, for native work that cannot be
/// verified from this repo's test suite.
class WidgetPromptCard extends ConsumerWidget {
  const WidgetPromptCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Nothing to advertise when the surfaces themselves are switched off.
    if (!Flags.instance.isOn(Flag.surfaces)) return const SizedBox.shrink();

    // After the first entry, not before: the widget shows the number, and the
    // reason to want it outside the app is that it is *your* number now.
    if (ref.watch(logCountProvider) < 1) return const SizedBox.shrink();

    final marksAsync = ref.watch(firstRunMarksProvider);
    if (!marksAsync.hasValue) return const SizedBox.shrink();
    final marks = marksAsync.value;
    if (marks == null || marks.widgetPromptDismissedAt != null) {
      return const SizedBox.shrink();
    }

    final l = L.of(context);
    final isIos =
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: C.sunken,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: C.borderLit),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l.widgetPromptEyebrow, style: mono(size: 11, spacing: 2)),
            const SizedBox(height: 8),
            Text(
              l.widgetPromptTitle,
              style: sans(size: 16, weight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            Text(
              isIos ? l.widgetPromptIos : l.widgetPromptAndroid,
              style: sans(size: 13, color: C.dim, height: 1.4),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: QuietButton(
                l.widgetPromptDismiss,
                onTap: () => unawaited(_dismiss(ref)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _dismiss(WidgetRef ref) async {
    final store = ref.read(notifyPrefsStoreProvider);
    // Silent on failure: the card is a nicety, and a user who taps "Got it"
    // and sees an error about it is worse off than one who sees it once more.
    try {
      await store?.dismissWidgetPrompt(ref.read(nowProvider));
    } on Object {
      // Nothing to do and nothing to tell them.
    }
  }
}
