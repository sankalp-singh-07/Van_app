# 4. Drift + SQLite, whole-database encryption, and a sync outbox

- **Status:** Accepted
- **Date:** 2026-08-08

## Context

The app badges itself `● OFFLINE · MAPS CACHED` and stored nothing at all. A
hot restart lost the user's entire van profile. Everything downstream — the
autonomy model learning real consumption, notifications, widgets — needs a
local store that is the source of truth, with the server as a replica rather
than the other way round.

## Decision

**Drift over SQLite.** Real SQL, real migrations, reactive queries, and a
migration-verification tool that other embedded stores do not have.

**Native SQLite arrives through Dart build hooks, not a plugin.** Both
`sqlite3_flutter_libs` and `sqlcipher_flutter_libs` became no-ops under
`sqlite3` 3.x and now publish as `0.6.0+eol` / `0.7.0+eol`. The replacement is
a pubspec key:

```yaml
hooks:
  user_defines:
    sqlite3:
      source: sqlite3mc
```

Verified empirically, not assumed: the built APK contains
`lib/<abi>/libsqlite3mc.so` (~2 MB per ABI) with the chacha20 and aes256cbc
codecs present. No NDK configuration, no Podfile hack, no `open.overrideFor`.

**The whole database is encrypted, not just the profile table.** The brief
asked for profile-table encryption because "the profile encodes where someone
sleeps". It does not. The profile holds tank sizes and battery chemistry; the
sleeping-location trail is `log_entries.lat/lon` — a grey dump logged at the
spot you parked, nightly, with timestamps. Encrypting the battery chemistry
and leaving the GPS history in plaintext is theatre. Whole-database encryption
is also *less* code than a blob codec, and a blob would be opaque to the
schema verifier, breaking the migration-test requirement.

**The key is raw, not a passphrase.** `PRAGMA key = 'passphrase'` runs 256,000
PBKDF2 iterations — 100–300 ms on a 2019-class CPU, on the main thread, at
every cold start. The stored value is already 32 uniformly random bytes, so
there is nothing to derive: it is passed as `PRAGMA key = "x'<64 hex>'"`.
This single line is most of the cold-start budget.

**"Delta or absolute" is one non-null number plus one bit** (`amount`,
`isAbsolute`), not two nullable columns that can both be set or both be null.
The sign rules are `CHECK` constraints in SQLite, so they hold even for writes
that bypass the repository — the tests prove this by inserting directly.

**A derived `resource_levels` table**, written *inside the same transaction* as
the log insert that changes it. This is what lets the home screen read six rows
at cold start instead of folding ~1,500 log entries, and the transaction
boundary is the entire correctness story: if the aggregate could be written
separately, a kill between the two writes would permanently desync the
displayed level from the log, and no `PRAGMA integrity_check` would notice.

**Outbox with full-jitter backoff** (5 s base, doubling, 6 h cap, floored at
1 s so a retry is never instant). The outbox row's primary key *is* the
idempotency key. The server dedupes on that *and* on the client-generated
entity UUID — two independent layers, which is what makes replaying an entire
outbox a no-op.

**Three sync triggers, no new packages:** on enqueue, on app resume, and a 30 s
foreground tick that costs a ~0.1 ms hit on a partial index. `connectivity_plus`
and `workmanager` are deliberately absent — a failed request *is* the
connectivity signal.

**`reconnect()` clears backoff** scheduled while offline. Without it, a user who
reconnects waits out a delay computed while the server was down, and the app
looks broken. This was found by a test asserting 20 rows and getting 19.

## Consequences

- ~2 MB per ABI of native binary, and the database can no longer be pulled with
  `adb` and opened in a stock SQLite browser. A debug-only export path is owed.
- `flutter_secure_storage` is pinned to **10.x**: 11.0.0 requires
  `compileSdk 37`, above what Flutter 3.44 / AGP 9.0.1 target.
- `drift` is pinned to **2.34.0** to match `drift_dev` 2.34.0. Newer `drift_dev`
  needs `analyzer ^13`, which conflicts with the `build_runner`/`flutter_test`
  chain on this SDK; with mismatched versions the schema tooling fails on
  `allSchemaEntities`.
- **Key-missing-but-database-present is handled explicitly.** It is reachable
  after a device restore or a biometric change clears the keystore. The
  database is discarded and onboarding restarts. Without this the app crashes
  on launch forever — the most common way this feature ships broken.
- `android:allowBackup` must be disabled before release, or a restored backup
  contains a database whose key was never restored with it.

## Deferred

- **`service_points`, `service_reports`, `forecast_cache`** exist as DDL so the
  migration harness covers them from v1, but have no repository, no sync entity
  and no UI. The service finder and weather feed do not exist yet; machinery
  for them would be dead code.
- **Outbox `op`/delete support.** Nothing is deletable in v1. It arrives as a
  migration, which exercises the harness for real.
- **Per-field LWW on the profile.** Row-level is correct for one user on one
  device; per-field needs eleven timestamps and a merge function.
- **Deriving autonomy from measured level.** This is what `resource_levels`
  unlocks and it is the obvious next move — but it *changes the number on
  screen*, and this phase is explicitly "no user-visible change". It belongs to
  `prompts.md` PHASE 1, "The number must be right".

## Rejected

- **Isar / Hive.** No real SQL, weaker migration story.
- **Encrypting only the profile row payload.** Protects the wrong data, costs
  more code, and blinds the schema verifier.
- **`shared_preferences` for the profile.** No transactions, so the profile and
  its outbox row could not be written atomically.
