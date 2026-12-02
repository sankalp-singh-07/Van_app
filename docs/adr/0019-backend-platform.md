# 19. Backend: Cloudflare Workers + D1, and as little of it as possible

Date: 2026-08-09

## Status

Accepted. Implements P22 and P24. Depends on ADR 0018 (accounts) and
ADR 0004 (offline-first persistence).

## Context

P1 through P21 built an app that is correct with no server at all. The server
is needed for four things and no others: syncing a second device, hosting
service-point data, proxying the forecast, and hearing from the store about a
refund.

That is a sync replica plus a little static data. The workload has no joins
worth the name, no long-running jobs, no fan-out, and a request rate measured
in tens per second at ten times launch. The users are spread across Europe in
places with bad signal, so round-trip latency matters more than compute.

Three options were considered seriously.

**Firebase.** Batteries included: auth, push, crash reporting, and a client
SDK that would delete a good deal of the code in `lib/sync/`. Against it: the
data model is a document store this app does not need, the pricing is
per-operation on a workload that is mostly reads, vendor lock-in reaches into
the client, and the auth stack it saves us is one this project deliberately
keeps small anyway — no passwords means the hard parts of auth were never
going to be written here.

**A container on a VPS with Postgres.** Full control, familiar SQL, and a
fleet to operate: patching, backups, failover, and a single region that is
400 ms from half the market.

**Cloudflare Workers + D1.** Edge-close across Europe, cheap at low volume, D1
is SQLite so the server's schema reads like the client's, point-in-time
recovery is built in, and there is no fleet.

## Decision

**Cloudflare Workers with D1**, deployed with Wrangler from `workers/`, with a
staging environment defined in the same config.

The API is versioned in the path (`/v1`) with a written deprecation policy in
`workers/README.md`, because a van conversion is a five-year relationship with
a phone that may never be updated.

Four rules the implementation is held to:

**No endpoint trusts a client-supplied user id.** Identity comes from a bearer
token resolved against `sessions`, or from an `x-anonymous-id` header holding
a secret UUID the device minted offline. A request body cannot name an
account, and `test/contract.test.ts` asserts that an attacker's push naming a
victim's id writes nothing.

**Idempotency in two independent layers.** The `idempotency-key` header (the
client's outbox row id) and the client-minted entity id, which is the record's
primary key. Either alone makes a replay a no-op; the second is the one that
matters, because a client that rebuilt its outbox has new keys but the same
entity ids.

**Cursors are server-issued sequence numbers, never timestamps.** Two phones
in one van have two clocks, and a pull window computed from a phone's idea of
"now" drops whatever the other phone wrote during the skew. The sequence and
the record it belongs to are written in one D1 batch, so no cursor can skip a
row.

**Rate limiting uses the platform's own binding**, not a counter in D1 — a
write per request to enforce a read limit is the wrong shape, and a KV window
is eventually consistent in exactly the way a limit must not be. Sync is keyed
by owner so one noisy van cannot deny service to another sharing an exit node;
sign-in is keyed by IP, because the caller has no identity yet. The store's
webhook is exempt and says why in the code: throttling it turns a refund into
a user who keeps access.

## Consequences

The server is about 700 lines. It has no queue, no object store, no background
jobs and no framework, and every one of those absences is written down in the
README with the condition that would justify adding it.

D1 is SQLite, so the two schemas can be read side by side and the same
last-writer-wins rule can be spelled the same way in both. The cost is D1's
limits — no read replicas beyond what the platform gives, and a single logical
database — which are far away at this workload and would need revisiting long
before they were reached.

`FakeServer` in the Flutter app and the real Worker implement the same
contract, and the same three assertions (replay, claim, convergence) run
against both. If they ever disagree, one is wrong, and the Dart suite is the
one that will notice first because every widget test depends on it.

**Two acceptance criteria are not met yet**, and both need infrastructure that
does not exist: the load test to 10× launch traffic, and the restore-from-
backup drill. Both are scripted in `workers/README.md` with the exact commands
and where the result goes. P22 is not complete until they have been run and
the numbers written down.
