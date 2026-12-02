import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import 'onboarding_scaffold.dart';

part 'rig_screen_parts.dart';

/// 02 · rig picker — the selected state is the first competence signal.
///
/// Ninety-odd base vehicles, searched rather than scrolled. The size of the
/// catalogue is the feature: every entry we have specs for is an entry whose
/// tank, battery and solar defaults are already close, and a user who never
/// has to touch the "Something else" path finishes onboarding a step sooner.
class RigScreen extends ConsumerStatefulWidget {
  const RigScreen({super.key});

  @override
  ConsumerState<RigScreen> createState() => _RigScreenState();
}

class _RigScreenState extends ConsumerState<RigScreen> {
  /// Search text never leaves this screen, so it stays widget state rather
  /// than becoming a provider. It is also deliberately *not* persisted: a
  /// resumed session should show the whole catalogue, not the half-typed
  /// query someone abandoned yesterday.
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final v = ref.watch(vanStateProvider);
    final f = ref.watch(formatsProvider);
    final l = L.of(context);
    final q = _search.trim().toLowerCase();
    final matches = [
      for (var i = 0; i < rigs.length; i++)
        // "Something else" always matches, so the escape hatch is reachable
        // from any query — including one that matches nothing.
        if (q.isEmpty || i == kManualRigIndex || rigs[i].searchText.contains(q))
          i,
    ];
    final rig = v.rig;

    return OnboardingScaffold(
      step: Routes.rig,
      title: l.rigTitle,
      subtitle: l.rigSubtitle,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: _SearchField(onChanged: (s) => setState(() => _search = s)),
          ),
        ),
        if (matches.length == 1)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: _NoMatches(),
            ),
          ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.separated(
            itemCount: matches.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, n) {
              final idx = matches[n];
              return _RigRow(
                rig: rigs[idx],
                selected: v.rigIdx == idx,
                position: n + 1,
                total: matches.length,
                // `withRig` adopts the size class's typical systems, but only
                // when the rig actually changes — re-tapping the van you
                // already picked must not discard tank sizes you just set.
                onTap: () => ref
                    .read(vanStateProvider.notifier)
                    .update((s) => s.withRig(idx)),
              );
            },
          ),
        ),
        // "Something else" is a real path, not a dead end: enter the specs by
        // hand and the rest of the app treats them as factory data, because
        // for your van they are.
        if (v.isManualRig)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: _ManualSpecForm(
                // Fresh state when the saved spec changes: the form's
                // controllers are initialised once, so without this an edited
                // spec would keep showing the old numbers.
                key: ValueKey(v.manualRig),
                initial: v.manualRig,
                onSaved: (r) => ref
                    .read(vanStateProvider.notifier)
                    .update((s) => s.copyWith(manualRig: r)),
              ),
            ),
          ),
      ],
      footer: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (rig != null) ...[
            Text(
              v.isManualRig ? l.rigManualFigures : l.rigFactoryData,
              style: mono(size: 11),
            ),
            if (rig.payload case final payload?) ...[
              const SizedBox(height: 2),
              Text(
                l.rigPayloadLine(f.measure(payload), f.measure(rig.gvwr!)),
                style: monoTabular(size: 11, color: C.muted),
              ),
            ],
            const SizedBox(height: 10),
          ],
          AccentButton(
            // P25 · the brief's floor for a primary action is 56, and this was
            // the one screen that shaved it to 52 to buy back space for the
            // footer. The footer fits at 56; `test/a11y_test.dart` is what
            // stops it being shaved again.
            l.onboardingContinue,
            enabled: rig != null,
            semanticHint: rig == null
                ? l.rigContinueHintDisabled
                : l.rigContinueHint,
            onTap: () => context.go(Routes.systems),
          ),
        ],
      ),
    );
  }
}
