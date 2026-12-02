// Claim auditor: proves polygon routing claimed every element correctly.
//
// For each element in each <slug>-elements.json bucket (spec order = routing
// order, smallest-area first):
//   FAIL: the point lies OUTSIDE its own bucket's polygon (misrouted), or
//   FAIL: the point lies inside an EARLIER-ordered unit's polygon (that unit
//         should have claimed it — order violation / starvation).
//   NOTE (exit 0): the point also lies inside a LATER unit's polygon (true
//         border overlap; deterministic first-match resolution, no loss).
//
// Usage: node audit_claim.js --dir DIR --polygons polygons.json
// Exit 0 + 'claim-verify: ok ...' on success, nonzero + reasons on failure.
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

function pointOf(el) {
  if (el.type === 'node') return [el.lat, el.lon];
  if (el.center) return [el.center.lat, el.center.lon];
  return [NaN, NaN];
}

function main() {
  const args = parseArgs(process.argv.slice(2));
  if (!args.dir || !args.polygons) {
    process.stderr.write('usage: node audit_claim.js --dir DIR --polygons polygons.json\n');
    process.exitCode = 2;
    return;
  }
  const spec = JSON.parse(fs.readFileSync(args.polygons, 'utf8').replace(/^\uFEFF/, ''));
  const units = (spec.units || []).map((u) => ({ slug: u.slug, rings: u.rings || [] }));
  if (units.length === 0) throw new Error('no units in polygons file');
  const holds = (u, lat, lon) => geo.ownerOf([u], lat, lon) !== null;
  const bad = [];
  const notes = [];
  let checked = 0;
  for (let bi = 0; bi < units.length; bi++) {
    const u = units[bi];
    const f = path.join(args.dir, `${u.slug}-elements.json`);
    if (!fs.existsSync(f)) throw new Error(`missing partitioned file ${f}`);
    const doc = JSON.parse(fs.readFileSync(f, 'utf8'));
    for (const el of doc.elements || []) {
      checked++;
      const key = `${el.type}:${el.id}`;
      const [lat, lon] = pointOf(el);
      if (!holds(u, lat, lon)) {
        bad.push(`misrouted ${key} at ${lat},${lon} in ${u.slug} (outside own polygon)`);
      }
      for (let oi = 0; oi < units.length; oi++) {
        if (oi === bi) continue;
        if (!holds(units[oi], lat, lon)) continue;
        if (oi < bi) bad.push(`starved ${key} at ${lat},${lon} in ${u.slug} (earlier ${units[oi].slug} should have claimed it)`);
        else if (notes.length < 50) notes.push(`overlap ${key} at ${lat},${lon} in ${u.slug} + later ${units[oi].slug} (first-match kept)`);
        break;
      }
      if (bad.length >= 200) break;
    }
    if (bad.length >= 200) break;
  }
  for (const n of notes.slice(0, 10)) process.stderr.write(`claim-note: ${n}\n`);
  if (bad.length > 0) {
    for (const b of bad.slice(0, 20)) process.stderr.write(`claim-violation: ${b}\n`);
    process.stderr.write(`claim-verify: FAIL violations=${bad.length} checked=${checked}\n`);
    process.exitCode = 1;
    return;
  }
  process.stderr.write(`claim-verify: ok checked=${checked} units=${units.length}\n`);
}

try {
  main();
} catch (e) {
  process.stderr.write(`claim-verify failed: ${e && e.message ? e.message : e}\n`);
  process.exitCode = 1;
}
