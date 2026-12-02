/// Geohash, encode only.
///
/// The forecast cache is keyed by cell rather than by coordinate for two
/// reasons, and neither is compression:
///
///  * **A cache hit has to be possible.** Two coordinates are never equal, so a
///    cache keyed on one is a cache that never hits. A cell is a key that a van
///    parked in the same valley two days running actually shares.
///  * **A cell is coarse by construction.** The forecast table is the one place
///    a position is stored against something other than a classified day, and
///    five characters is ~5 km — the same privacy argument `coarsen` makes for
///    `DayContexts`, made in a different unit because the unit here has to be a
///    string primary key.
///
/// Decode is not here. Nothing needs it: the cell is a key, and the latitude
/// the solar model wants comes from the profile, which has it exactly.
library;

import 'package:vantera_domain/vantera_domain.dart' show coarsen;

/// The standard geohash alphabet: base 32, with a, i, l and o removed so a
/// hash cannot be misread aloud.
const _alphabet = '0123456789bcdefghjkmnpqrstuvwxyz';

/// The forecast cache's key for a position.
///
/// Coarsens first, then hashes. One function, because the write path rounds
/// before it asks the provider and the read path must land on the same string —
/// hashing the raw coordinate on one side and the rounded one on the other
/// would miss whenever the van sat near a cell boundary, which is a cache that
/// works everywhere except where you notice.
String forecastCell(double lat, double lon) =>
    geohash(coarsen(lat), coarsen(lon));

/// Encode ([lat], [lon]) to a [precision]-character geohash.
///
/// Five characters is ±2.4 km of latitude and ±2.4 km of longitude at the
/// equator — one weather cell, and the same order as the ~5 km resolution of
/// the forecast models underneath the provider. Asking for more precision than
/// the data has would just be asking for more cache misses.
String geohash(double lat, double lon, {int precision = 5}) {
  var latMin = -90.0, latMax = 90.0;
  var lonMin = -180.0, lonMax = 180.0;

  final out = StringBuffer();
  var bit = 0;
  var index = 0;
  var evenBit = true; // longitude first, then alternating

  while (out.length < precision) {
    if (evenBit) {
      final mid = (lonMin + lonMax) / 2;
      if (lon >= mid) {
        index = index * 2 + 1;
        lonMin = mid;
      } else {
        index *= 2;
        lonMax = mid;
      }
    } else {
      final mid = (latMin + latMax) / 2;
      if (lat >= mid) {
        index = index * 2 + 1;
        latMin = mid;
      } else {
        index *= 2;
        latMax = mid;
      }
    }
    evenBit = !evenBit;

    if (++bit == 5) {
      out.write(_alphabet[index]);
      bit = 0;
      index = 0;
    }
  }
  return out.toString();
}
// x
