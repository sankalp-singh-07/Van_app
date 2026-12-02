// The support-bundle export, split out of `diagnostics_screen.dart` purely for
// size: `tool/check_sizes.dart` caps a class at 150 lines and
// `_DiagnosticsScreenState` was over it.
//
// A `part`, not a separate library, because `_export` is private to the
// diagnostics screen and nothing here is reusable.
part of 'diagnostics_screen.dart';

/// The one-tap support bundle: build it to a temp file and share it.
extension _DiagnosticsExport on _DiagnosticsScreenState {
  Future<void> _export() async {
    // Captured before the awaits: the context is gone by the time the share
    // sheet returns, and the messenger is not (see showToastVia).
    final l = L.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);
    final variant = ref.read(paywallVariantProvider).name;
    final db = ref.read(maybeAppDbProvider);
    // The DB-unavailable case is the one a support bundle is *for*, so the
    // button must say why it cannot help rather than silently doing nothing.
    if (db == null) {
      showToastVia(messenger, l.diagnosticsExportNoDb, direction);
      return;
    }
    _setExporting(true);
    try {
      final text = await buildSupportBundle(db: db, paywallVariant: variant);
      // **A file, not a wall of text** — the same repair `AccountCard._export`
      // made: share_plus ignores `fileNameOverrides` without `files`, so the
      // bundle went out as one enormous string that most share targets
      // truncated. Written to temp: a handoff to another app, not app state.
      final dir = await getTemporaryDirectory();
      final t = DateTime.now();
      final stamp =
          '${t.toIso8601String().split('T').first}-'
          '${t.hour.toString().padLeft(2, '0')}'
          '${t.minute.toString().padLeft(2, '0')}'
          '${t.second.toString().padLeft(2, '0')}';
      final file = File(
        '${dir.path}${Platform.pathSeparator}vantera-support-$stamp.txt',
      );
      await file.writeAsString(text);

      if (!mounted) return;
      final result = await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/plain')],
          subject: '$appName support bundle',
          sharePositionOrigin: shareOrigin(context),
        ),
      );
      if (result.status == ShareResultStatus.success) {
        Analytics.instance.track(Event.supportBundleShared);
      }
    } on Object {
      showToastVia(messenger, l.diagnosticsExportFailed, direction);
    } finally {
      _setExporting(false);
    }
  }
}
