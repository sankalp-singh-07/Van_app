import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

final _now = DateTime.utc(2026, 8, 9, 12);

ServicePoint _p({
  String id = 'p',
  Set<String> services = const {'water'},
  bool isFree = false,
  int? barrier,
  DateTime? confirmed,
  DateTime? blocked,
  double lat = 45,
  double lon = 1,
}) => ServicePoint(
  id: id,
  name: id,
  kind: services.isEmpty ? 'water' : services.first,
  lat: lat,
  lon: lon,
  services: services,
  isFree: isFree,
  heightBarrierCm: barrier,
  lastConfirmedAt: confirmed,
  blockedAt: blocked,
);

void main() {
  test('the default filter admits everything', () {
    const f = ServiceFilter();
    expect(f.isEmpty, isTrue);
    expect(f.admits(_p()), isTrue);
    expect(f.admits(_p(blocked: _now)), isTrue);
    expect(f.admits(_p(barrier: 180)), isTrue);
  });

  group('height barrier', () {
    test('a known barrier lower than the van excludes it', () {
      expect(
        const ServiceFilter(vanHeightCm: 310).admits(_p(barrier: 210)),
        isFalse,
      );
    });

    test('a known barrier the van clears admits it', () {
      expect(
        const ServiceFilter(vanHeightCm: 210).admits(_p(barrier: 310)),
        isTrue,
      );
      // Exactly equal fits. A 3.1 m gantry takes a 3.1 m van, and rounding it
      // out would hide the one stop that was measured precisely.
      expect(
        const ServiceFilter(vanHeightCm: 310).admits(_p(barrier: 310)),
        isTrue,
      );
    });

    test('an unknown barrier is admitted, not guessed at', () {
      // The alternative — treating unknown as "does not fit" — hides most of
      // Europe, because most of Europe has never been measured. The UI says
      // "barrier not known" instead.
      expect(const ServiceFilter(vanHeightCm: 310).admits(_p()), isTrue);
    });

    test('a user who has not told us their height sees everything', () {
      expect(const ServiceFilter().admits(_p(barrier: 150)), isTrue);
    });
  });

  group('services', () {
    test('all required services must be present, not any', () {
      final aire = _p(services: {'water', 'greyDump', 'blackDump'});
      final tap = _p(services: {'water'});
      const f = ServiceFilter(services: {'water', 'greyDump'});
      expect(f.admits(aire), isTrue);
      expect(f.admits(tap), isFalse);
    });

    test('a point with no service set falls back to its kind', () {
      final legacy = _p(services: const {});
      expect(const ServiceFilter(services: {'water'}).admits(legacy), isTrue);
      expect(
        const ServiceFilter(services: {'propane'}).admits(legacy),
        isFalse,
      );
    });

    test('a multi-service point is found under each of its services', () {
      final aire = _p(services: {'water', 'greyDump'});
      expect(aire.serves('water'), isTrue);
      expect(aire.serves('grey'), isTrue);
      expect(aire.serves('propane'), isFalse);
    });
  });

  group('freshness and blocking', () {
    test('blocked points are shown by default', () {
      expect(const ServiceFilter().admits(_p(blocked: _now)), isTrue);
    });

    test('and hidden on request', () {
      const f = ServiceFilter(hideBlocked: true);
      expect(f.admits(_p(blocked: _now)), isFalse);
      expect(f.admits(_p()), isTrue);
    });

    test('a freshness window drops stale and never-confirmed points', () {
      final f = ServiceFilter(staleAfter: const Duration(days: 30), now: _now);
      expect(
        f.admits(_p(confirmed: _now.subtract(const Duration(days: 3)))),
        isTrue,
      );
      expect(
        f.admits(_p(confirmed: _now.subtract(const Duration(days: 90)))),
        isFalse,
      );
      expect(f.admits(_p()), isFalse);
    });
  });

  group('route corridor', () {
    // Bordeaux → Toulouse, roughly.
    const from = (lat: 44.84, lon: -0.58);
    const to = (lat: 43.60, lon: 1.44);
    const route = RouteCorridor([from, to], widthKm: 15);

    test('a stop on the line is on route', () {
      // Agen, near enough the midpoint.
      expect(route.contains(44.20, 0.62), isTrue);
    });

    test('a stop well off the line is not', () {
      // Limoges, a long way north.
      expect(route.contains(45.83, 1.26), isFalse);
    });

    test('a stop beyond the destination is not on route', () {
      // This is what plain cross-track distance gets wrong: Narbonne sits
      // almost exactly on the *extended* great circle past Toulouse, so an
      // unclamped corridor calls a 150 km overshoot "on the way".
      expect(route.contains(43.18, 3.00), isFalse);
    });

    test('a stop behind the start is not on route either', () {
      expect(route.contains(45.60, -1.90), isFalse);
    });

    test('a corridor with no direction admits everything', () {
      expect(const RouteCorridor([from]).contains(0, 0), isTrue);
      expect(const RouteCorridor([]).contains(0, 0), isTrue);
    });

    test('the filter uses it', () {
      const f = ServiceFilter(corridor: route);
      expect(f.admits(_p(lat: 44.20, lon: 0.62)), isTrue);
      expect(f.admits(_p(lat: 45.83, lon: 1.26)), isFalse);
    });
  });

  test('rankByDetour applies the filter before the geometry', () {
    final points = [
      _p(id: 'fits', lat: 45.01, lon: 1, barrier: 400),
      _p(id: 'too-low', lat: 45.001, lon: 1, barrier: 200),
    ];
    final ranked = rankByDetour(
      points,
      lat: 45,
      lon: 1,
      resourceKey: 'water',
      filter: const ServiceFilter(vanHeightCm: 300),
    );
    expect(ranked.map((r) => r.point.id), ['fits']);
  });
}
