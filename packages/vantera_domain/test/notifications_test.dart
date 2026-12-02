/// P18's acceptance criteria, as assertions.
///
/// Everything here is pure: the planner and the policy gate take their clock as
/// a parameter, which is the whole reason "no notification fires within quiet
/// hours" can be a test rather than a promise.
library;

import 'package:intl/date_symbol_data_local.dart';
import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// A van with a small grey tank, so the fixtures reach their limits quickly.
const _van = VanState(
  freshLitres: 100,
  greyLitres: 45,
  batteryAh: 200,
  solarW: 400,
  bottleKg: 11,
  bottles: 2,
);

Plan _plan({
  required Map<String, double> start,
  double peakSunHours = 5,
  List<double>? sunByDay,
}) {
  final day0 = DateTime.utc(2026, 8, 9);
  return simulateDays(
    _van,
    weather: [
      for (var i = 0; i < 7; i++)
        DayForecast(
          day: day0.add(Duration(days: i)),
          rung: ForecastRung.live,
          ambientC: 18,
          minC: 10,
          peakSunHours: sunByDay == null ? peakSunHours : sunByDay[i],
          fetchedAt: day0,
        ),
    ],
    start: start,
  );
}

Map<String, double> get _caps => resourceCapacities(_van);

void main() {
  // Weekday and month names come from `intl`, which ships no symbols until
  // this runs — the same call `bootstrap` makes before the first frame.
  setUpAll(initializeDateFormatting);

  // 09:00 on a Sunday — comfortably outside quiet hours, so a test that is not
  // about quiet hours is not accidentally about quiet hours.
  final now = DateTime(2026, 8, 9, 9);

  group('quiet hours', () {
    test('21:00 to 08:00 is quiet, everything else is not', () {
      expect(inQuietHours(DateTime(2026, 8, 9, 20, 59)), isFalse);
      expect(inQuietHours(DateTime(2026, 8, 9, 21)), isTrue);
      expect(inQuietHours(DateTime(2026, 8, 9, 3)), isTrue);
      expect(inQuietHours(DateTime(2026, 8, 9, 7, 59)), isTrue);
      expect(inQuietHours(DateTime(2026, 8, 9, 8)), isFalse);
    });

    test('an evening time moves to the next morning, not to midnight', () {
      expect(
        nextAudibleTime(DateTime(2026, 8, 9, 22, 30)),
        DateTime(2026, 8, 10, 8),
      );
    });

    test('an early-morning time moves to 08:00 the same day', () {
      expect(
        nextAudibleTime(DateTime(2026, 8, 9, 3, 15)),
        DateTime(2026, 8, 9, 8),
      );
    });

    test('a daytime time is not moved at all', () {
      final at = DateTime(2026, 8, 9, 14, 22);
      expect(nextAudibleTime(at), at);
    });

    test('nothing survives the gate inside quiet hours', () {
      // Every candidate the planner can produce, pushed through the gate at
      // 23:00, and then checked. This is the acceptance criterion itself.
      final night = DateTime(2026, 8, 9, 23);
      final scheduled = applyPolicy([
        ...operationalAlerts(
          plan: _plan(start: {'grey': 1, 'water': 5}),
          capacities: _caps,
          now: night,
        ),
      ], now: night);
      for (final n in scheduled) {
        expect(
          inQuietHours(n.at),
          isFalse,
          reason: '${n.key} scheduled at ${n.at}',
        );
      }
    });
  });

  group('the operational set', () {
    test('names the binding constraint and its own number', () {
      final plan = _plan(start: {'water': 4});
      final alerts = operationalAlerts(plan: plan, capacities: _caps, now: now);
      final limit = alerts.firstWhere((a) => a.key.startsWith('limit:'));

      expect(limit.category, NotifyCategory.operational);
      expect(limit.title, contains('is your limit now'));
      // The hours in the sentence are the hours the model computed, not a
      // rounded restatement of them.
      expect(
        limit.title,
        contains(defaultFormats.duration((plan.days.first.days * 24).floor())),
      );
    });

    test('names a cached stop when there is one, and never invents one', () {
      final plan = _plan(start: {'water': 4});

      final without = operationalAlerts(
        plan: plan,
        capacities: _caps,
        now: now,
      ).firstWhere((a) => a.key.startsWith('limit:'));
      expect(without.body, isNot(contains('Aire')));
      // With nothing cached it says what is left instead — a real number, not
      // a hedge.
      expect(without.body, contains('left at'));

      final with_ = operationalAlerts(
        plan: plan,
        capacities: _caps,
        stopFor: (_) => (name: 'Aire de Périgueux', km: 12, minutes: 40),
        now: now,
      ).firstWhere((a) => a.key.startsWith('limit:'));
      expect(with_.body, contains('Aire de Périgueux'));
      expect(with_.body, contains('40 min'));
    });

    test('says nothing at all about a van that is fine', () {
      final alerts = operationalAlerts(
        plan: _plan(start: {}),
        capacities: _caps,
        now: now,
      );
      expect(alerts.where((a) => a.key.startsWith('limit:')), isEmpty);
      expect(alerts.where((a) => a.key.startsWith('grey-full:')), isEmpty);
    });

    test('a nearly-full grey tank is its own message, once', () {
      final caps = _caps;
      // 10 % of the tank's space left = 90 % full — while water, on one litre,
      // is what actually binds. Grey has to be announced anyway: a full grey
      // tank stops the van whatever the model says runs out first.
      final plan = _plan(start: {'grey': caps['grey']! * 0.1, 'water': 1});
      final grey = operationalAlerts(
        plan: plan,
        capacities: caps,
        now: now,
      ).where((a) => a.key.startsWith('grey-full:'));

      expect(grey, hasLength(1));
      expect(grey.single.title, contains('%'));
    });

    test('grey is not announced twice when it is also the constraint', () {
      final caps = _caps;
      final plan = _plan(start: {'grey': caps['grey']! * 0.02});
      final alerts = operationalAlerts(plan: plan, capacities: caps, now: now);
      expect(alerts.where((a) => a.key.startsWith('grey-full:')), isEmpty);
      expect(alerts.where((a) => a.key.startsWith('limit:grey')), hasLength(1));
    });

    test('a handover is announced from the simulation, not from a weekday', () {
      // Bright today, dark from Wednesday on: power should take over.
      final plan = _plan(
        start: {'grey': 40, 'water': 90},
        sunByDay: const [6, 6, 0.2, 0.2, 0.2, 0.2, 0.2],
      );
      final handover = operationalAlerts(
        plan: plan,
        capacities: _caps,
        now: now,
      ).where((a) => a.key.startsWith('handover:'));

      if (plan.handoverIndex == null) {
        expect(handover, isEmpty);
      } else {
        expect(handover, hasLength(1));
        expect(handover.single.body, contains('becomes your limit'));
        expect(handover.single.route, '/forecast');
      }
    });
  });

  group('nothing is ever said about the trial or the subscription', () {
    // The guarantee, at the only level that can hold it: whatever the plan and
    // the trial clock are, the planner produces operational notifications and
    // nothing else. A "two days left" push is a churn prompt however politely
    // it is phrased, so there is no copy for one to regress into.
    test('every candidate the planner can produce is operational', () {
      final all = operationalAlerts(
        plan: _plan(start: {'grey': 1, 'water': 5}),
        capacities: _caps,
        now: now,
      );
      for (final n in all) {
        expect(n.category, NotifyCategory.operational);
        final text = '${n.title} ${n.body}'.toLowerCase();
        for (final banned in const ['trial', 'subscription', 'expire']) {
          expect(text, isNot(contains(banned)), reason: n.key);
        }
      }
    });
  });

  group('the policy gate', () {
    VanNotification op(String key, DateTime at) => VanNotification(
      key: key,
      category: NotifyCategory.operational,
      at: at,
      title: 't',
      body: 'b',
      derivedFrom: 'test',
    );

    test('a category that is off produces nothing', () {
      final out = applyPolicy(
        [
          op('a', now),
          VanNotification(
            key: 'b',
            category: NotifyCategory.lifecycle,
            at: now,
            title: 't',
            body: 'b',
            derivedFrom: 'test',
          ),
        ],
        settings: const NotifySettings(operational: false),
        now: now,
      );
      expect(out.map((n) => n.key), ['b']);
    });

    test('both off is a global off, and it returns nothing at all', () {
      const silent = NotifySettings(operational: false, lifecycle: false);
      expect(silent.silent, isTrue);
      expect(
        applyPolicy(
          [
            op('a', now),
            VanNotification(
              key: 'b',
              category: NotifyCategory.lifecycle,
              at: now,
              title: 't',
              body: 'b',
              derivedFrom: 'test',
            ),
          ],
          settings: silent,
          now: now,
        ),
        isEmpty,
      );
    });

    test('a fact already scheduled is not scheduled again', () {
      expect(
        applyPolicy([op('a', now)], alreadyScheduled: {'a'}, now: now),
        isEmpty,
      );
    });

    test('the weekly cap counts what earlier sessions sent', () {
      final spent = [
        for (var i = 0; i < kOperationalWeeklyCap; i++)
          now.subtract(Duration(days: i + 1)),
      ];
      expect(
        applyPolicy([op('a', now)], recentOperational: spent, now: now),
        isEmpty,
      );
      // One of them ages out of the window and the budget reopens.
      expect(
        applyPolicy(
          [op('a', now)],
          recentOperational: [
            ...spent.take(kOperationalWeeklyCap - 1),
            now.subtract(const Duration(days: 9)),
          ],
          now: now,
        ),
        hasLength(1),
      );
    });

    test('the cap counts within one batch too', () {
      final out = applyPolicy([
        for (var i = 0; i < kOperationalWeeklyCap + 3; i++) op('k$i', now),
      ], now: now);
      expect(out, hasLength(kOperationalWeeklyCap));
    });

    test('a locked install gets no operational notifications at all', () {
      // ADR 0024. "Your grey tank fills on Thursday" is the paid product; a
      // lapsed install pushing it to the lock screen is giving away the thing
      // the subscription is for, free and forever.
      final out = applyPolicy(
        [for (var i = 0; i < 3; i++) op('k$i', now)],
        locked: true,
        now: now,
      );
      expect(out, isEmpty);
    });

    test('a locked install still gets its billing notice', () {
      // Not filtered, and deliberately: suppressing the message about the
      // subscription because the subscription lapsed is circular, and it is
      // the disclosure the stores require.
      final notice = VanNotification(
        key: 'trial:ends',
        category: NotifyCategory.lifecycle,
        at: now.add(const Duration(hours: 1)),
        title: 't',
        body: 'b',
        derivedFrom: 'test',
      );
      final out = applyPolicy([op('a', now), notice], locked: true, now: now);

      expect(out.map((n) => n.key), ['trial:ends']);
    });

    test('lifecycle is never dropped to stay under the operational cap', () {
      final out = applyPolicy([
        for (var i = 0; i < kOperationalWeeklyCap + 2; i++) op('k$i', now),
        VanNotification(
          key: 'trial:ends',
          category: NotifyCategory.lifecycle,
          at: now.add(const Duration(hours: 1)),
          title: 't',
          body: 'b',
          derivedFrom: 'test',
        ),
      ], now: now);
      expect(out.map((n) => n.key), contains('trial:ends'));
    });

    test('a sentence that has expired by the time it could be said is cut', () {
      final late = VanNotification(
        key: 'stale',
        category: NotifyCategory.operational,
        at: DateTime(2026, 8, 9, 23),
        // Still true for two hours; the quiet-hours shift lands nine hours out.
        expiresAt: DateTime(2026, 8, 10, 1),
        title: 't',
        body: 'b',
        derivedFrom: 'test',
      );
      expect(applyPolicy([late], now: DateTime(2026, 8, 9, 23)), isEmpty);
    });

    test('a time in the past is delivered now, not skipped', () {
      final out = applyPolicy([
        op('a', now.subtract(const Duration(hours: 3))),
      ], now: now);
      expect(out.single.at, now);
    });
  });

  group('every notification is honest by construction', () {
    late List<VanNotification> everything;

    setUp(() {
      everything = [
        ...operationalAlerts(
          plan: _plan(start: {'water': 4, 'grey': 2}),
          capacities: _caps,
          stopFor: (_) => (name: 'Aire de Périgueux', km: 12, minutes: 40),
          now: now,
        ),
        ...operationalAlerts(
          plan: _plan(
            start: {'grey': 40, 'water': 90},
            sunByDay: const [6, 6, 0.2, 0.2, 0.2, 0.2, 0.2],
          ),
          capacities: _caps,
          now: now,
        ),
      ];
      expect(everything, isNotEmpty);
    });

    test('every one names the model output it came from', () {
      for (final n in everything) {
        expect(n.derivedFrom, isNotEmpty, reason: n.key);
      }
    });

    test('every one is derivable offline', () {
      for (final n in everything) {
        expect(n.serverDependent, isFalse, reason: n.key);
      }
    });

    test('every one has a title and a body and somewhere to go', () {
      for (final n in everything) {
        expect(n.title, isNotEmpty);
        expect(n.body, isNotEmpty);
        expect(n.title, endsWith('.'), reason: '${n.key}: ${n.title}');
        expect(n.body, endsWith('.'), reason: '${n.key}: ${n.body}');
      }
    });

    test('none of them manufactures urgency', () {
      // The copy review, as a grep. It cannot judge tone, but it can stop the
      // specific phrases that turn an honest notification into a growth one —
      // and it fails a PR rather than a reviewer having to catch it.
      const banned = [
        'last chance',
        'hurry',
        'act now',
        'don’t miss',
        "don't miss",
        'expires soon',
        'limited time',
        'final',
        'urgent',
        '!',
      ];
      for (final n in everything) {
        final text = '${n.title} ${n.body}'.toLowerCase();
        for (final phrase in banned) {
          expect(text, isNot(contains(phrase)), reason: '${n.key}: $text');
        }
      }
    });

    test('every one names a number or a place, never an adjective alone', () {
      // "numbers over adjectives · name the constraint" — the design board's
      // own instruction for this set.
      for (final n in everything) {
        expect(
          RegExp(r'\d').hasMatch('${n.title} ${n.body}'),
          isTrue,
          reason: '${n.key} says nothing measurable',
        );
      }
    });

    test('platform ids are stable and distinct per key', () {
      final ids = {for (final n in everything) n.key: n.platformId};
      expect(ids.values.toSet(), hasLength(ids.length));
      for (final n in everything) {
        expect(n.platformId, ids[n.key]);
        expect(n.platformId, greaterThanOrEqualTo(0));
      }
    });

    test('shifting the time changes nothing else', () {
      final n = everything.first;
      final moved = n.at_(n.at.add(const Duration(hours: 4)));
      expect(moved.key, n.key);
      expect(moved.title, n.title);
      expect(moved.body, n.body);
      expect(moved.derivedFrom, n.derivedFrom);
      expect(moved.expiresAt, n.expiresAt);
    });
  });

  /// The product ships no trial-ending and no renewal notification: the stores
  /// send their own, and anything the app adds on top is a churn prompt. This
  /// is the guard against one creeping back in.
  test('nothing the app can schedule is a lifecycle notification', () {
    final now = DateTime(2026, 8, 9, 10);
    final all = operationalAlerts(
      plan: _plan(start: {'grey': 1, 'water': 5}),
      capacities: _caps,
      now: now,
    );
    expect(all.every((n) => n.category == NotifyCategory.operational), isTrue);
    for (final n in all) {
      expect('${n.title} ${n.body}'.toLowerCase(), isNot(contains('trial')));
      expect('${n.title} ${n.body}'.toLowerCase(), isNot(contains('renew')));
    }
  });
}
