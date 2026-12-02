// The "send a report" path, split out of `recovery.dart` purely for size:
// `tool/check_sizes.dart` caps a class at 150 lines and `_RecoveryScreenState`
// was over it.
//
// A `part`, not a separate library, because `_share` is private to the
// recovery screen and nothing here is reusable.
part of 'recovery.dart';

/// The "send a report" path: a hand-built support bundle for a start that
/// never got far enough to open a database.
extension _RecoveryShare on _RecoveryScreenState {
  Future<void> _share() async {
    // Captured before the awaits: the share sheet may return after this
    // screen is gone, and the messenger is not (see showToastVia).
    final messenger = ScaffoldMessenger.of(context);
    final direction = Directionality.of(context);
    final sendFailed = L.of(context).recoverySendFailed;
    final shareOriginRect = shareOrigin(context);
    _setWorking(true);
    try {
      // The support bundle proper needs an open database, which is the one
      // thing there isn't. This is the same shape by hand.
      //
      // Flavor, app version and backend presence go in even with no database:
      // a cold start owes support a thin report, never a second crash, so
      // each lookup is guarded on its own.
      var version = 'unknown';
      try {
        final info = await PackageInfo.fromPlatform();
        version = '${info.version}+${info.buildNumber}';
      } catch (_) {}
      final report = StringBuffer()
        ..writeln('$appName — could not start')
        ..writeln(
          'platform: ${Platform.operatingSystem} '
          '${Platform.operatingSystemVersion}',
        )
        ..writeln('flavor: ${appFlavor.name}')
        ..writeln('app version: $version')
        ..writeln(
          'api backend: ${ApiClient.configuredBaseUrl.isNotEmpty ? 'configured' : 'missing'}',
        )
        ..writeln()
        ..writeln(scrub(widget.error.toString()))
        ..writeln()
        ..writeln('## Breadcrumbs');
      for (final crumb in Reporter.instance.breadcrumbs) {
        report.writeln(
          '  ${crumb.at.toUtc().toIso8601String()}  '
          '${crumb.message}',
        );
      }
      await SharePlus.instance.share(
        ShareParams(
          text: scrub(report.toString()),
          sharePositionOrigin: shareOriginRect,
        ),
      );
    } on Object {
      // The share sheet itself failed, and this screen is already the failure
      // path — a toast is the only thing left to say.
      showToastVia(messenger, sendFailed, direction);
    } finally {
      _setWorking(false);
    }
  }
}
