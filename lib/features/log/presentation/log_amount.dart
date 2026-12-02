import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/router.dart';
import '../../../app/toast.dart';
import '../../../l10n/app_localizations.dart';
import 'log_actions.dart';

part 'log_amount_parts.dart';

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
    required this.occurredAt,
    required this.onWhen,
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

  /// When this happened, or null for "just now".
  ///
  /// Null rather than `DateTime.now()` so the common case commits with the
  /// time of the *write* rather than the time the sheet happened to open — a
  /// user who picks an action and then hunts for their tank gauge should not
  /// have the entry stamped three minutes early.
  final DateTime? occurredAt;

  final ValueChanged<DateTime?> onWhen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final modes = action.modes;
    final l = L.of(context);

    // Zero capacity means the tank was never configured (or is 0): every
    // mode would resolve to 0 and the database rejects a zero delta, so the
    // commit stays disabled and the sheet says where to fix it instead of
    // offering a stepper that can only produce rejections.
    final noCapacity = capacity <= 0;
    // Belt and braces: the picker never hands up a future time, but the
    // clock can move under an open sheet. A future stamp would sit at the
    // end of the fold forever and poison every subsequent interval.
    final at = occurredAt;
    final timeValid = at == null || !at.isAfter(DateTime.now());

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
        if (noCapacity)
          _NoCapacity(action: action)
        // A level is a proportion of a tank, so it gets a slider. A volume is a
        // number someone read off a pump, so it gets a stepper.
        else if (mode == EntryMode.reads)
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
        const SizedBox(height: 16),
        // **When it happened.** Every entry used to be stamped `now`, which is
        // wrong for the case this app is actually used in: you dump at the aire
        // and log it from the driver's seat an hour later, or remember on
        // Tuesday that you filled up on Sunday. The estimator learns from the
        // *interval* between fills, so a day of drift is a day of error in the
        // rate — and the only alternative the user had was not logging at all.
        //
        // A quiet row rather than a picker on screen: the default is right the
        // overwhelming majority of the time, and this sheet's brief is two taps
        // one-handed in the dark.
        _WhenRow(occurredAt: occurredAt, formats: formats, onChanged: onWhen),
        const SizedBox(height: 12),
        AccentButton(
          l.logIt,
          onTap: onCommit,
          enabled: !noCapacity && timeValid,
        ),
      ],
    );
  }
}

/// Zero-capacity explain + way out.
///
/// (Plain English copy: l10n is owned outside this stream.)
class _NoCapacity extends StatelessWidget {
  const _NoCapacity({required this.action});

  final LogAction action;

  @override
  Widget build(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'No tank size set for this log.',
          style: sans(size: 14, weight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        Text(
          'Set it in Systems first — an amount needs something to be an amount of.',
          style: sans(size: 13, color: C.muted, height: 1.45),
        ),
        const SizedBox(height: 12),
        QuietButton(
          'Set tank size',
          onTap: () => context.push(Routes.systems),
        ),
      ],
    ),
  );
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
  var text = formats.decimal(display.value, display.decimals);

  /// Canonical value for what is typed, or null if it is not a number or is
  /// outside what the control beside the readout could reach.
  double? parse(String s) {
    final n = parseExactAmountText(s);
    if (n == null) return null;
    final canonical = display.unit.toCanonical(n);
    return canonical < lower || canonical > upper ? null : canonical;
  }

  // Silently clamping "500" to a 100 L tank, and silently doing *nothing* at
  // all when the field held something unparseable, were both the same bug:
  // this is the precision path, and a precision path that quietly substitutes
  // its own number is worse than one that refuses.
  final range = l.logExactRange(
    formats.measure(action.measure(lower)),
    formats.measure(action.measure(upper)),
  );

  // Null until something invalid is submitted: an error shown before the user
  // has finished typing is an error about half a number. Lives outside the
  // builder because a `StatefulBuilder` reruns its body on every setState.
  String? error;
  final controller = TextEditingController(text: text);

  final entered = await showDialog<double>(
    context: context,
    builder: (context) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: StatefulBuilder(
          builder: (context, setState) {
            void submit() {
              final v = parse(controller.text);
              if (v == null) {
                setState(() => error = range);
              } else {
                Navigator.pop(context, v);
              }
            }

            return AlertDialog(
              backgroundColor: C.panel,
              scrollable: true,
              insetPadding: EdgeInsets.fromLTRB(
                40,
                24,
                40,
                24 + MediaQuery.viewInsetsOf(context).bottom,
              ),
              title: Text(l.logExactTitle, style: sans(size: 17)),
              content: SingleChildScrollView(
                child: TextFormField(
                  controller: controller,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: monoTabular(size: 17),
                  cursorColor: C.accent,
                  decoration: InputDecoration(
                    // The unit the user is typing in — theirs, not the canonical one.
                    suffixText: display.unit.symbol,
                    suffixStyle: mono(size: 13, color: C.muted),
                    errorText: error,
                    errorStyle: sans(size: 12),
                  ),
                  onChanged: (s) {
                    // Clears as soon as it is corrected, rather than sitting under a
                    // field that is now fine.
                    if (error != null && parse(s) != null) {
                      setState(() => error = null);
                    }
                  },
                  onFieldSubmitted: (_) => submit(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(l.cancel, style: sans(size: 14)),
                ),
                TextButton(
                  onPressed: submit,
                  child: Text(l.ok, style: sans(size: 14, color: C.accent)),
                ),
              ],
            );
          },
        ),
      ),
    ),
  );
  controller.dispose();

  if (entered != null) onChanged(entered);
}

/// Parse an exact-amount field, in the *display* unit.
///
/// Thousands separators (spaces, apostrophes) are stripped, then a strict
/// shape check runs: digits with one optional decimal part, comma or dot.
/// A comma is a decimal point in most of the locales this app ships to, so
/// "1 000", "1'000" and "12,5" are numbers and "12ab", "1.2.3" and "" are
/// not. Top-level (rather than a closure in [promptExactAmount]) so the
/// rule is unit-testable without a dialog.
double? parseExactAmountText(String s) {
  final cleaned = s.replaceAll(RegExp(r"[\s']"), '');
  if (!RegExp(r'^\d+([.,]\d+)?$').hasMatch(cleaned)) return null;
  return double.tryParse(cleaned.replaceAll(',', '.'));
}
