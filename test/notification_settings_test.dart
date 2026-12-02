import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/notify_providers.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/features/build/presentation/notify_settings_card.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/notify_prefs_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P18's acceptance criterion "opt-out is respected within one app session,
/// verified by test", at the level where a user actually opts out: a switch on
/// a screen.
///
/// The scheduler's OS half is not exercised here — it cannot be, there is no
/// platform channel in a widget test — but everything up to it is: the tap, the
/// write, the read-back, and the fact that the planner then returns nothing.
void main() {
  late AppDb db;
  late ProviderContainer container;

  setUp(() async {
    db = AppDb.forTesting(NativeDatabase.memory());
    await ProfileRepo(db).save(const VanState());
    container = ProviderContainer(
      overrides: [maybeAppDbProvider.overrideWithValue(db)],
    );
  });

  tearDown(() {
    container.dispose();
    return db.close();
  });

  Future<void> pumpCard(WidgetTester tester) async {
    tester.view.physicalSize = const Size(393 * 3, 852 * 3);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          localizationsDelegates: L.localizationsDelegates,
          supportedLocales: L.supportedLocales,
          theme: ThemeData(brightness: Brightness.dark),
          home: const Scaffold(
            body: SingleChildScrollView(child: NotifySettingsCard()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> teardownTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 1));
  }

  testWidgets('there is no trial-or-billing switch to offer', (tester) async {
    await pumpCard(tester);

    expect(find.text('Your van'), findsOneWidget);
    expect(find.text('Trial and billing'), findsNothing);

    await teardownTree(tester);
  });

  testWidgets('turning it off is honoured within the session', (tester) async {
    await pumpCard(tester);

    await tester.tap(find.byType(Switch).first);
    await tester.pumpAndSettle();

    expect(container.read(notifySettingsProvider).silent, isTrue);
    // The card says so out loud rather than leaving the user to infer it.
    expect(
      find.text('Off. We will not notify you about anything.'),
      findsOneWidget,
    );

    // And the gate returns nothing, whatever the model would have said.
    expect(
      applyPolicy(
        container.read(notificationCandidatesProvider),
        settings: container.read(notifySettingsProvider),
        now: DateTime.now(),
      ),
      isEmpty,
    );

    await teardownTree(tester);
  });

  testWidgets('P12’s observation switch has a home here too', (tester) async {
    await pumpCard(tester);
    expect(find.text('Let the app notice where I am'), findsOneWidget);
    await teardownTree(tester);
  });

  testWidgets('nothing is planned before the permission has been asked', (
    tester,
  ) async {
    await pumpCard(tester);

    expect((await NotifyPrefsRepo(db).read()).permissionAsked, isFalse);
    // The scheduler bails before touching the gateway, so `reconcile` is safe
    // to call with no platform channel at all — which is what this asserts.
    await container.read(notificationSchedulerProvider).reconcile();

    await teardownTree(tester);
  });
}
