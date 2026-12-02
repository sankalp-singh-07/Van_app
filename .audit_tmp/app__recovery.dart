/// What the user sees when the database will not open.
///
/// This screen exists because the alternative is a white screen on every
/// launch, forever, with no path out but reinstalling — and reinstalling is
/// exactly the action that destroys the data the user is trying to save.
///
/// `openAppDb` already recovers from the common case, a key the keystore no
/// longer holds after a device restore. What is left is the genuinely broken
/// database: a migration that failed part-way, a corrupt page, a disk that
/// filled during `createAll`. For those the app cannot start, but it can still
/// do two useful things — say what happened in words a support conversation can
/// use, and offer the one repair that works.
///
/// The order of the two buttons is the point. "Send a report" is first and
/// "Start over" is second, because the second is destructive and the first is
/// what makes the second unnecessary next time.
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../diagnostics/reporter.dart';
import '../l10n/app_localizations.dart';
import 'brand.dart';

class RecoveryApp extends StatelessWidget {
  const RecoveryApp({required this.error, super.key});

  final Object error;

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: appName,
    debugShowCheckedModeBanner: false,
    // Without these, `L.of(context)` below is a null-check throw on the very
    // first build — a crash on the screen whose whole job is surviving one.
    localizationsDelegates: L.localizationsDelegates,
    supportedLocales: L.supportedLocales,
    theme: ThemeData(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: C.bg,
      colorScheme: const ColorScheme.dark(primary: C.accent, surface: C.panel),
    ),
    home: _RecoveryScreen(error: error),
  );
}

class _RecoveryScreen extends StatefulWidget {
  const _RecoveryScreen({required this.error});

  final Object error;

  @override
  State<_RecoveryScreen> createState() => _RecoveryScreenState();
}

class _RecoveryScreenState extends State<_RecoveryScreen> {
  bool _confirming = false;
  bool _working = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    return Scaffold(
      backgroundColor: C.bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(l.recoveryEyebrow, style: mono(size: 11, spacing: 3)),
                const SizedBox(height: 12),
                Text(
                  l.recoveryTitle(appName),
                  style: sans(size: 26, weight: FontWeight.w600, height: 1.2),
                ),
                const SizedBox(height: 14),
                Text(
                  l.recoveryBody,
                  style: sans(size: 15, color: C.muted, height: 1.5),
                ),
                const SizedBox(height: 22),
                // The scrubbed exception, verbatim. A user who can read it can
                // tell a support conversation what happened without a round
                // trip, and everyone else can ignore it.
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: C.sunken,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: C.border),
                  ),
                  child: Text(
                    scrub(widget.error.toString()),
                    style: mono(size: 11, height: 1.5),
                  ),
                ),
                const SizedBox(height: 24),
                AccentButton(l.recoverySend, enabled: !_working, onTap: _share),
                const SizedBox(height: 8),
                _StartOver(
                  confirming: _confirming,
                  working: _working,
                  onAsk: () => setState(() => _confirming = true),
                  onCancel: () => setState(() => _confirming = false),
                  onConfirm: _reset,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _share() async {
    setState(() => _working = true);
    try {
      // The support bundle proper needs an open database, which is the one
      // thing there isn't. This is the same shape by hand.
      final report = StringBuffer()
        ..writeln('$appName — could not open the database')
        ..writeln(
          'platform: ${Platform.operatingSystem} '
          '${Platform.operatingSystemVersion}',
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
        ShareParams(text: scrub(report.toString())),
      );
    } on Object {
      // Nothing useful to say, and this screen is already the failure path.
    } finally {
      if (mounted) setState(() => _working = false);
    }
  }

  /// The nuclear option, and the only repair that works on a database that
  /// cannot be opened at all.
  ///
  /// Deletes the file rather than the rows, because deleting rows requires
  /// opening it. The key is left alone: it protects a file that no longer
  /// exists, and `openAppDb` mints a fresh database against it on the next
  /// launch.
  Future<void> _reset() async {
    setState(() => _working = true);
    try {
      final dir = await getApplicationDocumentsDirectory();
      for (final suffix in ['', '-wal', '-shm']) {
        final f = File(
          '${dir.path}${Platform.pathSeparator}vantera.sqlite$suffix',
        );
        if (f.existsSync()) await f.delete();
      }
      final photos = Directory('${dir.path}${Platform.pathSeparator}photos');
      if (photos.existsSync()) await photos.delete(recursive: true);
    } on Object catch (e, s) {
      Reporter.instance.report(e, stack: s);
    }

    if (!mounted) return;
    setState(() => _working = false);
    // Deliberately not `exit(0)` — both stores treat a self-terminating app as
    // a crash, and iOS rejects for it. Telling the user to reopen is the
    // honest instruction.
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: C.panel,
        title: Text(
          L.of(context).recoveryDoneTitle,
          style: sans(size: 18, weight: FontWeight.w600),
        ),
        content: Text(
          L.of(context).recoveryDoneBody(appName),
          style: sans(size: 15, color: C.muted, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(L.of(context).ok, style: sans(color: C.accent)),
          ),
        ],
      ),
    );
  }
}

/// The destructive path, as its own widget.
///
/// Separate because it is a two-step confirmation with three states, and
/// because a screen whose whole job is "something went wrong" should not have
/// its layout obscured by the branch that deletes everything.
class _StartOver extends StatelessWidget {
  const _StartOver({
    required this.confirming,
    required this.working,
    required this.onAsk,
    required this.onCancel,
    required this.onConfirm,
  });

  final bool confirming;
  final bool working;
  final VoidCallback onAsk;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    if (!confirming) {
      return QuietButton(l.recoveryStartOver, onTap: onAsk);
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l.recoveryStartOverWarning,
          textAlign: TextAlign.center,
          style: sans(size: 13, color: C.muted, height: 1.5),
        ),
        const SizedBox(height: 10),
        QuietButton(
          working ? l.recoveryDeleting : l.recoveryConfirmDelete,
          onTap: working ? () {} : onConfirm,
        ),
        QuietButton(l.cancel, onTap: onCancel),
      ],
    );
  }
}
// x
