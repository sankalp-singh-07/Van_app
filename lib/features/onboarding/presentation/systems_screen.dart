import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import 'onboarding_scaffold.dart';

/// 03 · systems — defaults per rig, inline teaching, and the weight check that
/// no competitor ships.
class SystemsScreen extends ConsumerWidget {
  const SystemsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final v = ref.watch(vanStateProvider);
    final f = ref.watch(formatsProvider);
    final l = L.of(context);
    void set(VanState next) =>
        ref.read(vanStateProvider.notifier).update((_) => next);

    return OnboardingScaffold(
      step: Routes.systems,
      title: l.systemsTitle,
      subtitle: l.systemsSubtitle(v.rigShort),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Align(
              alignment: Alignment.centerRight,
              child: _UnitToggle(v: v, set: set),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.list(
            children: [
              ..._tankCards(v: v, set: set, formats: f, l: l),
              const SizedBox(height: 4),
              const _PayloadPanel(),
            ],
          ),
        ),
      ],
      footer: AccentButton(
        l.onboardingContinue,
        semanticHint: l.systemsContinueHint,
        onTap: () => context.go(Routes.crew),
      ),
    );
  }
}

/// Three, not two. A UK van-lifer wants imperial gallons *and* kilograms of
/// propane, and a metric/US toggle cannot express that.
class _UnitToggle extends StatelessWidget {
  const _UnitToggle({required this.v, required this.set});

  final VanState v;
  final void Function(VanState) set;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: C.border),
    ),
    clipBehavior: Clip.antiAlias,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final u in UnitSystem.values)
          // [Pressable], not a bare `GestureDetector`: a segmented control is
          // exactly what keyboard and Switch Control users step through, and
          // it also lifts the 44 dp segment to the 48 dp floor.
          Pressable(
            onTap: () => set(v.copyWith(system: u)),
            inMutuallyExclusiveGroup: true,
            selected: v.system == u,
            label: L.of(context).systemsUnitsLabel(u.label),
            focusRadius: 999,
            child: Container(
              color: v.system == u ? C.border : Colors.transparent,
              constraints: const BoxConstraints(minHeight: 44),
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Text(
                u.label,
                style: mono(color: v.system == u ? C.text : C.dim),
              ),
            ),
          ),
      ],
    ),
  );
}

/// The weight check. Advisory by construction — see `payload.dart`.
///
/// It sits under the sliders rather than beside any one of them because the
/// interesting failure is a *combination*: a 160 L tank is fine, a 300 Ah lead
/// bank is fine, and the two together on a 3.5 t Ducato are not.
class _PayloadPanel extends ConsumerWidget {
  const _PayloadPanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final check = ref.watch(payloadProvider);
    final f = ref.watch(formatsProvider);
    final l = L.of(context);

    // No factory figures — the manual path with blank fields. Saying nothing
    // beats inventing a limit.
    if (check.payloadKg == null) return const SizedBox.shrink();

    final over = check.isOver;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Label above value rather than beside it: "Weight, everything
            // full" and "1,497 kg / 1,360 kg" are both long, and a Row wraps
            // the label around the figure into nonsense at any text size above
            // the default.
            Text(l.systemsWeightTitle, style: sans(weight: FontWeight.w500)),
            const SizedBox(height: 4),
            Text(
              l.systemsWeightValue(
                f.measure(check.total),
                f.measure(check.payload!),
              ),
              style: monoTabular(size: 17, color: over ? C.lpg : C.text),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                // Clamped so an overweight build pins the bar rather than
                // silently rendering off the end of it.
                value: check.usedFraction!.clamp(0.0, 1.0),
                minHeight: 4,
                backgroundColor: C.track,
                valueColor: AlwaysStoppedAnimation(over ? C.lpg : C.accent),
              ),
            ),
            for (final w in check.warnings) ...[
              const SizedBox(height: 10),
              Semantics(
                liveRegion: true,
                child: Text(
                  w.message,
                  style: sans(
                    size: 13,
                    height: 1.45,
                    color: w.severity == PayloadSeverity.warn ? C.lpg : C.muted,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Text(l.systemsWeightNote, style: mono(size: 11, height: 1.4)),
          ],
        ),
      ),
    );
  }
}

/// The five system cards.
List<Widget> _tankCards({
  required VanState v,
  required void Function(VanState) set,
  required Formats formats,
  required L l,
}) {
  final chemNote = switch (v.chem) {
    'lifepo4' => l.systemsChemNoteLifepo4('${(v.batteryAh * 0.9).round()}'),
    'agm' => l.systemsChemNoteAgm('${(v.batteryAh * 0.5).round()}'),
    _ => l.systemsChemNoteLead,
  };

  return [
    _tankCard(
      l.systemsFreshWater,
      formats.measure(v.freshWater),
      C.water,
      slider: TankSlider(
        value: v.freshLitres,
        min: 40,
        max: 300,
        step: 5,
        semanticLabel: l.systemsFreshWaterSemantic,
        semanticValue: formats.measure(v.freshWater),
        onChanged: (n) => set(v.copyWith(freshLitres: n)),
      ),
    ),
    _tankCard(
      l.systemsGreyTank,
      formats.measure(v.greyWater),
      C.grey,
      slider: TankSlider(
        value: v.greyLitres,
        min: 20,
        max: 150,
        step: 5,
        semanticLabel: l.systemsGreyTankSemantic,
        semanticValue: formats.measure(v.greyWater),
        onChanged: (n) => set(v.copyWith(greyLitres: n)),
      ),
      extra: SegRow(
        labels: [l.systemsGreyCassette, l.systemsGreyBlack, l.systemsGreyNone],
        // Clamped like build_tab's crew row: an unrecognised persisted value
        // would return -1 and silently render nothing selected.
        selectedIndex: [
          'cassette',
          'black',
          'none',
        ].indexOf(v.greyType).clamp(0, 2),
        onPick: (i) =>
            set(v.copyWith(greyType: ['cassette', 'black', 'none'][i])),
      ),
    ),
    _tankCard(
      l.systemsBattery,
      l.systemsBatteryAh('${v.batteryAh}'),
      C.accent,
      slider: TankSlider(
        value: v.batteryAh,
        min: 50,
        max: 600,
        step: 10,
        semanticLabel: l.systemsBatterySemantic,
        semanticValue: l.systemsBatteryAmpHours('${v.batteryAh}'),
        onChanged: (n) => set(v.copyWith(batteryAh: n)),
      ),
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SegRow(
            labels: [l.systemsChemLifepo4, l.systemsChemAgm, l.systemsChemLead],
            selectedIndex: [
              'lifepo4',
              'agm',
              'lead',
            ].indexOf(v.chem).clamp(0, 2),
            onPick: (i) => set(v.copyWith(chem: ['lifepo4', 'agm', 'lead'][i])),
          ),
          const SizedBox(height: 10),
          Text(chemNote, style: sans(size: 13, color: C.muted, height: 1.4)),
        ],
      ),
    ),
    _tankCard(
      l.systemsSolar,
      l.systemsSolarW('${v.solarW}'),
      C.accent,
      slider: TankSlider(
        value: v.solarW,
        min: 0,
        max: 1200,
        step: 20,
        semanticLabel: l.systemsSolarSemantic,
        semanticValue: l.systemsSolarWatts('${v.solarW}'),
        onChanged: (n) => set(v.copyWith(solarW: n)),
      ),
    ),
    _tankCard(
      l.propane,
      formats.measure(v.propane),
      C.lpg,
      extra: Column(
        children: [
          SegRow(
            labels: [
              for (final kg in [6, 11, 13])
                formats.measure(Measure.kilograms(kg.toDouble())),
            ],
            selectedIndex: [6, 11, 13].indexOf(v.bottleKg).clamp(0, 2),
            onPick: (i) => set(v.copyWith(bottleKg: [6, 11, 13][i])),
          ),
          const SizedBox(height: 6),
          SegRow(
            labels: [l.systemsBottleCount(1), l.systemsBottleCount(2)],
            selectedIndex: (v.bottles - 1).clamp(0, 1),
            onPick: (i) => set(v.copyWith(bottles: i + 1)),
          ),
          // In this card rather than one of its own, because the question is
          // "how fast do the bottles empty" and in cold weather the heater is
          // most of the answer: at −5 °C the heating term is larger than
          // cooking by an order of magnitude, and assuming it for a diesel van
          // made propane bind out of a burn that was not happening.
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              l.systemsHeaterLabel,
              style: sans(size: 13, color: C.muted),
            ),
          ),
          const SizedBox(height: 6),
          SegRow(
            labels: [l.systemsHeaterDiesel, l.systemsHeaterPropane],
            selectedIndex: v.heaterBurnsPropane ? 1 : 0,
            onPick: (i) => set(v.copyWith(heaterBurnsPropane: i == 1)),
          ),
          const SizedBox(height: 10),
          Text(
            l.systemsHeaterNote,
            style: sans(size: 13, color: C.muted, height: 1.4),
          ),
        ],
      ),
    ),
  ];
}

Widget _tankCard(
  String label,
  String value,
  Color valueColor, {
  Widget? slider,
  Widget? extra,
}) => Padding(
  padding: const EdgeInsets.only(bottom: 10),
  child: Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(label, style: sans(weight: FontWeight.w500)),
            ),
            Text(value, style: monoTabular(size: 17, color: valueColor)),
          ],
        ),
        ?slider,
        if (extra != null) ...[
          if (slider == null) const SizedBox(height: 10),
          extra,
        ],
      ],
    ),
  ),
);
