import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/notify_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';

part 'confirmed_screen_parts.dart';

/// 09 · trial confirmed — real calendar date, hands the user a job.
class ConfirmedScreen extends ConsumerWidget {
  const ConfirmedScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(formatsProvider);
    final l = L.of(context);
    // The persisted trial clock, so this date is the one the D5 notification
    // will name. Null until the store's own answer has landed — the row is
    // written moments after the purchase that opened this screen — and the
    // sentence simply waits for it. Falling back to `now` + a week invented a
    // date the user was not going to be charged on whenever trial length was
    // not exactly seven days.
    final ends = ref.watch(trialEndsAtProvider);
    // Spinner only while the entitlement stream has not delivered. `ends` is
    // null both while the store's answer is in flight and when there is no
    // trial at all, and only the first deserves a spinner: with no trial the
    // answer never lands, so an unconditional spinner never settles (every
    // widget test) and the sentence below simply waits, as it used to.
    final pending = !ref.watch(entitlementProvider).hasValue;

    // P29 · `Event.trialStarted` fires in `PurchaseController.buy`, where the
    // store's answer is known and the variant param is in reach. It used to
    // fire here, from `build` — on discarded frames, and in every widget test
    // that pumped this screen, quietly consuming the once-marker.

    // The paywall that sold this trial sits underneath this screen: the system
    // back gesture must land on home, never back on the offer just bought.
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.home);
      },
      child: Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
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
                              _TrialStatus(
                                endsLabel: ends == null ? null : f.date(ends),
                                pending: pending,
                                prefix: l.confirmedTrialEndsPrefix,
                                suffix: l.confirmedRemindSuffix,
                                checking: l.checkingPrices,
                              ),
                              const SizedBox(height: 16),
                              _LogFirstPanel(
                                prefix: l.confirmedLogFirstPrefix,
                                your: l.confirmedYour,
                                suffix: l.confirmedNumberSuffix,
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
                      onTap: () {
                        _ask(ref);
                        context.go(Routes.log);
                      },
                    ),
                    QuietButton(
                      l.confirmedLater,
                      onTap: () {
                        _ask(ref);
                        context.go(Routes.home);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
