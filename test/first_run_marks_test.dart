import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/repo/notify_prefs_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The say-once marks, asserted across the thing they exist to survive.
///
/// `Analytics.trackOnce` keeps its marks in memory, which is the correct
/// lifetime for a funnel step inside one session and the wrong one for
/// everything here. A lapsed install is precisely the one that gets opened,
/// closed and reopened for weeks; a widget prompt dismissed on Monday must
/// still be dismissed on Friday. So these are columns, and this file is what
/// proves a second session reads them back.
void main() {
  late AppDb db;
  late NotifyPrefsRepo prefs;

  final now = DateTime.utc(2026, 8, 17, 9);

  setUp(() async {
    db = AppDb.forTesting(NativeDatabase.memory());
    prefs = NotifyPrefsRepo(db);
    // Every writer here is an `update`, never an upsert — with no profile row
    // there is nothing to prefer. So the row has to exist first, exactly as it
    // does for a user who has finished onboarding.
    await ProfileRepo(db).save(const VanState());
  });

  tearDown(() => db.close());

  test('a fresh install has said nothing yet', () async {
    expect(await prefs.readMarks(), kDefaultFirstRunMarks);
  });

  test('the lapse report can be claimed exactly once, ever', () async {
    expect(await prefs.claimTrialLapsedReport(now), isTrue);

    // The same session asking again.
    expect(await prefs.claimTrialLapsedReport(now), isFalse);

    // A later session, a fresh repository over the same file. This is the case
    // an in-memory marker gets wrong: an expired install relaunched daily
    // would report a fresh lapse every morning.
    final next = NotifyPrefsRepo(db);
    expect(
      await next.claimTrialLapsedReport(now.add(const Duration(days: 30))),
      isFalse,
    );
  });

  test('with no profile row there is nothing to claim', () async {
    await db.delete(db.vanProfiles).go();
    expect(await NotifyPrefsRepo(db).claimTrialLapsedReport(now), isFalse);
  });

  test(
    'the hero baseline round-trips, and is what tomorrow compares to',
    () async {
      await prefs.recordHero(hours: 90, at: now);

      final marks = await NotifyPrefsRepo(db).readMarks();
      expect(marks.lastHeroHours, 90);
      // Drift stores unix seconds and hands them back in local time, so these
      // are compared as instants. Everything that reads them does the same —
      // `difference` and `isBefore` do not care which zone the flag says.
      expect(marks.lastHeroAt!.toUtc(), now);

      // Last writer wins: the baseline is "what they last saw", not "the first
      // thing they ever saw".
      await prefs.recordHero(hours: 66, at: now.add(const Duration(days: 1)));
      expect((await prefs.readMarks()).lastHeroHours, 66);
    },
  );

  test('a recorded hero does not dirty the profile for sync', () async {
    // These columns are local to the device and never synced. Bumping
    // `updatedAt` would push a sync every time a dashboard rendered.
    final before = (await db.select(db.vanProfiles).getSingle()).updatedAt;
    await prefs.recordHero(hours: 90, at: now);
    expect((await db.select(db.vanProfiles).getSingle()).updatedAt, before);
  });

  test('dismissals survive a new session', () async {
    await prefs.dismissWidgetPrompt(now);

    expect(
      (await NotifyPrefsRepo(db).readMarks()).widgetPromptDismissedAt!.toUtc(),
      now,
    );
  });

  test('the preferences beside them are untouched', () async {
    // Same row, disjoint columns. A mark must not quietly reset a switch.
    await prefs.setSettings(const NotifySettings(operational: false));
    await prefs.recordHero(hours: 90, at: now);
    await prefs.dismissWidgetPrompt(now);

    expect((await prefs.read()).settings.operational, isFalse);
  });
}
