import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/router.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/data/tables.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/log_repo.dart';
import 'package:vantera_ui/vantera_ui.dart';
import 'subscribed.dart';

/// P26 · "verify the P2 refactor actually fixed this" — the god widget that
/// rebuilt ten screens on every `setState`.
///
/// Rebuild scope is not something a golden or a jank budget can see. A screen
/// that rebuilds its whole tree on every log write still renders correctly and
/// still hits 60 fps on a development phone; it shows up two years later as
/// battery drain on hardware nobody tests on. So this test reads the rebuild
/// log directly.
///
/// `debugPrintRebuildDirtyWidgets` is Flutter's own instrumentation — the same
/// thing you would turn on by hand to answer this question. Capturing it turns
/// "I looked at the console once" into a gate.
void main() {
  late AppDb db;

  setUp(() => db = AppDb.forTesting(NativeDatabase.memory()));
  tearDown(() => db.close());

  /// Everything Flutter rebuilt while [action] ran.
  ///
  /// The flag is set and cleared *inside* the test body rather than in a
  /// tear-down: `flutter_test` asserts that no foundation debug variable
  /// outlives the test, and `addTearDown` runs after that check.
  Future<List<String>> rebuildsDuring(Future<void> Function() action) async {
    final lines = <String>[];
    final original = debugPrint;

    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) lines.add(message);
    };
    debugPrintRebuildDirtyWidgets = true;
    try {
      await action();
    } finally {
      debugPrintRebuildDirtyWidgets = false;
      debugPrint = original;
    }
    return lines;
  }

  bool rebuilt(List<String> lines, Type widget) =>
      lines.any((line) => line.contains(widget.toString()));

  Future<void> pumpHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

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
          debugShowCheckedModeBanner: false,
          routerConfig: createRouter(initialLocation: Routes.home),
          theme: ThemeData(brightness: Brightness.dark),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('a log write does not rebuild the whole shell', (tester) async {
    await pumpHome(tester);

    final rebuilds = await rebuildsDuring(() async {
      await LogRepo(
        db,
      ).add(type: LogType.fillFresh, resource: ResourceKind.fresh, amount: 40);
      // Longer than the debounced post-write sync drain (~2 s): the write now
      // schedules an outbox push, and flutter_test fails a test that ends with
      // its timers still pending.
      await tester.pump(const Duration(seconds: 3));
    });

    // Something has to have rebuilt, or the test is asserting about a frame
    // that never happened.
    expect(
      rebuilds,
      isNotEmpty,
      reason: 'the log write produced no rebuild at all',
    );

    // The navigation bar has no relationship to the log. If it rebuilds when a
    // tank level changes, the watch is too high in the tree — which is exactly
    // the shape of the bug P2 removed.
    expect(
      rebuilt(rebuilds, TabBarNav),
      isFalse,
      reason: 'the tab bar rebuilt on a log write:\n${rebuilds.join('\n')}',
    );

    // Neither does the app above the router, or every route in the stack is
    // being rebuilt under a screen the user cannot even see.
    expect(
      rebuilt(rebuilds, MaterialApp),
      isFalse,
      reason: 'the whole app rebuilt on a log write:\n${rebuilds.join('\n')}',
    );
  });

  testWidgets('an idle frame rebuilds nothing', (tester) async {
    await pumpHome(tester);

    final rebuilds = await rebuildsDuring(
      () => tester.pump(const Duration(milliseconds: 500)),
    );

    // Nothing changed, so nothing may rebuild. A widget that rebuilds on a
    // clock tick with no state change is a widget rebuilding sixty times a
    // second on a phone in someone's pocket.
    expect(
      rebuilds,
      isEmpty,
      reason: 'home rebuilds with nothing happening:\n${rebuilds.join('\n')}',
    );
  });
}
