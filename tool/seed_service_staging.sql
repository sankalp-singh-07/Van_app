-- Staging fixture for worldwide service search (first pass, NOT planet data).
--
-- Six OSM-shaped rows: two in Europe (Paris), one more in Europe (Berlin),
-- two in North America, one in Asia. Small enough to eyeball, spread enough
-- to prove the full path on three continents:
--
--   Flutter → staging Worker → D1 service_points → Flutter ServiceRepo → UI
--
-- Repeatable seed command (run from workers/):
--   wrangler d1 execute vantera-staging --remote --file=../tool/seed_service_staging.sql
--
-- Idempotent: INSERT OR REPLACE on the stable `osm:*` ids, so re-running the
-- seed after a staging wipe or a fixture edit converges to exactly this set.
-- To start clean first:
--   wrangler d1 execute vantera-staging --remote \
--     --command="DELETE FROM service_points WHERE id LIKE 'osm:node/25%';"
--
-- Columns mirror workers/schema.sql. `cell` is a geohash prefix (index range
-- scan); the values below are the real prefixes for these coordinates.
-- `licence`/`source` ride every row: the ODbL credit reaches the client in
-- the API response and on the detail screen, not just in this file.

INSERT OR REPLACE INTO service_points
  (id, name, lat, lon, cell, services, is_free, height_barrier_cm,
   last_confirmed_at, confirmations, blocked_at, source, licence, updated_at)
VALUES
  ('osm:node/250001', 'Aire de Paris Italie', 48.8256, 2.3622, 'u09',
   ',water,greyDump,', 1, NULL,
   '2026-08-01T10:00:00.000Z', 3, NULL, 'osm', 'ODbL',
   '2026-08-01T10:00:00.000Z'),
  ('osm:node/250002', 'Aire de Saint-Denis', 48.9356, 2.3522, 'u09',
   ',water,blackDump,', 1, 320,
   '2026-08-02T10:00:00.000Z', 1, NULL, 'osm', 'ODbL',
   '2026-08-02T10:00:00.000Z'),
  ('osm:node/250003', 'Stellplatz Berlin Tegel', 52.5600, 13.2880, 'u33',
   ',water,electric,', 0, 400,
   NULL, 0, NULL, 'osm', 'ODbL',
   '2026-08-02T10:00:00.000Z'),
  ('osm:node/250004', 'Liberty Harbor Dump Station', 40.7040, -74.0340, 'dr5',
   ',greyDump,blackDump,', 0, NULL,
   '2026-08-03T10:00:00.000Z', 5, NULL, 'osm', 'ODbL',
   '2026-08-03T10:00:00.000Z'),
  ('osm:node/250005', 'SF Presidio Water Point', 37.7980, -122.4660, '9q8',
   ',water,', 1, NULL,
   NULL, 0, NULL, 'osm', 'ODbL',
   '2026-08-03T10:00:00.000Z'),
  ('osm:node/250006', 'Tokyo Odaiba Service Area', 35.6300, 139.7760, 'xn7',
   ',water,propane,', 1, 380,
   '2026-08-04T10:00:00.000Z', 2, NULL, 'osm', 'ODbL',
   '2026-08-04T10:00:00.000Z');
