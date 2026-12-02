import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import 'onboarding_scaffold.dart';

/// 04 · crew — small, warm, fast.
///
/// Continue is always enabled: the state carries a valid default (duo), and a
/// return visit via a summary edit row recreates this State with nothing
/// picked yet — gating on a tap would strand the user on a valid answer.
class CrewScreen extends ConsumerStatefulWidget {
  const CrewScreen({super.key});

  @override
  ConsumerState<CrewScreen> createState() => _CrewScreenState();
}

class _CrewScreenState extends ConsumerState<CrewScreen> {
  @override
  Widget build(BuildContext context) {
    final v = ref.watch(vanStateProvider);
    final notifier = ref.read(vanStateProvider.notifier);
    final l = L.of(context);

    void pick(String value) {
      notifier.update((s) => s.copyWith(crew: value));
    }

    return OnboardingScaffold(
      step: Routes.crew,
      title: l.crewTitle,
      subtitle: l.crewSubtitle,
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          sliver: SliverList.list(
            children: [
              for (final (value, label) in [
                ('solo', l.crewSolo),
                ('duo', l.crewDuo),
                ('kids', l.crewKids),
              ]) ...[
                SegOption(
                  label,
                  big: true,
                  selected: v.crew == value,
                  onTap: () => pick(value),
                ),
                const SizedBox(height: 8),
              ],
              // Not part of the crew group — it is an independent toggle, and
              // announcing it as "4 of 4" in the mutually-exclusive set would
              // be a lie a screen reader repeats every time.
              Semantics(
                toggled: v.dog,
                button: true,
                label: l.crewDogLabel,
                excludeSemantics: true,
                child: SegOption(
                  l.crewDog,
                  big: true,
                  selected: v.dog,
                  onTap: () => notifier.update((s) => s.copyWith(dog: !s.dog)),
                ),
              ),
            ],
          ),
        ),
      ],
      footer: AccentButton(
        l.onboardingContinue,
        semanticHint: l.crewContinueHint,
        onTap: () => context.go(Routes.summary),
      ),
    );
  }
}
