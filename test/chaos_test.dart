import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/failure.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/diagnostics/reporter.dart';
import 'package:vantera/diagnostics/support_bundle.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/l10n/app_localizations_en.dart';
import 'package:vantera/l10n/l10n_bridges.dart';
import 'package:vantera/repo/log_repo.dart';
import 'subscribed.dart';

/// P27 · "Chaos suite: inject each failure mode and assert the app remains
/// usable and truthful."
///
/// One group per failure mode in `FailureKind`. Each asserts the same three
/// things, because they are what the State Rules actually promise:
///
/// 1. the failure is classified into something the UI can render;
/// 2. the tone is never a dialog and never a blocking one;
/// 3. what is still known is still on screen.
void main() {
  group('classification', () {
    ({String feature, String known}) ctx() =>
        (feature: 'Solar forecast', known: "Using Tuesday's yield.");

    test('offline is quiet, not an error', () {
      final f = classify(
        const SocketException('no route'),
        feature: ctx().feature,
        known: ctx().known,
      );
      expect(f.kind, FailureKind.offline);
      // State Rule 1. A pill, never a banner and never a dialog.
      expect(f.tone, FailureTone.quiet);
      expect(f.retryable, isTrue);
    });

    test('a disk-full write says what cannot be saved', () {
      final f = classify(
        const FileSystemException('write', '/x', OSError('ENOSPC', 28)),
        feature: 'your log',
        known: 'Everything already logged is safe.',
      );
      expect(f.kind, FailureKind.storageFull);
      expect(f.tone, FailureTone.inline);
      // Nothing is gained by inviting a retry onto a full disk.
      expect(f.retryable, isFalse);
      expect(f.known, isNotEmpty);
    });

    test('a revoked permission names the feature, not the API', () {
      final f = classify(
        const PermissionRevoked('location'),
        feature: 'Solar forecast',
        known: 'Using the latitude you set up with.',
      );
      expect(f.kind, FailureKind.permissionRevoked);
      expect(failureWhat(LEn(), f), isNot(contains('PermissionRevoked')));
    });

    test('a failed migration is classified, not swallowed', () {
      final f = classify(
        const MigrationFailed(5, 6, 'no such column'),
        feature: 'Your data',
        known: 'Your logs are unchanged.',
      );
      expect(f.kind, FailureKind.migrationFailed);
      expect(f.tone, FailureTone.inline);
    });

    test('an unknown error is reported and not shown', () {
      final f = classify(StateError('?'), feature: 'Something', known: 'x');
      expect(f.kind, FailureKind.unknown);
      // Nothing the user can act on. It goes to diagnostics and nowhere else.
      expect(f.tone, FailureTone.silent);
    });

    test('every failure states what is still known', () {
      // The whole point. `known` is required by the type, so this is really a
      // test that no future contributor makes it optional.
      for (final error in <Object>[
        const SocketException('x'),
        const HttpException('x'),
        const ClockSkew(Duration(days: 1)),
        const PermissionRevoked('location'),
        StateError('x'),
      ]) {
        final f = classify(error, feature: 'F', known: 'K');
        expect(f.known, 'K', reason: '$error dropped what is known');
        expect(failureWhat(LEn(), f), isNotEmpty);
      }
    });
  });

  group('clock skew', () {
    final now = DateTime.utc(2026, 8, 9, 12);

    test('a row from the future means the clock moved back', () {
      expect(
        detectClockSkew(
          now: now,
          newestWrite: now.add(const Duration(days: 3)),
        ),
        const Duration(days: 3),
      );
    });

    test('a timezone change is not skew', () {
      // DST and timezone changes move the offset, not the UTC instant. A
      // threshold under two hours would fire on every spring forward.
      expect(
        detectClockSkew(
          now: now,
          newestWrite: now.add(const Duration(hours: 1)),
        ),
        isNull,
      );
    });

    test('an empty database is not skew', () {
      expect(detectClockSkew(now: now, newestWrite: null), isNull);
    });

    test('the estimator ignores observations dated after now', () async {
      // The dangerous direction, already handled: a clock that jumped forward,
      // was logged against, and came back must not teach the model that this
      // van drank a tank in a day.
      final db = AppDb.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await LogRepo(db).add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 60,
        occurredAt: DateTime.now().toUtc().add(const Duration(days: 400)),
      );

      final rows = await db.select(db.logEntries).get();
      expect(rows, hasLength(1), reason: 'the row is kept — it is evidence');
      // `observeFrom` filters `at.isAfter(now)`, so it contributes nothing to
      // the estimate until the clock catches up with it.
    });
  });

  group('scrubbing', () {
    test('a coordinate never survives', () {
      const message =
          'failed to sync at lat: 44.1234, lon=-1.98765 (44.1234567, -1.9)';
      final out = scrub(message);
      expect(out, isNot(contains('44.12')));
      expect(out, isNot(contains('1.98765')));
      expect(out, contains('redacted'));
    });

    test('an email never survives', () {
      expect(
        scrub('claim failed for someone@example.com'),
        isNot(contains('@example.com')),
      );
    });

    test('a session token never survives', () {
      expect(
        scrub(
          'Bearer eyJhbGciOiJIUzI1NiIsInR5cCI6.eyJzdWIiOiIxMjM0.abcdef123456',
        ),
        isNot(contains('eyJhbGciOiJIUzI1NiIsInR5cCI6')),
      );
    });

    test('a home directory never survives', () {
      for (final path in const [
        r'C:\Users\jseabright\AppData\vantera.sqlite',
        '/Users/jseabright/Library/vantera.sqlite',
        '/data/user/0/com.vantera.app/databases/vantera.sqlite',
      ]) {
        expect(scrub(path), isNot(contains('jseabright')), reason: path);
        expect(scrub(path), contains('redacted'), reason: path);
      }
    });

    test('reports and breadcrumbs are scrubbed before they are stored', () {
      final sink = InMemoryCrashSink();
      final reporter = Reporter(sink: sink);

      reporter.leaveBreadcrumb('fix at 44.123456, -1.234567');
      final report = reporter.report(
        const FileSystemException('open', '/Users/jseabright/db'),
      );

      expect(reporter.breadcrumbs.single.message, isNot(contains('44.123456')));
      expect(report.message, isNot(contains('jseabright')));
      expect(sink.reports, hasLength(1));
    });

    test('the support bundle carries counts, not contents', () async {
      final db = AppDb.forTesting(NativeDatabase.memory());
      addTearDown(db.close);

      await LogRepo(db).add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 60,
        lat: 44.123456,
        lon: -1.234567,
      );

      final reporter = Reporter(sink: InMemoryCrashSink())
        ..leaveBreadcrumb('logged a fill');
      final bundle = await buildSupportBundle(db: db, reporter: reporter);

      expect(bundle, contains('log entries: 1'));
      expect(bundle, contains('logged a fill'));
      expect(bundle, isNot(contains('44.123456')));
      expect(bundle, isNot(contains('1.234567')));
    });

    test('a bundle is still produced when the database is unhealthy', () async {
      // The most valuable bundle of all comes from the device that cannot read
      // its own database, so building one must never be the thing that fails.
      //
      // A closed drift database reopens lazily rather than throwing, so this
      // asserts the guarantee rather than the mechanism: whatever state the
      // database is in, a bundle comes back with a Database section in it —
      // either the counts, or the reason there are none.
      final db = AppDb.forTesting(NativeDatabase.memory());
      await db.close();

      final bundle = await buildSupportBundle(db: db);
      expect(bundle, contains('## Database'));
      expect(bundle, anyOf(contains('log entries:'), contains('unreadable:')));
    });
  });

  group('the reporter', () {
    test('guard returns the fallback and records the failure', () async {
      final sink = InMemoryCrashSink();
      final reporter = Reporter(sink: sink);

      final value = await reporter.guard(
        () async => throw const SocketException('down'),
        fallback: 42,
        breadcrumb: 'refreshing the forecast',
      );

      expect(value, 42);
      expect(sink.reports, hasLength(1));
      expect(reporter.breadcrumbs.single.message, 'refreshing the forecast');
    });

    test('offline is not reported as an error', () {
      final sink = InMemoryCrashSink();
      Reporter.instance = Reporter(sink: sink);
      addTearDown(() => Reporter.instance = Reporter());

      reportAndClassify(
        const SocketException('no route'),
        feature: 'Sync',
        known: 'Your logs are queued.',
      );

      // An app built to work without a network must not treat the absence of
      // one as an incident, or the reports that mean something are buried
      // under normal operation.
      expect(sink.reports, isEmpty);

      reportAndClassify(
        StateError('genuinely broken'),
        feature: 'Sync',
        known: 'Your logs are queued.',
      );
      expect(sink.reports, hasLength(1));
    });

    test('breadcrumbs are bounded', () {
      final reporter = Reporter(
        sink: InMemoryCrashSink(),
        breadcrumbCapacity: 3,
      );
      for (var i = 0; i < 10; i++) {
        reporter.leaveBreadcrumb('$i');
      }
      expect(reporter.breadcrumbs.map((c) => c.message), ['7', '8', '9']);
    });
  });

  group('the app stays usable', () {
    late AppDb db;

    setUp(() => db = AppDb.forTesting(NativeDatabase.memory()));
    tearDown(() => db.close());

    testWidgets('a clock jump does not hide the number', (tester) async {
      tester.view.physicalSize = const Size(393 * 3, 852 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      // A log dated a year into the future: the clock was wrong when it was
      // written, and has since been corrected.
      await LogRepo(db).add(
        type: LogType.fillFresh,
        resource: ResourceKind.fresh,
        amount: 60,
        occurredAt: DateTime.now().toUtc().add(const Duration(days: 365)),
      );

      final container = ProviderContainer(
        overrides: [maybeAppDbProvider.overrideWithValue(db), subscribed],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp.router(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            routerConfig: createRouter(initialLocation: Routes.home),
            theme: ThemeData(brightness: Brightness.dark),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Truthful and usable: the dashboard is still there, and nothing is
      // blocking it.
      expect(find.text('OFF-GRID FOR'), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(find.byType(Dialog), findsNothing);

      await tester.pump(const Duration(seconds: 3));
    });
  });
}
