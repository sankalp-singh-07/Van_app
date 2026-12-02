// Bulk streaming partitioner: ONE regional PBF -> per-unit Overpass-shaped
// elements JSON, routed by manifest unit bboxes.
//
// Semantics locked to tool/pbf_extract/extract.js:
//   - keep() is IMPORTED from extract.js (single definition, no drift).
//   - Way centers = mean of resolved node refs; unresolvable ways dropped and
//     counted (waysNoCenter), relations counted + skipped.
//   - Bounded memory: 2 streaming passes, coords cached ONLY for `needed` ids.
//   - Deterministic per-unit output: sort (type, id), tmp + atomic rename.
//   - Fail-closed: any parse error -> nonzero exit, no per-unit file renamed.
//
// Usage:
//   node tool/worldwide_bulk_partition.js --in SRC.osm.pbf \
//     --bboxes bboxes.json --outDir D:/vantera-bulk/elements/S1 \
//     [--overflow overflow-elements.json]
//
// bboxes.json: { "units": [{ "slug": "...", "bbox": "s,w,n,e" }] } in manifest
// order. First matching bbox wins (no duplicates). No match -> overflow.
// Antimeridian-safe (w > e means wrap).
'use strict';

const fs = require('node:fs');
const path = require('node:path');
const osmRead = require('osm-read');
const { keep } = require('./extract.js');
const geo = require('./geo.js');

function usage() {
  process.stderr.write(
    'usage: node worldwide_bulk_partition.js --in FILE.osm.pbf ' +
      '(--bboxes bboxes.json | --polygons polygons.json) --outDir DIR [--overflow FILE]\n',
  );
}

function parseArgs(argv) {
  const out = {};
  for (let i = 0; i < argv.length - 1; i++) {
    if (argv[i].startsWith('--')) out[argv[i].slice(2)] = argv[i + 1];
  }
  return out;
}

function parseBbox(s) {
  return geo.parseBbox(s);
}

function inside(box, lat, lon) {
  return geo.insideBbox(box, lat, lon);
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
  if (!args.in || (!args.bboxes && !args.polygons) || !args.outDir) {
    usage();
    process.exitCode = 2;
    return;
  }
  const t0 = Date.now();
  // PowerShell Set-Content -Encoding UTF8 emits a BOM; strip it so the
  // partitioner accepts spec files from any writer.
  const polyMode = !!args.polygons && !args.bboxes;
  const spec = JSON.parse(
    fs.readFileSync(polyMode ? args.polygons : args.bboxes, 'utf8').replace(/^\uFEFF/, ''),
  );
  const units = (spec.units || []).map((u) => {
    if (polyMode) {
      if (!Array.isArray(u.rings) || u.rings.length === 0) {
        throw new Error(`unit '${u.slug}' has no polygon rings`);
      }
      return { slug: u.slug, rings: u.rings, elements: [] };
    }
    return {
      slug: u.slug,
      box: parseBbox(u.bbox),
      elements: [],
    };
  });
  if (units.length === 0) throw new Error('spec file has no units');
  const overflow = [];

  const ownerOf = (lat, lon) => {
    if (polyMode) return geo.ownerOf(units, lat, lon);
    for (const u of units) if (inside(u.box, lat, lon)) return u;
    return null;
  };

  const candidateWays = [];
  const needed = new Set();
  const stats = {
    nodesSeen: 0,
    waysSeen: 0,
    relationsSeen: 0,
    candidates: 0,
    waysNoCenter: 0,
    relationsSkipped: 0,
    overflow: 0,
  };

  // Pass 1: candidate nodes routed immediately; candidate ways deferred.
  await parseFile(args.in, {
    node(n) {
      stats.nodesSeen++;
      if (!keep(n.tags)) return;
      stats.candidates++;
      const el = {
        type: 'node',
        id: Number(n.id),
        lat: n.lat,
        lon: n.lon,
        tags: n.tags,
      };
      const o = ownerOf(n.lat, n.lon);
      if (o) o.elements.push(el);
      else {
        overflow.push(el);
        stats.overflow++;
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

  // Pass 2: coords only for needed ids.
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
      stats.waysNoCenter++;
      continue;
    }
    const lat = sumLat / found;
    const lon = sumLon / found;
    const el = {
      type: 'way',
      id: w.id,
      center: { lat, lon },
      tags: w.tags,
    };
    const o = ownerOf(lat, lon);
    if (o) o.elements.push(el);
    else {
      overflow.push(el);
      stats.overflow++;
    }
  }

  const cmp = (a, b) =>
    a.type === b.type ? a.id - b.id : a.type < b.type ? -1 : 1;
  fs.mkdirSync(args.outDir, { recursive: true });
  const audit = { units: {}, overflow: stats.overflow, total: 0 };
  // Atomic writes only: stage every tmp file first, rename only after ALL
  // serialise cleanly, so a crash mid-write leaves previous outputs intact
  // and never a half-written per-unit file.
  const staged = [];
  for (const u of units) {
    u.elements.sort(cmp);
    const out = path.join(args.outDir, `${u.slug}-elements.json`);
    const tmp = `${out}.tmp`;
    fs.writeFileSync(tmp, JSON.stringify({ elements: u.elements }) + '\n');
    staged.push({ tmp, out });
    audit.units[u.slug] = u.elements.length;
    audit.total += u.elements.length;
  }
  overflow.sort(cmp);
  const overflowPath =
    args.overflow || path.join(args.outDir, 'overflow-elements.json');
  const overflowTmp = `${overflowPath}.tmp`;
  fs.writeFileSync(overflowTmp, JSON.stringify({ elements: overflow }) + '\n');
  staged.push({ tmp: overflowTmp, out: overflowPath });
  audit.total += overflow.length;
  audit.overflowFile = path.basename(overflowPath);
  const auditTmp = path.join(args.outDir, 'partition-audit.json.tmp');
  const auditOut = path.join(args.outDir, 'partition-audit.json');
  fs.writeFileSync(
    auditTmp,
    JSON.stringify(
      {
        ...audit,
        source: args.in,
        candidates: stats.candidates,
        waysNoCenter: stats.waysNoCenter,
        relationsSkipped: stats.relationsSkipped,
      },
      null,
      2,
    ) + '\n',
  );
  staged.push({ tmp: auditTmp, out: auditOut });
  for (const s of staged) fs.renameSync(s.tmp, s.out);

  const secs = ((Date.now() - t0) / 1000).toFixed(1);
  const mem = process.memoryUsage();
  const perUnit = units.map((u) => `${u.slug}=${u.elements.length}`).join(' ');
  process.stderr.write(
    `${args.in}: nodes=${stats.nodesSeen} ways=${stats.waysSeen} ` +
      `relations=${stats.relationsSeen} candidates=${stats.candidates} ` +
      `total=${audit.total} overflow=${stats.overflow} ` +
      `waysNoCenter=${stats.waysNoCenter} ` +
      `relationsSkipped=${stats.relationsSkipped}\n`,
  );
  process.stderr.write(`partition: ${perUnit}\n`);
  process.stderr.write(
    `bulk-mem: rssMB=${(mem.rss / 1048576).toFixed(1)} ` +
      `heapUsedMB=${(mem.heapUsed / 1048576).toFixed(1)} ` +
      `neededRefs=${needed.size} cachedCoords=${coords.size} ` +
      `candidateWays=${candidateWays.length} secs=${secs}\n`,
  );
}

if (require.main === module) {
  main().catch((e) => {
    process.stderr.write(`bulk partition failed: ${e && e.message ? e.message : e}\n`);
    process.exitCode = 1;
  });
}

module.exports = { inside, parseBbox };
