-- The P22 backend's entire schema.
--
-- Deliberately small. This server exists to be a sync replica plus a little
-- static data — it is not a second copy of the app's model, and every column
-- here has to justify itself against "the phone already knows this".
--
-- Notably absent: any coordinate belonging to a user. The app promises that a
-- position never leaves the phone, and the cheapest way to keep a promise is
-- to have nowhere to break it. `service_points` holds *public* infrastructure
-- locations, which is a different thing entirely.

CREATE TABLE IF NOT EXISTS accounts (
  id          TEXT PRIMARY KEY,
  created_at  TEXT NOT NULL,
  -- Set the moment deletion is requested. The account is unusable from that
  -- instant; the purge of related rows happens in the same transaction, and
  -- the retention policy for backups is in ADR 0018.
  deleted_at  TEXT
);

-- One row per way in. The credential subject is stored hashed: an email
-- address is personal data, and a table of them is the most attractive thing
-- in this database to anyone who gets a copy of it.
CREATE TABLE IF NOT EXISTS credentials (
  subject_hash TEXT PRIMARY KEY,
  account_id   TEXT NOT NULL REFERENCES accounts(id),
  method       TEXT NOT NULL,
  created_at   TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS credential_by_account ON credentials(account_id);

CREATE TABLE IF NOT EXISTS devices (
  id           TEXT PRIMARY KEY,
  account_id   TEXT REFERENCES accounts(id),
  -- What this device synced under before it had an account. Kept so a repeat
  -- sign-in re-claims idempotently rather than orphaning rows.
  anonymous_id TEXT,
  platform     TEXT,
  push_token   TEXT,
  created_at   TEXT NOT NULL,
  last_seen_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS device_by_account ON devices(account_id);

-- Tokens are stored hashed for the same reason passwords would be, if this
-- app had any: a leaked table must not be a set of working credentials.
CREATE TABLE IF NOT EXISTS sessions (
  token_hash TEXT PRIMARY KEY,
  account_id TEXT NOT NULL REFERENCES accounts(id),
  device_id  TEXT NOT NULL,
  created_at TEXT NOT NULL,
  expires_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS session_by_account ON sessions(account_id);

-- The sync replica. One row per (owner, entity, entity id), where the entity
-- id is the client-minted UUIDv7 — which is what makes a push idempotent
-- without the server having to remember every request forever.
CREATE TABLE IF NOT EXISTS records (
  owner      TEXT NOT NULL,
  entity     TEXT NOT NULL,
  entity_id  TEXT NOT NULL,
  payload    TEXT NOT NULL,
  deleted    INTEGER NOT NULL DEFAULT 0,
  -- Monotonic, server-issued. This *is* the pull cursor: a timestamp cursor
  -- silently drops whatever was written during two devices' clock skew.
  seq        INTEGER NOT NULL,
  updated_at TEXT,
  PRIMARY KEY (owner, entity, entity_id)
);
CREATE INDEX IF NOT EXISTS record_by_owner_seq ON records(owner, seq);

-- The second dedupe layer: the request. Either layer alone makes a replay a
-- no-op; both together survive a client that regenerates its keys.
CREATE TABLE IF NOT EXISTS idempotency (
  key        TEXT PRIMARY KEY,
  owner      TEXT NOT NULL,
  created_at TEXT NOT NULL
);

-- One row, one counter. `UPDATE ... RETURNING` makes issuing a sequence number
-- a single statement, and D1 batches run in an implicit transaction, so a
-- record and its seq can never be written apart.
CREATE TABLE IF NOT EXISTS counters (
  name  TEXT PRIMARY KEY,
  value INTEGER NOT NULL
);
INSERT OR IGNORE INTO counters (name, value) VALUES ('seq', 0);

-- Public infrastructure, not user data. Mirrors the client's `service_points`
-- closely enough that a bundle is a straight projection of this table.
-- Intentionally no `kind` column (production decision): the client derives
-- the marker kind from `services` (first service, `water` fallback) and
-- filters/ranks on `services`, so the marker never affects what is shown.
CREATE TABLE IF NOT EXISTS service_points (
  id                TEXT PRIMARY KEY,
  name              TEXT NOT NULL,
  lat               REAL NOT NULL,
  lon               REAL NOT NULL,
  -- Geohash prefix, so a bounding-box read is an index range scan rather than
  -- a table scan with arithmetic in the WHERE clause.
  cell              TEXT NOT NULL,
  services          TEXT NOT NULL DEFAULT '',
  is_free           INTEGER,
  height_barrier_cm INTEGER,
  last_confirmed_at TEXT,
  confirmations     INTEGER NOT NULL DEFAULT 0,
  blocked_at        TEXT,
  source            TEXT NOT NULL DEFAULT 'osm',
  licence           TEXT NOT NULL DEFAULT 'ODbL',
  updated_at        TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS service_by_cell ON service_points(cell);

-- Community reports. `dedupe_key` is client-minted and unique, so the same
-- report replayed from an outbox lands once.
CREATE TABLE IF NOT EXISTS service_reports (
  dedupe_key  TEXT PRIMARY KEY,
  point_id    TEXT NOT NULL,
  kind        TEXT NOT NULL,
  payload     TEXT NOT NULL,
  reporter    TEXT NOT NULL,
  created_at  TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS report_by_point ON service_reports(point_id);

-- Entitlement, as the store reports it. The server's copy exists so a refund
-- or a cancellation reaches the app without the app having to ask, and so
-- revenue reporting has something to count.
CREATE TABLE IF NOT EXISTS subscriptions (
  account_id  TEXT PRIMARY KEY,
  product_id  TEXT,
  state       TEXT NOT NULL,
  expires_at  TEXT,
  will_renew  INTEGER NOT NULL DEFAULT 0,
  store       TEXT,
  -- The event that last moved this row. Webhooks arrive out of order and more
  -- than once; an older event must never overwrite a newer state.
  event_at    TEXT,
  updated_at  TEXT NOT NULL
);

-- Every webhook, forever, keyed by the store's own event id. This is what
-- makes replaying a year of events produce one answer, and it is the audit
-- trail when a user disputes a charge.
CREATE TABLE IF NOT EXISTS billing_events (
  id          TEXT PRIMARY KEY,
  account_id  TEXT,
  type        TEXT NOT NULL,
  event_at    TEXT NOT NULL,
  payload     TEXT NOT NULL,
  received_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS billing_event_by_account ON billing_events(account_id, event_at);

-- Magic links. Hashed, single-use, short-lived.
CREATE TABLE IF NOT EXISTS email_links (
  token_hash TEXT PRIMARY KEY,
  email_hash TEXT NOT NULL,
  expires_at TEXT NOT NULL,
  used_at    TEXT
);

-- Scrubbed crash and non-fatal reports (P27). The payload is stored verbatim
-- because the client scrubs before it sends; the cap is 32 KiB at the route.
-- Retention is 30 days: the nightly cron (`scheduled` in index.ts) deletes
-- anything older. Diagnostics are worth a month of debugging, not a year of
-- storage nobody reads.
CREATE TABLE IF NOT EXISTS diagnostics (
  id          TEXT PRIMARY KEY,
  owner       TEXT NOT NULL,
  kind        TEXT NOT NULL,
  fatal       INTEGER NOT NULL DEFAULT 0,
  payload     TEXT NOT NULL,
  received_at TEXT NOT NULL
);
CREATE INDEX IF NOT EXISTS diagnostics_by_received ON diagnostics(received_at);
