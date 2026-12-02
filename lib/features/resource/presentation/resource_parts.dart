part of 'resource_screen.dart';

class _Header extends StatelessWidget {
  const _Header({required this.label, required this.onBack});

  final String label;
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
            label,
            style: sans(size: 22, weight: FontWeight.w600, spacing: -0.5),
          ),
        ),
      ],
    ),
  );
}

class _BigFigure extends StatelessWidget {
  const _BigFigure({required this.r, required this.formats});

  final Resource r;
  final Formats formats;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Semantics(
      label: [
        r.label,
        r.daysLabel,
        confidenceText(l, r.confidence),
        if (r.accuracy != null) l.modelAccurateSemantic(r.accuracy!.round()),
      ].join(', '),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formats.days(r.days),
            style: monoTabular(
              size: 56,
              weight: FontWeight.w500,
              color: resourceColor(r.key),
              spacing: -2,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            [
              confidenceText(l, r.confidence),
              // Never a fabricated percentage: `accuracy` is null until there
              // are enough one-step-ahead predictions to average.
              if (r.accuracy != null) l.percentAccurate(r.accuracy!.round()),
            ].join(' · '),
            style: sans(size: 13, color: C.muted),
          ),
        ],
      ),
    );
  }
}

class _ChartPanel extends StatelessWidget {
  const _ChartPanel({
    required this.r,
    required this.series,
    required this.estimate,
    required this.delta,
    required this.action,
    required this.formats,
  });

  final Resource r;
  final List<DailyUse> series;
  final double estimate;
  final double? delta;
  final LogAction action;
  final Formats formats;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(l.last14Days, style: mono(size: 11, spacing: 2)),
              if (delta != null)
                Text(
                  l.vsEstimate(
                    '${delta! >= 0 ? '+' : '−'}'
                    '${(delta!.abs() * 100).round()}',
                  ),
                  style: monoTabular(
                    size: 12,
                    // Using less than estimated is good news for autonomy, so
                    // it is the accent colour whichever direction it points.
                    color: delta! <= 0 ? C.ok : C.lpg,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          DailyBarChart(
            series: series,
            color: resourceColor(r.key),
            // Spoken in the user's own unit system — the bridge converts, so
            // an imperial user is no longer read litres over gallon bars.
            unitLabel: spokenUnit(l, formats, r.key),
            strings: chartStrings(l, formats, r.key),
            estimatePerDay: estimate,
            formats: formats,
          ),
          const SizedBox(height: 10),
          Text(
            series.any((d) => d.measured)
                ? l.chartCaptionMeasured
                : l.chartCaptionEstimated,
            style: sans(size: 12, color: C.dim, height: 1.5),
          ),
        ],
      ),
    );
  }
}

class _FactsPanel extends StatelessWidget {
  const _FactsPanel({required this.r, required this.formats});

  final Resource r;
  final Formats formats;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // `cap` and `rate` are the strings `computeAutonomy` built from the
          // same numbers the figure above came from — not re-derived here.
          Text(r.cap, style: mono(size: 12, color: C.muted, height: 1.6)),
          Text(r.rate, style: mono(size: 12, color: C.muted, height: 1.6)),
          const SizedBox(height: 10),
          for (final e in r.breakdown.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _breakdownLabel(l, e.key),
                      style: sans(size: 13, color: C.muted),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  // The breakdown entries are the model's own component terms
                  // in the resource's canonical unit. Converted exactly once,
                  // here, with the unit attached — a bare `decimal(v, 2)`
                  // printed canonical litres under a gallons figure, unlabelled
                  // and unexplained.
                  Flexible(
                    child: Text(
                      formats.measure(_measure(e.value)),
                      style: monoTabular(size: 13),
                      textAlign: TextAlign.end,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// The breakdown value, re-attached to its unit. Steps mirror the precision
  /// `computeAutonomy` quotes for the same numbers: 0.1 L, 0.01 kg, 1 Wh.
  Measure _measure(double v) => switch (r.key) {
    'propane' => Measure.kilograms(v, step: 0.01),
    'power' => Measure.wattHours(v),
    _ => Measure.litres(v, step: 0.1),
  };

  /// The full set of keys `computeAutonomy` emits, localised. A key from a
  /// future model version still renders — as itself, rather than crashing or
  /// vanishing from a panel whose whole job is to show the work.
  static String _breakdownLabel(L l, String key) => switch (key) {
    'showers' => l.breakdownShowers,
    'dishes' => l.breakdownDishes,
    'drinking + cooking' => l.breakdownDrinkingCooking,
    'hygiene' => l.breakdownHygiene,
    'dog' => l.breakdownDog,
    'shower + dishes + hygiene' => l.breakdownShowerDishesHygiene,
    'captured' => l.breakdownCaptured,
    'generated' => l.breakdownGenerated,
    'load' => l.breakdownLoad,
    'solar' => l.breakdownSolar,
    'alternator' => l.breakdownAlternator,
    'fridge' => l.breakdownFridge,
    'devices' => l.breakdownDevices,
    'water pump' => l.breakdownWaterPump,
    'heater fan' => l.breakdownHeaterFan,
    'inverter idle' => l.breakdownInverterIdle,
    'parasitic' => l.breakdownParasitic,
    'cooking' => l.breakdownCooking,
    'heating' => l.breakdownHeating,
    _ => key,
  };
}

class _RecentLog extends ConsumerWidget {
  const _RecentLog({
    required this.resourceKey,
    required this.action,
    required this.formats,
  });

  final String resourceKey;
  final LogAction action;
  final Formats formats;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = L.of(context);
    final entries = ref.watch(logEntriesProvider);

    // Loading and error are not "no entries yet" — the same collapse the log
    // history screen fixes, in miniature.
    //
    // Loading holds a fixed-height spinner rather than shrinking to nothing:
    // the footer below sits under this, and a zero-height frame followed by
    // eight rows popping in reads as the screen jumping.
    if (entries.isLoading && !entries.hasValue) {
      return const SizedBox(
        height: 48,
        child: Center(
          child: CircularProgressIndicator(
            semanticsLabel: 'Loading',
            strokeWidth: 2,
          ),
        ),
      );
    }
    if (entries.hasError && !entries.hasValue) {
      return InlineErrorCard(what: l.recentUnavailable, known: '');
    }
    if (entries.hasError) {
      return InlineErrorCard(what: l.recentUnavailable, known: '');
    }

    final types = kLogActions
        .where((a) => a.resourceKey == resourceKey)
        .map((a) => a.type)
        .toSet();
    final rows = (entries.value ?? const [])
        .where((r) => types.contains(r.type))
        .take(8)
        .toList();

    if (rows.isEmpty) {
      return Text(l.resourceNoEntries, style: sans(size: 13, color: C.dim));
    }

    return Column(
      children: [
        for (final row in rows)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    formats.date(row.occurredAt.toLocal()),
                    style: sans(size: 13, color: C.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    formats.measure(action.measure(row.amount.abs())),
                    style: monoTabular(size: 13),
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
