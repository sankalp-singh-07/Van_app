import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

ServicePoint _p(
  String id,
  double lat,
  double lon, [
  String kind = 'greyDump',
]) => ServicePoint(id: id, name: id, kind: kind, lat: lat, lon: lon);

void main() {
  group('haversineKm', () {
    test('is zero for the same point', () {
      expect(haversineKm(45, 1, 45, 1), 0);
    });

    test('one degree of latitude is about 111 km anywhere', () {
      expect(haversineKm(0, 0, 1, 0), closeTo(111.19, 0.1));
      expect(haversineKm(60, 30, 61, 30), closeTo(111.19, 0.1));
    });

    test('a degree of longitude shrinks with latitude', () {
      expect(haversineKm(0, 0, 0, 1), closeTo(111.19, 0.1));
      expect(haversineKm(60, 0, 60, 1), closeTo(55.6, 0.2));
    });
  });

  group('servesResource', () {
    test('grey is relieved by both grey and black dumps', () {
      expect(servesResource('greyDump', 'grey'), isTrue);
      expect(servesResource('blackDump', 'grey'), isTrue);
    });

    test('a water tap does not relieve a full grey tank', () {
      expect(servesResource('water', 'grey'), isFalse);
    });

    test('an unknown pairing is false, not a crash', () {
      expect(servesResource('nonsense', 'grey'), isFalse);
      expect(servesResource('water', 'nonsense'), isFalse);
    });
  });

  group('rankByDetour', () {
    test('with no destination, detour is there-and-back', () {
      final r = rankByDetour([_p('a', 45.1, 1)], lat: 45, lon: 1);
      expect(r, hasLength(1));
      expect(r.single.detourKm, closeTo(r.single.directKm * 2, 1e-9));
    });

    test('ranks a point on the route ahead of a nearer one behind', () {
      // Heading north. `ahead` is 10 km further along; `behind` is 3 km back.
      final ahead = _p('ahead', 45.09, 1);
      final behind = _p('behind', 44.973, 1);

      final r = rankByDetour(
        [behind, ahead],
        lat: 45,
        lon: 1,
        towardLat: 45.5,
        towardLon: 1,
      );

      expect(r.first.point.id, 'ahead');
      // The nearer point is the one that costs more — this is the whole reason
      // the ranking is not by distance.
      expect(r.first.directKm, greaterThan(r.last.directKm));
      expect(r.first.detourKm, lessThan(r.last.detourKm));
    });

    test('a point exactly on the route costs nothing, never less', () {
      final r = rankByDetour(
        [_p('on-route', 45.25, 1)],
        lat: 45,
        lon: 1,
        towardLat: 45.5,
        towardLon: 1,
      );
      expect(r.single.detourKm, closeTo(0, 1e-6));
      expect(r.single.detourKm, greaterThanOrEqualTo(0));
    });

    test('filters to points that relieve the given resource', () {
      final r = rankByDetour(
        [_p('tap', 45.01, 1, 'water'), _p('dump', 45.02, 1)],
        lat: 45,
        lon: 1,
        resourceKey: 'grey',
      );
      expect(r.map((x) => x.point.id), ['dump']);
    });

    test('drops anything beyond the detour budget', () {
      final r = rankByDetour(
        [_p('far', 47, 1)],
        lat: 45,
        lon: 1,
        maxDetourKm: 120,
      );
      expect(r, isEmpty);
    });

    test('ties break on id, so the first row never reshuffles', () {
      final a = _p('a', 45.1, 1);
      final b = _p('b', 45.1, 1);
      expect(rankByDetour([b, a], lat: 45, lon: 1).first.point.id, 'a');
      expect(rankByDetour([a, b], lat: 45, lon: 1).first.point.id, 'a');
    });

    test('detourMinutes reports the cost of the detour, not the trip', () {
      final r = rankByDetour([_p('a', 45.1, 1)], lat: 45, lon: 1).single;
      // ~11.1 km there and back at 50 km/h.
      expect(r.detourMinutes(), closeTo(27, 1));
    });
  });
}
