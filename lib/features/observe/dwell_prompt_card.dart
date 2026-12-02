import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../app/providers.dart';
import '../../app/toast.dart';
import '../../l10n/app_localizations.dart';
import '../log/presentation/log_sheet.dart';
import '../paywall/presentation/pro_gate.dart';

/// The ask. One tap to the log sheet, one tap to make it go away, one tap to
/// make it never come back.
///
/// Copy treated with the same care as the paywall's, and for the same reason:
/// this is the app interrupting someone. So it says what it noticed, not what
/// it wants — "you've been parked here three days" is a fact the user can check
/// against their own memory, and it explains why they are being asked *now*
/// rather than at random. There is no urgency, no badge and no count.
///
/// Renders nothing at all when [dwellPromptProvider] is null, which is the
/// overwhelmingly common case: switch off, quiet hours, already logged today,
/// dismissed, no location, no database.
class DwellPromptCard extends ConsumerWidget {
  const DwellPromptCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final event = ref.watch(dwellPromptProvider);
    if (event == null) return const SizedBox.shrink();

    final l = L.of(context);
    final (line, action) = switch (event) {
      DwellEvent.arrived => (l.dwellPromptArrived, l.dwellPromptLogLevels),
      DwellEvent.departed => (l.dwellPromptDeparted, l.dwellPromptLogFillDump),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
          decoration: BoxDecoration(
            color: C.sunken,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      line,
                      style: sans(size: 13, color: C.muted, height: 1.45),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18),
                    color: C.muted,
                    // The tooltip doubles as the semantic label, which is what
                    // keeps a bare × distinguishable from "Stop asking" below.
                    tooltip: l.dwellPromptNotNow,
                    onPressed: () =>
                        ref.read(promptDismissedProvider.notifier).dismiss(),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(
                    onPressed: () {
                      // Gate before touching dismissal: openLogSheet opens the
                      // paywall for locked users, and a dismiss-first order
                      // would eat the prompt even though nothing was logged.
                      // No dismiss here at all — a committed log silences the
                      // prompt via the cooldown, a cancelled sheet leaves it
                      // for later, and Not-now dismisses explicitly.
                      if (!requirePro(context, ref, from: 'dwell')) return;
                      openLogSheet(context, ref);
                    },
                    child: Text(action, style: sans(size: 13, color: C.accent)),
                  ),
                  TextButton(
                    onPressed: () => _stopAsking(context, ref),
                    child: Text(
                      l.dwellPromptStopAsking,
                      style: sans(size: 12, color: C.muted),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Confirmed, because this is not a dismissal: it turns passive observation
  /// off entirely, and the card it lives on renders about twice a month — so a
  /// mis-tap here used to be a permanent, unexplained silence. The dialog says
  /// what is being switched off, and the toast says where it can be switched
  /// back on (the Build tab's notification settings, where the switch lives).
  Future<void> _stopAsking(BuildContext context, WidgetRef ref) async {
    final l = L.of(context);
    // Capped like every other dialog in the app: without this it stretches
    // across an iPad. Phones never reach 480 dp, so they render identically.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AlertDialog(
            backgroundColor: C.panel,
            title: Text(l.dwellStopTitle, style: sans(size: 17)),
            content: Text(
              l.dwellStopBody,
              style: sans(size: 14, color: C.muted, height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(l.dwellStopCancel, style: sans(size: 14)),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: Text(
                  l.dwellPromptStopAsking,
                  style: sans(size: 14, color: C.lpg),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmed != true || !context.mounted) return;

    try {
      await ref
          .read(vanStateProvider.notifier)
          .setPassiveObservation(on: false);
      if (context.mounted) showToast(context, l.dwellStopDone);
    } on Object {
      // The write failed, so observation is still on and the card will be
      // back — say so rather than let the tap vanish.
      if (context.mounted) showToast(context, l.dwellStopFailed);
    }
  }
}
