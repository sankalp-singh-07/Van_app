// The amount step's controls, split out of `log_amount.dart` purely for size.
//
// A `part`, not a separate library: every widget here is private to the log
// sheet and none of it is reusable.
part of 'log_amount.dart';

/// The "when" affordance: a label that says *when*, and a tap that changes it.
class _WhenRow extends StatefulWidget {
  const _WhenRow({
    required this.occurredAt,
    required this.formats,
    required this.onChanged,
  });

  final DateTime? occurredAt;
  final Formats formats;
  final ValueChanged<DateTime?> onChanged;

  @override
  State<_WhenRow> createState() => _WhenRowState();
}

class _WhenRowState extends State<_WhenRow> {
  /// Inline future-time error. A toast alone vanishes; the row keeps the
  /// explanation until a valid time lands.
  String? _error;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final at = widget.occurredAt?.toLocal();
    final label = at == null
        ? l.logWhenNow
        : '${widget.formats.date(at)} · ${TimeOfDay.fromDateTime(at).format(context)}';

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(l.logWhenEyebrow, style: mono(size: 11, spacing: 2)),
            const SizedBox(width: 10),
            Pressable(
              onTap: () => unawaited(_pick(context)),
              label: l.logWhenSemantic(label),
              hint: l.logWhenHint,
              focusRadius: 10,
              child: Text(label, style: sans(size: 13, color: C.accent)),
            ),
          ],
        ),
        if (_error != null) ...[
          const SizedBox(height: 4),
          Text(
            _error!,
            style: sans(size: 12, color: C.lpg),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );
  }

  /// Date, then time, then a clamp.
  ///
  /// The platform pickers rather than a custom sheet: they are localised, they
  /// honour the user's 12/24-hour setting, and they are the controls every
  /// other app on the phone uses for this.
  ///
  /// `lastDate` bounds the calendar at today, but the *time* picker cannot be
  /// bounded — so picking today at 23:00 at 09:00 in the morning is reachable
  /// and has to be rejected rather than silently accepted. An entry in the
  /// future would sit at the end of the fold forever and make every subsequent
  /// interval negative.
  Future<void> _pick(BuildContext context) async {
    final l = L.of(context);
    final now = DateTime.now();
    final seed = widget.occurredAt?.toLocal() ?? now;

    final date = await showDatePicker(
      context: context,
      initialDate: seed,
      // A fortnight is the whole useful range: the estimator works on recent
      // intervals, and "I filled up seven weeks ago" is not a thing anyone
      // remembers to the day.
      firstDate: now.subtract(const Duration(days: 14)),
      lastDate: now,
    );
    if (date == null || !context.mounted) return;

    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(seed),
    );
    if (time == null || !context.mounted) return;

    final picked = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    if (picked.isAfter(now)) {
      // Same-day future time: clamp to now rather than reject — the user
      // meant "just now" with a tapped-ahead minute. Anything else cannot
      // happen (lastDate bounds the calendar), so it keeps the old toast.
      final sameDay =
          date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
      if (sameDay) {
        widget.onChanged(now);
        setState(() => _error = l.logWhenFuture);
        return;
      }
      showToast(context, l.logWhenFuture);
      return;
    }
    setState(() => _error = null);
    widget.onChanged(picked);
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
  // [Pressable], like everything else on this sheet: the target was already
  // 56 dp, but a bare `GestureDetector` still has no focus node, so the two
  // buttons either side of the readout were unreachable by keyboard.
  Widget build(BuildContext context) => Pressable(
    label: label,
    focusRadius: 14,
    onTap: () {
      unawaited(HapticFeedback.selectionClick());
      onTap();
    },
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
  );
}
