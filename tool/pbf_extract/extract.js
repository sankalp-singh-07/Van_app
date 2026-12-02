// OSM .pbf extract -> Overpass-shaped elements JSON.
//
//   node extract.js --in build/extracts/bremen-latest.osm.pbf \
//       --out build/extracts/bremen.elements.json
//
// The output feeds the existing normalisation unchanged:
//   dart run tool/ingest_services.dart --region NAME --bbox a,b,c,d \
//       --from build/extracts/bremen.elements.json --out build/services/...
//
// Why this shape: `ingest_services.dart --from` already reads Overpass JSON
// (`{elements: [{type, id, lat/lon|center, tags}]}`) and `recordFromElement`
// decides what counts. Emitting that shape keeps one normalisation for the
// Overpass path and the planet path, so the two cannot drift apart.
//
// Scope: nodes and ways. Ways resolve their center from referenced nodes.
// Relations are skipped and counted: a service POI mapped as a relation is
// vanishingly rare, and resolving member geometry needs a second pass the
// sample path does not earn. Planet scale uses `osmium tags-filter` +
// `osmium export` instead of this script (see docs/data/
// worldwide-service-pipeline.md) — same output shape, no node cache in RAM.
//
// MEMORY MODEL (bounded): two streaming passes over the PBF, never one
// unbounded node table in RAM.
//   pass 1: emit candidate nodes immediately (small); collect candidate ways
//     (id/tags/refs, small) and the set of node ids those ways reference
//     (`needed`, bounded by candidate ways, not by region size).
//   pass 2: retain coordinates ONLY for ids in `needed` (`coords`, bounded).
// Way centers are the mean of the resolved refs, exactly as before. Ways
// whose refs resolve to zero coordinates are counted in `waysNoCenter` and
// not guessed — same contract, now order-independent (forward refs resolve
// because pass 2 sees every node).
// Peak RAM therefore scales with candidate-recipe matches (thousands), not
// with region nodes (millions — Norway exceeds the V8 Map capacity, which is
// what the old single-pass `nodes.set(n.id, ...)` per-node Map hit).
// Disk trade is deliberate: the PBF is read twice (time, not RAM) and the
// output is written to `<out>.tmp` then atomically renamed, so a crash never
// leaves a half-written elements file. No heap increase, no region split.
//
// Over-fetch deliberately: `keep()` admits anything the normaliser *might*
// want (same philosophy as the Overpass query in ingest_services.dart).
// `servicesFromTags` in packages/vantera_domain/lib/src/osm.dart has the
// final word — e.g. `drinking_water=no` and bare `amenity=fuel` are dropped
// there, not here.
'use strict';

const fs = require('node:fs');
const osmRead = require('osm-read');

function usage() {
  process.stderr.write(
    'usage: node extract.js --in FILE.osm.pbf --out elements.json\n',
  );
}

function parseArgs(argv) {
  const out = {};
  for (let i = 0; i < argv.length - 1; i++) {
    if (argv[i].startsWith('--')) out[argv[i].slice(2)] = argv[i + 1];
  }
  return out;
}

/// Any tag combination the VANTERA normaliser might accept.
/// Mirrors `servicesFromTags` (packages/vantera_domain/lib/src/osm.dart)
/// loosely: admit on any single matching tag, let the normaliser apply the
/// conjunctions (`drinking_water=no` veto, `water_well` needing potable=yes,
/// `fountain` needing potable=yes, `charging_station` needing motorcar!=yes).
function keep(tags) {
  if (!tags) return false;
  return (
    tags.amenity === 'sanitary_dump_station' ||
    tags.sanitary_dump_station === 'yes' ||
    tags.waste_disposal === 'chemical_toilet' ||
    tags.amenity === 'drinking_water' ||
    tags.amenity === 'water_point' ||
    tags.man_made === 'water_tap' ||
    tags.man_made === 'water_well' ||
    tags.amenity === 'fountain' ||
    tags['fuel:lpg'] === 'yes' ||
    tags.amenity === 'gas' ||
    tags.shop === 'gas' ||
    tags['fuel:propane'] === 'yes' ||
    tags.amenity === 'charging_station' ||
    tags.power_supply === 'yes' ||
    tags['socket:schuko'] != null ||
    tags['socket:cee_blue'] != null ||
    tags.tourism === 'caravan_site'
  );
}

function parseFile(filePath, handlers) {
  return new Promise((resolve, reject) => {
    osmRead.parse({
      filePath,
      endDocument() {
        resolve();
      },
      error(msg) {
        reject(new Error(`osm-read: ${msg}`));
      },
      bounds() {},
      node: handlers.node || (() => {}),
      way: handlers.way || (() => {}),
      relation: handlers.relation || (() => {}),
    });
  });
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!args.in || !args.out) {
    usage();
    process.exitCode = 2;
    return;
  }
  const t0 = Date.now();

  const elements = [];
  // Candidate ways pending center resolution. Bounded: one entry per
  // keep()-matching way (service tags are rare; thousands, not millions).
  const candidateWays = [];
  // Node ids referenced by candidate ways. Bounded the same way. String keys:
  // osm-read hands ids back as strings; String() keeps lookups consistent
  // whether a ref arrives as string or number.
  const needed = new Set();
  const stats = {
    nodesSeen: 0,
    waysSeen: 0,
    relationsSeen: 0,
    candidates: 0,
    waysNoCenter: 0,
    relationsSkipped: 0,
  };

  // Pass 1: stream everything once. Candidate nodes emitted immediately (they
  // carry their own lat/lon, no lookup needed). Candidate ways deferred with
  // their refs; everything else counted and dropped. No coordinate table.
  await parseFile(args.in, {
    node(n) {
      stats.nodesSeen++;
      if (keep(n.tags)) {
        stats.candidates++;
        elements.push({
          type: 'node',
          // osm-read hands ids back as strings; the bundle normaliser
          // (`ingest_services.dart --from`) expects Overpass numbers.
          id: Number(n.id),
          lat: n.lat,
          lon: n.lon,
          tags: n.tags,
        });
      }
    },
    way(w) {
      stats.waysSeen++;
      if (!keep(w.tags)) return;
      stats.candidates++;
      const refs = (w.refs || w.nodeRefs || []).map((r) => String(r));
      candidateWays.push({ id: Number(w.id), tags: w.tags, refs });
      for (const r of refs) needed.add(r);
    },
    relation(r) {
      stats.relationsSeen++;
      if (!keep(r.tags)) return;
      stats.candidates++;
      stats.relationsSkipped++;
    },
  });

  // Pass 2: stream nodes again, retaining coordinates ONLY for `needed` ids.
  // Bounded: coords.size <= needed.size <= refs of candidate ways.
  const coords = new Map();
  await parseFile(args.in, {
    node(n) {
      const key = String(n.id);
      if (!needed.has(key)) return;
      if (
        typeof n.lat === 'number' &&
        typeof n.lon === 'number' &&
        Number.isFinite(n.lat) &&
        Number.isFinite(n.lon)
      ) {
        if (!coords.has(key)) coords.set(key, [n.lat, n.lon]);
      }
    },
  });

  for (const w of candidateWays) {
    let sumLat = 0;
    let sumLon = 0;
    let found = 0;
    for (const ref of w.refs) {
      const c = coords.get(ref);
      if (c) {
        sumLat += c[0];
        sumLon += c[1];
        found++;
      }
    }
    if (found === 0) {
      // Genuinely unresolvable (missing/deleted nodes), not guessed.
      // Unlike the old single-pass version this is order-independent:
      // forward refs resolve via pass 2, so waysNoCenter only counts ways
      // whose nodes are truly absent from the extract.
      stats.waysNoCenter++;
      continue;
    }
    elements.push({
      type: 'way',
      id: w.id,
      center: { lat: sumLat / found, lon: sumLon / found },
      tags: w.tags,
    });
  }

  // Deterministic: type then id, so re-runs byte-converge.
  elements.sort((a, b) =>
    a.type === b.type ? a.id - b.id : a.type < b.type ? -1 : 1,
  );

  // Crash-safe write: temp file + atomic rename. The temp file is deleted
  // (renamed) only by reaching this point — a failed run never leaves a
  // half-written elements file behind.
  const tmpOut = `${args.out}.tmp`;
  fs.writeFileSync(tmpOut, JSON.stringify({ elements }) + '\n');
  fs.renameSync(tmpOut, args.out);

  const secs = ((Date.now() - t0) / 1000).toFixed(1);
  const mem = process.memoryUsage();
  process.stderr.write(
    `${args.in}: nodes=${stats.nodesSeen} ways=${stats.waysSeen} ` +
      `relations=${stats.relationsSeen} candidates=${stats.candidates} ` +
      `emitted=${elements.length} waysNoCenter=${stats.waysNoCenter} ` +
      `relationsSkipped=${stats.relationsSkipped}\n`,
  );
  process.stderr.write(
    `extract-mem: rssMB=${(mem.rss / 1048576).toFixed(1)} ` +
      `heapUsedMB=${(mem.heapUsed / 1048576).toFixed(1)} ` +
      `neededRefs=${needed.size} cachedCoords=${coords.size} ` +
      `candidateWays=${candidateWays.length} secs=${secs}\n`,
  );
}

if (require.main === module) {
  main().catch((e) => {
    process.stderr.write(`extract failed: ${e && e.message ? e.message : e}\n`);
    process.exitCode = 1;
  });
}

module.exports = { keep, parseArgs };
