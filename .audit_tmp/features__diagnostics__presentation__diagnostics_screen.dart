import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../app/brand.dart';
import '../../../app/data_providers.dart';
import '../../../app/toast.dart';
import '../../../diagnostics/reporter.dart';
import '../../../diagnostics/support_bundle.dart';
import '../../../l10n/app_localizations.dart';
import 'diagnostics_providers.dart';

/// P27 · the diagnostics screen, and the one-tap support bundle.
///
/// Reachable from Build → Diagnostics. Deliberately plain: this screen is read
/// by a person who is already having a bad time, usually while describing it to
/// somebody else, and every design flourish here is a thing between them and
/// the fact they came for.
class DiagnosticsScreen extends ConsumerStatefulWidget {
  const DiagnosticsScreen({super.key});

  @override
  ConsumerState<DiagnosticsScreen> createState() => _DiagnosticsScreenState();
}

class _DiagnosticsScreenState extends ConsumerState<DiagnosticsScreen> {
  bool _exporting = false;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final skew = ref.watch(clockSkewProvider);
    final crumbs = Reporter.instance.breadcrumbs.reversed.toList();
    // `CrashSink.reports` rather than an `is InMemoryCrashSink` test: prod's
    // `PostingCrashSink` failed that test, so this section permanently said
    // "no errors" in exactly the builds this screen exists for.
    final errors = Reporter.instance.sink.reports.reversed.toList();

    return Scaffold(
      backgroundColor: C.bg,
      appBar: AppBar(
        backgroundColor: C.bg,
        title: Text(l.diagnosticsTitle, style: sans(size: 17)),
      ),
      body: SafeArea(
        // The reporter is a plain global with nothing listenable, so errors
        // arriving while the screen is open do not appear on their own;
        // pull-to-refresh re-reads it, which is all the liveness a diagnostic
        // readout needs.
        child: RefreshIndicator(
          color: C.accent,
          backgroundColor: C.panel,
          onRefresh: () async => setState(() {}),
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              if (skew != null) ...[
                InlineErrorCard(
                  what: l.clockSkewWhat,
                  known: l.clockSkewKnown(_short(l, skew)),
                ),
                const SizedBox(height: 16),
              ],
              _Section(
                title: l.diagnosticsRecentErrors,
                empty: l.diagnosticsNoErrors,
                lines: [
                  // 'FATAL'/'error' stay English on purpose: they are log
                  // severities quoted into support conversations, the same
                  // words the bundle itself carries.
                  for (final e in errors)
                    '${e.fatal ? 'FATAL' : 'error'} · ${e.kind} · ${e.message}',
                ],
              ),
              const SizedBox(height: 20),
              _Section(
                title: l.diagnosticsBreadcrumbs,
                empty: l.diagnosticsNoBreadcrumbs,
                lines: [
                  for (final c in crumbs)
                    '${c.at.toIso8601String().substring(11, 19)}  ${c.message}',
                ],
              ),
              const SizedBox(height: 24),
              AccentButton(
                l.diagnosticsExport,
                semanticHint: l.diagnosticsExportHint,
                enabled: !_exporting,
                onTap: () => unawaited(_export()),
              ),
              const SizedBox(height: 8),
              Text(
                l.diagnosticsBundleNote,
                style: sans(size: 12, color: C.dim, height: 1.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _export() async {
    final l = L.of(context);
    final db = ref.read(maybeAppDbProvider);
    // The DB-unavailable case is the one a support bundle is *for*, so the
    // button must say why it cannot help rather than silently doing nothing.
    if (db == null) {
      showToast(context, l.diagnosticsExportNoDb);
      return;
    }
    setState(() => _exporting = true);
    try {
      final text = await buildSupportBundle(db: db);
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(text: text, subject: '$appName support bundle'),
      );
    } on Object {
      if (mounted) showToast(context, l.diagnosticsExportFailed);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  static String _short(L l, Duration d) =>
      d.inDays > 0 ? l.durationDays(d.inDays) : l.durationHours(d.inHours);
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.empty,
    required this.lines,
  });

  final String title;
  final String empty;
  final List<String> lines;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(title, style: mono(size: 11, spacing: 2)),
      const SizedBox(height: 8),
      if (lines.isEmpty)
        Text(empty, style: sans(size: 13, color: C.muted))
      else
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(line, style: mono(size: 11, color: C.muted)),
          ),
    ],
  );
}
// x
