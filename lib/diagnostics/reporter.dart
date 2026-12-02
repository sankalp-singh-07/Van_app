/// P27 · crash and non-fatal reporting, with breadcrumbs and **no PII or
/// location in the payload**.
///
/// The scrubbing is the part that matters and the part that is ours. Whichever
/// backend the report is eventually posted to (ADR 0021 chooses Sentry) will
/// happily accept a stack trace with a latitude in it — so nothing reaches a
/// [CrashSink] that has not been through [scrub], and `test/chaos_test.dart`
/// and `tool/check_no_position_egress.dart` both hold that line.
///
/// The default sink is [NoCrashSink]. That is deliberate: with no DSN
/// configured the app must not buffer reports it can never send, and a build
/// that quietly posts diagnostics from a developer's phone is its own privacy
/// incident.
library;

import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../app/failure.dart';
import '../flavor.dart';
import '../sync/api_client.dart';

/// One thing that happened, kept so a crash has a story rather than a line
/// number.
typedef Breadcrumb = ({DateTime at, String message});

/// A report, already scrubbed.
typedef CrashReport = ({
  String kind,
  String message,
  String? stack,
  bool fatal,
  List<Breadcrumb> breadcrumbs,
});

/// Where scrubbed reports go.
abstract interface class CrashSink {
  void send(CrashReport report);

  /// What this sink has kept, oldest first. Empty when it keeps nothing.
  ///
  /// On the interface rather than on [InMemoryCrashSink], because the two
  /// readers — the diagnostics screen and the support bundle — used to
  /// type-test for the in-memory sink and silently render "no errors" against
  /// a [PostingCrashSink], i.e. on exactly the staging and prod builds a
  /// support bundle exists for.
  List<CrashReport> get reports;
}

/// The default. Reports are scrubbed, counted, and dropped.
class NoCrashSink implements CrashSink {
  int count = 0;

  @override
  void send(CrashReport report) => count++;

  @override
  List<CrashReport> get reports => const [];
}

/// Collects reports in memory. Used by the diagnostics screen and the chaos
/// suite; also what the support bundle reads.
class InMemoryCrashSink implements CrashSink {
  InMemoryCrashSink({this.capacity = 50});

  final int capacity;
  final Queue<CrashReport> _buffer = Queue();

  @override
  List<CrashReport> get reports => List.unmodifiable(_buffer);

  @override
  void send(CrashReport report) {
    _buffer.addLast(report);
    while (_buffer.length > capacity) {
      _buffer.removeFirst();
    }
  }
}

/// Keeps reports for the diagnostics screen **and** posts them to a collector.
///
/// The in-memory sink alone meant the first weeks of real-hardware failures —
/// the ones that only happen on a 2019-class Android in a field — were
/// invisible: a 50-entry queue that dies with the process is a sink with no
/// drain. Every report still goes through [scrub] before it is constructed, so
/// what leaves is what the diagnostics screen already shows.
///
/// Failure is silence, and deliberately so: an app that surfaces the failure of
/// its own crash reporter has two problems on screen instead of one.
class PostingCrashSink implements CrashSink {
  PostingCrashSink({
    required this.endpoint,
    required this.post,
    this.identityHeaders,
    InMemoryCrashSink? local,
  }) : local = local ?? InMemoryCrashSink();

  /// Where reports go. The Worker's `/v1/diagnostics`, which forwards to
  /// whatever ADR 0021 settles on without the device having to know.
  final Uri endpoint;

  /// Injected so a test can assert what would have been sent without a socket.
  final Future<void> Function(Uri url, String body, Map<String, String> headers)
  post;

  /// Resolved at post time (the database opens after the sink is built) and
  /// attached as the identity headers sync requests use. The server refuses
  /// reports with no identity at all, so without these every crash report
  /// would die in transit — silently, which is at least in character.
  final Future<Map<String, String>> Function()? identityHeaders;

  /// The same buffer the diagnostics screen and the support bundle read.
  final InMemoryCrashSink local;

  @override
  List<CrashReport> get reports => local.reports;

  @override
  void send(CrashReport report) {
    local.send(report);
    unawaited(
      () async {
        final headers =
            await identityHeaders?.call() ?? const <String, String>{};
        await post(endpoint, _encode(report), headers);
      }().catchError((Object _) {
        // A report we could not deliver is still in `local`, which is what the
        // support bundle carries. Nothing further to do and nothing to say.
      }),
    );
  }

  static String _encode(CrashReport r) => jsonEncode({
    'kind': r.kind,
    'message': r.message,
    'stack': r.stack,
    'fatal': r.fatal,
    'breadcrumbs': [
      for (final c in r.breadcrumbs)
        {'at': c.at.toUtc().toIso8601String(), 'message': c.message},
    ],
  });
}

/// Where this build's reports go.
///
/// Dev keeps everything local — a developer's stack traces are not telemetry.
/// Staging and prod post as well as buffer, so a crash on a device nobody owns
/// is still a crash somebody sees.
CrashSink crashSinkFor(
  Flavor flavor, {
  Future<Map<String, String>> Function()? identityHeaders,
}) {
  final base = ApiClient.defaultBaseUrl(flavor);
  if (flavor == Flavor.dev || base.isEmpty) return InMemoryCrashSink();

  return PostingCrashSink(
    endpoint: Uri.parse('$base/${ApiClient.version}/diagnostics'),
    post: _postJson,
    identityHeaders: identityHeaders,
  );
}

/// One POST, bounded, fire-and-forget. [headers] carries the identity —
/// `x-anonymous-id`, exactly what sync sends when it has no session.
Future<void> _postJson(
  Uri url,
  String body,
  Map<String, String> headers,
) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
  try {
    final request = await client.postUrl(url);
    request.headers.contentType = ContentType.json;
    headers.forEach(request.headers.set);
    request.write(body);
    final response = await request.close().timeout(const Duration(seconds: 12));
    // Drained rather than ignored: an undrained response holds the connection
    // open until the client is closed, and `await` here is what keeps the
    // `finally` below from tearing it down mid-body.
    await response.drain<void>();
  } finally {
    client.close(force: true);
  }
}

/// The app's reporter.
///
/// A single instance, installed once by `bootstrap`. Not a provider: the two
/// handlers it installs — `FlutterError.onError` and
/// `PlatformDispatcher.instance.onError` — are process-global, and an error
/// arriving during a widget tree teardown has no `ref` to read.
class Reporter {
  Reporter({CrashSink? sink, this.breadcrumbCapacity = 40})
    : sink = sink ?? NoCrashSink();

  static Reporter instance = Reporter();

  final CrashSink sink;
  final int breadcrumbCapacity;
  final Queue<Breadcrumb> _breadcrumbs = Queue();

  /// The breadcrumb trail, oldest first.
  List<Breadcrumb> get breadcrumbs => List.unmodifiable(_breadcrumbs);

  /// Record something that happened. Scrubbed on the way in, not on the way
  /// out — a breadcrumb with a coordinate in it is a leak the moment it is
  /// stored, because the support bundle reads the same list.
  void leaveBreadcrumb(String message, {DateTime? at}) {
    _breadcrumbs.addLast((
      at: at ?? DateTime.now().toUtc(),
      message: scrub(message),
    ));
    while (_breadcrumbs.length > breadcrumbCapacity) {
      _breadcrumbs.removeFirst();
    }
  }

  /// Domain breadcrumbs, all scrubbed via [leaveBreadcrumb]. Call these from
  /// auth/restore/purchase/permission/schedule flows so a crash has a story.
  void auth(String message) => leaveBreadcrumb('auth: $message');
  void restore(String message) => leaveBreadcrumb('restore: $message');
  void purchase(String message) => leaveBreadcrumb('purchase: $message');
  void permission(String message) => leaveBreadcrumb('permission: $message');
  void schedule(String message) => leaveBreadcrumb('schedule: $message');

  /// Report a non-fatal. Returns the report so a caller can assert on it.
  /// Fatals are persisted synchronously so a kill before flush still leaves
  /// them for next launch ([flushPersistedFatals]).
  CrashReport report(Object error, {StackTrace? stack, bool fatal = false}) {
    final report = (
      kind: error.runtimeType.toString(),
      message: scrub(error.toString()),
      stack: stack == null ? null : scrub(stack.toString()),
      fatal: fatal,
      breadcrumbs: breadcrumbs,
    );
    if (fatal) persistFatalSync(report);
    sink.send(report);
    return report;
  }

  /// Synchronously persist a fatal to temp (best-effort, never throws).
  static void persistFatalSync(CrashReport report) {
    try {
      final file = File(
        '${Directory.systemTemp.path}/vantera_fatals.jsonl',
      );
      file.writeAsStringSync(
        '${jsonEncode({
          'kind': report.kind,
          'message': report.message,
          'stack': report.stack,
          'fatal': report.fatal,
          'breadcrumbs': [
            for (final c in report.breadcrumbs)
              {
                'at': c.at.toUtc().toIso8601String(),
                'message': c.message,
              },
          ],
        })}\n',
        mode: FileMode.append,
      );
    } catch (_) {
      // Persistence is best-effort; the in-memory send already happened.
    }
  }

  /// Flush fatals persisted by a previous run. Call once at startup after the
  /// sink exists; delivered reports are deleted so each fatal sends once.
  // ignore: avoid_slow_async_io, startup flush must not block on sync IO.
  Future<void> flushPersistedFatals() async {
    try {
      final file = File(
        '${Directory.systemTemp.path}/vantera_fatals.jsonl',
      );
      // ignore: avoid_slow_async_io, startup flush must not block on sync IO.
      if (!await file.exists()) return;
      final lines = await file.readAsLines();
      if (lines.isEmpty) return;
      for (final line in lines) {
        try {
          final m = jsonDecode(line) as Map<String, Object?>;
          sink.send((
            kind: m['kind'] as String? ?? 'unknown',
            message: m['message'] as String? ?? '',
            stack: m['stack'] as String?,
            fatal: true,
            breadcrumbs: const [],
          ));
        } catch (_) {
          continue;
        }
      }
      await file.delete();
    } catch (_) {
      // Never break startup for diagnostics.
    }
  }

  /// Install the process-wide handlers.
  ///
  /// Both are needed and they catch different things: `FlutterError.onError`
  /// sees exceptions thrown inside the framework's own callbacks, and
  /// `PlatformDispatcher.onError` sees everything else that reaches the zone,
  /// which is where an unawaited future's failure lands.
  /// Guards against chaining onto ourselves. `install()` is called once by
  /// `bootstrap`, but a second call — a test, a hot restart — used to wrap the
  /// handler we already installed, so every error was reported twice, then
  /// four times.
  static bool _installed = false;

  void install() {
    if (_installed) return;
    _installed = true;
    // Best-effort: deliver fatals from a run that died before it could send.
    unawaited(flushPersistedFatals());

    final previous = FlutterError.onError;
    FlutterError.onError = (details) {
      report(details.exception, stack: details.stack, fatal: false);
      previous?.call(details);
    };

    PlatformDispatcher.instance.onError = (error, stack) {
      report(error, stack: stack, fatal: true);
      // True means handled. Returning false re-throws into the engine, which
      // on release Android is an immediate process kill — and the user loses
      // whatever they were doing to an error we have already recorded.
      return true;
    };
  }

  /// Run [body], reporting anything it throws as a non-fatal and returning
  /// [fallback] instead. The shape almost every caller of a repo wants.
  Future<T> guard<T>(
    Future<T> Function() body, {
    required T fallback,
    String? breadcrumb,
  }) async {
    if (breadcrumb != null) leaveBreadcrumb(breadcrumb);
    try {
      return await body();
    } catch (e, s) {
      report(e, stack: s);
      return fallback;
    }
  }
}

/// Everything that must never appear in a payload, redacted.
///
/// Deliberately aggressive and deliberately dumb. A clever scrubber that tried
/// to understand the string would need exceptions, and every exception to a
/// privacy rule is where the leak eventually goes. If a redaction makes a
/// report harder to read, that is the correct trade — the alternative is a
/// crash report that says where someone slept.
///
/// The patterns, in order:
///
/// - **Coordinates.** Any signed decimal with four or more fraction digits.
///   That is what a latitude looks like and nothing else in this app's error
///   messages does; tank sizes are integers, rates are rounded to one and
///   prices to three.
/// - **Named coordinate fields**, so `lat: 44.1` survives nothing.
/// - **Email addresses**, which arrive through the account link flow.
/// - **Bearer tokens and the anonymous id**, which are credentials, not PII,
///   but are no more welcome in a third party's log store.
/// - **File paths**, which carry the OS username on both platforms.
String scrub(String input) {
  var out = input;
  for (final (pattern, replacement) in _redactions) {
    out = out.replaceAll(pattern, replacement);
  }
  return out;
}

final _redactions = <(RegExp, String)>[
  (
    RegExp(
      r'''\b(lat|lon|latitude|longitude|coords?|coordinates|position)\b\s*[:=]\s*"?-?\d+(\.\d+)?"?''',
      caseSensitive: false,
    ),
    '<redacted-position>',
  ),
  // 4+ decimal places: a coordinate. 3 decimals is ~100m (a town), 4 is
  // ~10m (a parking spot). Prices like 59.990 (3 decimals) still survive.
  (RegExp(r'-?\b\d{1,3}\.\d{4,}\b'), '<redacted-coordinate>'),
  (RegExp(r'\b[\w.+-]+@[\w-]+\.[\w.-]+\b'), '<redacted-email>'),
  (
    RegExp(
      r'\b(Bearer\s+)?[A-Za-z0-9_-]{20,}\.[A-Za-z0-9_-]{10,}\.[A-Za-z0-9_-]+',
    ),
    '<redacted-token>',
  ),
  (
    RegExp(
      r'''([A-Za-z]:[\\/]Users[\\/][^\\/\s"']+|[A-Za-z]:[\\/][^\\/\s"']+|/Users/[^/\s"']+|/home/[^/\s"']+|/data/user/\d+/[^/\s"']+|/storage/emulated/[^/\s"']+)''',
    ),
    '<redacted-path>',
  ),
];

/// Turn a caught error into the two strings a screen can show, and report it.
///
/// The one call site a feature should need: it classifies, it records, and it
/// hands back something the UI cannot render wrongly.
Failure reportAndClassify(
  Object error, {
  required String feature,
  required String known,
  StackTrace? stack,
}) {
  final failure = classify(error, feature: feature, known: known);
  // Offline is not an error. Reporting every lost connection from an app built
  // to work without one would bury the reports that mean something under the
  // normal operation of the product.
  if (failure.kind != FailureKind.offline) {
    Reporter.instance.report(error, stack: stack);
  }
  return failure;
}
