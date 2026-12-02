/// The ETL's normalisation, which is where P16's data quality actually lives.
///
/// Every case here is a real tagging pattern from OSM, and most of them are
/// cases where the obvious reading is wrong: a tap tagged non-potable, a
/// barrier tagged `default`, a fee tag that is absent rather than negative.
library;

import 'package:test/test.dart';
import 'package:vantera_domain/vantera_domain.dart';

final _at = DateTime.utc(2026, 8, 9);

void main() {
  group('services from tags', () {
    test('a bare dump station offers both dumps', () {
      // Absent sub-tags mean the mapper did not distinguish, not that neither
      // is there.
      expect(servicesFromTags({'amenity': 'sanitary_dump_station'}), {
        'greyDump',
        'blackDump',
      });
    });

    test('an explicit "no" sub-tag is honoured', () {
      expect(
        servicesFromTags({
          'amenity': 'sanitary_dump_station',
          'sanitary_dump_station:grey_water': 'yes',
          'sanitary_dump_station:chemical_toilet': 'no',
        }),
        {'greyDump'},
      );
    });

    test('a tap tagged non-potable is never offered as fresh water', () {
      // The single most consequential mapping in this file. `drinking_water=no`
      // is a real tag and it means what it says.
      expect(
        servicesFromTags({'man_made': 'water_tap', 'drinking_water': 'no'}),
        isEmpty,
      );
      expect(
        servicesFromTags({'amenity': 'drinking_water', 'drinking_water': 'no'}),
        isEmpty,
      );
    });

    test('an ordinary fuel station is not a propane stop', () {
      expect(servicesFromTags({'amenity': 'fuel'}), isEmpty);
      expect(servicesFromTags({'amenity': 'fuel', 'fuel:lpg': 'yes'}), {
        'propane',
      });
    });

    test('things that are not stops produce nothing', () {
      expect(servicesFromTags({'amenity': 'bench'}), isEmpty);
      expect(servicesFromTags(const {}), isEmpty);
    });

    test('a caravan site claims only what its tags say', () {
      expect(servicesFromTags({'tourism': 'caravan_site'}), isEmpty);
      expect(
        servicesFromTags({
          'tourism': 'caravan_site',
          'sanitary_dump_station': 'yes',
        }),
        containsAll(['greyDump', 'blackDump']),
      );
    });
  });

  group('height barriers', () {
    test('metres, the common form', () {
      expect(heightCmFromTags({'maxheight': '3.2'}), 320);
      expect(heightCmFromTags({'maxheight': '3.2 m'}), 320);
      expect(heightCmFromTags({'maxheight': '2,7'}), 270);
      expect(heightCmFromTags({'maxheight': '210 cm'}), 210);
    });

    test('feet and inches', () {
      expect(heightCmFromTags({'maxheight': "10'6\""}), 320);
      expect(heightCmFromTags({'maxheight': "12'"}), 366);
    });

    test('unparseable reads as unknown, never as "no barrier"', () {
      // This is the distinction the whole feature rests on. `null` means the
      // filter admits the stop *and* the UI says the barrier is unknown.
      expect(heightCmFromTags({'maxheight': 'default'}), isNull);
      expect(heightCmFromTags({'maxheight': 'none'}), isNull);
      expect(heightCmFromTags({'maxheight': 'below_default'}), isNull);
      expect(heightCmFromTags(const {}), isNull);
    });

    test('implausible values are ignored rather than believed', () {
      expect(heightCmFromTags({'maxheight': '0.4'}), isNull);
      expect(heightCmFromTags({'maxheight': '45'}), isNull);
    });

    test(
      'the physical barrier wins over a signed limit when both are present',
      () {
        expect(
          heightCmFromTags({'maxheight': '3.5', 'maxheight:physical': '3.1'}),
          350,
        );
      },
    );
  });

  group('fee', () {
    test('only fee=no means free', () {
      expect(freeFromTags({'fee': 'no'}), isTrue);
      expect(freeFromTags({'fee': 'yes'}), isFalse);
      // Absent is not free. A "free" filter that includes unknowns sends
      // people to a €12 aire.
      expect(freeFromTags(const {}), isFalse);
    });
  });

  group('records', () {
    test('an unnamed stop is named by what it does', () {
      final r = recordFromElement(
        type: 'node',
        id: 7,
        lat: 44,
        lon: 1,
        tags: {'amenity': 'sanitary_dump_station'},
        builtAt: _at,
      );
      expect(r!.name, 'Dump station');
      expect(r.id, 'osm:node/7');
      expect(r.kind, 'blackDump');
      expect(r.licence, 'ODbL-1.0');
    });

    test('a non-stop element becomes nothing', () {
      expect(
        recordFromElement(
          type: 'node',
          id: 8,
          lat: 44,
          lon: 1,
          tags: {'amenity': 'bench'},
          builtAt: _at,
        ),
        isNull,
      );
    });

    test('the id is stable across runs, so a refresh upserts', () {
      Map<String, String> tags() => {'amenity': 'drinking_water'};
      final a = recordFromElement(
        type: 'node',
        id: 9,
        lat: 44,
        lon: 1,
        tags: tags(),
        builtAt: _at,
      );
      final b = recordFromElement(
        type: 'node',
        id: 9,
        lat: 44,
        lon: 1,
        tags: tags(),
        builtAt: _at.add(const Duration(days: 30)),
      );
      expect(a!.id, b!.id);
    });
  });

  group('bundle round trip', () {
    final manifest = BundleManifest(
      region: 'Nouvelle-Aquitaine',
      builtAt: _at,
      count: 2,
      bbox: (minLat: 44.0, minLon: -1.5, maxLat: 46.0, maxLon: 1.5),
      attribution: const {'ODbL-1.0': '© OpenStreetMap contributors'},
    );

    final records = [
      recordFromElement(
        type: 'node',
        id: 1,
        lat: 44.8404,
        lon: -0.5805,
        tags: {
          'amenity': 'sanitary_dump_station',
          'name': 'Aire de Bordeaux Lac',
          'fee': 'no',
          'maxheight': '3.2',
          'opening_hours': '24/7',
        },
        builtAt: _at,
      )!,
      recordFromElement(
        type: 'node',
        id: 2,
        lat: 44.85,
        lon: -0.57,
        tags: {'amenity': 'drinking_water'},
        builtAt: _at,
      )!,
    ];

    test('what the writer writes, the reader reads', () {
      final lines = [
        encodeBundleLine(manifest),
        for (final r in records) encodeBundleLine(r),
      ].join().split('\n');

      final decoded = decodeBundle(lines);
      expect(decoded.skipped, 0);
      expect(decoded.manifest.region, 'Nouvelle-Aquitaine');
      expect(
        decoded.manifest.attribution['ODbL-1.0'],
        contains('OpenStreetMap'),
      );
      expect(decoded.records, hasLength(2));

      final first = decoded.records.first;
      expect(first.name, 'Aire de Bordeaux Lac');
      expect(first.services, {'greyDump', 'blackDump'});
      expect(first.isFree, isTrue);
      expect(first.heightBarrierCm, 320);
      expect(first.attributes['hours'], '24/7');
      expect(first.lat, closeTo(44.8404, 1e-6));
    });

    test('one corrupt row costs that row, not the region', () {
      final lines = [
        encodeBundleLine(manifest).trim(),
        '{"id":"broken"',
        encodeBundleLine(records.first).trim(),
      ];
      final decoded = decodeBundle(lines);
      expect(decoded.skipped, 1);
      expect(decoded.records, hasLength(1));
    });

    test('an unknown format version is refused, not guessed at', () {
      expect(
        () => decodeBundle(['{"format":99,"region":"x"}']),
        throwsA(isA<BundleFormatError>()),
      );
    });

    test('an empty bundle is an error', () {
      expect(() => decodeBundle(const []), throwsA(isA<BundleFormatError>()));
    });
  });
}
