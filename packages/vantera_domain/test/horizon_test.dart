import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The reveal's payoff line decides between three sentences and a silence, and
/// every one of the failures it can have is a confident lie rather than a
/// crash: a weekday named on the day it already is, a weekday named from
/// climatology, "tomorrow morning" for something that happens the day after.
/// None of those would fail a widget test — the line renders fine, it is just
/// wrong — so they are pinned here.
void main() {
  DayForecast day(int offset, ForecastRung rung) => DayForecast(
    day: DateTime.utc(2026, 3, 10).add(Duration(days: offset)),
    peakSunHours: 4.2,
    ambientC: 12,
    rung: rung,
    fetchedAt: DateTime.utc(2026, 3, 10),
  );

  List<DayForecast> week(int realDays) => [
    for (var i = 0; i < 7; i++)
      day(i, i < realDays ? ForecastRung.live : ForecastRung.prior),
  ];

  group('autonomyHorizon', () {
    // 09:00 on a Tuesday, so "this evening" and "tomorrow" are both reachable
    // and a weekday name is unambiguous.
    final now = DateTime(2026, 3, 10, 9);

    test('a few hours out names a part of today, never a weekday', () {
      final h = autonomyHorizon(totalHours: 9, now: now, realForecastDays: 7);
      expect(h.band, HorizonBand.today);
      expect(h.part, PartOfDay.evening);
    });

    test('late tonight is tonight, not tomorrow morning', () {
      // The bug this guards: an "under 36 hours" rule would have called
      // anything near the boundary by elapsed time rather than by date.
      final h = autonomyHorizon(totalHours: 14, now: now, realForecastDays: 7);
      expect(h.band, HorizonBand.today);
      expect(h.part, PartOfDay.night);
    });

    test('35 hours from late evening lands the day after tomorrow', () {
      // 23:00 + 35 h = 10:00 two days later. An hours threshold would have
      // announced this as "tomorrow morning" and been wrong by a full day.
      final h = autonomyHorizon(
        totalHours: 35,
        now: DateTime(2026, 3, 10, 23),
        realForecastDays: 7,
      );
      expect(h.band, HorizonBand.dated);
    });

    test('inside real forecast it names the weekday', () {
      final h = autonomyHorizon(
        totalHours: 24 * 3 + 5,
        now: now,
        realForecastDays: 7,
      );
      expect(h.band, HorizonBand.dated);
      expect(h.at.day, 13);
    });

    test('a fortnight of water gets no weekday at all', () {
      // The confidently-wrong-Tuesday case. Naming a day two weeks out means
      // naming one the forecast has never seen.
      final h = autonomyHorizon(
        totalHours: 24 * 14,
        now: now,
        realForecastDays: 7,
      );
      expect(h.band, HorizonBand.beyond);
    });

    test('a day past real forecast gets no weekday either', () {
      // Inside seven days, and still not nameable: days 3+ are the flat prior,
      // so a weekday for day 4 would be derived from climatology. The gate is
      // the rungs, not the horizon length.
      final h = autonomyHorizon(
        totalHours: 24 * 4,
        now: now,
        realForecastDays: 3,
      );
      expect(h.band, HorizonBand.beyond);
    });

    test('tomorrow is its own band, so the sentence can say tomorrow', () {
      final h = autonomyHorizon(totalHours: 26, now: now, realForecastDays: 7);
      expect(h.band, HorizonBand.tomorrow);
      expect(h.part, PartOfDay.morning);
    });
  });

  group('leadingRealForecastDays', () {
    test('counts the run of real days from today', () {
      expect(leadingRealForecastDays(week(3)), 3);
      expect(leadingRealForecastDays(week(7)), 7);
      expect(leadingRealForecastDays(week(0)), 0);
    });

    test('stops at the first prior day, however good the days behind it', () {
      // A real Friday behind a guessed Wednesday does not make Friday
      // knowable — the simulation had to cross Wednesday to get there.
      final days = [
        day(0, ForecastRung.live),
        day(1, ForecastRung.prior),
        day(2, ForecastRung.live),
        day(3, ForecastRung.live),
      ];
      expect(leadingRealForecastDays(days), 1);
    });

    test('climatology counts as real, because it is', () {
      // Latitude and the calendar are information, not a guess — the same
      // position `hasForecastProvider` takes.
      final days = [
        day(0, ForecastRung.climatology),
        day(1, ForecastRung.cached),
      ];
      expect(leadingRealForecastDays(days), 2);
    });
  });
}
