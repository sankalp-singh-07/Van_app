/// The Sentry boundary: scrubbed reports are buffered locally, forwarded
/// once, and never posted from dev builds or DSN-less builds.
///
/// What is *in* a report is `chaos_test.dart`'s territory; this file only
/// proves where reports *go*. No SDK, no DSN, no socket — `capture` is
/// injected, and delivery runs fire-and-forget, so the test settles it with
/// `pumpEventQueue`.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:sentry/sentry.dart';
import 'package:vantera/diagnostics/reporter.dart' hide Breadcrumb;
import 'package:vantera/diagnostics/sentry_bootstrap.dart';
import 'package:vantera/diagnostics/sentry_sink.dart';
import 'package:vantera/flavor.dart';

CrashReport _report(String message) => (
  kind: 'StateError',
  message: message,
  stack: null,
  fatal: false,
  breadcrumbs: const [],
);

void main() {
  test('send buffers locally and forwards the scrubbed report', () async {
    final captured = <CrashReport>[];
    final sink = SentrySink(
      capture: (r) async {
        captured.add(r);
      },
    );

    sink.send(_report('boom'));

    expect(sink.reports.map((r) => r.message), ['boom']);
    await Future<void>.delayed(Duration.zero);
    expect(captured.map((r) => r.message), ['boom']);
  });

  test('a failed delivery still leaves the local copy', () async {
    final sink = SentrySink(capture: (r) async => throw StateError('offline'));

    sink.send(_report('boom'));

    await Future<void>.delayed(Duration.zero);
    expect(sink.reports, hasLength(1));
  });

  test('dev builds never post, whatever capture is handed in', () {
    var called = false;
    final sink = sentrySinkFor(
      Flavor.dev,
      capture: (r) async {
        called = true;
      },
    );

    sink.send(_report('boom'));

    expect(sink, isA<InMemoryCrashSink>());
    expect(sink.reports, hasLength(1));
    expect(called, isFalse);
  });

  test('no DSN means no posting, on any flavor', () {
    // The DSN is a build-time define; CI test builds do not pass one, so
    // `hasSentry` is false here — which is exactly the case under test.
    expect(hasSentry, isFalse);

    final sink = sentrySinkFor(
      Flavor.prod,
      capture: (r) async => throw StateError('must not be called'),
    );

    sink.send(_report('boom'));

    expect(sink, isA<InMemoryCrashSink>());
    expect(sink.reports, hasLength(1));
  });

  test('production with a DSN posts via SentrySink', () async {
    final captured = <CrashReport>[];
    final sink = sentrySinkForFlavor(
      Flavor.prod,
      hasDsn: true,
      capture: (r) async {
        captured.add(r);
      },
    );

    expect(sink, isA<SentrySink>());

    sink.send(_report('boom'));
    await Future<void>.delayed(Duration.zero);

    expect(sink.reports, hasLength(1));
    expect(captured.map((r) => r.message), ['boom']);
  });

  test('staging with a DSN posts; dev with a DSN still buffers', () async {
    var stagingCalled = false;
    final staging = sentrySinkForFlavor(
      Flavor.staging,
      hasDsn: true,
      capture: (r) async {
        stagingCalled = true;
      },
    );
    expect(staging, isA<SentrySink>());
    staging.send(_report('boom'));
    await Future<void>.delayed(Duration.zero);
    expect(stagingCalled, isTrue);

    var devCalled = false;
    final dev = sentrySinkForFlavor(
      Flavor.dev,
      hasDsn: true,
      capture: (r) async {
        devCalled = true;
      },
    );
    expect(dev, isA<InMemoryCrashSink>());
    dev.send(_report('boom'));
    await Future<void>.delayed(Duration.zero);
    expect(devCalled, isFalse);
    expect(dev.reports, hasLength(1));
  });

  test('fan-out forwards to every sink and concatenates buffers', () async {
    final posted = <CrashReport>[];
    final local = InMemoryCrashSink();
    final sentry = SentrySink(
      capture: (r) async {
        posted.add(r);
      },
    );
    final sink = FanOutCrashSink([local, sentry]);

    sink.send(_report('boom'));
    await Future<void>.delayed(Duration.zero);

    expect(posted.map((r) => r.message), ['boom']);
    // Deduped by identity (Stream E3) — same report instance surfaces once.
    expect(sink.reports.map((r) => r.message), ['boom']);
  });

  test('beforeSend redacts position and identity from every field', () {
    const dirty = 'failed at lat: 48.8566 by me@example.com';
    final scrubbed = scrubSentryEvent(
      SentryEvent(
        message: const SentryMessage(dirty),
        exceptions: const [SentryException(type: 'StateError', value: dirty)],
        breadcrumbs: [Breadcrumb(message: dirty)],
      ),
    )!;

    expect(scrubbed.message!.formatted, isNot(contains('48.8566')));
    expect(scrubbed.message!.formatted, isNot(contains('me@example.com')));
    expect(scrubbed.exceptions!.single.value, isNot(contains('48.8566')));
    expect(
      scrubbed.breadcrumbs!.single.message,
      isNot(contains('me@example.com')),
    );
  });
}
