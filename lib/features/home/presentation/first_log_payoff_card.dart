import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/forecast_providers.dart';
import '../../../app/providers.dart';
import '../../../l10n/app_localizations.dart';

/// **What the first log actually bought.**
///
/// Before anything is logged the plan assumes every tank is full, and says so
/// quietly in the forecast screen's caveat line. The first log replaces one of
/// those assumptions with a measurement, and that can move today's plan by most
/// of a day — a van that has been out for four nights is not starting from
/// full, and the plan built on the assumption that it is was the optimistic one.
///
/// Nothing narrated that. The undo toast fired, the sheet closed, and the
/// number the user had come to check was somewhere else on the screen.
///
/// The comparison is against [assumedFullPlanProvider], not against the hero:
/// `autonomyProvider` runs from capacity by construction, so a log does not
/// move it and a before/after on it would print zero forever.
class FirstLogPayoffCard extends ConsumerStatefulWidget {
  const FirstLogPayoffCard({super.key});

  @override
  ConsumerState<FirstLogPayoffCard> createState() => _FirstLogPayoffState();
}

class _FirstLogPayoffState extends ConsumerState<FirstLogPayoffCard> {
  /// Delayed announcement: firing liveRegion on insertion interrupts the
  /// hero CountUp. Stable after first frame + settle. Cancellable so widget
  /// tests tearing down early never see a pending timer.
  bool _stable = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(milliseconds: 800), () {
      if (mounted) setState(() => _stable = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final payoff = ref.watch(firstLogPayoffProvider);
    if (payoff == null) return const SizedBox.shrink();

    final l = L.of(context);
    final f = ref.watch(formatsProvider);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        // Delayed until stable: immediate announcement interrupts the hero.
        // Shrink kept (no reserved space); CardFlow animates insertion.
        liveRegion: _stable,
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
              Text(l.payoffEyebrow, style: mono(size: 11, spacing: 2)),
              const SizedBox(height: 8),
              Text(
                l.payoffChange(
                  f.duration(payoff.fromHours),
                  f.duration(payoff.toHours),
                ),
                style: sans(size: 20, weight: FontWeight.w600, spacing: -0.4),
              ),
              const SizedBox(height: 8),
              Text(
                l.payoffBody,
                style: sans(size: 13, color: C.dim, height: 1.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
