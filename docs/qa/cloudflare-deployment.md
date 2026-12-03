# Cloudflare deployment — staging first, prod gated

How the P22 backend (`workers/`) reaches Cloudflare, in the order it must
happen. Staging is a practice run; production is a human-gated release
decision and nothing here deploys it.

## 1. What exists today (verified 2026-09-05, `wrangler d1 list`)

| Item | State |
| --- | --- |
| D1 `vantera` (`ca518eeb-…`) | EXISTS, created 2026-09-04, **0 tables — `schema.sql` never applied remotely** |
| D1 `vantera-staging` (`fbf31f11-…`) | EXISTS, created 2026-09-04, **0 tables — schema never applied** |
| `wrangler.jsonc` `database_id`s | REAL — they match `wrangler d1 list` exactly. The comment calling them placeholders, and `workers/README.md`'s `REPLACE_WITH_D1_ID` note, are **stale** |
| Prod secrets (3/3) | PRESENT: `REVENUECAT_WEBHOOK_SECRET`, `REVENUECAT_API_KEY`, `EMAIL_LINK_SIGNING_KEY` (`wrangler secret list`) |
| Staging worker `vantera-api-staging` | **NOT DEPLOYED** — `wrangler secret list --env staging` answers `Worker "vantera-api-staging" (env: staging) not found` |
| Staging secrets | UNKNOWN — cannot be listed until the worker exists |

Config hygiene (non-blocking): wrangler warns that the top-level
`d1_databases` bindings named `vantera` and `vantera_staging` are not
inherited by `env.staging`. Only `env.DB` is read by `src/`; the other two
bindings appear unused. Verify, then delete them in a follow-up so the
warning — and the implication of a second database that does not exist —
goes away. Do not touch anything else in `wrangler.jsonc` to do it.

## 2. Placeholders still remaining

| Placeholder | Where | Unblocked by |
| --- | --- | --- |
| Schema on both D1s | `workers/schema.sql` → §3 | one command each, staging first |
| Staging worker + its 3 secrets | Cloudflare dashboard / `wrangler secret put --env staging` | staging deploy (§3), then secret values from RevenueCat + a generated HMAC key |
| R2 bucket(s) for bundles | `vantera-bundles-staging` + `vantera-bundles` EXIST (created 2026-09-05), both **private** — served read-only by the Worker, see §5 | nothing; publish per §5 |
| `VANTERA_*` build defines | GitHub Variables — see [environments.md](environments.md) | human account actions, same doc |

## 3. Commands, in order — staging now, prod only when gated

From `workers/` (`npm ci` first). Staging is safe to run today; it touches
nothing production.

```
npm run db:apply:local        # local D1 + wrangler dev loop (no account needed)
npm run db:apply:staging      # SAFE: applies schema.sql to vantera-staging
npm run deploy:staging        # creates vantera-api-staging, then:
wrangler secret put REVENUECAT_WEBHOOK_SECRET --env staging
wrangler secret put REVENUECAT_API_KEY        --env staging
wrangler secret put EMAIL_LINK_SIGNING_KEY    --env staging
curl https://vantera-api-staging.<account>.workers.dev/health
```

Production — **do not run until the release decision in
[environments.md](environments.md) says so**. Applying the schema is a write
against the live database, and deploying points the release builds at it:

```
npm run db:apply               # PROD-GATED
npm run deploy                 # PROD-GATED
```

After staging is up, the two P22 acceptance items it unblocks belong in
`docs/qa/load-test.md` and `docs/qa/restore-drill.md` (procedures already in
`workers/README.md`): the 10×-peak autocannon run and the restore-into-a-new-database drill.

## 4. Secrets — names only, never values

Set with `wrangler secret put <NAME> [--env staging]`, per environment.
They are typed in `workers/src/env.d.ts` and deliberately absent from
`wrangler.jsonc`.

| Secret | Source (human action) |
| --- | --- |
| `REVENUECAT_WEBHOOK_SECRET` | RevenueCat dashboard → project → webhooks |
| `REVENUECAT_API_KEY` | RevenueCat dashboard → API keys (server key, never shipped in-app) |
| `EMAIL_LINK_SIGNING_KEY` | generated once per env (`openssl rand -hex 32`), stored nowhere else |

## 5. R2 bundle hosting

Static bundles go through the Worker, not around it (`workers/src/bundles.ts`).
Both buckets stay **private** — no public access, no custom domain. The Worker
serves exactly two shapes from the `BUNDLES` binding, unauthenticated and
edge-cached, and 404s everything else (traversal, nesting, unknown
extensions, unpublished regions):

```
GET /bundles/v1/<slug>.ndjson   # one per region, e.g. georgia.ndjson, us-georgia.ndjson (CI fixture: ci.ndjson)
GET /bundles/v1/manifest.json   # versioned index, additive
```

`VANTERA_BUNDLE_URL` is the Worker prefix, per environment:

```
staging: https://vantera-api-staging.faides-sankalp.workers.dev/bundles/v1
prod:    https://vantera-api.<account>.workers.dev/bundles/v1   # PROD-GATED, not deployed
```

Bucket layout (one bucket per env: `vantera-bundles`, `vantera-bundles-staging`):

```
bundles/v1/<slug>.ndjson   # byte-identical ETL output, namespaced (georgia.ndjson vs us-georgia.ndjson)
bundles/v1/manifest.json   # versioned index, additive
```

App resolves via `resolveBundleName` + `HttpServiceBundleSource.fileUrl` only
(never bbox-derived filenames): region → canonical bundle key via the
production manifest index. Slugs are namespaced for same-name geographies:
country Georgia = `georgia.ndjson` (Caucasus bbox [41.05,39.88,43.58,46.73]),
US state = `us-georgia.ndjson` (US bbox [30.35,-85.60,35.00,-80.74]).
`manifest.json` is the additive index beside bundles, so old cached bundle
objects keep serving unchanged. The regional NDJSON format (`BundleManifest` first line,
one `ServiceRecord` per line, `kBundleFormat = 1`) is unchanged; the ETL is
untouched.

`manifest.json` shape (written by `tool/publish_bundles.dart`, `format: 1`):

```json
{
  "format": 1,
  "builtAt": "<iso>",
  "files": [
    {"name": "georgia.ndjson", "region": "Georgia", "count": 3583,
     "bbox": [41.05, 39.88, 43.58, 46.73], "bytes": 727997},
    {"name": "us-georgia.ndjson", "region": "us-georgia", "count": 1001,
     "bbox": [30.35, -85.60, 35.00, -80.74], "bytes": 219883}
  ]
}
```

Publishing (no manual per-file uploads — one tool run, one paste):

```
dart run tool/ingest_services.dart --region NAME --bbox a,b,c,d --out build/services/
dart run tool/publish_bundles.dart --dir build/services --out build/r2
# tool prints a single sh loop of `wrangler r2 object put ... --remote`
# commands; paste once. `--remote` is load-bearing: without it wrangler
# writes to local dev storage and the Worker keeps serving the old remote
# objects (stale-manifest/404 symptoms no redeploy can fix).
# VANTERA_BUNDLE_URL is the staging/prod Worker prefix in the box above —
# the buckets stay private, there is no public-host URL to fill in.
```

Buckets already exist (both envs); if one ever needs recreating it is a human
step (`wrangler r2 bucket create vantera-bundles[-staging]`, private — no
public access, no custom domain). The publish tool never creates buckets
and never deletes objects: publishing must be unable to destroy.
