import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/notify_providers.dart';
import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';

/// **D4 · the model adapts.** The design board's strongest retention moment,
/// and deliberately *not* a push.
///
/// "Your actual water use is 9 L/day, not the 12 L we assumed. Your number just
/// got 2 days longer." Every one of those four numbers comes out of
/// `detectShift` — the prior rate, the learned rate, and the difference in days
/// between the two. There is no threshold here and no copy here that the
/// estimator did not earn: `RateShift` is null until the model is off the prior
/// *and* the change is worth a day, and this widget renders nothing when it is.
///
/// It is an in-app card because that is what the design says, and because the
/// design is right: this is good news about a number the user is already
/// looking at. Pushing it to a lock screen would turn "we learned something
/// about your van" into "come back to the app", which is a different message.
class ModelShiftCard extends ConsumerWidget {
  const ModelShiftCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shift = ref.watch(rateShiftProvider);
    if (shift == null) return const SizedBox.shrink();

    final l = L.of(context);
    final f = ref.watch(formatsProvider);
    final learned = f.measure(
      canonicalMeasure(shift.resource, shift.learnedRatePerDay),
    );
    final prior = f.measure(
      canonicalMeasure(shift.resource, shift.priorRatePerDay),
    );
    final days = shift.daysGained;
    final magnitude = f.decimal(days.abs(), days.abs() < 10 ? 1 : 0);
    final direction = days > 0 ? l.modelShiftLonger : l.modelShiftShorter;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        liveRegion: true,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          decoration: BoxDecoration(
            color: C.sunken,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: C.borderLit),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.modelShiftEyebrow, style: mono(size: 11, spacing: 2)),
              const SizedBox(height: 8),
              Text.rich(
                TextSpan(
                  style: sans(size: 15, color: C.muted, height: 1.45),
                  children: [
                    TextSpan(text: l.modelShiftLead(_noun(l, shift.resource))),
                    TextSpan(
                      text: l.modelShiftRate(learned),
                      style: sans(
                        size: 15,
                        weight: FontWeight.w600,
                        color: C.accent,
                      ),
                    ),
                    TextSpan(text: l.modelShiftMiddle(prior)),
                    TextSpan(
                      text: l.modelShiftGain(magnitude, direction),
                      style: sans(
                        size: 15,
                        weight: FontWeight.w600,
                        color: C.accent,
                      ),
                    ),
                    const TextSpan(text: '.'),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text(
                l.modelShiftBody,
                style: sans(size: 13, color: C.dim, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _noun(L l, String key) => switch (key) {
    'water' => l.modelShiftNounWater,
    'grey' => l.modelShiftNounGrey,
    'power' => l.modelShiftNounPower,
    _ => l.modelShiftNounPropane,
  };
}
// x
