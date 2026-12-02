/// OpenStreetMap in, service points out — and the interchange format between.
///
/// Both halves live here, together, on purpose. The ETL tool writes the bundle
/// and the app reads it; when the encoder and the decoder live in two packages,
/// the format drifts, and the failure mode is a silent field that stops
/// arriving rather than a crash anybody notices.
///
/// Pure Dart, so `dart test` covers it without a Flutter SDK, and so the same
/// normalisation can run server-side unchanged when there is a server.
///
/// **Licence.** OSM data is ODbL-1.0. That is share-alike: the attribution has
/// to reach the user, not just the repository, so [ServiceRecord.licence] and
/// [ServiceRecord.source] ride on every row and the detail screen prints them.
/// See `docs/data/service-sources.md` for the per-source obligations.
library;

import 'dart:convert';

/// The bundle format's version. Bumped when a field changes meaning; a reader
/// that does not recognise the version refuses the file rather than guessing.
const kBundleFormat = 1;

/// One normalised stop, in the shape the bundle carries and the database
/// stores.
class ServiceRecord {
  const ServiceRecord({
    required this.id,
    required this.name,
    required this.kind,
    required this.lat,
    required this.lon,
    required this.services,
    required this.updatedAt,
    this.isFree = false,
    this.heightBarrierCm,
    this.attributes = const {},
    this.source = 'osm',
    this.licence = 'ODbL-1.0',
  });

  /// Stable across refreshes: `osm:node/123456`. The upsert key, which is why
  /// it must come from the source rather than being generated — a bundle that
  /// minted new ids every run would duplicate the whole dataset monthly.
  final String id;
  final String name;
  final String kind;
  final double lat;
  final double lon;
  final Set<String> services;
  final bool isFree;
  final int? heightBarrierCm;

  /// Display-only fields: `cost`, `hours`, `fitting`, `pressure`, `operator`.
  final Map<String, String> attributes;

  final String source;
  final String licence;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'kind': kind,
    // Rounded to six decimals — about 10 cm, far finer than any of this data
    // actually is, and it halves the bundle size against full doubles.
    'lat': double.parse(lat.toStringAsFixed(6)),
    'lon': double.parse(lon.toStringAsFixed(6)),
    'services': services.toList()..sort(),
    if (isFree) 'free': true,
    if (heightBarrierCm != null) 'maxHeightCm': heightBarrierCm,
    if (attributes.isNotEmpty) 'attrs': attributes,
    'source': source,
    'licence': licence,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  static ServiceRecord fromJson(Map<String, Object?> j) => ServiceRecord(
    id: j['id']! as String,
    name: j['name']! as String,
    kind: j['kind']! as String,
    lat: (j['lat']! as num).toDouble(),
    lon: (j['lon']! as num).toDouble(),
    services: {...?(j['services'] as List?)?.cast<String>()},
    isFree: j['free'] as bool? ?? false,
    heightBarrierCm: (j['maxHeightCm'] as num?)?.toInt(),
    attributes: {...?(j['attrs'] as Map?)?.cast<String, String>()},
    source: j['source'] as String? ?? 'osm',
    licence: j['licence'] as String? ?? 'ODbL-1.0',
    updatedAt: DateTime.parse(j['updatedAt']! as String),
  );
}

/// The bundle's first line: what is in it, where it came from, and who has to
/// be credited.
class BundleManifest {
  const BundleManifest({
    required this.region,
    required this.builtAt,
    required this.count,
    required this.bbox,
    required this.attribution,
    this.format = kBundleFormat,
  });

  final String region;
  final DateTime builtAt;
  final int count;

  /// minLat, minLon, maxLat, maxLon.
  final ({double minLat, double minLon, double maxLat, double maxLon}) bbox;

  /// Licence id → the credit line that must be shown. Printed on the map's
  /// attribution control and on every detail screen.
  final Map<String, String> attribution;

  final int format;

  Map<String, Object?> toJson() => {
    'format': format,
    'region': region,
    'builtAt': builtAt.toUtc().toIso8601String(),
    'count': count,
    'bbox': [bbox.minLat, bbox.minLon, bbox.maxLat, bbox.maxLon],
    'attribution': attribution,
  };

  static BundleManifest fromJson(Map<String, Object?> j) {
    final format = (j['format'] as num?)?.toInt() ?? 0;
    if (format != kBundleFormat) {
      throw BundleFormatError('unsupported bundle format $format');
    }
    final box = (j['bbox']! as List).cast<num>();
    return BundleManifest(
      format: format,
      region: j['region']! as String,
      builtAt: DateTime.parse(j['builtAt']! as String),
      count: (j['count']! as num).toInt(),
      bbox: (
        minLat: box[0].toDouble(),
        minLon: box[1].toDouble(),
        maxLat: box[2].toDouble(),
        maxLon: box[3].toDouble(),
      ),
      attribution: {...?(j['attribution'] as Map?)?.cast<String, String>()},
    );
  }
}

class BundleFormatError implements Exception {
  const BundleFormatError(this.reason);
  final String reason;
  @override
  String toString() => 'BundleFormatError: $reason';
}

/// A bundle is newline-delimited JSON: the manifest, then one record per line.
///
/// NDJSON rather than one big array because the reader streams it. A region
/// with 40,000 stops is a 12 MB array that has to be fully in memory before the
/// first row can be written, on a phone, in a lay-by.
String encodeBundleLine(Object value) =>
    '${jsonEncode(value is ServiceRecord ? value.toJson() : (value as BundleManifest).toJson())}\n';

/// Decode a bundle from its lines. The first non-empty line must be the
/// manifest.
///
/// A record that does not parse is skipped and counted, not fatal: one bad row
/// in a 40,000-row refresh should cost the user that row, not the region.
({BundleManifest manifest, List<ServiceRecord> records, int skipped})
decodeBundle(Iterable<String> lines) {
  BundleManifest? manifest;
  final records = <ServiceRecord>[];
  var skipped = 0;

  for (final raw in lines) {
    final line = raw.trim();
    if (line.isEmpty) continue;

    if (manifest == null) {
      manifest = BundleManifest.fromJson(
        jsonDecode(line) as Map<String, Object?>,
      );
      continue;
    }
    try {
      records.add(
        ServiceRecord.fromJson(jsonDecode(line) as Map<String, Object?>),
      );
    } on Object {
      skipped++;
    }
  }

  if (manifest == null) throw const BundleFormatError('empty bundle');
  return (manifest: manifest, records: records, skipped: skipped);
}

// ── OSM normalisation ───────────────────────────────────────────────────────

/// Which services an OSM element offers, from its tags.
///
/// Returns empty for anything that is not a stop this app cares about, which is
/// how the ETL filters: a query that over-fetches and a normaliser that returns
/// nothing is cheaper to maintain than an Overpass query that has to be exactly
/// right.
Set<String> servicesFromTags(Map<String, String> t) {
  final out = <String>{};

  // Dump stations. `sanitary_dump_station` is the canonical amenity; the
  // `:grey_water`/`:chemical_toilet` sub-tags say which halves are there, and
  // absent sub-tags mean the mapper did not distinguish, not that both are
  // missing — so a bare dump station counts as both.
  final isDump =
      t['amenity'] == 'sanitary_dump_station' ||
      t['sanitary_dump_station'] == 'yes';
  if (isDump) {
    final grey = t['sanitary_dump_station:grey_water'];
    final black = t['sanitary_dump_station:chemical_toilet'];
    if (grey == null && black == null) {
      out.addAll(['greyDump', 'blackDump']);
    } else {
      if (grey != 'no') out.add('greyDump');
      if (black != 'no') out.add('blackDump');
    }
  }
  if (t['waste_disposal'] == 'chemical_toilet') out.add('blackDump');

  // Potable water. `drinking_water=no` is a real and important tag — a tap
  // explicitly marked non-potable must never be offered as fresh water.
  final potable = t['drinking_water'] ?? t['drinking_water:legal'];
  if (potable != 'no') {
    if (t['amenity'] == 'drinking_water' ||
        t['amenity'] == 'water_point' ||
        t['man_made'] == 'water_tap' ||
        t['man_made'] == 'water_well' && potable == 'yes' ||
        potable == 'yes' && t['amenity'] == 'fountain') {
      out.add('water');
    }
  }

  // LPG. Only where it is actually sold: an ordinary fuel station is not a
  // propane stop, and offering one is a wasted detour with a locked pump at
  // the end of it.
  if (t['fuel:lpg'] == 'yes' ||
      t['amenity'] == 'gas' ||
      t['shop'] == 'gas' ||
      t['fuel:propane'] == 'yes') {
    out.add('propane');
  }

  // Shore power.
  if (t['amenity'] == 'charging_station' && t['motorcar'] != 'yes' ||
      t['power_supply'] == 'yes' ||
      t['socket:schuko'] != null ||
      t['socket:cee_blue'] != null) {
    out.add('electric');
  }

  // Aires and caravan sites usually offer the lot, but only claim what the
  // tags actually say — inventing services is how a 300 km detour ends at a
  // barrier.
  if (t['tourism'] == 'caravan_site' && t['sanitary_dump_station'] == 'yes') {
    out.addAll(['greyDump', 'blackDump']);
  }

  return out;
}

/// The service that names the stop. Dump capability wins, because that is the
/// scarcest and the one people plan around.
String dominantKind(Set<String> services) {
  for (final k in ['blackDump', 'greyDump', 'water', 'electric', 'propane']) {
    if (services.contains(k)) return k;
  }
  return 'water';
}

/// A height barrier in centimetres, or null for unknown.
///
/// OSM's `maxheight` is metres by default but is written a dozen ways in
/// practice. Anything unparseable — `maxheight=default`, `maxheight=none` —
/// comes back null, which reads as *unknown* rather than as *no barrier*, and
/// that distinction is the difference between a wasted detour and a damaged
/// roof.
int? heightCmFromTags(Map<String, String> t) {
  for (final key in ['maxheight', 'maxheight:physical', 'height']) {
    final raw = t[key]?.trim().toLowerCase();
    if (raw == null || raw.isEmpty) continue;

    // Feet and inches: 10'6" or 10'6 or 10 ft.
    final imperial = RegExp(r"^(\d+)\s*(?:'|ft|feet)\s*(\d+)?").firstMatch(raw);
    if (imperial != null) {
      final feet = int.parse(imperial.group(1)!);
      final inches = int.tryParse(imperial.group(2) ?? '') ?? 0;
      return ((feet * 12 + inches) * 2.54).round();
    }

    final metric = RegExp(r'^(\d+(?:[.,]\d+)?)\s*(m|cm)?$').firstMatch(raw);
    if (metric == null) continue;
    final value = double.parse(metric.group(1)!.replaceAll(',', '.'));
    final cm = metric.group(2) == 'cm' ? value : value * 100;
    // A "barrier" under a metre or over ten is a mis-tag, not a gantry.
    if (cm < 100 || cm > 1000) continue;
    return cm.round();
  }
  return null;
}

/// Free at the point of use.
///
/// `fee=no` is the only positive statement of free there is. An absent `fee`
/// tag means nobody said, and nobody said is not free — a "free" filter that
/// includes unknowns is a filter that sends people to a €12 aire.
bool freeFromTags(Map<String, String> t) =>
    t['fee'] == 'no' || t['fee:conditional']?.startsWith('no') == true;

/// Display-only attributes, in the keys the detail screen reads.
Map<String, String> attributesFromTags(Map<String, String> t) {
  final out = <String, String>{};
  void put(String key, String? value) {
    if (value != null && value.trim().isNotEmpty) out[key] = value.trim();
  }

  put('cost', t['charge'] ?? t['fee:amount']);
  put('hours', t['opening_hours']);
  put('fitting', t['water_point:fitting'] ?? t['couplings']);
  put('pressure', t['water_pressure']);
  put('operator', t['operator']);
  put('access', t['access']);
  return out;
}

/// One OSM element → one record, or null if it is not a stop.
///
/// [type] is 'node' | 'way' | 'relation' and [id] the OSM id; together they
/// make the stable [ServiceRecord.id].
ServiceRecord? recordFromElement({
  required String type,
  required int id,
  required double lat,
  required double lon,
  required Map<String, String> tags,
  required DateTime builtAt,
}) {
  final services = servicesFromTags(tags);
  if (services.isEmpty) return null;

  return ServiceRecord(
    id: 'osm:$type/$id',
    // An unnamed dump station is the common case and must still be usable. The
    // fallback names it by what it does, not "Unnamed" — the user is reading a
    // list of stops, not a list of gaps in the data.
    name: tags['name'] ?? tags['operator'] ?? _defaultName(services),
    kind: dominantKind(services),
    lat: lat,
    lon: lon,
    services: services,
    isFree: freeFromTags(tags),
    heightBarrierCm: heightCmFromTags(tags),
    attributes: attributesFromTags(tags),
    updatedAt: builtAt,
  );
}

String _defaultName(Set<String> services) {
  if (services.contains('blackDump') || services.contains('greyDump')) {
    return 'Dump station';
  }
  if (services.contains('water')) return 'Water point';
  if (services.contains('propane')) return 'LPG';
  return 'Hook-up';
}
