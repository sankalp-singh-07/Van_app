// Independent partition auditor: re-verifies a bulk-partition output dir.
// Reads --bboxes + every <slug>-elements.json + overflow file with a plain
// case-sensitive JSON parser (PowerShell 5.1 ConvertFrom-Json throws on real
// OSM tag pairs like FIXME/fixme), and checks:
//   1. sum(per-unit) + overflow == audit.total == audit.candidates minus
//      skipped relations/ways (reported, not asserted -- informational);
//   2. every routed element lies inside its unit bbox (node lat/lon, way
//      center), antimeridian-safe;
//   3. no type:id appears in two buckets (units + overflow);
//   4. every overflow element lies outside ALL unit bboxes (no silent loss:
//      overflow is provably non-routable, e.g. territories outside the unit
//      set or extract edge clips).
// Exit 0 + 'audit-verify: ok ...' on success, nonzero + reason on failure.
// Usage: node audit_partition.js --dir DIR --bboxes bboxes.json
//        [--overflow overflow-elements.json]
'use strict';

const fs = require('node:fs');
const path = require('node:path');
const geo = require('./geo.js');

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

function pointOf(el) {
  if (el.type === 'node') return [el.lat, el.lon];
  if (el.center) return [el.center.lat, el.center.lon];
  return [NaN, NaN];
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!args.dir || (!args.bboxes && !args.polygons)) {
    process.stderr.write(
      'usage: node audit_partition.js --dir DIR (--bboxes bboxes.json | --polygons polygons.json) [--overflow FILE]\n',
    );
    process.exitCode = 2;
    return;
  }
  const polyMode = !!args.polygons && !args.bboxes;
  const spec = JSON.parse(
    fs.readFileSync(polyMode ? args.polygons : args.bboxes, 'utf8').replace(/^\uFEFF/, ''),
  );
  const units = (spec.units || []).map((u) => {
    if (polyMode) return { slug: u.slug, rings: u.rings || [] };
    return { slug: u.slug, box: parseBbox(u.bbox) };
  });
  if (units.length === 0) throw new Error('no units in spec file');
  const holds = (u, lat, lon) => {
    if (polyMode) return geo.ownerOf([u], lat, lon) !== null;
    return inside(u.box, lat, lon);
  };
  const holdsAny = (lat, lon) => {
    if (polyMode) return geo.insideAny(units, lat, lon);
    return units.some((u) => inside(u.box, lat, lon));
  };
  const overflowPath =
    args.overflow || path.join(args.dir, 'overflow-elements.json');

  const seen = new Map(); // key -> bucket
  const bad = [];
  let routed = 0;
  for (const u of units) {
    const f = path.join(args.dir, `${u.slug}-elements.json`);
    if (!fs.existsSync(f)) throw new Error(`missing partitioned file ${f}`);
    const doc = JSON.parse(fs.readFileSync(f, 'utf8'));
    for (const el of doc.elements || []) {
      routed++;
      const key = `${el.type}:${el.id}`;
      if (seen.has(key)) {
        bad.push(`duplicate ${key} in ${u.slug} and ${seen.get(key)}`);
        continue;
      }
      seen.set(key, u.slug);
      const [lat, lon] = pointOf(el);
      if (!holds(u, lat, lon)) {
        bad.push(`out-of-bbox ${key} at ${lat},${lon} in ${u.slug}`);
      }
    }
  }
  let overflow = 0;
  if (fs.existsSync(overflowPath)) {
    const doc = JSON.parse(fs.readFileSync(overflowPath, 'utf8'));
    for (const el of doc.elements || []) {
      overflow++;
      const key = `${el.type}:${el.id}`;
      if (seen.has(key)) {
        bad.push(`duplicate ${key} in overflow and ${seen.get(key)}`);
        continue;
      }
      seen.set(key, 'overflow');
      const [lat, lon] = pointOf(el);
      if (holdsAny(lat, lon)) bad.push(`routable ${key} at ${lat},${lon} left in overflow`);
    }
  }
  // Cross-check the writer's audit file when present.
  let auditNote = 'no-audit-file';
  const auditPath = path.join(args.dir, 'partition-audit.json');
  if (fs.existsSync(auditPath)) {
    const audit = JSON.parse(fs.readFileSync(auditPath, 'utf8'));
    let sum = overflow;
    for (const u of units) sum += (audit.units || {})[u.slug] || 0;
    if (sum !== audit.total) {
      bad.push(`audit sum mismatch: files=${routed + overflow} audit-total=${audit.total}`);
    } else {
      auditNote = `audit-sum-ok total=${audit.total}`;
    }
  }
  if (routed + overflow === 0) throw new Error('nothing routed: empty partition output');
  if (bad.length > 0) {
    for (const b of bad.slice(0, 20)) process.stderr.write(`audit-violation: ${b}\n`);
    process.stderr.write(`audit-verify: FAIL violations=${bad.length}\n`);
    process.exitCode = 1;
    return;
  }
  process.stderr.write(
    `audit-verify: ok routed=${routed} overflow=${overflow} unique=${seen.size} ${auditNote}\n`,
  );
}

try {
  main();
} catch (e) {
  process.stderr.write(`audit-verify failed: ${e && e.message ? e.message : e}\n`);
  process.exitCode = 1;
}
