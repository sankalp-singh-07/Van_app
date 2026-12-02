import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// Local midnight `d` days before [now].
DateTime _daysBefore(DateTime now, int d) =>
    dayOf(now).subtract(Duration(days: d));

Consumption _interval({
  required DateTime at,
  required double days,
  required double amount,
}) => Consumption(at: at, days: days, amount: amount, priorRatePerDay: 10);

void main() {
  // Midday, so a one-day interval straddles two calendar days and the
  // fractional-overlap maths is actually exercised.
  final now = DateTime(2026, 8, 9, 12);

  group('dailySeries', () {
    test('always returns exactly the requested window, oldest first', () {
      final s = dailySeries(const [], now: now);
      expect(s, hasLength(14));
      expect(s.first.day, _daysBefore(now, 13));
      expect(s.last.day, dayOf(now));
      expect(s.every((d) => !d.measured), isTrue);
      expect(s.every((d) => d.amount == 0), isTrue);
    });

    test('a day with no interval is unmeasured, not zero use', () {
      // One interval covering only the two most recent days.
      final s = dailySeries([
        _interval(at: now, days: 2, amount: 20),
      ], now: now);

      final measured = s.where((d) => d.measured).toList();
      expect(measured, hasLength(3), reason: 'midday start clips a third day');
      // The days before it are unknown, and that is a different fact from zero.
      expect(s.take(11).every((d) => !d.measured), isTrue);
    });

    test('spreads an interval evenly across the days it covers', () {
      // Exactly 4 days ending at local midnight, so the overlap per day is
      // whole and the arithmetic is checkable by hand.
      final at = dayOf(now);
      final s = dailySeries([_interval(at: at, days: 4, amount: 40)], now: now);

      final covered = s.where((d) => d.measured).toList();
      expect(covered, hasLength(4));
      for (final d in covered) {
        expect(d.amount, closeTo(10, 1e-9));
      }
    });

    test('conserves the total amount inside the window', () {
      final s = dailySeries([
        _interval(at: now, days: 3, amount: 30),
        _interval(
          at: now.subtract(const Duration(days: 5)),
          days: 2,
          amount: 8,
        ),
      ], now: now);

      final total = s.fold(0.0, (a, d) => a + d.amount);
      expect(total, closeTo(38, 1e-6));
    });

    test('drops the part of an interval older than the window', () {
      // 100 days of interval, only 14 of which can be shown.
      final s = dailySeries([
        _interval(at: now, days: 100, amount: 1000),
      ], now: now);

      final total = s.fold(0.0, (a, d) => a + d.amount);
      // ~13.5 days of the window are covered (the last day is only half over).
      expect(total, closeTo(135, 5));
      expect(total, lessThan(1000));
    });

    test('ignores degenerate intervals rather than emitting NaN', () {
      final s = dailySeries([
        _interval(at: now, days: 0, amount: 10),
        _interval(at: now, days: double.infinity, amount: 10),
        _interval(at: now, days: 2, amount: 0),
        _interval(at: now, days: -1, amount: 10),
      ], now: now);

      expect(s.every((d) => d.amount.isFinite), isTrue);
      expect(s.every((d) => !d.measured), isTrue);
    });
  });

  group('measuredMean / deltaVsEstimate', () {
    test('mean averages only the measured days', () {
      final at = dayOf(now);
      final s = dailySeries([_interval(at: at, days: 4, amount: 40)], now: now);

      // Four measured days at 10 — not 40/14, which is what averaging over the
      // whole window would give.
      expect(measuredMean(s), closeTo(10, 1e-9));
    });

    test('mean is null with nothing measured', () {
      expect(measuredMean(dailySeries(const [], now: now)), isNull);
    });

    test('delta is the signed fraction against the estimate', () {
      final at = dayOf(now);
      final s = dailySeries([
        _interval(at: at, days: 4, amount: 32.8),
      ], now: now);

      // 8.2/day measured against a 10/day estimate → −18 %.
      expect(deltaVsEstimate(s, 10), closeTo(-0.18, 1e-9));
    });

    test('delta is null with no measurement or no estimate', () {
      final empty = dailySeries(const [], now: now);
      expect(deltaVsEstimate(empty, 10), isNull);

      final at = dayOf(now);
      final s = dailySeries([_interval(at: at, days: 4, amount: 40)], now: now);
      expect(deltaVsEstimate(s, 0), isNull);
    });
  });
}
