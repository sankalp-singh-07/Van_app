part of 'rig_screen.dart';

class _SearchField extends StatelessWidget {
  const _SearchField({required this.onChanged});

  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c),
    );

    return Semantics(
      textField: true,
      label: L.of(context).rigSearchLabel,
      child: TextField(
        style: sans(size: 16),
        cursorColor: C.accent,
        textInputAction: TextInputAction.search,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: L.of(context).rigSearchHint,
          hintStyle: sans(size: 16, color: C.dim),
          prefixIcon: const Icon(Icons.search, size: 18, color: C.dim),
          filled: true,
          fillColor: C.sunken,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          border: border(C.border),
          enabledBorder: border(C.border),
          focusedBorder: border(C.borderLit),
        ),
      ),
    );
  }
}

/// Shown when the query matched nothing but the escape hatch. Says so, rather
/// than leaving a lone "Something else" looking like a search result.
class _NoMatches extends StatelessWidget {
  const _NoMatches();

  @override
  Widget build(BuildContext context) => Text(
    L.of(context).rigNoMatches,
    style: sans(size: 13, color: C.muted, height: 1.4),
  );
}

/// One selectable van in the picker.
class _RigRow extends StatelessWidget {
  const _RigRow({
    required this.rig,
    required this.selected,
    required this.position,
    required this.total,
    required this.onTap,
  });

  final Rig rig;
  final bool selected;
  final int position;
  final int total;
  final VoidCallback onTap;

  @override
  // [Pressable], not a bare `GestureDetector`: focus ring, keyboard and
  // Switch Control activation, same as every other row in the app.
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    inMutuallyExclusiveGroup: true,
    selected: selected,
    // Position is spoken because the list is long and filtered: "3 of 7" is
    // how a screen-reader user knows the search narrowed anything.
    label: L.of(context).rigRowSemantic(rig.name, rig.sub, position, total),
    focusRadius: 16,
    child: AnimatedContainer(
      duration: motion(context, const Duration(milliseconds: 150)),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: selected ? C.panel : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: selected ? C.borderLit : C.borderFaint),
      ),
      child: Row(
        children: [
          const VanGlyph(),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(rig.name, style: sans(size: 16, weight: FontWeight.w500)),
                const SizedBox(height: 2),
                Text(rig.sub, style: mono()),
              ],
            ),
          ),
          if (selected)
            Container(
              width: 20,
              height: 20,
              decoration: const BoxDecoration(
                color: C.accent,
                shape: BoxShape.circle,
              ),
              alignment: Alignment.center,
              child: const Icon(Icons.check, size: 13, color: C.bg),
            ),
        ],
      ),
    ),
  );
}

/// The "Something else" path. Four numbers off the vehicle's plate, validated
/// against [Rig.validate] — a 400 mm wheelbase or a GVWR below kerb weight
/// would otherwise produce a confident autonomy figure from nonsense.
class _ManualSpecForm extends StatefulWidget {
  const _ManualSpecForm({
    super.key,
    required this.initial,
    required this.onSaved,
  });

  final Rig? initial;
  final void Function(Rig) onSaved;

  @override
  State<_ManualSpecForm> createState() => _ManualSpecFormState();
}

class _ManualSpecFormState extends State<_ManualSpecForm> {
  // Field order is the argument order of [Rig.validate]; the labels are
  // looked up in the same order at build time.
  late final _fields = [
    TextEditingController(text: widget.initial?.wheelbaseMm?.toString() ?? ''),
    TextEditingController(text: widget.initial?.roofMm?.toString() ?? ''),
    TextEditingController(text: widget.initial?.kerbKg?.toString() ?? ''),
    TextEditingController(text: widget.initial?.gvwrKg?.toString() ?? ''),
  ];
  String? _error;

  @override
  void dispose() {
    for (final c in _fields) {
      c.dispose();
    }
    super.dispose();
  }

  int? _at(int i) => int.tryParse(_fields[i].text.trim());

  void _save() {
    final issue = Rig.validate(
      wheelbaseMm: _at(0),
      roofMm: _at(1),
      kerbKg: _at(2),
      gvwrKg: _at(3),
    );
    final l = L.of(context);
    setState(() => _error = issue == null ? null : _issueText(l, issue));
    if (issue != null) return;

    widget.onSaved(
      Rig(
        l.rigManualName,
        l.rigManualSub,
        wheelbaseMm: _at(0),
        roofMm: _at(1),
        kerbKg: _at(2),
        gvwrKg: _at(3),
      ),
    );
    // Saving is otherwise silent — the form just sits there looking the same,
    // which reads as a tap that did nothing.
    showToast(context, l.rigSpecsSaved);
  }

  /// [RigIssue] → the sentence under the field. The domain speaks in codes so
  /// the words can live in the ARB; the thresholds are quoted off the issue.
  static String _issueText(L l, RigIssue issue) {
    final field = switch (issue.field) {
      RigField.wheelbase => l.rigFieldNameWheelbase,
      RigField.roofHeight => l.rigFieldNameRoof,
      RigField.kerbWeight => l.rigFieldNameKerb,
      RigField.gvwr => l.rigFieldNameGvwr,
    };
    // Spec-sheet units, deliberately unconverted — see the comment on
    // [Rig.kerb]: these are quoted off a door plate, never measured.
    final unit = switch (issue.field) {
      RigField.wheelbase || RigField.roofHeight => 'mm',
      _ => 'kg',
    };
    return switch (issue.kind) {
      RigIssueKind.missing => l.rigErrorMissing(field),
      RigIssueKind.outOfRange => l.rigErrorRange(
        field,
        issue.range.$1,
        issue.range.$2,
        unit,
      ),
      RigIssueKind.payloadNotPositive => l.rigErrorPayload,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final labels = [
      l.rigFieldWheelbase,
      l.rigFieldRoof,
      l.rigFieldKerb,
      l.rigFieldGvwr,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, controller) in _fields.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              textField: true,
              label: labels[i],
              child: TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.next,
                style: monoTabular(size: 15),
                cursorColor: C.accent,
                onSubmitted: (_) => _save(),
                decoration: InputDecoration(
                  labelText: labels[i],
                  labelStyle: mono(size: 12, color: C.muted),
                  isDense: true,
                  filled: true,
                  fillColor: C.sunken,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 12,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: C.border),
                  ),
                ),
              ),
            ),
          ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                style: sans(size: 13, color: C.lpg, height: 1.4),
              ),
            ),
          ),
        AccentButton(l.rigUseTheseSpecs, onTap: _save),
      ],
    );
  }
}
