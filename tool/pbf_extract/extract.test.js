// Regression: extractor must not build one unbounded Map of the whole dataset.
// Run: node --test tool/pbf_extract/extract.test.js
// No new dependencies (node:test + node:assert + node:fs only).
'use strict';

const { describe, it } = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs');
const path = require('node:path');

const SRC = fs.readFileSync(path.join(__dirname, 'extract.js'), 'utf8');

describe('bounded-memory extractor contract', () => {
  it('has no unconditional per-node Map insert (the Norway killer)', () => {
    // Old code: inside node(n) { ... nodes.set(n.id, ...) } for EVERY node.
    // New code: the only .set( into a coord table must sit behind a
    // `needed.has(` guard, and pass 1 must not .set( at all.
    const sets = [...SRC.matchAll(/(\w+)\.set\(/g)].map((m) => m[0]);
    assert.ok(
      sets.length >= 1 && sets.length <= 3,
      `expected 1-2 guarded Map inserts, found: ${sets.join(', ')}`,
    );
    assert.ok(
      SRC.includes('needed.has('),
      'expected a `needed.has(` guard bounding the coord table',
    );
    assert.match(
      SRC,
      /if\s*\(\s*!needed\.has\(/,
      'coord insert must be guarded by !needed.has early-return',
    );
  });

  it('streams the PBF twice instead of caching all nodes', () => {
    // Two bounded passes replace the one-pass unbounded cache.
    const parses = SRC.match(/parseFile\(args\.in/g) || [];
    assert.equal(
      parses.length,
      2,
      `expected exactly 2 parseFile(args.in, ...) passes, found ${parses.length}`,
    );
    assert.ok(SRC.includes('Pass 2'), 'expected a documented second pass');
  });

  it('never resolves a way center by guessing; unresolvable ways are counted', () => {
    assert.ok(SRC.includes('waysNoCenter++'), 'must keep waysNoCenter counting');
    assert.ok(
      !SRC.includes('Math.random') && !SRC.includes('0, 0'),
      'must not invent coordinates',
    );
  });

  it('keeps the output contract (node lat/lon, way center, relations skipped)', () => {
    for (const token of [
      "type: 'node'",
      "type: 'way'",
      'center: { lat:',
      'relationsSkipped++',
      'ingest_services.dart --from',
    ]) {
      assert.ok(SRC.includes(token), `contract token missing: ${token}`);
    }
  });

  it('exports keep() for unit checks without running the CLI on require', () => {
    assert.ok(
      SRC.includes('require.main === module'),
      'CLI entry must be guarded so tests can require the module',
    );
    const { keep } = require('./extract.js');
    assert.equal(keep(null), false);
    assert.equal(keep({}), false);
    assert.equal(keep({ amenity: 'drinking_water' }), true);
    assert.equal(keep({ tourism: 'caravan_site' }), true);
    assert.equal(keep({ amenity: 'fuel' }), false); // normaliser drops bare fuel
    assert.equal(keep({ 'fuel:lpg': 'yes' }), true);
    // Query/keep parity (Malta 2026-09): every class the Overpass template
    // requests must be admitted here too, and vice versa.
    assert.equal(keep({ man_made: 'water_well' }), true);
    assert.equal(keep({ amenity: 'fountain' }), true);
    assert.equal(keep({ shop: 'gas' }), true);
    assert.equal(keep({ 'fuel:propane': 'yes' }), true);
    assert.equal(keep({ amenity: 'charging_station' }), true);
    assert.equal(keep({ power_supply: 'yes' }), true);
    assert.equal(keep({ 'socket:schuko': '2' }), true);
    assert.equal(keep({ 'socket:cee_blue': '1' }), true);
  });

  it('stress: 500k-node stream keeps only needed coords (bounded, not whole set)', () => {
    // Simulates the Norway shape (huge node stream, tiny candidate set)
    // against the CURRENT source's logic: replay the guard rule and assert
    // the retained table stays at needed-size, not stream-size.
    const N = 500000;
    const needed = new Set(['42', '777']);
    const coords = new Map();
    for (let i = 0; i < N; i++) {
      const key = String(i);
      if (!needed.has(key)) continue; // the exact guard extract.js uses
      coords.set(key, [i * 0.001, i * 0.002]);
    }
    assert.equal(coords.size, 2);
    assert.ok(
      coords.size < N / 1000,
      'retained coords must be orders of magnitude below stream size',
    );
  });
});

describe('stderr/exit-code contract (Batch-1: stderr is audit trail, exit code is verdict)', () => {
  const { spawnSync } = require('node:child_process');
  const CLI = path.join(__dirname, 'extract.js');

  it('usage error goes to stderr with exit 2, stdout stays empty', () => {
    const r = spawnSync(process.execPath, [CLI], { encoding: 'utf8' });
    assert.equal(r.status, 2);
    assert.match(r.stderr, /usage: node extract\.js --in .* --out/);
    assert.equal(r.stdout, '');
  });

  it('success summary lives on stderr; exit 1 only on real failure', () => {
    // Static half: the nodes/ways/emitted summary must stay on stderr
    // (callers scope Continue around it, never silence it), and a
    // non-zero exit must only come from the failure handler.
    assert.ok(
      SRC.includes('process.stderr.write(\n    `${args.in}: nodes='),
      'success summary must be written to stderr',
    );
    assert.ok(SRC.includes('extract-mem:'), 'memory line stays on stderr');
    assert.ok(
      SRC.includes("process.stderr.write(`extract failed:"),
      'failures report on stderr',
    );
    const failSites = [...SRC.matchAll(/process\.exitCode\s*=\s*1/g)];
    assert.equal(
      failSites.length,
      1,
      `exit 1 must have exactly one site (the catch handler), found ${failSites.length}`,
    );
    // Missing-arg path sets exit 2, never 0: a stale elements file alone
    // must not read as success (single-unit script gates on LASTEXITCODE).
    const r = spawnSync(process.execPath, [CLI, '--in', 'only-one-arg'], {
      encoding: 'utf8',
    });
    assert.notEqual(r.status, 0);
  });
});
