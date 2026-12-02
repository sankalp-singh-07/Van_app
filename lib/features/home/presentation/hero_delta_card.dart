import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/providers.dart';
import '../../../app/router.dart';
import '../../../l10n/app_localizations.dart';
import '../hero_delta.dart';

/// **The reason to open it tomorrow.**
///
/// With few logs the estimator is still on its prior, so the model has nothing
/// new to say for weeks. The forecast, meanwhile, moves the number every single
/// day — and moved it silently, which meant the app looked static during
/// exactly the two days a user decides whether to keep it.
///
/// This says what moved. It does *not* say why: several inputs can shift the
/// number overnight and the app does not store enough to tell them apart, so it
/// names the binding constraint — a fact — and leaves causation to the plan
/// screen, which has the day-by-day detail and is one tap away.
class HeroDeltaCard extends ConsumerWidget {
  const HeroDeltaCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final delta = ref.watch(heroDeltaProvider);
    if (delta == null) return const SizedBox.shrink();

    final l = L.of(context);
    final f = ref.watch(formatsProvider);
    final binding = ref.watch(autonomyProvider).binding;

    final gained = delta.toHours - delta.fromHours;
    final magnitude = f.duration(gained.abs());

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Pressable(
        label: l.sevenDayPlan,
        hint: l.heroDeltaHint,
        onTap: () => context.push(Routes.forecast),
        focusRadius: 12,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: C.sunken,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.borderLit),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                delta.daysApart == 1
                    ? l.heroDeltaYesterday
                    : l.heroDeltaDaysAgo(delta.daysApart),
                style: mono(size: 11, spacing: 2),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  Text(
                    f.duration(delta.toHours),
                    style: sans(
                      size: 20,
                      weight: FontWeight.w600,
                      spacing: -0.4,
                    ),
                  ),
                  Text(
                    gained > 0
                        ? l.heroDeltaGain(magnitude)
                        : l.heroDeltaLoss(magnitude),
                    style: sans(
                      size: 15,
                      weight: FontWeight.w600,
                      // Not red for a loss. Losing four hours to cloud is the
                      // model working, not a fault, and colouring it as an
                      // error is how an honest number starts feeling like bad
                      // news you would rather not open the app to see.
                      color: gained > 0 ? C.accent : C.muted,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l.heroDeltaBody(binding.label),
                style: sans(size: 13, color: C.dim, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
