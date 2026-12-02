/// P27 · the one-tap support bundle.
///
/// What a support conversation actually needs, and nothing else. Every string
/// in it goes through [scrub] on the way out — a bundle is a file the user is
/// about to email to a stranger, and the fact that they chose to send it does
/// not make it acceptable for us to have put their parking history in it.
///
/// Plain text rather than JSON or a zip: the person reading it is a human, the
/// person sending it is on a metered connection in a field, and a format they
/// can read before they send it is the only one that respects both.
library;

import 'dart:io';

import '../app/brand.dart';
import '../data/app_db.dart';
import '../flavor.dart';
import 'reporter.dart';

/// Build the bundle. Pure string assembly — the caller decides what to do with
/// it, which is what makes this testable without a share sheet.
Future<String> buildSupportBundle({
  required AppDb db,
  Reporter? reporter,
  DateTime? now,
}) async {
  final r = reporter ?? Reporter.instance;
  final at = now ?? DateTime.now();
  final b = StringBuffer()
    // `appName`, not a literal — the brand has exactly one definition.
    ..writeln('$appName support bundle')
    ..writeln('generated: ${at.toUtc().toIso8601String()}')
    ..writeln('flavor: ${appFlavor.name}')
    ..writeln(
      'platform: ${Platform.operatingSystem} '
      '${Platform.operatingSystemVersion}',
    )
    ..writeln('dart: ${Platform.version}')
    ..writeln();

  b.writeln('## Database');
  for (final line in await _databaseFacts(db)) {
    b.writeln('  $line');
  }
  b.writeln();

  b.writeln('## Breadcrumbs (${r.breadcrumbs.length})');
  for (final crumb in r.breadcrumbs) {
    b.writeln('  ${crumb.at.toUtc().toIso8601String()}  ${crumb.message}');
  }
  b.writeln();

  // `CrashSink.reports` rather than a type test: the old `is
  // InMemoryCrashSink` check failed against prod's `PostingCrashSink` — whose
  // local buffer holds exactly these reports — so the bundle said "no errors
  // collected" on precisely the builds users send bundles from.
  final reports = r.sink.reports;
  b.writeln('## Recent errors (${reports.length})');
  for (final report in reports) {
    b
      ..writeln('  ${report.fatal ? 'FATAL' : 'error'} ${report.kind}')
      ..writeln('    ${report.message}');
  }

  // Belt and braces. Everything written above was scrubbed at the point it was
  // recorded; scrubbing the whole document again costs nothing and means a
  // future contributor who adds a line here cannot leak through it.
  return scrub(b.toString());
}

/// Counts and versions, never contents. "How many log rows" is a support fact;
/// "what is in them" is the user's night-by-night location history.
Future<List<String>> _databaseFacts(AppDb db) async {
  Future<int> count(String table) async {
    final row = await db
        .customSelect('SELECT count(*) AS n FROM $table')
        .getSingle();
    return row.read<int>('n');
  }

  try {
    final version = await db
        .customSelect('PRAGMA user_version')
        .getSingle()
        .then((r) => r.data.values.first);

    return [
      'schema version: $version',
      'log entries: ${await count('log_entries')}',
      'outbox: ${await count('outbox')}',
      'service points: ${await count('service_points')}',
    ];
  } catch (e) {
    // A bundle from a device whose database will not open is the *most*
    // valuable kind, so this must never be the thing that stops it being
    // produced.
    return ['unreadable: ${scrub(e.toString())}'];
  }
}
// x
