import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/notify_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/notify/gateway.dart';
import 'package:vantera/repo/notify_prefs_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// ADR 0025 · the permission ask moved to the front of the trial.
///
/// The bug it fixes is circular, which is why it needed a decision rather than
/// a tweak: the ask lived after the first logged fill, so a trial user who
/// never logged was never asked, so no notification could reach them, so
/// nothing brought them back to log. This asserts the new moment, and — more
/// importantly — that it did not turn one ask into two. iOS gives an app
/// exactly one dialog, and the original call site is still there.
void main() {
  late AppDb db;
  late _RecordingGateway gateway;

  setUp(() async {
    db = AppDb.forTesting(NativeDatabase.memory());
    gateway = _RecordingGateway();
    // A finished profile: every writer in `NotifyPrefsRepo` is an update, so
    // with no row there is nothing to mark and the test would pass vacuously.
    await ProfileRepo(db).save(const VanState());
  });

  tearDown(() => db.close());

  Future<void> pumpConfirmed(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          // The override the app's own bootstrap makes. `appDbProvider` reads
          // through this one, so overriding it alone would leave every repo
          // provider still resolving to null.
          maybeAppDbProvider.overrideWithValue(db),
          notificationGatewayProvider.overrideWithValue(gateway),
        ],
        child: MaterialApp.router(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          routerConfig: createRouter(initialLocation: Routes.confirmed),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Tear the tree down inside the test body.
  ///
  /// Drift schedules its query-stream cleanup on a zero-duration timer when the
  /// `ProviderScope` disposes, and a timer still pending when the body ends
  /// trips the framework's invariant check. `flow_test.dart` carries the same
  /// three lines for the same reason; the non-zero pump is what advances the
  /// fake clock far enough for a zero-duration timer to fire.
  Future<void> settle(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('"log my levels" asks before it leaves', (tester) async {
    await pumpConfirmed(tester);
    expect(gateway.asks, 0, reason: 'asked from build, not from a tap');

    await tester.tap(find.text('Log my levels'));
    await tester.pumpAndSettle();

    expect(gateway.asks, 1);
    expect((await NotifyPrefsRepo(db).read()).permissionAsked, isTrue);
    await settle(tester);
  });

  testWidgets('"I\'ll do it later" asks too — that is the point', (
    tester,
  ) async {
    // This is the whole reason the ask moved. A user who defers the job is
    // exactly the user who will not log, and under ADR 0016 they were the one
    // the app could never speak to again.
    await pumpConfirmed(tester);

    await tester.tap(find.text("I'll do it later"));
    await tester.pumpAndSettle();

    expect(gateway.asks, 1);
    expect((await NotifyPrefsRepo(db).read()).permissionAsked, isTrue);
    await settle(tester);
  });

  testWidgets('the fallback after a logged fill does not ask again', (
    tester,
  ) async {
    // iOS gives an app exactly one dialog. The call in `log_sheet.dart` stays
    // where it is as the fallback for anyone who reaches a log without having
    // been asked — and `askPermission` is idempotent against the persisted
    // flag, so having both call sites must still produce one ask.
    await pumpConfirmed(tester);
    await tester.tap(find.text('Log my levels'));
    await tester.pumpAndSettle();
    expect(gateway.asks, 1);

    // The log sheet's call, made directly: the sheet itself needs an
    // entitlement and a route, and neither is what this is about.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    await container.read(notificationSchedulerProvider).askPermission();

    expect(gateway.asks, 1, reason: 'the OS was asked twice');
    await settle(tester);
  });

  testWidgets('a dying channel on init never crashes the ask', (tester) async {
    // The store sheet dismissing under the first-run dialog: init throws,
    // the ask absorbs it, and the flag stays false so logging can retry.
    gateway = _ThrowingGateway(throwOn: _NotifyThrowOn.init);
    await pumpConfirmed(tester);

    await tester.tap(find.text('Log my levels'));
    await tester.pumpAndSettle();

    expect((await NotifyPrefsRepo(db).read()).permissionAsked, isFalse);
    await settle(tester);
  });

  testWidgets('a dying channel on the dialog never crashes the ask', (
    tester,
  ) async {
    gateway = _ThrowingGateway(throwOn: _NotifyThrowOn.request);
    await pumpConfirmed(tester);

    await tester.tap(find.text('Log my levels'));
    await tester.pumpAndSettle();

    expect(gateway.asks, 1);
    expect((await NotifyPrefsRepo(db).read()).permissionAsked, isFalse);
    await settle(tester);
  });

  testWidgets('a dying channel never crashes scheduler start', (tester) async {
    gateway = _ThrowingGateway(throwOn: _NotifyThrowOn.init);
    await pumpConfirmed(tester);

    final container = ProviderScope.containerOf(
      tester.element(find.byType(MaterialApp)),
    );
    await container.read(notificationSchedulerProvider).start();

    expect((await NotifyPrefsRepo(db).read()).permissionAsked, isFalse);
    await settle(tester);
  });
}

/// Counts asks and touches no plugin. `init` and `requestPermission` are the
/// only two methods on the path, and both reach a platform channel that does
/// not exist under `flutter_test`.
class _RecordingGateway extends NotificationGateway {
  int asks = 0;

  @override
  Future<void> init({void Function(String route)? onTapRoute}) async {}

  @override
  Future<bool> requestPermission() async {
    asks++;
    return true;
  }

  @override
  Future<void> sync(List<VanNotification> wanted) async {}
}

enum _NotifyThrowOn { init, request }

/// A platform channel that dies on the first-run path. `askPermission` and
/// `start` must absorb it: both fire fire-and-forget from taps and the shell,
/// where a throw is an unhandled async error.
class _ThrowingGateway extends _RecordingGateway {
  _ThrowingGateway({required this.throwOn});

  final _NotifyThrowOn throwOn;

  @override
  Future<void> init({void Function(String route)? onTapRoute}) async {
    if (throwOn == _NotifyThrowOn.init) throw Exception('channel died');
  }

  @override
  Future<bool> requestPermission() async {
    asks++;
    if (throwOn == _NotifyThrowOn.request) throw Exception('channel died');
    return true;
  }
}
