import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/toast.dart';
import '../../../data/service_tables.dart';
import '../../../l10n/app_localizations.dart';
import '../photo.dart';

/// Structured reports, not a free-text box.
///
/// The four verdicts are the four things that actually go wrong with a stop,
/// and asking for one of them rather than for prose is what makes the answers
/// aggregable. The note is optional, and it is scrubbed of contact details and
/// coordinates on the way in — see `scrubNote`.
String verdictLabel(L l, String verdict) => switch (verdict) {
  'working' => l.verdictWorking,
  'blocked' => l.verdictBlocked,
  'closed' => l.verdictClosed,
  'priceChanged' => l.verdictPriceChanged,
  'barrierWrong' => l.verdictBarrierWrong,
  'moved' => l.verdictMoved,
  'broken' => l.verdictBroken,
  // A verdict this build does not know — synced from a newer one — reads as
  // a generic change rather than as a raw enum id like "surfaceRepaved".
  _ => l.verdictOther,
};

const _reportable = [
  ReportVerdict.blocked,
  ReportVerdict.closed,
  ReportVerdict.priceChanged,
  ReportVerdict.barrierWrong,
];

Future<void> showReportSheet(BuildContext context, ServicePoint point) =>
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.panel,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: _ReportSheet(point: point),
      ),
    );

class _ReportSheet extends ConsumerStatefulWidget {
  const _ReportSheet({required this.point});

  final ServicePoint point;

  @override
  ConsumerState<_ReportSheet> createState() => _ReportSheetState();
}

class _ReportSheetState extends ConsumerState<_ReportSheet> {
  ReportVerdict? _verdict;
  final _note = TextEditingController();
  String? _photoPath;
  bool _busy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);

    // Scrollable, and capped below the full height. With the keyboard up or
    // at accessibility text sizes the fixed column pushed Submit off the
    // bottom of the screen with no way to reach it — the same failure the log
    // sheet documents and guards against.
    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.9,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.reportSheetTitle,
                style: sans(size: 18, weight: FontWeight.w600),
              ),
              const SizedBox(height: 12),
              for (final v in _reportable)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Panel(
                    selected: _verdict == v,
                    // A radio group, and announced as one — without this the four
                    // options read as four unrelated buttons.
                    inMutuallyExclusiveGroup: true,
                    onTap: () => setState(() => _verdict = v),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    child: Text(
                      _capitalise(verdictLabel(l, v.name)),
                      style: sans(size: 14),
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              TextField(
                controller: _note,
                maxLines: 3,
                maxLength: 280,
                textCapitalization: TextCapitalization.sentences,
                textInputAction: TextInputAction.done,
                style: sans(size: 14),
                decoration: InputDecoration(
                  hintText: l.reportSheetNoteHint,
                  hintStyle: sans(size: 14, color: C.dim),
                  filled: true,
                  fillColor: C.sunken,
                  counterStyle: sans(size: 11, color: C.dim),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: C.border),
                  ),
                ),
              ),
              // Consent before the picker opens, not after. The copy says exactly
              // what happens to the file, and what happens is: it stays here. The
              // ARB string must stay in sync with the usage descriptions in
              // ios/Runner/Info.plist — see `photoConsent`'s description there.
              Text(
                l.photoConsent,
                style: sans(size: 11, color: C.dim, height: 1.4),
              ),
              const SizedBox(height: 8),
              _Secondary(
                label: _photoPath == null
                    ? l.reportSheetAddPhoto
                    : l.reportSheetPhotoAttached,
                onTap: _photoPath == null ? _addPhoto : _removePhoto,
              ),
              const SizedBox(height: 16),
              _Primary(
                label: l.reportSheetSubmit,
                enabled: _verdict != null && !_busy,
                onTap: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _addPhoto() async {
    try {
      final path = await attachPhoto(servicePointId: widget.point.id);
      if (mounted) setState(() => _photoPath = path);
    } on PhotoRejected catch (e) {
      // A photo we could not make safe is refused, and the user is told why
      // rather than being left with a silently missing attachment.
      if (mounted) {
        showToast(context, L.of(context).reportSheetPhotoRejected(e.reason));
      }
    } on Object {
      // Everything else — a permission denial's PlatformException, an IO
      // failure writing the file — used to escape into the zone, so the tap
      // simply did nothing.
      if (mounted) showToast(context, L.of(context).reportSheetPhotoFailed);
    }
  }

  Future<void> _removePhoto() async {
    await discardPhoto(_photoPath);
    if (mounted) setState(() => _photoPath = null);
  }

  Future<void> _submit() async {
    final verdict = _verdict;
    if (verdict == null || _busy) return;
    setState(() => _busy = true);

    // Captured before the pop: the sheet's context dies with it, and the
    // result toast still has to be able to speak — see `showToastVia`.
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);

    try {
      final accepted = await ref
          .read(contributionRepoProvider)
          .report(
            servicePointId: widget.point.id,
            verdict: verdict,
            note: _note.text,
            photoPath: _photoPath,
          );

      if (!mounted) return;
      Navigator.of(context).pop();
      showToastVia(
        messenger,
        accepted ? l.reportSheetThanks : l.reportSheetRateLimited,
        direction,
      );
    } on Object {
      // The sheet stays open on a failed write: the verdict, note and photo
      // are still in hand, and popping would throw them away with no
      // explanation. A throw here also used to leave `_busy` true forever.
      if (mounted) showToast(context, l.reportSheetFailed);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }
}

String _capitalise(String s) =>
    s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

class _Primary extends StatelessWidget {
  const _Primary({
    required this.label,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    enabled: enabled,
    child: GestureDetector(
      onTap: enabled ? onTap : null,
      child: Container(
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled ? C.accent : C.sunken,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: enabled ? C.accent : C.border),
        ),
        child: Text(
          label,
          style: sans(
            size: 14,
            weight: FontWeight.w600,
            color: enabled ? C.bg : C.dim,
          ),
        ),
      ),
    ),
  );
}

class _Secondary extends StatelessWidget {
  const _Secondary({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: Container(
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: C.sunken,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: C.border),
        ),
        child: Text(label, style: sans(size: 14)),
      ),
    ),
  );
}
// x
