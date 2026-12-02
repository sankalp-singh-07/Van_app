import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vantera/app/clock.dart';
import 'package:vantera/app/data_providers.dart';
import 'package:vantera/app/flags.dart';
import 'package:vantera/app/forecast_providers.dart';
import 'package:vantera/app/providers.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// The drive time the phone has been measuring all along, finally reaching the
/// number on screen — and, more importantly, every way it is prevented from
/// doing so.
///
/// The change is net safety-positive: the 0.5 h/day default credits a parked
/// van roughly 207 Wh a day of alternator charge it never received, and telling
/// someone they have more power than they do is the error that flattens a
/// battery. But the risk runs the other way — a phone on a ferry or in a
/// friend's car is motion the van never made — so the guards matter more than
/// the feature, and each one is asserted here against the *displayed*
/// conditions rather than against the helper.
void main() {
  final today = DateTime.utc(2026, 8, 17);

  setUp(() => Flags.instance = Flags());
  tearDown(() => Flags.instance = Flags());

  Map<DateTime, DayContext> drivingDays(int count, {double km = 300}) => {
    for (var d = 0; d < count; d++)
      today.subtract(Duration(days: d)): DayContext.from(
        day: today.subtract(Duration(days: d)),
        kilometres: km,
        fixes: 4,
      ),
  };

  ProviderContainer containerWith({
    Map<DateTime, DayContext> days = const {},
    bool passiveObservation = true,
  }) {
    final c = ProviderContainer(
      overrides: [
        vanStateProvider.overrideWith(
          () => _FixedVan(VanState(passiveObservation: passiveObservation)),
        ),
        dayContextsProvider.overrideWith((ref) => Stream.value(days)),
      ],
    );
    c
        .read(nowProvider.notifier)
        .setForTesting(today.add(const Duration(hours: 9)));
    // Resolve the stream before anything reads through it.
    c.listen(dayContextsProvider, (_, _) {});
    return c;
  }

  const fallback = Conditions();

  test('with nothing observed, the number is exactly what it was', () {
    final c = containerWith();
    addTearDown(c.dispose);
    expect(
      c.read(conditionsProvider).driveHoursPerDay,
      fallback.driveHoursPerDay,
    );
  });

  test('the kill switch restores the old behaviour outright', () async {
    final c = containerWith(days: drivingDays(5));
    addTearDown(c.dispose);
    await c.read(dayContextsProvider.future);

    // On: the observation is used.
    expect(
      c.read(conditionsProvider).driveHoursPerDay,
      isNot(fallback.driveHoursPerDay),
    );

    // Off: bit-identical to the constant, without a release.
    Flags.instance.applyRemote('{"observedDriveHours": false}');
    c.invalidate(observedDriveHoursProvider);
    expect(
      c.read(conditionsProvider).driveHoursPerDay,
      fallback.driveHoursPerDay,
    );
  });

  test(
    'passive observation off means we do not use what we already saw',
    () async {
      // The switch says "stop watching where I am". Continuing to compute from
      // the days already on disk would honour the letter and not the request.
      final c = containerWith(days: drivingDays(5), passiveObservation: false);
      addTearDown(c.dispose);
      await c.read(dayContextsProvider.future);

      expect(
        c.read(conditionsProvider).driveHoursPerDay,
        fallback.driveHoursPerDay,
      );
    },
  );

  test('days outside the trailing fortnight do not count', () async {
    final old = {
      for (var d = 20; d < 25; d++)
        today.subtract(Duration(days: d)): DayContext.from(
          day: today.subtract(Duration(days: d)),
          kilometres: 300,
          fixes: 4,
        ),
    };
    final c = containerWith(days: old);
    addTearDown(c.dispose);
    await c.read(dayContextsProvider.future);

    expect(
      c.read(conditionsProvider).driveHoursPerDay,
      fallback.driveHoursPerDay,
    );
  });

  test('a travelling week reaches the number', () async {
    final c = containerWith(days: drivingDays(5));
    addTearDown(c.dispose);
    await c.read(dayContextsProvider.future);

    expect(
      c.read(conditionsProvider).driveHoursPerDay,
      closeTo(300 / 65, 1e-9),
    );
  });

  test('and the seven-day plan runs on the same figure as the hero', () async {
    // The failure this repo guards against everywhere else: two screens
    // computing the same thing and disagreeing. `simulateDays` builds its own
    // `Conditions`, so it has to be handed the observation too.
    final c = containerWith(days: drivingDays(5));
    addTearDown(c.dispose);
    await c.read(dayContextsProvider.future);

    expect(
      c.read(weekPlanProvider).days.first.autonomy.byKey('power').breakdown,
      c.read(autonomyProvider).byKey('power').breakdown,
    );
  });
}

/// `vanStateProvider` is a notifier that loads from the database; this replaces
/// it with a fixed answer so the test is about the drive time and nothing else.
class _FixedVan extends VanNotifier {
  _FixedVan(this._van);

  final VanState _van;

  @override
  VanState build() => _van;
}
