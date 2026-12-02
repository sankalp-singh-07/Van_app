import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:vantera_ui/vantera_ui.dart';

import '../../../analytics/analytics.dart';
import '../../../analytics/events.dart';
import '../../../app/brand.dart';
import '../../../app/data_providers.dart';
import '../../../app/providers.dart';
import '../../../app/toast.dart';
import '../../../diagnostics/reporter.dart';
import '../../../diagnostics/support_bundle.dart';
import '../../../features/paywall/paywall_variant.dart';
import '../../../l10n/app_localizations.dart';
import '../../../surface/share.dart';
import '../../../sync/outbox_worker.dart';
import 'diagnostics_providers.dart';

part 'diagnostics_parts.dart';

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

  /// `setState` is protected and an extension is not a subclass of `State`,
  /// so the mutation lives here while [_export] lives in
  /// `diagnostics_parts.dart`.
  void _setExporting(bool exporting) {
    if (mounted) setState(() => _exporting = exporting);
  }

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    final f = ref.watch(formatsProvider);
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
              Text(
                l.diagnosticsRecentErrors,
                style: mono(size: 11, spacing: 2),
              ),
              const SizedBox(height: 8),
              if (errors.isEmpty)
                Text(
                  l.diagnosticsNoErrors,
                  style: sans(size: 13, color: C.muted),
                )
              // Reports carry no timestamp of their own, so each row shows
              // kind + message with the scrubbed stack expandable and a Copy
              // button: this screen is read while describing the problem to
              // somebody else.
              else
                for (final e in errors) _ErrorRow(error: e),
              const SizedBox(height: 20),
              _Section(
                title: l.diagnosticsBreadcrumbs,
                empty: l.diagnosticsNoBreadcrumbs,
                lines: [
                  for (final c in crumbs)
                    '${DateFormat.yMd(f.locale).format(c.at.toLocal())} '
                        '${DateFormat.Hm(f.locale).format(c.at.toLocal())}  '
                        '${c.message}',
                ],
              ),
              const SizedBox(height: 20),
              // Counts only, never contents. A failing outbox reads on the
              // funnel as people who chose not to buy; this is where support
              // sees it is behind or broken instead.
              Builder(
                builder: (context) {
                  final db = ref.read(maybeAppDbProvider);
                  if (db == null) return const SizedBox.shrink();
                  return FutureBuilder<List<int>>(
                    future: Future.wait([
                      db.pendingCount(),
                      db.terminalFailureCount(),
                    ]),
                    builder: (context, snap) {
                      final counts = snap.data;
                      if (counts == null) return const SizedBox.shrink();
                      return _Section(
                        title: l.diagnosticsOutbox,
                        empty: '',
                        lines: [l.diagnosticsOutboxLine(counts[0], counts[1])],
                      );
                    },
                  );
                },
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

  static String _short(L l, Duration d) =>
      d.inDays > 0 ? l.durationDays(d.inDays) : l.durationHours(d.inHours);
}

/// One error row: kind + message visible, scrubbed stack expandable, and a
/// Copy button for the support conversation.
class _ErrorRow extends StatelessWidget {
  const _ErrorRow({required this.error});

  final CrashReport error;

  @override
  Widget build(BuildContext context) {
    final l = L.of(context);
    // 'FATAL'/'error' stay English on purpose: they are log severities quoted
    // into support conversations, the same words the bundle itself carries.
    final headline =
        '${error.fatal ? 'FATAL' : 'error'} · ${error.kind} · ${error.message}';
    final stack = error.stack;
    if (stack == null || stack.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(headline, style: mono(size: 11, color: C.muted)),
      );
    }
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      dense: true,
      title: Text(headline, style: mono(size: 11, color: C.muted)),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Text(stack, style: mono(size: 11, color: C.dim)),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final direction = Directionality.of(context);
              await Clipboard.setData(ClipboardData(text: '$headline\n$stack'));
              showToastVia(messenger, l.diagnosticsCopied, direction);
            },
            child: Text(l.diagnosticsCopy),
          ),
        ),
      ],
    );
  }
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
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: lines.length,
          itemBuilder: (context, i) => Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(lines[i], style: mono(size: 11, color: C.muted)),
          ),
        ),
    ],
  );
}
