import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../weather_sync.dart';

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
    final plan = ref.watch(weekPlanProvider);
    final f = ref.watch(formatsProvider);
    final sentence = ref.watch(planSentenceProvider);
    final handover = handoverSentence(plan, formats: f);
    final assumed = ref.watch(planAssumesFull);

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
                onRefresh: () =>
                    ref.read(weatherSyncProvider).refresh(force: true),
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    if (sentence != null) ...[
                      _PlanCard(sentence: sentence, handover: handover),
                      const SizedBox(height: 12),
                    ],
                    const _SourceLine(),
                    const SizedBox(height: 14),
                    if (plan.days.isEmpty)
                      // Nothing simulated yet is not an error — but a screen
                      // that is only a source line reads as one.
                      Text(
                        L.of(context).forecastEmpty,
                        style: sans(size: 13, color: C.muted, height: 1.45),
                      ),
                    for (final d in plan.days) ...[
                      _DayRow(day: d, formats: f),
                      const SizedBox(height: 8),
                    ],
                    const SizedBox(height: 6),
                    _Caveats(assumed: assumed),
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
    final f = ref.watch(formatsProvider);

    final (what, known) = switch (rung) {
      ForecastRung.live => (
        l.forecastLive,
        l.forecastLiveKnown(f.age(age ?? Duration.zero)),
      ),
      ForecastRung.cached => (
        l.forecastCached,
        l.forecastCachedKnown(f.age(age ?? Duration.zero)),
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
      onRetry: rung == ForecastRung.live
          ? null
          : () => ref.read(weatherSyncProvider).refresh(force: true),
    );
  }
}

/// One day. Tap to see why.
class _DayRow extends StatefulWidget {
  const _DayRow({required this.day, required this.formats});

  final DayPlan day;
  final Formats formats;

  @override
  State<_DayRow> createState() => _DayRowState();
}

class _DayRowState extends State<_DayRow> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final d = widget.day;
    final f = widget.formats;
    final colour = resourceColor(d.bindingKey);
    final when = d.index == 0
        ? l.today
        : d.index == 1
        ? l.tomorrow
        : f.weekday(d.day.toLocal());

    return Semantics(
      button: true,
      // Announced so a screen-reader user knows the tap did something and
      // that there is something behind it at all.
      expanded: _open,
      label: l.forecastDaySemantic(
        when,
        _spoken(l, d.bindingKey),
        f.days(d.days),
        _weatherLabel(l, d, f),
      ),
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _open = !_open),
        child: Panel(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: colour,
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(width: 74, child: Text(when, style: sans(size: 14))),
                  Expanded(
                    child: Text(
                      _weatherLabel(l, d, f),
                      style: mono(size: 11, color: C.dim),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(f.days(d.days), style: monoTabular(color: colour)),
                      // The band, on the face of the row rather than behind a
                      // tap. It widens across the screen because the forecast
                      // does, and a seven-day plan that drew day seven as
                      // confidently as today would be the lie this screen is
                      // most able to tell.
                      Text(
                        l.forecastBand(f.days(d.daysLow), f.days(d.daysHigh)),
                        style: mono(size: 10),
                      ),
                    ],
                  ),
                  const SizedBox(width: 8),
                  // The one visual clue that the row opens at all.
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: motion(
                      context,
                      const Duration(milliseconds: 150),
                    ),
                    child: const Icon(
                      Icons.expand_more,
                      size: 16,
                      color: C.dim,
                    ),
                  ),
                ],
              ),
              if (d.actions.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  // Every stop the simulation forced on this day, in the order
                  // you would do them at an aire.
                  l.forecastActions(
                    _capitalise(d.actions.map((a) => a.phrase).join(', ')),
                  ),
                  style: sans(size: 13, color: C.accent),
                ),
              ],
              if (_open) ...[
                const SizedBox(height: 10),
                const Divider(height: 1, color: C.border),
                const SizedBox(height: 10),
                _Why(day: d, formats: f),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// "4.2 sun · 12 °C · seasonal average" — the context that decided the day.
  static String _weatherLabel(L l, DayPlan d, Formats f) {
    final psh = d.weather.peakSunHours;
    return [
      psh == null ? l.weatherTypicalSun : l.weatherSunHours(f.decimal(psh, 1)),
      l.weatherCelsius(f.decimal(d.weather.ambientC, 0)),
      switch (d.rung) {
        ForecastRung.live => l.rungForecast,
        ForecastRung.cached => l.rungCached,
        ForecastRung.climatology => l.rungSeasonal,
        ForecastRung.prior => l.rungNoData,
      },
    ].join(' · ');
  }

  static String _spoken(L l, String key) => switch (key) {
    'water' => l.spokenFreshWater,
    'grey' => l.spokenGreyWater,
    'power' => l.spokenPower,
    _ => l.spokenPropane,
  };

  static String _capitalise(String s) =>
      s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

/// The drill-down: why this day binds on what it binds on.
///
/// Every line is a term out of the same `computeAutonomy` breakdown F2 shows,
/// for this day's conditions. Nothing is recomputed for display.
class _Why extends StatelessWidget {
  const _Why({required this.day, required this.formats});

  final DayPlan day;
  final Formats formats;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final r = day.autonomy.byKey(day.bindingKey);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.whyRunsOutFirst(r.label),
          style: sans(size: 13, color: C.muted, height: 1.4),
        ),
        const SizedBox(height: 8),
        for (final e in r.breakdown.entries)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(e.key, style: mono(size: 11, color: C.dim)),
                Text(
                  formats.decimal(e.value, e.value.abs() < 10 ? 2 : 0),
                  style: monoTabular(size: 11, color: C.muted),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        Text(
          l.whyRange(
            formats.days(day.daysLow),
            formats.days(day.daysHigh),
            day.index == 0 ? l.whyBasisToday : l.whyBasisDay(day.index + 1),
          ),
          style: mono(size: 11, color: C.dim),
        ),
      ],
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
// x
