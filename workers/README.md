# vantera-api

The minimum server that supports sync, push, service data and receipt
validation — and nothing more. See `docs/adr/0019-backend-platform.md` for why
Cloudflare Workers + D1 rather than Firebase or a container.

The app works forever without this server. Everything here is an addition:
a second device, a way back after losing a phone, and the store telling us
about a refund. Nothing in the app blocks on a response from it.

```
npm install
npm run db:apply:local      # create the schema in the local D1
npm run dev                 # http://localhost:8787
npm test                    # workerd + a real local D1
npm run typecheck
```

`wrangler types` regenerates `worker-configuration.d.ts` from the bindings.
Run it after every change to `wrangler.jsonc`. Secrets are not bindings and are
typed by hand in `src/env.d.ts` — see the comment there for the three to set.

## API

Everything is under `/v1`. Every endpoint identifies its caller from a bearer
token or an `x-anonymous-id` header; **no endpoint reads a user id from a
request body**, and `test/contract.test.ts` asserts that a body cannot name
somebody else's account.

| Method | Path | Auth | Notes |
| --- | --- | --- | --- |
| `GET` | `/health` | none | Liveness. No database read. |
| `POST` | `/v1/auth/email` | none | Always answers "sent" — no account enumeration. |
| `POST` | `/v1/auth/session` | none | Verifies a credential, claims the anonymous rows, issues a session. |
| `POST` | `/v1/auth/signout` | session | Drops this device's session. Deletes nothing. |
| `DELETE` | `/v1/account` | session | GDPR Art. 17. |
| `POST` | `/v1/sync/push` | either | `idempotency-key` header required. |
| `GET` | `/v1/sync/pull` | either | `?cursor=` — opaque, server-issued. |
| `GET` | `/v1/service/points` | either | Public infrastructure in a bbox. Edge-cached. |
| `POST` | `/v1/service/reports` | either | Deduped on a client-minted key. |
| `GET` | `/v1/forecast` | either | Cached proxy. Coordinates rounded to ~1.1 km. |
| `POST` | `/v1/push/register` | either | A device may only register itself. |
| `GET` | `/v1/billing/entitlement` | session | The server's copy. Never required for access. |
| `POST` | `/v1/billing/webhook` | shared secret | RevenueCat. Idempotent and order-safe. |

### Deprecation policy

A van conversion is a five-year relationship with a phone that may never be
updated, so old app versions will exist in the wild for years and `/v1` is a
promise rather than a formality.

* **Additive changes never bump the version.** New fields are optional, and
  clients ignore what they do not understand — `PullWorker._apply` drops an
  unknown entity and still advances its cursor.
* **A breaking change ships as `/v2`, alongside `/v1`.**
* **A version is supported for 24 months after its successor ships**, and is
  retired on an announced date, not by a deploy. The retirement date is
  published in the release notes and returned in a `Sunset` header for the
  final six months.
* **A retired version answers `410 Gone` with an upgrade URL** — never a 404,
  which is indistinguishable from a network fault and produces a support
  thread instead of an app-store update.

### Service level objectives

Measured on the Workers analytics the `observability` block enables.

| Objective | Target |
| --- | --- |
| `POST /v1/sync/push` p95 | < 300 ms |
| `GET /v1/sync/pull` p95 | < 400 ms |
| Availability (non-5xx), 30-day | ≥ 99.9 % |
| Webhook processing lag p99 | < 60 s |

Alerts fire on: 5xx rate > 1 % over 5 minutes, p95 latency above target for
15 minutes, and any webhook returning non-2xx (the provider retries, but a
sustained failure is silent revenue loss).

Logs are one structured JSON line per request and deliberately carry no token,
address, coordinate or payload — the log pipeline is a second copy of
everything it touches, and it is the copy nobody remembers to include in a
deletion request.

## Load testing

The SLO table is the pass mark. The acceptance criterion is **10× projected
launch traffic within latency SLO**, run against *staging*, never production:

```
# projected launch: 2 000 daily actives × ~8 pushes/day ≈ 0.2 rps mean,
# ~2 rps peak. 10× peak is 20 rps sustained for 10 minutes.
npx autocannon -c 50 -d 600 -R 20 \
  -H "x-anonymous-id: 00000000-0000-7000-8000-000000000001" \
  -m POST -H "idempotency-key: <uuid per request>" \
  https://vantera-api-staging.<account>.workers.dev/v1/sync/pull
```

> **Not yet run.** This needs a deployed staging environment with real
> Cloudflare account ids, which do not exist yet — `wrangler.jsonc` still
> carries `REPLACE_WITH_D1_ID`. The result goes in `docs/qa/load-test.md` when
> it is, and P22 is not complete until it is.

## Restore-from-backup drill

D1 keeps point-in-time recovery for the last 30 days. The drill exists because
a backup nobody has restored is a hypothesis, not a backup.

```
# 1. Note the current state, so the restore can be verified rather than assumed.
wrangler d1 execute vantera --remote --command \
  "SELECT count(*) AS records, max(seq) AS head FROM records"

# 2. Restore into a NEW database, never over the live one. A drill that can
#    destroy production is a worse risk than the one it tests for.
wrangler d1 create vantera-restore-drill
wrangler d1 time-travel restore vantera --timestamp <ISO-8601 an hour ago>

# 3. Verify: row counts, the sequence head, and one known account's rows.
# 4. Record the wall-clock time from step 2 to a verified step 3.
# 5. Delete the drill database.
```

> **Not yet run**, for the same reason as the load test. The result — the
> timing, and anything that went wrong — belongs in `docs/qa/restore-drill.md`,
> written down rather than remembered. P22 is not complete until it is.

## What is deliberately not here

* **No Queues.** Webhook handling is a read and an upsert; a queue would add a
  hop and a failure mode to a request that finishes in milliseconds. Add one
  when there is fan-out worth deferring.
* **R2 is read-through, never public.** The service bundles the app downloads
  are static files, and the buckets stay private: this Worker serves exactly
  `bundles/v1/manifest.json` and `bundles/v1/*.ndjson` from the `BUNDLES`
  binding (`src/bundles.ts`, unauthenticated, edge-cached), which is what
  `VANTERA_BUNDLE_URL` points at. Nothing else in the bucket is reachable.
* **No user coordinates, anywhere.** The app promises a position never leaves
  the phone. The cheapest way to keep a promise is to have nowhere to break it.
* **No password column.** See ADR 0018.
