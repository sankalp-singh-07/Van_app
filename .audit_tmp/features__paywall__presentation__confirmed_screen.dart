import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

/// 09 · trial confirmed — real calendar date, hands the user a job.
class ConfirmedScreen extends ConsumerWidget {
  const ConfirmedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(formatsProvider);
    final l = L.of(context);
    // The persisted trial clock, so this date is the one the D5 notification
    // will name. Falls back to the arithmetic while the row is still being
    // written — the two agree to the second on the screen's first frame, and
    // to the day forever after.
    final ends =
        ref.watch(trialEndsAtProvider) ?? DateTime.now().add(kTrialLength);

    // P29 · `Event.trialStarted` fires in `PurchaseController.buy`, where the
    // store's answer is known and the variant param is in reach. It used to
    // fire here, from `build` — on discarded frames, and in every widget test
    // that pumped this screen, quietly consuming the once-marker.

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // P25 · scrolls only when it has to. A `SingleChildScrollView`
              // shrink-wraps its child, so `Center` still centres the copy
              // vertically at normal type sizes — the design's layout — and at
              // accessibility sizes the same box scrolls instead of
              // overflowing by 948 px, which is what it did.
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.confirmedTitle,
                          style: sans(
                            size: 30,
                            weight: FontWeight.w600,
                            spacing: -0.6,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text.rich(
                          TextSpan(
                            style: sans(size: 16, color: C.muted, height: 1.5),
                            children: [
                              TextSpan(text: l.confirmedTrialEndsPrefix),
                              TextSpan(
                                text: f.date(ends),
                                style: sans(size: 16, weight: FontWeight.w600),
                              ),
                              TextSpan(text: l.confirmedRemindSuffix),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Panel(
                          child: Text.rich(
                            TextSpan(
                              style: sans(color: C.muted, height: 1.5),
                              children: [
                                TextSpan(text: l.confirmedLogFirstPrefix),
                                TextSpan(
                                  text: l.confirmedYour,
                                  style: sans(color: C.text),
                                ),
                                TextSpan(text: l.confirmedNumberSuffix),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              AccentButton(
                l.confirmedLogMyLevels,
                // Land on home with the sheet already open, so the sheet is
                // always a modal over home rather than a screen of its own.
                onTap: () => context.go(Routes.log),
              ),
              QuietButton(
                l.confirmedLater,
                onTap: () => context.go(Routes.home),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// x
