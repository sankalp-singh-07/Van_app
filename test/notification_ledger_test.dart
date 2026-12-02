import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/repo/notification_repo.dart';
import 'package:vantera/repo/notify_prefs_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// P18's persistence half.
///
/// The pure planner is proved in `packages/vantera_domain/test/`. What that
/// cannot prove is the part that only matters *across* a process death: a fact
/// is announced once per install, and the weekly cap counts what earlier
/// sessions sent. Both live in the ledger, so both are asserted here against a
/// real database.
void main() {
  late AppDb db;
  late NotificationRepo notifications;
  late NotifyPrefsRepo notifyPrefs;
  late ProfileRepo profiles;

  final now = DateTime(2026, 8, 9, 9);

  VanNotification note(
    String key, {
    NotifyCategory category = NotifyCategory.operational,
    Duration ago = Duration.zero,
  }) => VanNotification(
    key: key,
    category: category,
    at: now.subtract(ago),
    title: 't',
    body: 'b',
    derivedFrom: 'test',
  );

  setUp(() {
    db = AppDb.forTesting(NativeDatabase.memory());
    notifications = NotificationRepo(db);
    notifyPrefs = NotifyPrefsRepo(db);
    profiles = ProfileRepo(db);
  });

  tearDown(() => db.close());

  test(
    'a fact recorded in one session is not re-announced in the next',
    () async {
      await notifications.record([note('limit:water:2026-08-09')], now: now);

      // A second session, a fresh repository over the same file.
      final next = NotificationRepo(db);
      final planned = applyPolicy(
        [note('limit:water:2026-08-09'), note('grey-full:2026-08-09')],
        alreadyScheduled: await next.scheduledKeys(),
        now: now,
      );

      expect(planned.map((n) => n.key), ['grey-full:2026-08-09']);
    },
  );

  test('the weekly cap counts rows written by earlier sessions', () async {
    await notifications.record([
      for (var i = 0; i < kOperationalWeeklyCap; i++)
        note('spent$i', ago: Duration(days: i + 1)),
    ], now: now);

    expect(
      await notifications.recentOperational(now),
      hasLength(kOperationalWeeklyCap),
    );
    expect(
      applyPolicy(
        [note('fresh')],
        recentOperational: await notifications.recentOperational(now),
        now: now,
      ),
      isEmpty,
    );
  });

  test('lifecycle rows do not spend the operational budget', () async {
    await notifications.record([
      for (var i = 0; i < kOperationalWeeklyCap + 2; i++)
        note(
          'trial$i',
          category: NotifyCategory.lifecycle,
          ago: Duration(hours: i),
        ),
    ], now: now);

    expect(await notifications.recentOperational(now), isEmpty);
  });

  test('rows outside the window do not count, and are swept', () async {
    await notifications.record([
      note('old', ago: const Duration(days: 40)),
      note('recent', ago: const Duration(days: 2)),
    ], now: now);

    expect(await notifications.recentOperational(now), hasLength(1));

    await notifications.sweep(now);
    expect(await notifications.scheduledKeys(), {'recent'});
  });

  test('re-recording the same key updates rather than duplicating', () async {
    await notifications.record([note('same')], now: now);
    await notifications.record([note('same')], now: now);
    expect(await notifications.scheduledKeys(), hasLength(1));
  });

  group('the switches', () {
    setUp(() => profiles.save(const VanState()));

    test('default to on, with the permission never yet asked', () async {
      final prefs = await notifyPrefs.read();
      expect(prefs.settings.operational, isTrue);
      expect(prefs.settings.lifecycle, isTrue);
      expect(prefs.permissionAsked, isFalse);
      expect(prefs.trialStartedAt, isNull);
    });

    test('turning both off is a global off that survives a relaunch', () async {
      await notifyPrefs.setSettings(
        const NotifySettings(operational: false, lifecycle: false),
      );
      final prefs = await NotifyPrefsRepo(db).read();
      expect(prefs.settings.silent, isTrue);
    });

    test('opting out clears the ledger so nothing is resurrected', () async {
      await notifications.record([note('limit:water:2026-08-09')], now: now);
      await notifications.clear();
      expect(await notifications.scheduledKeys(), isEmpty);
    });

    test('an onboarding write does not reset the preferences', () async {
      // The exact regression this guards: `saveDraft` and `save` upsert the
      // profile row, and a companion that named every column would silently
      // put both switches back to their defaults on the next slider drag.
      await notifyPrefs.setSettings(const NotifySettings(operational: false));
      await profiles.saveDraft(const VanState(), '/systems');
      await profiles.save(const VanState());

      final prefs = await notifyPrefs.read();
      expect(prefs.settings.operational, isFalse);
      expect(prefs.settings.lifecycle, isTrue);
    });
  });

  group('the trial clock', () {
    setUp(() => profiles.save(const VanState()));

    test('is written once and never moves', () async {
      final first = DateTime.utc(2026, 8, 8, 10);
      await notifyPrefs.startTrial(first);
      await notifyPrefs.startTrial(first.add(const Duration(days: 3)));

      // Same instant. Drift stores unix seconds and hands them back in local
      // time, which is the shape every caller here wants anyway.
      expect(
        (await notifyPrefs.read()).trialStartedAt!.isAtSameMomentAs(first),
        isTrue,
      );
    });

    // The clock is still kept — the trial status sheet at `/trial` reads it —
    // but nothing schedules a notification off it. There is no trial reminder
    // to test for, and that is the point.
  });
}
