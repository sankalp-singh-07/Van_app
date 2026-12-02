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
  Widget build(BuildContext context) => Semantics(
    button: true,
    inMutuallyExclusiveGroup: true,
    selected: selected,
    // Position is spoken because the list is long and filtered: "3 of 7" is
    // how a screen-reader user knows the search narrowed anything.
    label: L.of(context).rigRowSemantic(rig.name, rig.sub, position, total),
    excludeSemantics: true,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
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
                  Text(
                    rig.name,
                    style: sans(size: 16, weight: FontWeight.w500),
                  ),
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
    ),
  );
}

/// The "Something else" path. Four numbers off the vehicle's plate, validated
/// against [Rig.validate] — a 400 mm wheelbase or a GVWR below kerb weight
/// would otherwise produce a confident autonomy figure from nonsense.
class _ManualSpecForm extends StatefulWidget {
  const _ManualSpecForm({required this.initial, required this.onSaved});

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
// x
