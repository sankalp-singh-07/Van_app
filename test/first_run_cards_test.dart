import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/clock.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/forecast_providers.dart';
import 'package:vantera/app/notify_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera/data/app_db.dart';
import 'package:vantera/features/home/hero_delta.dart';
import 'package:vantera/features/home/presentation/widget_prompt_card.dart';
import 'package:vantera/l10n/app_localizations.dart';
import 'package:vantera/repo/notify_prefs_repo.dart';
import 'package:vantera/repo/profile_repo.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The two first-48-hours cards, at the provider that decides whether they say
/// anything at all.
///
/// Both are suppression logic wearing a widget: the interesting behaviour is
/// every case where they must render *nothing*, and a widget test would assert
/// that by failing to find a string — which passes just as happily when the
/// card is broken. So the decisions are tested directly and the widgets stay
/// thin enough to read.
void main() {
  const van = VanState();

  DayForecast day(int i, {double psh = 4}) => DayForecast(
    day: DateTime.utc(2026, 3, 1).add(Duration(days: i)),
    peakSunHours: psh,
    ambientC: 15,
    minC: 15,
    rung: ForecastRung.live,
  );

  final weather = [for (var i = 0; i < 7; i++) day(i)];

  group('the first log payoff', () {
    /// Overrides the plan pair directly. The simulation itself is proved in the
    /// domain; what is under test here is which of its answers gets shown.
    ProviderContainer containerWith({
      required int logs,
      required Set<String> assumedFull,
      required Map<String, double> start,
    }) => ProviderContainer(
      overrides: [
        logCountProvider.overrideWithValue(logs),
        planAssumesFull.overrideWithValue(assumedFull),
        weekPlanProvider.overrideWithValue(
          simulateDays(van, weather: weather, start: start),
        ),
        assumedFullPlanProvider.overrideWithValue(
          simulateDays(van, weather: weather, start: const {}),
        ),
      ],
    );

    // Grey is the binding constraint on the default rig at 45 L / 11.9 L per
    // day = 3.78 days. Six litres of space left is 0.5 days — a difference of
    // roughly 78 hours, which is well past material.
    const nearlyFullGrey = {'grey': 6.0};

    test('says nothing before anything is logged', () {
      final c = containerWith(
        logs: 0,
        assumedFull: const {'water', 'grey', 'power', 'propane'},
        start: const {},
      );
      addTearDown(c.dispose);
      expect(c.read(firstLogPayoffProvider), isNull);
    });

    test('says what the first log was worth', () {
      final c = containerWith(
        logs: 1,
        assumedFull: const {'water', 'power', 'propane'},
        start: nearlyFullGrey,
      );
      addTearDown(c.dispose);

      final payoff = c.read(firstLogPayoffProvider)!;
      // The plan on full tanks against the plan on the real level. Down, and by
      // a lot — which is the point: the estimate was the optimistic one.
      expect(payoff.fromHours, greaterThan(payoff.toHours));
      expect(payoff.toHours, closeTo(12, 1));
    });

    test('stops once a second entry exists', () {
      // By then "you were assuming full tanks" has stopped being the
      // interesting fact, and the card is in the way of the ones that are.
      final c = containerWith(
        logs: 2,
        assumedFull: const {'water', 'power', 'propane'},
        start: nearlyFullGrey,
      );
      addTearDown(c.dispose);
      expect(c.read(firstLogPayoffProvider), isNull);
    });

    test('says nothing while every tank is still assumed full', () {
      // A log that produced no measured level leaves no counterfactual to draw.
      final c = containerWith(
        logs: 1,
        assumedFull: const {'water', 'grey', 'power', 'propane'},
        start: const {},
      );
      addTearDown(c.dispose);
      expect(c.read(firstLogPayoffProvider), isNull);
    });

    test('says nothing when the difference is not worth a card', () {
      // A tank logged as very nearly full. True, and not news.
      final c = containerWith(
        logs: 1,
        assumedFull: const {'water', 'power', 'propane'},
        start: const {'grey': 44.5},
      );
      addTearDown(c.dispose);
      expect(c.read(firstLogPayoffProvider), isNull);
    });
  });

  group('the day-over-day delta', () {
    late AppDb db;
    final now = DateTime.utc(2026, 8, 17, 9);

    setUp(() async {
      db = AppDb.forTesting(NativeDatabase.memory());
      await ProfileRepo(db).save(van);
    });

    tearDown(() => db.close());

    ProviderContainer containerWith({RateShift? shift}) => ProviderContainer(
      overrides: [
        maybeAppDbProvider.overrideWithValue(db),
        rateShiftProvider.overrideWithValue(shift),
        // A fixed hero, so the only thing moving between cases is the baseline.
        autonomyProvider.overrideWithValue(
          computeAutonomy(van, conditions: const Conditions()),
        ),
      ],
    );

    Future<HeroDelta?> captureWith({
      int? baselineHours,
      Duration? baselineAgo,
      RateShift? shift,
    }) async {
      final c = containerWith(shift: shift);
      addTearDown(c.dispose);
      c.read(nowProvider.notifier).setForTesting(now);

      if (baselineHours != null) {
        await NotifyPrefsRepo(
          db,
        ).recordHero(hours: baselineHours, at: now.subtract(baselineAgo!));
      }

      await c.read(heroDeltaProvider.notifier).capture();
      return c.read(heroDeltaProvider);
    }

    // The default rig at default conditions: grey binds at 3.78 days = 90 h.
    test('says nothing on the very first run', () async {
      // There is no baseline, and inventing one from zero would make the first
      // dashboard claim the whole autonomy had appeared overnight.
      expect(await captureWith(), isNull);
    });

    test('records a baseline for tomorrow even when it says nothing', () async {
      await captureWith();
      final marks = await NotifyPrefsRepo(db).readMarks();
      expect(marks.lastHeroHours, 90);
      expect(marks.lastHeroAt, isNotNull);
    });

    test('says nothing twice in one day', () async {
      // "Since yesterday" against this morning is not a day of anything, and
      // the second open of a day must not report the first one's change again.
      expect(
        await captureWith(
          baselineHours: 60,
          baselineAgo: const Duration(hours: 2),
        ),
        isNull,
      );
    });

    test('names the change since yesterday', () async {
      final delta = await captureWith(
        baselineHours: 60,
        baselineAgo: const Duration(days: 1),
      );
      expect(delta, isNotNull);
      expect(delta!.fromHours, 60);
      expect(delta.toHours, 90);
      expect(delta.daysApart, 1);
    });

    test('says nothing against a baseline too old to call yesterday', () async {
      // A week's weather is not a night's, and the card's own words would be
      // false. The baseline is rewritten instead, silently.
      expect(
        await captureWith(
          baselineHours: 60,
          baselineAgo: const Duration(days: 9),
        ),
        isNull,
      );
      expect((await NotifyPrefsRepo(db).readMarks()).lastHeroHours, 90);
    });

    test('says nothing when the number barely moved', () async {
      // Below the materiality threshold. A card that reports two hours of
      // drift teaches people to ignore the one that reports a day of it.
      expect(
        await captureWith(
          baselineHours: 88,
          baselineAgo: const Duration(days: 1),
        ),
        isNull,
      );
    });

    test('defers to the model shift card when that is speaking', () async {
      // Same movement, two cards, one of which has the actual rates. The
      // quieter one stands down.
      expect(
        await captureWith(
          baselineHours: 60,
          baselineAgo: const Duration(days: 1),
          shift: const RateShift(
            resource: 'water',
            priorRatePerDay: 12,
            learnedRatePerDay: 9,
            priorDays: 4,
            learnedDays: 6,
          ),
        ),
        isNull,
      );
    });

    test('re-baselines after reporting, so it says it once', () async {
      final c = containerWith();
      addTearDown(c.dispose);
      c.read(nowProvider.notifier).setForTesting(now);
      await NotifyPrefsRepo(
        db,
      ).recordHero(hours: 60, at: now.subtract(const Duration(days: 1)));

      await c.read(heroDeltaProvider.notifier).capture();
      expect(c.read(heroDeltaProvider), isNotNull);

      // A second session on the same day, against the baseline the first one
      // wrote. This is what stops the card following the user around.
      final next = containerWith();
      addTearDown(next.dispose);
      next.read(nowProvider.notifier).setForTesting(now);
      await next.read(heroDeltaProvider.notifier).capture();
      expect(next.read(heroDeltaProvider), isNull);
    });
  });

  group('the widget prompt', () {
    late AppDb db;

    setUp(() async {
      db = AppDb.forTesting(NativeDatabase.memory());
      await ProfileRepo(db).save(van);
    });

    tearDown(() => db.close());

    testWidgets('the widget prompt appears once and stays dismissed', (
      tester,
    ) async {
      Future<void> pump() => tester.pumpWidget(
        ProviderScope(
          overrides: [
            maybeAppDbProvider.overrideWithValue(db),
            logCountProvider.overrideWithValue(1),
          ],
          child: const MaterialApp(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            home: Scaffold(body: WidgetPromptCard()),
          ),
        ),
      );

      await pump();
      await tester.pumpAndSettle();
      expect(find.text('Put it on your home screen.'), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.text('Put it on your home screen.'), findsNothing);

      // The dismissal is a column, not a session flag: a prompt that came back
      // every launch would be the nag this card is explicitly not.
      expect(
        (await NotifyPrefsRepo(db).readMarks()).widgetPromptDismissedAt,
        isNotNull,
      );

      await pump();
      await tester.pumpAndSettle();
      expect(find.text('Put it on your home screen.'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });

    testWidgets('and says nothing before the first entry', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            maybeAppDbProvider.overrideWithValue(db),
            logCountProvider.overrideWithValue(0),
          ],
          child: const MaterialApp(
            localizationsDelegates: L.localizationsDelegates,
            supportedLocales: L.supportedLocales,
            home: Scaffold(body: WidgetPromptCard()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Put it on your home screen.'), findsNothing);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 1));
    });
  });
}
