import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_bridges.dart';
import '../weather_sync.dart';
import 'forecast_day_row.dart';

/// F4 · the seven-day plan.
///
/// The design's most sophisticated screen, and the one with the most ways to
/// lie. Three rules hold it honest, and each of them is a property of the code
/// rather than a thing to remember:
///
///  * **Every day is a simulation output.** The rows below read
///    `weekPlanProvider`, which is one `simulateDays` run. The handover is
///    found, not authored, and the outlook strip on F1 draws the same object.
///  * **The rung is on screen.** [_SourceLine] names which rung of the ladder
///    the window is on and how old the data is. There is no state in which this
///    screen shows a number without saying where it came from.
///  * **No place name that is not in the local cache.** The plan sentence's
///    only source of one is `nearbyServicesProvider`, which is the local table.
///
/// It renders identically with no network. Everything it reads is on disk or
/// derived from latitude and the calendar.
class ForecastScreen extends ConsumerWidget {
  const ForecastScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final f = ref.watch(formatsProvider);
    final assumed = ref.watch(planAssumesFull);
    Plan? plan;
    Object? planError;
    try {
      plan = ref.watch(weekPlanProvider);
    } catch (e) {
      planError = e;
    }
    if (planError != null || plan == null) {
      return Scaffold(
        backgroundColor: C.bg,
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Header(onBack: () => popOrHome(context)),
              Expanded(
                child: RefreshIndicator(
                  color: C.accent,
                  backgroundColor: C.panel,
                  onRefresh: () async {
                    try {
                      await ref.read(weatherSyncProvider).refresh(force: true);
                    } catch (_) {
                      if (context.mounted) {
                        showToast(context, L.of(context).forecastRefreshFailed);
                      }
                    }
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: InlineErrorCard(
                          what: L.of(context).genericErrorTitle,
                          known: L.of(context).genericErrorBody,
                          retryLabel: L.of(context).retry,
                          onRetry: () async {
                            try {
                              await ref
                                  .read(weatherSyncProvider)
                                  .refresh(force: true);
                            } catch (_) {
                              if (context.mounted) {
                                showToast(
                                  context,
                                  L.of(context).forecastRefreshFailed,
                                );
                              }
                            }
                          },
                        ),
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
    final sentence = ref.watch(planSentenceProvider);
    final handover = handoverSentence(plan, formats: f);

    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(onBack: () => popOrHome(context)),
            Expanded(
              child: RefreshIndicator(
                color: C.accent,
                backgroundColor: C.panel,
                onRefresh: () async {
                  try {
                    await ref.read(weatherSyncProvider).refresh(force: true);
                  } catch (_) {
                    if (context.mounted) {
                      showToast(context, L.of(context).forecastRefreshFailed);
                    }
                  }
                },
                // The plan and the source line span, because they are about
                // the whole week; the seven days flow. The split is sequential,
                // so a wide screen reads today-to-Wednesday down the left and
                // the rest down the right rather than dealing the week out
                // alternately — see [CardFlow].
                child: CardFlow(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  spacing: 8,
                  header: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (sentence != null) ...[
                        _PlanCard(sentence: sentence, handover: handover),
                        const SizedBox(height: 12),
                      ],
                      const _SourceLine(),
                      const SizedBox(height: 6),
                      if (plan.days.isEmpty)
                        // Nothing simulated yet is not an error — but a screen
                        // that is only a source line reads as one.
                        Text(
                          L.of(context).forecastEmpty,
                          style: sans(size: 13, color: C.muted, height: 1.45),
                        ),
                    ],
                  ),
                  footer: LayoutBuilder(
                    builder: (context, c) {
                      final body = _Caveats(assumed: assumed);
                      if (c.maxWidth <= 560) return body;
                      return Center(child: SizedBox(width: 560, child: body));
                    },
                  ),
                  children: [
                    for (final d in plan.days) DayRow(day: d, formats: f),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onBack});

  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 4, 20, 0),
    child: Row(
      children: [
        Pressable(
          onTap: onBack,
          label: L.of(context).back,
          child: const Padding(
            padding: EdgeInsets.all(12),
            child: Icon(Icons.chevron_left, color: C.muted, size: 22),
          ),
        ),
        Expanded(
          child: Text(
            L.of(context).forecastTitle,
            style: sans(size: 22, weight: FontWeight.w600, spacing: -0.5),
          ),
        ),
      ],
    ),
  );
}

/// The plan, in one sentence, plus the handover if there is one.
class _PlanCard extends StatelessWidget {
  const _PlanCard({required this.sentence, required this.handover});

  final String sentence;
  final String? handover;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        eyebrow(L.of(context).forecastPlanEyebrow),
        const SizedBox(height: 8),
        Text(sentence, style: sans(size: 17, height: 1.35)),
        if (handover != null) ...[
          const SizedBox(height: 10),
          const Divider(height: 1, color: C.border),
          const SizedBox(height: 10),
          Text(handover!, style: sans(size: 13, color: C.muted, height: 1.45)),
        ],
      ],
    ),
  );
}

/// Rule 3, applied to a whole screen: say which rung this is, and how old.
///
/// There is no branch here that renders nothing. A screen that silently omits
/// its provenance on the one rung where the provenance matters most is the
/// exact failure the ladder exists to prevent.
class _SourceLine extends ConsumerWidget {
  const _SourceLine();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final rung = ref.watch(forecastRungProvider);
    final age = ref.watch(forecastAgeProvider);

    final (what, known) = switch (rung) {
      ForecastRung.live => (
        l.forecastLive,
        l.forecastLiveKnown(localizedAge(l, age ?? Duration.zero)),
      ),
      ForecastRung.cached => (
        l.forecastCached,
        l.forecastCachedKnown(localizedAge(l, age ?? Duration.zero)),
      ),
      ForecastRung.climatology => (
        l.forecastClimatology,
        l.forecastClimatologyKnown,
      ),
      ForecastRung.prior => (l.solarUnavailable, l.solarUnavailableKnown),
    };

    return InlineErrorCard(
      what: what,
      known: known,
      retryLabel: l.retry,
      onRetry: rung == ForecastRung.live
          ? null
          : () async {
              try {
                await ref.read(weatherSyncProvider).refresh(force: true);
              } catch (_) {
                if (context.mounted) {
                  showToast(context, l.forecastRefreshFailed);
                }
              }
            },
    );
  }
}

/// What the plan assumed, said out loud.
class _Caveats extends StatelessWidget {
  const _Caveats({required this.assumed});

  final Set<String> assumed;

  @override
  Widget build(BuildContext context) {
    if (assumed.isEmpty) return const SizedBox.shrink();
    final l = L.of(context);
    return Text(
      l.caveatAssumingFull(
        _list(l, assumed.map((k) => _spoken(l, k)).toList()),
      ),
      style: sans(size: 12, color: C.dim, height: 1.45),
      textAlign: TextAlign.center,
    );
  }

  static String _spoken(L l, String key) => switch (key) {
    'water' => l.spokenFreshWater,
    'grey' => l.spokenGreyWater,
    'power' => l.spokenBattery,
    _ => l.spokenPropane,
  };

  static String _list(L l, List<String> xs) => xs.length == 1
      ? xs.single
      : l.caveatList(xs.take(xs.length - 1).join(', '), xs.last);
}
