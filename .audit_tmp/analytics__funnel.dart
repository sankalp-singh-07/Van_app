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

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';

import '../app/providers.dart';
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
        Analytics.instance.trackOnce(
          Event.modelBecameMeasured,
          params: {'resource': entry.key},
        );
      }
    }
  }, fireImmediately: true);
});
// x
