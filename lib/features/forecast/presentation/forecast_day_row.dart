import 'package:flutter/material.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../l10n/app_localizations.dart';

/// One day. Tap to see why.
class DayRow extends StatefulWidget {
  const DayRow({super.key, required this.day, required this.formats});

  final DayPlan day;
  final Formats formats;

  @override
  State<DayRow> createState() => _DayRowState();
}

class _DayRowState extends State<DayRow> {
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
        // `d.day` is a UTC-midnight date. Formatting it after `.toLocal()`
        // shifted the label back a day west of UTC — the weekday is a property
        // of the stored date, so it is formatted in UTC like everything else
        // that reads one.
        : f.weekday(d.day.toUtc());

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
      // [Pressable], not a bare `GestureDetector`. This was the last one left
      // in the app: seven expandable rows with no focus node, so the drill-down
      // that justifies every number on this screen was unreachable by keyboard,
      // Full Keyboard Access and Switch Control alike. The outer `Semantics`
      // already carries the label and the expanded state, so this one passes
      // neither — `excludeSemantics: false` lets the node above win.
      child: Pressable(
        onTap: () => setState(() => _open = !_open),
        excludeSemantics: false,
        focusRadius: 16,
        // The row is a full-width panel; growing it to a 48 dp square would
        // centre it in its own box and break the list's rhythm. It is already
        // far over the floor in both axes.
        minTarget: 0,
        child: Panel(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DayRowHeader(
                when: when,
                weather: _weatherLabel(l, d, f),
                daysText: f.days(d.days),
                bandText: l.forecastBand(f.days(d.daysLow), f.days(d.daysHigh)),
                colour: colour,
                open: _open,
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
  ///
  /// Temperature converts once, on the way to a string, into the user's system
  /// — the same rule `formats.height` applies to barriers. A hardcoded °C was
  /// exactly the unit muddle the [Measure] rule exists to prevent.
  static String _weatherLabel(L l, DayPlan d, Formats f) {
    final psh = d.weather.peakSunHours;
    final t = Measure.celsius(d.weather.ambientC).inSystem(f.system);
    return [
      psh == null ? l.weatherTypicalSun : l.weatherSunHours(f.decimal(psh, 1)),
      '${f.decimal(t.value, 0)} ${t.unit.symbol}',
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

/// The row's face: dot, weekday, weather, days figure and band, chevron.
///
/// Split out of [_DayRowState] so the state stays a tap toggle plus the
/// expandable sections rather than the whole row's layout.
class DayRowHeader extends StatelessWidget {
  const DayRowHeader({
    super.key,
    required this.when,
    required this.weather,
    required this.daysText,
    required this.bandText,
    required this.colour,
    required this.open,
  });

  final String when;
  final String weather;
  final String daysText;
  final String bandText;
  final Color colour;
  final bool open;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(shape: BoxShape.circle, color: colour),
        ),
        const SizedBox(width: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 64, maxWidth: 90),
          child: Text(
            when,
            style: sans(size: 14),
            overflow: TextOverflow.ellipsis,
            maxLines: 1,
          ),
        ),
        Expanded(
          child: Text(weather, style: mono(size: 11, color: C.dim)),
        ),
        // **Flexible, or the row overflows at accessibility XXL.**
        // The days figure and its band were rigid, so the only give
        // in the row was the weather label — not enough of it at 3×.
        // Latent until now: `ListView` built these seven rows
        // lazily, so only the first one was ever laid out in a test
        // viewport, and [CardFlow] lays out all seven.
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(daysText, style: monoTabular(color: colour)),
              // The band, on the face of the row rather than behind a
              // tap. It widens across the screen because the forecast
              // does, and a seven-day plan that drew day seven as
              // confidently as today would be the lie this screen is
              // most able to tell.
              Text(bandText, style: mono(size: 10)),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // The one visual clue that the row opens at all.
        AnimatedRotation(
          turns: open ? 0.5 : 0,
          duration: motion(context, const Duration(milliseconds: 150)),
          child: const Icon(Icons.expand_more, size: 16, color: C.dim),
        ),
      ],
    );
  }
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
