/// The consent switch, and the only thing that turns collection on.
///
/// # Why this exists
///
/// `Analytics.consent` defaulted to [Consent.unknown] and nothing anywhere in
/// the app ever set it to anything else. The gate was written correctly — no
/// buffer, no deferred flush, `track` returns before it builds an event — so the
/// whole P29 funnel was inert: the events the product's most important question
/// depends on ("does reaching a measured model predict conversion?") were never
/// recorded, and would not have been recorded after launch either.
///
/// # Why it is opt-in and off by default
///
/// GDPR Art. 6(1)(a) and the ePrivacy Directive both require consent *before*
/// collection for anything that is not strictly necessary, and analytics is
/// never strictly necessary. So the switch starts off, and the copy says what
/// is collected in the same words `events.dart` uses — the schema is small and
/// coarse precisely so that this sentence can be short and true.
///
/// Withdrawal has to be as easy as giving it, which is why this is a switch
/// rather than a one-time dialog: the same control, in the same place, either
/// way round.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../app/account_providers.dart';
import '../../../l10n/app_localizations.dart';

/// Persisted consent, so an answer survives a relaunch.
///
/// Stored next to the notification preferences rather than in its own table:
/// it is a device preference, it is never synced, and "what this phone has
/// agreed to" is not a fact about the van.
final analyticsConsentProvider =
    NotifierProvider<AnalyticsConsentNotifier, Consent>(
      AnalyticsConsentNotifier.new,
    );

class AnalyticsConsentNotifier extends Notifier<Consent> {
  @override
  Consent build() {
    final stored = ref.watch(notifyPrefsProvider).asData?.value.analytics;
    final consent = stored ?? Consent.unknown;
    // The single writer of the gate. Kept in step here rather than at every
    // `track` call site, because a gate that each caller has to remember to
    // check is a gate that one caller will not.
    Analytics.instance.consent = consent;
    return consent;
  }

  Future<void> set(Consent consent) async {
    state = consent;
    Analytics.instance.consent = consent;
    await ref.read(notifyPrefsStoreProvider)?.setAnalyticsConsent(consent);
  }
}

class AnalyticsCard extends ConsumerWidget {
  const AnalyticsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final consent = ref.watch(analyticsConsentProvider);
    final l = L.of(context);

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Merged so the switch announces *what* is being consented to —
          // a bare "switch, off" next to an unrelated text node is exactly
          // the ambiguity a consent control must not have.
          MergeSemantics(
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    l.analyticsTitle,
                    style: sans(size: 15, weight: FontWeight.w600),
                  ),
                ),
                Switch.adaptive(
                  value: consent == Consent.granted,
                  activeThumbColor: C.bg,
                  activeTrackColor: C.accent,
                  onChanged: (on) => ref
                      .read(analyticsConsentProvider.notifier)
                      .set(on ? Consent.granted : Consent.denied),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            // Exactly what `events.dart` declares, in the user's words. Every
            // number that leaves is bucketed — "2–4 days", never "73 hours" —
            // because a continuous value is an identifier.
            l.analyticsBody,
            style: sans(size: 13, color: C.muted, height: 1.5),
          ),
        ],
      ),
    );
  }
}
// x
