import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:vantera_domain/vantera_domain.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/data_providers.dart';
import '../../../app/toast.dart';
import '../../../data/service_tables.dart';
import '../../../l10n/app_localizations.dart';
import '../photo.dart';

part 'report_sheet_parts.dart';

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

Future<void> showReportSheet(
  BuildContext context,
  ServicePoint point,
) => showModalBottomSheet<void>(
  context: context,
  // A bottom sheet is full-bleed by definition, and `Readable` no longer sits
  // above the navigator to catch it — see the note on `_route`. Without this
  // the sheet spans a whole iPad.
  constraints: const BoxConstraints(maxWidth: kMaxContentWidth),
  backgroundColor: C.panel,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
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

  /// An attach is in flight. The buttons below stay live while it runs, so
  /// without this a second tap opens a second picker over the first.
  bool _photoBusy = false;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
          child: _ReportForm(
            verdict: _verdict,
            note: _note,
            photoPath: _photoPath,
            busy: _busy,
            photoBusy: _photoBusy,
            onVerdict: (v) => setState(() => _verdict = v),
            onAddPhoto: (s) => unawaited(_addPhoto(s)),
            onRemovePhoto: _removePhoto,
            onSubmit: _submit,
          ),
        ),
      ),
    );
  }

  Future<void> _addPhoto(ImageSource source) async {
    if (_photoBusy || _busy) return;
    setState(() => _photoBusy = true);
    try {
      final path = await attachPhoto(
        servicePointId: widget.point.id,
        source: source,
      );
      if (mounted) setState(() => _photoPath = path);
    } on PhotoRejected catch (e) {
      // A photo we could not make safe is refused, and the user is told why
      // rather than being left with a silently missing attachment.
      if (mounted) {
        showToast(context, L.of(context).reportSheetPhotoRejected(e.reason));
      }
    } on PlatformException catch (e) {
      // A permission denial is the one failure the user can fix, and only
      // outside the app — name it and hand them the switch, rather than the
      // generic "couldn't attach" toast. image_picker's denial codes all end
      // in `_access_denied` (camera_access_denied, photo_access_denied).
      if (!mounted) return;
      if (e.code.endsWith('_access_denied')) {
        await offerPhotoSettings(context);
      } else {
        showToast(context, L.of(context).reportSheetPhotoFailed);
      }
    } on Object {
      // Everything else — an IO failure writing the file — used to escape
      // into the zone, so the tap simply did nothing.
      if (mounted) showToast(context, L.of(context).reportSheetPhotoFailed);
    } finally {
      if (mounted) setState(() => _photoBusy = false);
    }
  }

  Future<void> _removePhoto() async {
    await discardPhoto(_photoPath);
    if (mounted) setState(() => _photoPath = null);
  }

  Future<void> _submit() async {
    final verdict = _verdict;
    // An attach in flight means `_photoPath` may still change underneath the
    // write; the buttons above already hide, this is the belt and braces.
    if (verdict == null || _busy || _photoBusy) return;
    // Snapshot at entry: the remove-attachment tap is disabled while busy,
    // but the path must still be the one the user saw when they tapped
    // Submit, not whatever lands before the write completes.
    final photoPath = _photoPath;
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
            photoPath: photoPath,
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
  // [Pressable], not a bare `GestureDetector`: Submit is the one control this
  // sheet exists for, and a detector has no focus node, no keyboard
  // activation and no ring.
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    enabled: enabled,
    focusRadius: 10,
    child: Container(
      // Infinity, because the column stretches its children and [Pressable]
      // hands the child loose constraints — without this the button shrinks
      // to the width of its label.
      width: double.infinity,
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
  );
}

class _Secondary extends StatelessWidget {
  const _Secondary({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  // [Pressable], as [_Primary]. The 44 dp box keeps its paint; the target
  // around it grows to the 48 dp floor.
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    focusRadius: 10,
    child: Container(
      width: double.infinity,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: C.sunken,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: C.border),
      ),
      child: Text(label, style: sans(size: 14)),
    ),
  );
}
