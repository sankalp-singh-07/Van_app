import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/account_providers.dart';
import '../../../app/brand.dart';
import '../../../app/data_providers.dart';
import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_bridges.dart';
import '../../forecast/weather_sync.dart';
import '../../log/presentation/log_sheet.dart';
import '../../map/presentation/nearest_panel.dart';
import '../../observe/dwell_prompt_card.dart';
import '../../paywall/presentation/pro_gate.dart';
import 'first_log_payoff_card.dart';
import 'hero_delta_card.dart';
import 'model_shift_card.dart';
import 'widget_prompt_card.dart';

part 'home_tab_parts.dart';

/// F1 · the autonomy dashboard.
///
/// Every number here is either a database row or a documented formula over
/// one — `test/home_traceability_test.dart` asserts that, because "sourced" is
/// a promise that decays silently the first time somebody hardcodes a plausible
/// string to unblock a demo.
class HomeTab extends ConsumerWidget {
  const HomeTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(autonomyProvider);
    final f = ref.watch(formatsProvider);
    final logs = ref.watch(logCountProvider);
    final outlook = ref.watch(forecastOutlookProvider);
    final l = L.of(context);
    // Hard gate stays (ProGate blurs); suppress expensive/confusing builds
    // underneath it. Taps funnel via requirePro/openOffer, not raw pushes.
    final locked = ref.watch(lockedProvider);

    return Column(
      children: [
        const _HomeHeader(),
        Expanded(
          child: RefreshIndicator(
            color: C.accent,
            backgroundColor: C.panel,
            onRefresh: () => _HomeTabRefresh._refresh(context, ref),
            // **The hero and the primary action span; the cards flow.** On an
            // iPad the number and the "log a fill" button are still the one
            // thing on the screen, and demoting either into a column would make
            // it the first or last item in a list instead.
            child: CardFlow(
              // Always scrollable, so pull-to-refresh works on a short list.
              physics: const AlwaysScrollableScrollPhysics(),
              header: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _AutonomyHero(autonomy: a, formats: f),
                  const SizedBox(height: 16),
                  // The calibration, made visible. Renders nothing once the
                  // binding resource is measured, which is the common steady
                  // state.
                  const _CalibrationLine(),
                  const SizedBox(height: 12),
                  // **The gauge row spans.** Four resources read as a set while
                  // they fit side by side; under 360 dp they become a 2x2 grid
                  // so a 320 dp phone never squeezes four gauges into slivers.
                  LayoutBuilder(
                    builder: (context, constraints) {
                      Widget gauge(Resource r) => MiniGauge(
                        r,
                        formats: f,
                        // Both spoken strings come from the ARB now. The
                        // package's own English fallbacks meant the gauge
                        // announced a second, hardcoded vocabulary for
                        // confidence while every screen beside it used the
                        // ARB's — and `gaugeOpensDetail` was written for this
                        // hint and never wired to anything.
                        confidenceText: confidenceText(l, r.confidence),
                        hint: l.gaugeOpensDetail(resourceWord(l, r.key)),
                        // `push`, not `go`: `/resource/:key` sits over the
                        // shell. `go` replaced the stack, so the screen's
                        // own `pop` threw and the shell's tab state died.
                        onTap: () => context.push(Routes.resourceFor(r.key)),
                      );
                      // The 2x2 grid assumes the fixed four-resource set; any
                      // other length keeps the old row rather than indexing
                      // out of range.
                      if (constraints.maxWidth < 360 && a.res.length == 4) {
                        return Column(
                          children: [
                            Row(
                              children: [
                                Expanded(child: gauge(a.res[0])),
                                const SizedBox(width: 8),
                                Expanded(child: gauge(a.res[1])),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(child: gauge(a.res[2])),
                                const SizedBox(width: 8),
                                Expanded(child: gauge(a.res[3])),
                              ],
                            ),
                          ],
                        );
                      }
                      return Row(
                        children: [
                          for (final r in a.res) ...[
                            Expanded(child: gauge(r)),
                            if (r != a.res.last) const SizedBox(width: 8),
                          ],
                        ],
                      );
                    },
                  ),
                ],
              ),
              footer: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AccentButton(
                    l.logAFillOrDump,
                    onTap: () => openLogSheet(context, ref),
                  ),
                  const SizedBox(height: 10),
                  Center(
                    child: Text(
                      logs == 0 ? l.logCtaEmpty : l.logCount(logs),
                      style: mono(size: 11),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              children: [
                // Suppressed when locked: ProGate blurs the real dashboard,
                // building payoff/prompt cards underneath wastes work and the
                // forecast error under a gate reads as a second failure.
                if (!locked) ...[
                  // D4. Renders nothing until the estimator is off the prior and
                  // the change is worth a day of autonomy.
                  const ModelShiftCard(),
                  // Renders nothing unless the number moved materially since the
                  // last day this install saw it — and suppresses itself when the
                  // card above is already explaining the same movement.
                  const HeroDeltaCard(),
                  // Renders nothing except while exactly one entry is logged and
                  // real levels moved today's plan.
                  const FirstLogPayoffCard(),
                  // Renders nothing before the first log, or once dismissed.
                  const WidgetPromptCard(),
                  // Renders nothing unless the phone noticed the van arrive or
                  // leave, and the four caps in `dwellPromptProvider` all pass.
                  const DwellPromptCard(),
                ],
                if (locked)
                  const SizedBox.shrink()
                else if (ref.watch(hasForecastProvider) && outlook.isNotEmpty)
                  // Tapping the strip is the way into F4. The strip is a
                  // summary of the same `simulateDays` run the plan screen
                  // draws, so the two can never disagree about the flip day.
                  Pressable(
                    label: l.sevenDayPlan,
                    hint: l.sevenDayPlanHint,
                    onTap: () {
                      if (!ref.read(lockedProvider)) {
                        context.push(Routes.forecast);
                      } else {
                        openOffer(context, from: 'forecast');
                      }
                    },
                    focusRadius: 18,
                    child: ForecastStrip(
                      days: outlook,
                      because: ref.watch(planReasonProvider),
                      formats: f,
                      strings: forecastStripStrings(l),
                    ),
                  )
                else if (ref.watch(forecastProvider).isLoading)
                  // D's skeleton kept intact; hidden when locked (above).
                  const _ForecastSkeleton()
                else if (!locked)
                  // State Rule 3. The model has *not* failed — it fell back to
                  // its flat specific yield, which is a real number from a
                  // documented parameter — so the card says what is being used
                  // rather than what could not be reached. Suppressed when
                  // locked: an error under a gate is confusion, not signal.
                  InlineErrorCard(
                    what: l.solarUnavailable,
                    known: l.solarUnavailableKnown,
                    retryLabel: l.retry,
                  ),
                if (!locked)
                  NearestServicePanel(resourceKey: a.binding.key),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HomeHeader extends ConsumerWidget {
  const _HomeHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(pendingSyncCountProvider);
    final l = L.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(appName, style: mono(size: 11, spacing: 3)),
          Flexible(
            child: OfflinePill(
              onlineLabel: l.pillOnline,
              offlineLabel: l.pillOffline,
              detail: pending == 0 ? l.allSynced : l.toSync(pending),
            ),
          ),
        ],
      ),
    );
  }
}

/// The hero number and the verdict under it.
///
/// **There is no locked rendering here any more, and there must not be one.**
/// It used to dim the number, print "last updated 9 Aug" beneath it, and pair
/// with a `_SoftLockBanner` at the foot of the tab. Every one of those only
/// drew when `lockedProvider` was true — which since ADR 0024 is exactly when
/// `ProGate` wraps this whole tab in a 7σ blur at 40 % opacity. Three pieces of
/// carefully-written copy that no user could ever read.
///
/// The fact they carried — *when* the number stopped — was worth keeping, so it
/// moved to `ProGate`'s card, which is the thing actually on screen.
class _AutonomyHero extends StatelessWidget {
  const _AutonomyHero({required this.autonomy, required this.formats});

  final Autonomy autonomy;
  final Formats formats;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final (c1, c2) = verdictText(l, autonomy);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.autonomyEyebrow, style: mono(size: 11, spacing: 3)),
        // Visual-only scaling: FittedBox scaleDown never changes the semantic
        // value, which stays the final hours via semanticLabel.
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: CountUpHours(
            hours: autonomy.totalHours,
            formats: formats,
            semanticLabel: l.revealHeroSemantic(
              formats.duration(autonomy.totalHours),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                color: resourceColor(autonomy.binding.key),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text.rich(
                TextSpan(
                  style: sans(color: C.muted),
                  children: [
                    TextSpan(text: '$c1 '),
                    TextSpan(
                      text: c2,
                      style: sans(color: C.dim),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Two more fills and your water rate can be measured, not estimated."
///
/// The estimator has always narrowed its band and switched the rings from
/// dashed to solid as logs arrive (State Rule 2, ADR 0009), and has never once
/// told anybody that this was a progress bar with a finish line. On a
/// seven-day trial that is the difference between an app somebody opens on day
/// four and one they do not.
///
/// Only the **binding** resource, because it is the only one whose accuracy
/// currently moves the hero number — four rows of calibration advice is a
/// chore list, and three of them would be about resources that are not what
/// runs out.
///
/// Says "can be", not "will be": passing the observation count makes measured
/// *possible*, and the variance condition still has to be met. See
/// `LearnedRates.fillsUntilMeasured`, which is where that honesty is enforced
/// rather than remembered.
class _CalibrationLine extends ConsumerWidget {
  const _CalibrationLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final binding = ref.watch(autonomyProvider).binding;
    final left = ref
        .watch(learnedRatesProvider)
        .fillsUntilMeasured(binding.key);
    if (left == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        L.of(context).calibrationFills(left, binding.label.toLowerCase()),
        style: mono(size: 11, color: C.muted, height: 1.4),
      ),
    );
  }
}

// `_SoftLockBanner` used to live here — E5's "nothing wiped, no wall, number
// frozen" strip, pinned under the tab whenever `lockedProvider` was true. That
// is precisely when `ProGate` covers this tab, so it only ever drew behind the
// blur. Its copy is on the gate card now, where somebody can read it.

/// Fixed-height shimmer while the forecast loads.
///
/// A `SizedBox.shrink()` here collapsed the layout and popped the content down
/// when the strip arrived. Fixed height holds the slot; [ExcludeSemantics]
/// keeps the shimmer out of the tree; [motion] honours reduce-motion by
/// jumping straight to the end state.
class _ForecastSkeleton extends StatelessWidget {
  const _ForecastSkeleton();

  @override
  Widget build(BuildContext context) {
    // Static shimmer: no animation, so reduce-motion is honoured by
    // construction (see motion() in vantera_ui for animated variants).
    return ExcludeSemantics(
      child: Panel(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: SizedBox(
          height: 64,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: C.sunken,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
