// Routing-geometry regression cover (node --test). Guards the bulk
// partitioner's claim semantics: rectangles, antimeridian rings, nesting,
// first-match order, degenerate inputs.
'use strict';

const test = require('node:test');
const assert = require('node:assert/strict');
const geo = require('./geo.js');

test('parseBbox accepts s,w,n,e and rejects garbage', () => {
  const b = geo.parseBbox('10,-20,30,40');
  assert.equal(b.s, 10);
  assert.equal(b.e, 40);
  assert.throws(() => geo.parseBbox('10,20,30'), /bad bbox/);
  assert.throws(() => geo.parseBbox('a,b,c,d'), /bad bbox/);
});

test('insideBbox: normal rectangle', () => {
  const b = geo.parseBbox('10,-20,30,40');
  assert.equal(geo.insideBbox(b, 20, 0), true);
  assert.equal(geo.insideBbox(b, 5, 0), false);
  assert.equal(geo.insideBbox(b, 20, 50), false);
});

test('insideBbox: antimeridian wrap (w > e)', () => {
  const b = geo.parseBbox('-15,170,-5,-170');
  assert.equal(geo.insideBbox(b, -10, 175), true);
  assert.equal(geo.insideBbox(b, -10, -175), true);
  assert.equal(geo.insideBbox(b, -10, 0), false);
  assert.equal(geo.insideBbox(b, 0, 175), false);
});

test('inRing: square containment', () => {
  const sq = [
    [0, 0],
    [10, 0],
    [10, 10],
    [0, 10],
  ];
  assert.equal(geo.inRing(sq, 5, 5), true);
  assert.equal(geo.inRing(sq, 15, 5), false);
  assert.equal(geo.inRing(sq, 5, -1), false);
});

test('inRing: antimeridian-crossing ring (kiribati-like)', () => {
  // Atoll chain straddling 180: lon 170E .. 170W.
  const ring = [
    [170, -5],
    [-170, -5],
    [-170, 5],
    [170, 5],
  ];
  assert.equal(geo.inRing(ring, 0, 175), true);
  assert.equal(geo.inRing(ring, 0, -175), true);
  assert.equal(geo.inRing(ring, 0, 180), true);
  assert.equal(geo.inRing(ring, 0, 0), false);
  assert.equal(geo.inRing(ring, 0, 130), false);
  assert.equal(geo.inRing(ring, 20, 175), false);
});

test('inRing: Darwin is NOT in a kiribati-style band drawn too tight', () => {
  // Regression for the tuvalu-band false claim: a point at Darwin
  // (-12.5, 131) must not match a central-Pacific ring.
  const ring = [
    [176, -13],
    [180, -13],
    [180, -4],
    [176, -4],
  ];
  assert.equal(geo.inRing(ring, -12.5, 131.0), false);
  assert.equal(geo.inRing(ring, -8, 178), true);
});

test('inRing: degenerate + non-finite inputs never match', () => {
  assert.equal(geo.inRing([], 0, 0), false);
  assert.equal(
    geo.inRing(
      [
        [0, 0],
        [1, 1],
      ],
      0,
      0,
    ),
    false,
  );
  const sq = [
    [0, 0],
    [10, 0],
    [10, 10],
    [0, 10],
  ];
  assert.equal(geo.inRing(sq, NaN, 5), false);
  assert.equal(geo.inRing(sq, 5, NaN), false);
});

test('ownerOf: first match wins (smallest-first order)', () => {
  const big = {
    slug: 'big',
    rings: [
      [
        [0, 0],
        [100, 0],
        [100, 100],
        [0, 100],
      ],
    ],
  };
  const small = {
    slug: 'small',
    rings: [
      [
        [10, 10],
        [20, 10],
        [20, 20],
        [10, 20],
      ],
    ],
  };
  assert.equal(geo.ownerOf([small, big], 15, 15).slug, 'small');
  assert.equal(geo.ownerOf([big, small], 15, 15).slug, 'big');
  assert.equal(geo.ownerOf([small, big], 50, 50).slug, 'big');
  assert.equal(geo.ownerOf([small, big], 200, 200), null);
});
