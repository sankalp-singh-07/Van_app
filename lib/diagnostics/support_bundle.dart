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
import '../features/map/bundle_source.dart' show bundleBaseUrl;
import '../features/map/map_style.dart' show tileUrl;
import '../flavor.dart';
import '../sync/api_client.dart' show ApiClient;
import 'reporter.dart';

/// Build the bundle. Pure string assembly — the caller decides what to do with
/// it, which is what makes this testable without a share sheet.
///
/// [paywallVariant] is the variant name, read by the caller from its provider:
/// this file stays a pure function of the database rather than of Riverpod.
Future<String> buildSupportBundle({
  required AppDb db,
  Reporter? reporter,
  DateTime? now,
  String? paywallVariant,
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
    ..writeln('paywall variant: ${paywallVariant ?? 'unknown'}')
    // Presence, never contents: a LAN address on dev is still a fact about
    // the user's network, and support only needs to know which half is empty.
    ..writeln(
      'api backend: ${ApiClient.configuredBaseUrl.isNotEmpty ? 'configured' : 'missing'}',
    )
    ..writeln('tile source: ${tileUrl.isEmpty ? 'missing' : 'present'}')
    ..writeln('point source: ${bundleBaseUrl.isEmpty ? 'missing' : 'present'}')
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
  Future<int> count(String table, {String where = ''}) async {
    const allowed = {
      'log_entries',
      'outbox',
      'service_points',
      'identities',
      'entitlements',
      'van_profiles',
    };
    if (!allowed.contains(table)) throw ArgumentError('unknown table $table');
    final row = await db
        .customSelect('SELECT count(*) AS n FROM $table $where')
        .getSingle();
    return row.read<int>('n');
  }

  /// One guarded section: a bundle from a half-migrated database must still
  /// produce, so each section below degrades to 'unreadable' on its own
  /// rather than taking the whole bundle with it.
  Future<List<String>> guard(
    String section,
    Future<List<String>> Function() run,
  ) async {
    try {
      return await run();
    } catch (e) {
      return ['$section: unreadable (${scrub(e.toString())})'];
    }
  }

  try {
    final version = await db
        .customSelect('PRAGMA user_version')
        .getSingle()
        .then((r) => r.data.values.first);

    // `failure_reason` non-null means terminal: the drain has given up and
    // the passive indicator is showing. Pending vs terminal tells support
    // whether sync is behind or broken.
    final facts = [
      'schema version: $version',
      'log entries: ${await count('log_entries')}',
      'outbox: ${await count('outbox')}',
      'outbox pending: ${await count('outbox', where: 'WHERE failure_reason IS NULL')}',
      'outbox terminal: ${await count('outbox', where: 'WHERE failure_reason IS NOT NULL')}',
      'service points: ${await count('service_points')}',
    ];
    facts.addAll(
      await guard('entitlements', () async {
        final rows = await db
            .customSelect('SELECT state, checked_at FROM entitlements LIMIT 1')
            .get();
        if (rows.isEmpty) return ['entitlements: none'];
        final r = rows.single;
        return [
          'entitlements state: ${r.read<String>('state')}',
          'entitlements checked: ${r.data['checked_at'] != null}',
        ];
      }),
    );
    facts.addAll(
      await guard('identities', () async {
        final rows = await db
            .customSelect(
              'SELECT account_id, pull_cursor FROM identities LIMIT 1',
            )
            .get();
        if (rows.isEmpty) return ['identities: none'];
        final r = rows.single;
        // Booleans, never contents: an account id is an identifier.
        return [
          'account linked: ${r.data['account_id'] != null}',
          'pull cursor: ${r.data['pull_cursor'] != null}',
        ];
      }),
    );
    facts.addAll(
      await guard('prefs', () async {
        final rows = await db
            .customSelect(
              'SELECT notify_permission_asked, analytics_consent '
              'FROM van_profiles WHERE id = 1',
            )
            .get();
        if (rows.isEmpty) return ['prefs: none'];
        final r = rows.single;
        return [
          'notify permission asked: ${r.read<bool>('notify_permission_asked')}',
          'analytics consent: ${r.data['analytics_consent'] ?? 'unanswered'}',
        ];
      }),
    );
    return facts;
  } catch (e) {
    // A bundle from a device whose database will not open is the *most*
    // valuable kind, so this must never be the thing that stops it being
    // produced.
    return ['unreadable: ${scrub(e.toString())}'];
  }
}
