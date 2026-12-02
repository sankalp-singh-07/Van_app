import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../../build/presentation/what_if.dart';

/// What the user found out here, carried to the paywall.
///
/// The paywall's problem is that everything on it is a claim about what the
/// app will do later. This is the one line on it that is a fact about
/// something the user already did, computed by the same `computeAutonomy` as
/// the hero number — so it cannot overstate the product, because the user
/// performed the arithmetic themselves.
typedef TuneDiscovery = ({
  /// The control they moved, e.g. "Battery".
  String label,

  /// Where they left it, already formatted and unit-correct, e.g. "600 Ah".
  String display,

  /// Against the real build. Signed: leaving a slider *below* the real value
  /// is a finding too, and pretending otherwise would mean the paywall only
  /// ever quotes good news.
  int deltaHours,

  /// What the draft comes to, for the "takes you to" half of the sentence.
  int totalHours,
});

/// Session-scoped and deliberately not persisted: it describes one sitting
/// with the sliders, and a discovery quoted back three weeks later is a claim
/// about a build the user no longer remembers making up.
class TuneDiscoveryNotifier extends Notifier<TuneDiscovery?> {
  @override
  TuneDiscovery? build() => null;

  void record(TuneDiscovery? discovery) => state = discovery;
}

final tuneDiscoveryProvider =
    NotifierProvider<TuneDiscoveryNotifier, TuneDiscovery?>(
      TuneDiscoveryNotifier.new,
    );

/// The what-if, before the paywall instead of behind it.
///
/// The reveal is a number and the explainer is a table; both are the app
/// talking. This is the first screen where the user does something and the
/// number answers, and it is the only version of `Event.modelBecameMeasured`'s
/// aha — *the number moved because of me* — that is reachable inside the first
/// session rather than a fortnight of logging later.
///
/// It is a demonstration, not an editor. `BuildTab` owns the same three
/// sliders with a Save button under them; here the draft dies with the route.
/// Someone who has not decided whether to pay for the app has not decided to
/// let it rewrite their build either.
class TuneScreen extends ConsumerStatefulWidget {
  const TuneScreen({super.key});

  @override
  ConsumerState<TuneScreen> createState() => _TuneScreenState();
}

class _TuneScreenState extends ConsumerState<TuneScreen> {
  /// Null means "still showing the real build". Set on the first drag.
  VanState? _draft;

  /// The last control touched, for the analytics parameter and for the line
  /// the paywall quotes. Deliberately last rather than largest: it is where
  /// the user chose to stop, which is the configuration they were actually
  /// interested in, not a value that swept past under their thumb.
  ({String label, String display})? _touched;

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(vanStateProvider);
    final draft = _draft ?? saved;
    final f = ref.watch(formatsProvider);
    final l = L.of(context);

    // The same function the hero number uses, against the draft — not an
    // approximation of it and not a second formula, which is the only reason
    // the delta below can be trusted at all.
    final what = computeAutonomy(
      draft,
      conditions: ref.watch(conditionsProvider),
      learned: ref.watch(learnedRatesProvider),
      formats: f,
    );
    final now = ref.watch(autonomyProvider);
    final deltaHours = what.totalHours - now.totalHours;
    final dirty = _draft != null && _draft != saved;

    void edit(
      String label,
      String display,
      VanState Function(VanState) change,
    ) => setState(() {
      _draft = change(draft);
      _touched = (label: label, display: display);
    });

    /// Hand the sitting on to whatever comes next. Recorded on the way out
    /// rather than on every drag tick: one write with the value the user
    /// settled on, no provider mutation mid-build, and no per-frame callback
    /// hanging off a slider.
    ///
    /// Called from **both** exits. The paywall is the one that reads it, but
    /// the explainer leads to the paywall too, and a discovery that survives
    /// one route out and not the other is a bug nobody would find.
    void leaveFor(String route) {
      if (dirty && _touched != null) {
        ref.read(tuneDiscoveryProvider.notifier).record((
          label: _touched!.label,
          display: _touched!.display,
          deltaHours: deltaHours,
          totalHours: what.totalHours,
        ));
        Analytics.instance.track(
          Event.tuneEngaged,
          params: {
            'resource': now.binding.key,
            'deltaBucket': bucketDelta(deltaHours),
          },
        );
      }
      context.go(route);
    }

    return PopScope(
      // Reached with `go`, so the system back gesture had nothing to pop and
      // dropped the user out of the app. Back returns to the reveal.
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.reveal);
      },
      child: Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  button: true,
                  label: l.onboardingBack,
                  child: IconButton(
                    onPressed: () => context.go(Routes.reveal),
                    icon: const Icon(
                      Icons.arrow_back,
                      size: 20,
                      color: C.muted,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                    tooltip: l.onboardingBack,
                  ),
                ),
              ),
              // Only the footer is pinned. The title, and the live number with
              // it, scroll: at accessibility XXL a fixed header plus five
              // sliders plus two buttons does not fit any phone, and of those
              // three the title is the one nobody needs on screen while they
              // drag. Same trade `OnboardingScaffold` makes, for the same
              // reason.
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        l.tuneTitle,
                        style: sans(
                          size: 24,
                          weight: FontWeight.w600,
                          spacing: -0.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(l.tuneSubtitle, style: sans(size: 13, color: C.muted)),
                    const SizedBox(height: 14),
                    WhatIfHeader(
                      autonomy: what,
                      deltaHours: deltaHours,
                      dirty: dirty,
                      formats: f,
                    ),
                    const SizedBox(height: 12),
                    for (final key in _sliderKeys(now.binding.key))
                      _sliderFor(
                        key,
                        draft: draft,
                        formats: f,
                        edit: edit,
                        l: l,
                      ),
                    const SizedBox(height: 4),
                    Text(l.tuneDisclaimer, style: mono(size: 11, height: 1.4)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AccentButton(
                      l.keepMyNumberLive,
                      onTap: () => leaveFor(Routes.paywall),
                    ),
                    QuietButton(
                      l.tuneHowWeGotThis,
                      onTap: () => leaveFor(Routes.explain),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Three sliders, not the build tab's five.
///
/// The binding resource first, because it is the only one that can move the
/// number at all right now, then battery and solar — which is what the user
/// almost certainly *thought* was the constraint before the reveal told them
/// otherwise. Watching those two do nothing is the product thesis landing.
///
/// A set, so a power-bound van gets battery, solar and the next candidate
/// rather than the battery slider twice — and the tail is long enough that
/// three always survive the dedup.
List<String> _sliderKeys(String binding) =>
    {binding, 'power', 'solar', 'grey', 'water'}.take(3).toList();

Widget _sliderFor(
  String key, {
  required VanState draft,
  required Formats formats,
  required void Function(String, String, VanState Function(VanState)) edit,
  required L l,
}) => switch (key) {
  'water' => WhatIfSlider(
    label: l.tuneFreshWater,
    value: draft.freshLitres,
    min: 20,
    max: 400,
    step: 5,
    display: formats.measure(draft.freshWater),
    onChanged: (v) => edit(
      l.tuneFreshWater,
      formats.measure(Measure.litres(v.toDouble())),
      (s) => s.copyWith(freshLitres: v),
    ),
  ),
  'grey' => WhatIfSlider(
    label: l.tuneGreyWater,
    value: draft.greyLitres,
    min: 0,
    max: 200,
    step: 5,
    display: formats.measure(draft.greyWater),
    onChanged: (v) => edit(
      l.tuneGreyTank,
      formats.measure(Measure.litres(v.toDouble())),
      (s) => s.copyWith(greyLitres: v),
    ),
  ),
  'propane' => WhatIfSlider(
    label: l.tunePropaneBottles,
    value: draft.bottles,
    min: 0,
    max: 4,
    step: 1,
    display: formats.measure(draft.propane),
    onChanged: (v) => edit(
      l.propane,
      formats.measure(Measure.kilograms((v * draft.bottleKg).toDouble())),
      (s) => s.copyWith(bottles: v),
    ),
  ),
  'solar' => WhatIfSlider(
    label: l.tuneSolar,
    value: draft.solarW,
    min: 0,
    max: 1200,
    step: 25,
    display: l.tuneWatts(formats.integer(draft.solarW)),
    onChanged: (v) => edit(
      l.tuneSolar,
      l.tuneWatts(formats.integer(v)),
      (s) => s.copyWith(solarW: v),
    ),
  ),
  _ => WhatIfSlider(
    label: l.tuneBattery,
    value: draft.batteryAh,
    min: 50,
    max: 800,
    step: 10,
    display: l.tuneAmpHours(formats.integer(draft.batteryAh)),
    onChanged: (v) => edit(
      l.tuneBattery,
      l.tuneAmpHours(formats.integer(v)),
      (s) => s.copyWith(batteryAh: v),
    ),
  ),
};
// x
