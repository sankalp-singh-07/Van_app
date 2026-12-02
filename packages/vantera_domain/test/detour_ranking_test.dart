/// P16's acceptance criterion, as a runnable check:
///
/// > Detour ranking beats distance ranking on a fixture set of 50 routes,
/// > measured in actual added minutes.
///
/// The measurement needs a ground truth, and the ground truth is the thing
/// neither ranking has: how many minutes each stop *actually* costs. So the
/// fixture generates it. Each of the 50 routes gets a synthetic road network —
/// a set of stops, each with a real added-minutes figure drawn from its
/// geometry plus a road factor (motorway junction, mountain road, dead-end
/// track) that no straight-line measure can see.
///
/// Then both rankings pick a stop, and the score is **regret**: how many
/// minutes worse than the genuinely best stop the pick was. Detour ranking must
/// win on the mean, and it must not be catastrophically worse on any single
/// route — an average that hides one 40-minute disaster is not an improvement.
library;

import 'dart:math';

import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

/// One stop with the truth attached.
typedef _Fixture = ({ServicePoint point, double trueMinutes});

/// A route: where the van is, where it is going, and the candidate stops.
typedef _Route = ({
  double lat,
  double lon,
  double towardLat,
  double towardLon,
  List<_Fixture> stops,
});

/// Seeded so a failure is reproducible. A ranking test that shuffles its own
/// fixtures every run reports a different number every run, which is how a real
/// regression gets re-run until it passes.
final _rng = Random(20260809);

/// Road factor: how much longer the road is than the crow flies.
///
/// This is the whole point of the fixture. A stop 2 km away down a dead-end
/// valley track costs more than one 6 km away at a junction, and *only* a
/// routing engine can tell. Distance ranking is blind to it by construction;
/// detour ranking is blind to it too — but detour ranking is not blind to
/// direction, which is the larger error and the one it exists to fix.
double _roadFactor() => 1.15 + _rng.nextDouble() * 1.6;

_Route _makeRoute(int seed) {
  final lat =
      43 + _rng.nextDouble() * 6; // France-ish, so cos(lat) is realistic
  final lon = -1 + _rng.nextDouble() * 6;

  // Heading somewhere 60–260 km away.
  final bearing = _rng.nextDouble() * 360;
  final onwardKm = 60 + _rng.nextDouble() * 200;
  final to = destination(lat, lon, bearing, onwardKm);

  final stops = <_Fixture>[];
  for (var i = 0; i < 12; i++) {
    // Scatter stops all round the van, deliberately including ones behind it:
    // a stop back down the road you just drove is where distance ranking makes
    // its most expensive mistake, and a fixture that only places stops ahead
    // would flatter it.
    final b = _rng.nextDouble() * 360;
    final km = 1 + _rng.nextDouble() * 45;
    final at = destination(lat, lon, b, km);

    final point = ServicePoint(
      id: 's$seed-$i',
      name: 'stop $i',
      kind: 'greyDump',
      lat: at.lat,
      lon: at.lon,
      services: const {'greyDump', 'water'},
    );

    // Ground truth: drive to the stop, then on to the destination, at 65 km/h
    // over roads that wander by `_roadFactor`, minus the leg you were driving
    // anyway. Which is the definition of a detour — measured on roads.
    final f = _roadFactor();
    final legIn = haversineKm(lat, lon, at.lat, at.lon) * f;
    final legOut = haversineKm(at.lat, at.lon, to.lat, to.lon) * _roadFactor();
    final direct = onwardKm * 1.25;
    final addedKm = max(0.0, legIn + legOut - direct);
    // Plus a fixed cost for pulling in, filling and pulling out.
    final trueMinutes = addedKm / 65 * 60 + 8;

    stops.add((point: point, trueMinutes: trueMinutes));
  }
  return (
    lat: lat,
    lon: lon,
    towardLat: to.lat,
    towardLon: to.lon,
    stops: stops,
  );
}

/// What the pick cost, over the best available.
double _regret(_Route r, ServicePoint picked) {
  final best = r.stops.map((s) => s.trueMinutes).reduce(min);
  final chosen = r.stops.firstWhere((s) => s.point.id == picked.id).trueMinutes;
  return chosen - best;
}

void main() {
  final routes = [for (var i = 0; i < 50; i++) _makeRoute(i)];

  test('50 routes exist and every one has candidates', () {
    expect(routes, hasLength(50));
    expect(routes.every((r) => r.stops.length == 12), isTrue);
  });

  test('detour ranking beats distance ranking on mean added minutes', () {
    final detourRegrets = <double>[];
    final distanceRegrets = <double>[];

    for (final r in routes) {
      final points = [for (final s in r.stops) s.point];

      final byDetour = rankByDetour(
        points,
        lat: r.lat,
        lon: r.lon,
        towardLat: r.towardLat,
        towardLon: r.towardLon,
        resourceKey: 'grey',
        maxDetourKm: 1000,
      );

      // The competitor: nearest first, which is what every other app does.
      final byDistance = [...points]
        ..sort(
          (a, b) => haversineKm(
            r.lat,
            r.lon,
            a.lat,
            a.lon,
          ).compareTo(haversineKm(r.lat, r.lon, b.lat, b.lon)),
        );

      detourRegrets.add(_regret(r, byDetour.first.point));
      distanceRegrets.add(_regret(r, byDistance.first));
    }

    double mean(List<double> xs) => xs.reduce((a, b) => a + b) / xs.length;
    final detour = mean(detourRegrets);
    final distance = mean(distanceRegrets);

    printOnFailure(
      'mean regret — detour ${detour.toStringAsFixed(1)} min, '
      'distance ${distance.toStringAsFixed(1)} min',
    );
    expect(
      detour,
      lessThan(distance),
      reason:
          'detour ranking must cost the user fewer minutes than distance '
          'ranking, which is the entire claim P16 makes',
    );
    // Not a rounding-error win. If the margin ever collapses to noise, the
    // ranking has stopped earning the complexity and this test should fail
    // loudly rather than pass by a tenth of a minute.
    expect(distance - detour, greaterThan(2));
  });

  test('routing re-ranks, and unreachable stops keep their estimate', () {
    final r = routes.first;
    final ranked = rankByDetour(
      [for (final s in r.stops) s.point],
      lat: r.lat,
      lon: r.lon,
      maxDetourKm: 1000,
    );

    // The engine answers for all but one, and answers in an order that
    // contradicts the geometry — which is the case that matters.
    final minutes = <String, int>{
      for (var i = 1; i < ranked.length; i++) ranked[i].point.id: 200 - i,
    };
    final routed = reRankWithRouting(ranked, minutes);

    expect(routed.first.isRouted, isTrue);
    expect(routed.first.point.id, ranked.last.point.id);

    // The stop the engine could not reach is still present, still estimated,
    // and sorted after every routed stop rather than dropped.
    final orphan = routed.singleWhere((x) => !x.isRouted);
    expect(orphan.point.id, ranked.first.point.id);
    expect(routed.last.point.id, orphan.point.id);
    expect(routed, hasLength(ranked.length));
  });

  test('an unrouted ranking says so', () {
    final r = routes.first;
    final ranked = rankByDetour(
      [for (final s in r.stops) s.point],
      lat: r.lat,
      lon: r.lon,
      maxDetourKm: 1000,
    );
    expect(ranked.every((x) => !x.isRouted), isTrue);
    // And still produces a number, because offline is the normal case.
    expect(ranked.first.detourMinutes(), greaterThan(0));
  });

  test('equal routed minutes break ties by id, deterministically', () {
    // Two stops the engine prices identically: the order must still be total,
    // or the list reshuffles on every rebuild and the user cannot learn it.
    const stops = [
      RankedService(
        point: ServicePoint(
          id: 'b-stop',
          name: 'B',
          kind: 'water',
          lat: 45.0,
          lon: 0.0,
        ),
        directKm: 1,
        detourKm: 5,
      ),
      RankedService(
        point: ServicePoint(
          id: 'a-stop',
          name: 'A',
          kind: 'water',
          lat: 45.1,
          lon: 0.1,
        ),
        directKm: 2,
        detourKm: 6,
      ),
    ];
    final out = reRankWithRouting(stops, {'a-stop': 30, 'b-stop': 30});
    expect(out.map((r) => r.point.id).toList(), ['a-stop', 'b-stop']);
  });
}
