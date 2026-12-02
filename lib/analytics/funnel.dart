/// P29 · funnel instrumentation, wired to the model rather than to the screens.
///
/// The two steps that decide whether the product works — the first log and the
/// day the model stops guessing — are *state changes*, not taps. Instrumenting
/// them at a tap would count the wrong thing: a user can tap Save and have the
/// write fail, and nobody ever taps "my model became measured".
///
/// So they are derived from the same providers the dashboard reads. A listener,
/// not a `build` side effect: an event emitted from a widget's `build` is
/// emitted once per frame, and `trackOnce` would then make it once per process
/// rather than once per install.
library;

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../app/account_providers.dart'
    show
        daysSinceInstallProvider,
        entitlementProvider,
        notifyPrefsStoreProvider;
import '../app/clock.dart';
import '../app/forecast_providers.dart';
import '../app/providers.dart';
import '../features/map/bundle_source.dart' show bundleBaseUrl;
import '../features/map/map_style.dart' show tileUrl;
import '../features/paywall/paywall_variant.dart' show paywallVariantProvider;
import '../features/paywall/purchase_controller.dart' show plansProvider;
import '../repo/notify_prefs_repo.dart';
import 'analytics.dart';
import 'events.dart';

/// Watches the model for the funnel's two derived steps.
///
/// Read once, from the app shell. Keeping it alive is the point — a listener
/// that is disposed when the user leaves home would miss the transition that
/// happens while they are on the map.
final funnelProvider = Provider<void>((ref) {
  ref.listen<LearnedRates>(learnedRatesProvider, (previous, next) {
    for (final entry in next.byResource.entries) {
      final was = previous?.byResource[entry.key]?.confidence;
      final now = entry.value.confidence;
      if (was == now) continue;

      // The D4 aha: the day the app stops estimating this van and starts
      // measuring it. The hypothesis P29 exists to test is that reaching this
      // predicts conversion better than anything on the paywall does.
      if (now == Confidence.measured) {
        // `daysSinceInstall` and `logCount` were declared with this event from
        // the start and never sent, which left the question it exists to
        // answer — does reaching a measured model predict conversion — with no
        // way to control for how long or how much work it took to get there.
        final age = ref.read(daysSinceInstallProvider);
        Analytics.instance.trackOnce(
          Event.modelBecameMeasured,
          params: {
            'resource': entry.key,
            'logCount': bucketCount(ref.read(logCountProvider)),
            'daysSinceInstall': ?age,
          },
        );
      }
    }
  }, fireImmediately: true);

  _watchDegraded(ref);
  _watchTrialLapse(ref);
});

/// The counterpart to `Event.converted`, and the other half of ADR 0024's
/// scoreboard.
///
/// `converted` counts the trials that ended in a decision. Without this one
/// there is no denominator: an install that started a trial and let it run out
/// looks identical, in the funnel, to an install that never started one.
///
/// The guard is persisted rather than `trackOnce`'d because the marks
/// `trackOnce` keeps live in memory. A lapsed install is precisely the one that
/// gets opened, closed and reopened for weeks, and each launch would report a
/// fresh lapse.
void _watchTrialLapse(Ref ref) {
  ref.listen(entitlementProvider, (_, next) {
    final state = next.asData?.value.state;
    if (state != EntitlementState.expired) return;

    final store = ref.read(notifyPrefsStoreProvider);
    if (store == null) return;

    unawaited(() async {
      if (!await store.claimTrialLapsedReport(ref.read(nowProvider))) return;
      Analytics.instance.track(
        Event.trialLapsed,
        params: {
          'variant': ref.read(paywallVariantProvider).name,
          'logCount': bucketCount(ref.read(logCountProvider)),
        },
      );
    }());
  }, fireImmediately: true);
}

/// ADR 0022's "did not convert" versus "never got the chance".
///
/// Every one of these is a state the app renders honestly and keeps working
/// through — that is the whole design — which is exactly why they need
/// counting. A build shipped without a tile URL, or a week of installs whose
/// store never answered, reads on the funnel as people who chose not to buy.
///
/// Listeners rather than reads inside `build`, for the reason the library
/// comment above gives. Each kind fires once per session: the question is how
/// many users see a degraded state, not how many frames it survives.
void _watchDegraded(Ref ref) {
  void report(String kind) => Analytics.instance.trackOnce(
    Event.degraded,
    key: kind,
    params: {'kind': kind},
  );

  // Build-time absences. Constant for the process, so they are decided once
  // here rather than re-checked by the screens that already explain them.
  if (tileUrl.isEmpty) report('noTileSource');
  if (bundleBaseUrl.isEmpty) report('noPointSource');

  // `cached` is deliberately not reported: `ForecastRung`'s own documentation
  // calls it "perfectly usable", and the screen labels it with its age rather
  // than as a failure. The two rungs below it are the degradations.
  ref.listen<ForecastRung>(forecastRungProvider, (_, rung) {
    if (rung == ForecastRung.climatology) report('forecastClimatology');
    if (rung == ForecastRung.prior) report('forecastPrior');
  }, fireImmediately: true);

  // The paywall's soft failure. An empty plan list is not "no plans"; it is a
  // store that could not be reached, and a user who never saw a price.
  // `hasError` is the same failure through the other channel: `plansProvider`
  // fail-opens to [] so it should not error, but a throw from
  // `billingConfiguredProvider` (or any future regression) must still count
  // as "never got the chance" rather than "chose not to buy". Loading is
  // deliberately not reported — it is transient, and the provider's timeouts
  // resolve a hung store into one of the two terminal states above.
  ref.listen(plansProvider, (_, next) {
    if (next.hasError || (next.asData?.value.isEmpty ?? false)) {
      report('storeUnreachable');
    }
  }, fireImmediately: true);
}
