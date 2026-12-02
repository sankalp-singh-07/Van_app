// The download sheet's cancel confirmation, split out of `download_sheet.dart`
// purely for size.
//
// A `part`, not a separate library: the dialog is private to this sheet.
part of 'download_sheet.dart';

/// System back while running asks first: it used to cancel a 400 MB download
/// with the same gesture that means "done reading" elsewhere.
///
/// True when the user confirmed the cancel. Asked here rather than in the
/// state class so the build method keeps the pop-scoping decision while this
/// owns the dialog.
Future<bool> confirmDownloadCancel(BuildContext context) async {
  final l = L.of(context);
  final stop = await showDialog<bool>(
    context: context,
    builder: (context) => Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: AlertDialog(
          backgroundColor: C.panel,
          title: Text(l.downloadCancel, style: sans(size: 16)),
          content: Text(
            l.downloadCancelConfirm,
            style: sans(size: 14, color: C.muted, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: Text(l.keep, style: sans(size: 14, color: C.muted)),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(
                l.downloadCancel,
                style: sans(size: 14, color: C.accent),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return stop == true;
}
