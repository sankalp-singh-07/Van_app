import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import '../../../surface/share.dart';
import '../../../surface/surface_providers.dart';
import 'account_card.dart';
import 'analytics_card.dart';
import 'notify_settings_card.dart';
import 'what_if.dart';

part 'build_tab_parts.dart';

/// The BUILD tab, and the "what if" affordance from P11.
///
/// They are the same screen on purpose. "What would a bigger grey tank buy me"
/// and "I fitted a bigger grey tank" are the same three sliders and the same
/// recomputation; splitting them would mean two screens that must agree about
/// the model forever, and a user who edits in the wrong one.
///
/// So: the sliders move a *draft*, the number above them tracks the draft
/// live, and nothing is written to the profile until the user says so. Backing
/// out of the tab discards it. That makes the read-only case — look, don't
/// touch — the default rather than a separate mode.
class BuildTab extends ConsumerStatefulWidget {
  const BuildTab({super.key});

  @override
  ConsumerState<BuildTab> createState() => _BuildTabState();
}

class _BuildTabState extends ConsumerState<BuildTab> {
  /// Null means "showing the real build". Set on the first edit.
  VanState? _draft;

  /// `setState` is protected and an extension is not a subclass of `State`,
  /// so the mutation lives here while the save/discard paths live in
  /// `build_tab_parts.dart`.
  void _clearDraft() => setState(() => _draft = null);

  @override
  Widget build(BuildContext context) {
    final saved = ref.watch(vanStateProvider);
    final draft = _draft ?? saved;
    final f = ref.watch(formatsProvider);
    final l = L.of(context);

    // The same function the hero number uses, against the draft. Not an
    // approximation of it, and not a second formula — that is the only way the
    // what-if can be trusted.
    final what = computeAutonomy(
      draft,
      conditions: ref.watch(conditionsProvider),
      learned: ref.watch(learnedRatesProvider),
      formats: f,
    );
    final now = ref.watch(autonomyProvider);
    final deltaHours =
        (((what.binding.days ?? 14) - (now.binding.days ?? 14)) * 24).round();
    final dirty = _draft != null && _draft != saved;

    void edit(VanState Function(VanState) change) =>
        setState(() => _draft = change(draft));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
          child: Text(
            l.buildTitle,
            style: sans(size: 24, weight: FontWeight.w600, spacing: -0.5),
          ),
        ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(l.buildSubtitle, style: sans(size: 13, color: C.muted)),
        ),
        const SizedBox(height: 14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: WhatIfHeader(
            autonomy: what,
            deltaHours: deltaHours,
            dirty: dirty,
            formats: f,
          ),
        ),
        const SizedBox(height: 12),
        Expanded(
          // Duo/unfolded (>=kTwoColumnWidth): two-col CardFlow; phone identical ListView.
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < kTwoColumnWidth) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  children: [
                    WhatIfSlider(
                      label: l.buildFreshWater,
                      value: draft.freshLitres,
                      min: 20,
                      max: 400,
                      step: 5,
                      display: f.measure(draft.freshWater),
                      onChanged: (v) =>
                          edit((s) => s.copyWith(freshLitres: v)),
                    ),
                    WhatIfSlider(
                      label: l.buildGreyWater,
                      value: draft.greyLitres,
                      min: 0,
                      max: 200,
                      step: 5,
                      display: f.measure(draft.greyWater),
                      onChanged: (v) =>
                          edit((s) => s.copyWith(greyLitres: v)),
                    ),
                    WhatIfSlider(
                      label: l.buildBattery,
                      value: draft.batteryAh,
                      min: 50,
                      max: 800,
                      step: 10,
                      display: l.buildAmpHours(f.integer(draft.batteryAh)),
                      onChanged: (v) =>
                          edit((s) => s.copyWith(batteryAh: v)),
                    ),
                    WhatIfSlider(
                      label: l.buildSolar,
                      value: draft.solarW,
                      min: 0,
                      max: 1200,
                      step: 25,
                      display: l.buildWatts(f.integer(draft.solarW)),
                      onChanged: (v) => edit((s) => s.copyWith(solarW: v)),
                    ),
                    WhatIfSlider(
                      label: l.propane,
                      value: draft.bottles,
                      min: 0,
                      max: 4,
                      step: 1,
                      display: f.measure(draft.propane),
                      onChanged: (v) => edit((s) => s.copyWith(bottles: v)),
                    ),
                    const SizedBox(height: 8),
                    _Habits(draft: draft, onEdit: edit),
                    const SizedBox(height: 20),
                    const _Settings(),
                    // Room for the pinned bar, so the last quiet button is not
                    // sitting underneath it at the bottom of the scroll.
                    if (dirty) const SizedBox(height: 88),
                  ],
                );
              }
              return CardFlow(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                children: [
                  WhatIfSlider(
                    label: l.buildFreshWater,
                    value: draft.freshLitres,
                    min: 20,
                    max: 400,
                    step: 5,
                    display: f.measure(draft.freshWater),
                    onChanged: (v) =>
                        edit((s) => s.copyWith(freshLitres: v)),
                  ),
                  WhatIfSlider(
                    label: l.buildGreyWater,
                    value: draft.greyLitres,
                    min: 0,
                    max: 200,
                    step: 5,
                    display: f.measure(draft.greyWater),
                    onChanged: (v) =>
                        edit((s) => s.copyWith(greyLitres: v)),
                  ),
                  WhatIfSlider(
                    label: l.buildBattery,
                    value: draft.batteryAh,
                    min: 50,
                    max: 800,
                    step: 10,
                    display: l.buildAmpHours(f.integer(draft.batteryAh)),
                    onChanged: (v) =>
                        edit((s) => s.copyWith(batteryAh: v)),
                  ),
                  WhatIfSlider(
                    label: l.buildSolar,
                    value: draft.solarW,
                    min: 0,
                    max: 1200,
                    step: 25,
                    display: l.buildWatts(f.integer(draft.solarW)),
                    onChanged: (v) => edit((s) => s.copyWith(solarW: v)),
                  ),
                  WhatIfSlider(
                    label: l.propane,
                    value: draft.bottles,
                    min: 0,
                    max: 4,
                    step: 1,
                    display: f.measure(draft.propane),
                    onChanged: (v) => edit((s) => s.copyWith(bottles: v)),
                  ),
                  _Habits(draft: draft, onEdit: edit),
                  const _Settings(),
                  if (dirty) const SizedBox(height: 88),
                ],
              );
            },
          ),
        ),
        // **Pinned, not the last thing in the list.**
        //
        // Save and Discard used to sit at the foot of the `ListView`, below the
        // notification card, the analytics card, the account card and four
        // quiet buttons. Moving one slider at the top of the screen meant
        // scrolling past all of that to commit it — on the one screen whose
        // entire premise is "drag, watch the number, keep it or don't".
        //
        // Only when there is something to save: an always-present bar would eat
        // ~76 dp of a scrolling tab to say nothing, and the read-only case is
        // the default this screen is designed around.
        if (dirty)
          _SaveBar(
            onSave: () => _saveDraft(l),
            onDiscard: () => _discardDraft(l),
          ),
      ],
    );
  }
}

/// The commit bar, pinned above the tab nav while a draft is dirty.
class _SaveBar extends StatelessWidget {
  const _SaveBar({required this.onSave, required this.onDiscard});

  final VoidCallback onSave;
  final VoidCallback onDiscard;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
      decoration: const BoxDecoration(
        color: C.bg,
        border: Border(top: BorderSide(color: C.border)),
      ),
      // Discard beside Save rather than under it: stacked, the pair is ~110 dp
      // of pinned chrome, and at accessibility text sizes that is most of a
      // short phone. `Row` keeps it to one button height, and both children are
      // `Expanded` so neither label clips.
      child: Row(
        children: [
          Expanded(child: QuietButton(l.buildDiscard, onTap: onDiscard)),
          const SizedBox(width: 12),
          Expanded(child: AccentButton(l.buildSave, onTap: onSave)),
        ],
      ),
    );
  }
}

/// Everything below the sliders: the two notification switches, the account,
/// and the share sheet.
///
/// Its own widget because none of it depends on the what-if draft above, so
/// dragging a slider must not rebuild three cards and a share button — and
/// because the tab's own state class is about the draft, not about settings.
///
/// They live on this tab rather than behind a gear icon because it is already
/// "everything about your setup", and two switches do not earn a screen.
/// The two answers that are not capacities.
///
/// The sliders above all move a number of litres, amp-hours or watts. These two
/// move a *rate*: crew size is the habit with the largest single effect on
/// every resource at once, and the heater fuel decides whether the propane rate
/// is cooking plus heating or cooking alone.
///
/// Extracted rather than inlined because `_BuildTabState` is one of the classes
/// already at the size gate's limit, and because these two belong together —
/// they are what the brief means by "habits as well as capacities".
class _Habits extends StatelessWidget {
  const _Habits({required this.draft, required this.onEdit});

  final VanState draft;
  final void Function(VanState Function(VanState)) onEdit;

  static const _crews = ['solo', 'duo', 'kids'];

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.buildCrew, style: mono(size: 11, spacing: 2)),
        const SizedBox(height: 8),
        SegRow(
          labels: [l.buildCrewSolo, l.buildCrewTwo, l.buildCrewTwoKids],
          selectedIndex: _crews.indexOf(draft.crew).clamp(0, 2),
          onPick: (i) => onEdit((s) => s.copyWith(crew: _crews[i])),
        ),
        const SizedBox(height: 20),
        // Editable here as well as in onboarding because this is the only
        // screen that can *correct* it, and getting it wrong is not a rounding
        // error — in cold weather it decides whether propane binds at all.
        Text(l.systemsHeaterLabel, style: mono(size: 11, spacing: 2)),
        const SizedBox(height: 8),
        SegRow(
          labels: [l.systemsHeaterDiesel, l.systemsHeaterPropane],
          selectedIndex: draft.heaterBurnsPropane ? 1 : 0,
          onPick: (i) => onEdit((s) => s.copyWith(heaterBurnsPropane: i == 1)),
        ),
      ],
    );
  }
}

class _Settings extends ConsumerWidget {
  const _Settings();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const NotifySettingsCard(),
      const SizedBox(height: 20),
      // P29's opt-in. Next to the notification switches because it is the same
      // kind of decision — what this phone is allowed to do on its own — and
      // above the account card because consent is a thing the user gives, not
      // a thing an account implies.
      const AnalyticsCard(),
      const SizedBox(height: 20),
      // P21's account, export and deletion. Same tab, same reason — and
      // deletion in particular must not be buried.
      const AccountCard(),
      const SizedBox(height: 20),
      // P20 · the share sheet. Here because what is worth sharing is the setup
      // *and* the number it produces, and this is the only screen that holds
      // both. Never shares the saved draft: it sends what the model currently
      // says, which is what the widget and the dashboard are showing.
      QuietButton(
        L.of(context).buildShare,
        onTap: () => unawaited(
          shareSnapshot(
            context: context,
            snapshot: ref.read(surfaceSnapshotProvider),
            van: ref.read(vanStateProvider),
            formats: ref.read(formatsProvider),
            l: L.of(context),
          ),
        ),
      ),
      // G1 · what is downloaded and what it costs. This is the only entry
      // point: the route existed with no caller, so downloaded regions could
      // never be seen or deleted from the running app — on the one screen
      // whose strings tell the user to go delete them.
      QuietButton(
        L.of(context).buildOfflineMaps,
        onTap: () => context.push(Routes.regions),
      ),
      // E3 · subscription status. `/trial` opens the sheet over home; the
      // route existed for lifecycle notifications that never ship, so nothing
      // navigated to it and the sheet was unreachable.
      QuietButton(
        L.of(context).buildSubscription,
        onTap: () => context.go(Routes.trial),
      ),
      // P27 · reachable, but not prominent. Someone looking for it is already
      // in a support conversation; someone who is not should never wonder what
      // it does.
      QuietButton(
        L.of(context).buildDiagnostics,
        // `push`, not `go`: `go` replaced the shell, which tore down every
        // tab's state and left diagnostics with no back button at all.
        onTap: () => context.push(Routes.diagnostics),
      ),
    ],
  );
}
