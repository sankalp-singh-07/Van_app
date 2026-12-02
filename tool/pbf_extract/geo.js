// Shared routing geometry: bboxes (legacy single-unit mode) and polygons
// (bulk multi-unit mode). One definition, required by the partitioner and
// both auditors — no drift.
//
// A bbox rectangle cannot represent island archipelagos: antimeridian spans
// degenerate to full-longitude bands (kiribati/tuvalu lon -180..180) and
// multi-part .poly min/max covers ocean plus other units (australia lon 68,
// fiji all longitudes). Routing MUST use polygon rings; rectangles remain
// only for single-unit parity runs and as a fallback when no .poly resolves.
'use strict';

function parseBbox(s) {
  const p = String(s).split(',').map(Number);
  if (p.length !== 4 || p.some((v) => !Number.isFinite(v))) {
    throw new Error(`bad bbox '${s}' (want s,w,n,e)`);
  }
  return { s: p[0], w: p[1], n: p[2], e: p[3] };
}

function insideBbox(box, lat, lon) {
  if (!Number.isFinite(lat) || !Number.isFinite(lon)) return false;
  if (lat < box.s || lat > box.n) return false;
  if (box.w <= box.e) return lon >= box.w && lon <= box.e;
  return lon >= box.w || lon <= box.e; // antimeridian wrap
}

// Unwrap a ring that crosses the antimeridian (lon span > 180): shift
// negative longitudes up by 360 so ray casting sees one continuous ring.
// Returns { ring, shifted } — callers must shift the test longitude the
// same way when shifted is true.
function unwrapRing(ring) {
  let min = Infinity;
  let max = -Infinity;
  for (const pt of ring) {
    if (pt[0] < min) min = pt[0];
    if (pt[0] > max) max = pt[0];
  }
  if (max - min > 180) {
    return { ring: ring.map(([lo, la]) => [lo < 0 ? lo + 360 : lo, la]), shifted: true };
  }
  return { ring, shifted: false };
}

function inRingRaw(ring, lat, lon) {
  let ins = false;
  for (let i = 0, j = ring.length - 1; i < ring.length; j = i++) {
    const xi = ring[i][0];
    const yi = ring[i][1];
    const xj = ring[j][0];
    const yj = ring[j][1];
    if (yi > lat !== yj > lat && lon < ((xj - xi) * (lat - yi)) / (yj - yi) + xi) {
      ins = !ins;
    }
  }
  return ins;
}

function inRing(ring, lat, lon) {
  if (!Array.isArray(ring) || ring.length < 3) return false;
  if (!Number.isFinite(lat) || !Number.isFinite(lon)) return false;
  const { ring: r, shifted } = unwrapRing(ring);
  return inRingRaw(r, lat, shifted && lon < 0 ? lon + 360 : lon);
}

// units: [{ slug, rings: [[[lon,lat],...]] }]. First unit with any
// containing ring wins (callers pass smallest-area-first order).
function ownerOf(units, lat, lon) {
  for (const u of units) {
    for (const ring of u.rings || []) {
      if (inRing(ring, lat, lon)) return u;
    }
  }
  return null;
}

// True when the point lies in ANY ring of ANY unit in the list.
function insideAny(units, lat, lon) {
  return ownerOf(units, lat, lon) !== null;
}

module.exports = { parseBbox, insideBbox, unwrapRing, inRingRaw, inRing, ownerOf, insideAny };
