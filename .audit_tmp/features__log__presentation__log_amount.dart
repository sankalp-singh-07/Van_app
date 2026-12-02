import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../l10n/app_localizations.dart';
import 'log_actions.dart';

/// Step two: how much. Three ways to say it, because people genuinely mean
/// three different things and flattening them loses information the estimator
/// needs — "I filled it up" is an absolute reading, "I added 20 litres" is a
/// delta, and they teach the model differently.
class AmountStep extends ConsumerWidget {
  const AmountStep({
    required this.action,
    required this.capacity,
    required this.mode,
    required this.value,
    required this.formats,
    required this.onMode,
    required this.onValue,
    required this.onCommit,
    super.key,
  });

  final LogAction action;
  final double capacity;
  final EntryMode mode;
  final double value;
  final Formats formats;
  final ValueChanged<EntryMode> onMode;
  final ValueChanged<double> onValue;
  final VoidCallback onCommit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modes = action.modes;
    final l = L.of(context);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegRow(
          labels: [for (final m in modes) m.label(l, action)],
          selectedIndex: modes.indexOf(mode).clamp(0, modes.length - 1),
          onPick: (i) => onMode(modes[i]),
        ),
        const SizedBox(height: 18),
        // A level is a proportion of a tank, so it gets a slider. A volume is a
        // number someone read off a pump, so it gets a stepper.
        if (mode == EntryMode.reads)
          _LevelSlider(
            capacity: capacity,
            value: value,
            formats: formats,
            action: action,
            onChanged: onValue,
          )
        else if (mode == EntryMode.delta)
          _AmountStepper(
            action: action,
            value: value,
            capacity: capacity,
            formats: formats,
            onChanged: onValue,
          )
        else
          _FullReadout(action: action, capacity: capacity, formats: formats),
        const SizedBox(height: 20),
        AccentButton(l.logIt, onTap: onCommit),
      ],
    );
  }
}

class _FullReadout extends StatelessWidget {
  const _FullReadout({
    required this.action,
    required this.capacity,
    required this.formats,
  });

  final LogAction action;
  final double capacity;
  final Formats formats;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        formats.measure(action.measure(capacity)),
        style: monoTabular(size: 34, weight: FontWeight.w500),
      ),
      const SizedBox(height: 4),
      Text(
        action.fullHint(L.of(context)),
        style: sans(size: 13, color: C.muted),
      ),
    ],
  );
}

class _LevelSlider extends StatelessWidget {
  const _LevelSlider({
    required this.capacity,
    required this.value,
    required this.formats,
    required this.action,
    required this.onChanged,
  });

  final double capacity;
  final double value;
  final Formats formats;
  final LogAction action;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final percent = capacity <= 0 ? 0 : (value / capacity * 100).round();
    final l = L.of(context);
    return Column(
      children: [
        Text(
          '$percent%',
          style: monoTabular(size: 34, weight: FontWeight.w500),
        ),
        const SizedBox(height: 2),
        // The slider steps in 5 %; the readout underneath is the precision
        // path — tap it and type the number off the gauge.
        Pressable(
          label: formats.measure(action.measure(value)),
          hint: l.logExactHint,
          onTap: () => promptExactAmount(
            context,
            action: action,
            formats: formats,
            value: value,
            lower: 0,
            upper: capacity,
            onChanged: onChanged,
          ),
          child: Text(
            formats.measure(action.measure(value)),
            style: mono(size: 13, color: C.muted),
          ),
        ),
        TankSlider(
          value: percent.clamp(0, 100),
          min: 0,
          max: 100,
          step: 5,
          semanticLabel: l.logLevelSemantic(action.label(l)),
          semanticValue: l.logPercentSemantic(percent),
          onChanged: (p) => onChanged(capacity * p / 100),
        ),
      ],
    );
  }
}

class _AmountStepper extends StatelessWidget {
  const _AmountStepper({
    required this.action,
    required this.value,
    required this.capacity,
    required this.formats,
    required this.onChanged,
  });

  final LogAction action;
  final double value;
  final double capacity;
  final Formats formats;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    // Never let the stepper reach zero: the database rejects a zero delta, and
    // a disabled "Log it" that does not say why is worse than a floor.
    final step = action.step;
    final lower = step;
    // A generous ceiling rather than the tank size — people do overfill, and a
    // stepper that refuses the number on the pump is a stepper people work
    // around by logging nothing.
    final upper = capacity * 2;

    void bump(double by) =>
        onChanged((value + by).clamp(lower, upper <= lower ? lower : upper));

    final l = L.of(context);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _StepButton(
          icon: Icons.remove,
          label: l.logStepLess,
          onTap: () => bump(-step),
        ),
        Expanded(
          // Live so the stepper's changes are still announced; the readout
          // itself is now also the precision path — tap it and type the
          // number on the pump instead of stepping to it.
          child: Semantics(
            liveRegion: true,
            child: Pressable(
              label: l.logAmountSemantic(
                action.label(l),
                formats.measure(action.measure(value)),
              ),
              hint: l.logExactHint,
              onTap: () => promptExactAmount(
                context,
                action: action,
                formats: formats,
                value: value,
                lower: lower,
                upper: upper <= lower ? lower : upper,
                onChanged: onChanged,
              ),
              child: Text(
                formats.measure(action.measure(value)),
                textAlign: TextAlign.center,
                style: monoTabular(size: 34, weight: FontWeight.w500),
              ),
            ),
          ),
        ),
        _StepButton(
          icon: Icons.add,
          label: l.logStepMore,
          onTap: () => bump(step),
        ),
      ],
    );
  }
}

/// The dialog behind a tapped readout: type the exact amount, in the unit on
/// screen, converted back to canonical exactly once — the `Measure` rule,
/// applied to input. Clamped to the same bounds as the control it sits beside,
/// so nothing can be typed that the slider or stepper could not reach in
/// spirit: level mode 0..capacity, delta mode the stepper's own floor.
Future<void> promptExactAmount(
  BuildContext context, {
  required LogAction action,
  required Formats formats,
  required double value,
  required double lower,
  required double upper,
  required ValueChanged<double> onChanged,
}) async {
  final l = L.of(context);
  final display = action.measure(value).inSystem(formats.system);
  var text = display.value.toStringAsFixed(display.decimals);

  final ok = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: C.panel,
      title: Text(l.logExactTitle, style: sans(size: 17)),
      content: TextFormField(
        initialValue: text,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        style: monoTabular(size: 17),
        cursorColor: C.accent,
        decoration: InputDecoration(
          // The unit the user is typing in — theirs, not the canonical one.
          suffixText: display.unit.symbol,
          suffixStyle: mono(size: 13, color: C.muted),
        ),
        onChanged: (s) => text = s,
        onFieldSubmitted: (_) => Navigator.pop(context, true),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(l.cancel, style: sans(size: 14)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(l.ok, style: sans(size: 14, color: C.accent)),
        ),
      ],
    ),
  );
  if (ok != true) return;

  // A comma is a decimal point in most of the locales this app ships to.
  final entered = double.tryParse(text.trim().replaceAll(',', '.'));
  if (entered == null) return;
  onChanged(display.unit.toCanonical(entered).clamp(lower, upper));
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    excludeSemantics: true,
    child: GestureDetector(
      onTap: () {
        unawaited(HapticFeedback.selectionClick());
        onTap();
      },
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: C.sunken,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: C.border),
        ),
        child: Icon(icon, color: C.text, size: 22),
      ),
    ),
  );
}
// x
