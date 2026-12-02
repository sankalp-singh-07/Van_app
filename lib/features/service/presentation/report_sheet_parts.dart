// The report sheet's form and denial dialog, split out of `report_sheet.dart`
// for size. A `part` rather than a library because both are private to it.
part of 'report_sheet.dart';

/// The verdict radio group, note, photo attach and submit, as one column.
///
/// Stateless: every mutation stays a `setState` call in [_ReportSheetState],
/// handed in as callbacks, so this never touches protected State members.
class _ReportForm extends StatelessWidget {
  const _ReportForm({
    required this.verdict,
    required this.note,
    required this.photoPath,
    required this.busy,
    required this.photoBusy,
    required this.onVerdict,
    required this.onAddPhoto,
    required this.onRemovePhoto,
    required this.onSubmit,
  });

  final ReportVerdict? verdict;
  final TextEditingController note;
  final String? photoPath;
  final bool busy;
  final bool photoBusy;
  final ValueChanged<ReportVerdict> onVerdict;
  final ValueChanged<ImageSource> onAddPhoto;
  final VoidCallback onRemovePhoto;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Column(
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
              selected: verdict == v,
              // A radio group, and announced as one — without this the four
              // options read as four unrelated buttons.
              inMutuallyExclusiveGroup: true,
              onTap: () => onVerdict(v),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Text(
                _capitalise(verdictLabel(l, v.name)),
                style: sans(size: 14),
              ),
            ),
          ),
        const SizedBox(height: 8),
        TextField(
          controller: note,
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
        Text(l.photoConsent, style: sans(size: 11, color: C.dim, height: 1.4)),
        const SizedBox(height: 8),
        // Camera or library, offered rather than assumed: a photo of the
        // barrier is often already on the phone, and launching the
        // camera for it was both slower and one more permission ask.
        // Attach controls go inert while the submit is in flight: the write
        // snapshotted its photo path at entry, and removing the attachment
        // underneath it would orphan the file the report points at.
        if (photoBusy)
          const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: CircularProgressIndicator(color: C.accent),
            ),
          )
        else if (photoPath == null)
          Row(
            children: [
              Expanded(
                child: _Secondary(
                  label: l.reportSheetTakePhoto,
                  onTap: busy
                      ? () {}
                      : () => onAddPhoto(ImageSource.camera),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Secondary(
                  label: l.reportSheetChoosePhoto,
                  onTap: busy
                      ? () {}
                      : () => onAddPhoto(ImageSource.gallery),
                ),
              ),
            ],
          )
        else
          _Secondary(
            label: l.reportSheetPhotoAttached,
            onTap: busy ? () {} : onRemovePhoto,
          ),
        const SizedBox(height: 16),
        _Primary(
          label: l.reportSheetSubmit,
          enabled: verdict != null && !busy && !photoBusy,
          onTap: onSubmit,
        ),
      ],
    );
  }
}

/// The camera/library denial dialog.
///
/// `Geolocator.openAppSettings` rather than url_launcher: `app-settings:`
/// is iOS-only and arbitrary Android intents are unreachable through it,
/// while geolocator is already a dependency that opens this app's settings
/// page on both platforms.
Future<void> offerPhotoSettings(BuildContext context) async {
  final l = L.of(context);
  final open = await showDialog<bool>(
    context: context,
    builder: (context) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: AlertDialog(
          backgroundColor: C.panel,
          title: Text(l.photoDeniedTitle, style: sans(size: 17)),
          content: Text(
            l.photoDeniedBody,
            style: sans(size: 14, color: C.muted, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancel, style: sans(size: 14)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                l.locationOpenDeviceSettings,
                style: sans(size: 14, color: C.accent),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  if (open == true) await Geolocator.openAppSettings();
}
