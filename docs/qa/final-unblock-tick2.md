# FINAL RELEASE UNBLOCK — TICK 2 — Shared Status

Date: 2026-09-19. Coordinator-owned. No new worldwide ingestion.

## B1 Worker bbox guard — DEPLOYED
- Deployment ID: `3b88ae75-756f-4928-8b51-b5a13b93ecdf`
- Previous: `75ce6393-94c9-46e3-8178-c9fbe925daaa`
- URL: `https://vantera-api.faides-sankalp.workers.dev`
- Files: `workers/src/service.ts`, `workers/test/contract.test.ts` only (6 out-of-scope workers files stashed, 2 untracked tests set aside, tree restored post-deploy).
- Tests: `tsc --noEmit` PASS, contract 23/23 PASS, full release-tree 54 PASS.
- Bindings: D1 `vantera`, R2 `vantera-bundles`, `ENVIRONMENT=production`, `/health` ok.
- Smoke (prod, GET-only, no D1 writes): small bbox 200 / 3x3deg 200 / >3deg 400 `bbox too large` / missing param 400 `bbox required` / mid-ocean empty 200 `[]` / ODbL+OSM attribution preserved / no 5xx.

## B2 In-app bundle E2E — PROVEN AT RUNTIME (4/5 green, 5th = prod data defect, not client)
- Device: Medium_Phone_API_36.0 (emulator-5554). Base: `https://vantera-api.faides-sankalp.workers.dev/bundles/v1` asserted on-device.
- Real `HttpServiceBundleSource.loadInto` on-device, manifest 200 63,427 bytes.
- georgia.ndjson 200 727,997b 3583 written / rwanda 200 194,278b 927 / us-oregon 200 442,738b 2037 / seychelles 200 876b 3 — all ODbL, in-geography samples ok.
- us-georgia: `resolveBundleName` returns null for true US box → visible `StateError: no published bundle covers...` (correct fail). Direct `us-georgia.ndjson` 200 219,883b 1001 correct US coords. Root cause: prod `manifest.json` us-georgia row duplicates Caucasus bbox `[41.05,39.88,43.58,46.73]`. Fix = republish index row only, no client change, no ingestion.
- Client verdict: NO bbox-derived filenames. `loadInto` via `resolveBundleName+fileUrl` only. No fix/regression needed.
- Tests: `bundle_contract 7/7`, `bundle_index 12/12`, live `bundle_live_e2e_test` PASS on emulator.
- Doc debt: `docs/qa/cloudflare-deployment.md` §5 still shows old `<bbox>.ndjson` scheme.

## B3 Prod D1 — OWNER DECISION REQUIRED (recommend: WAIVE)
- Prod `vantera.service_points` = 0 rows, schema deployed. Staging = 678,802 rows.
- Release is offline-first; prod D1 only gates online bbox API. WAIVE = ship staging-backed, prod stays migrated-but-empty, seed as separate gated task. SEED = chunk-by-chunk 678k load, hours-days, partial-seed lying-prod risk.
- [ ] WAIVE (recommended) / [ ] SEED (owner names region set)

## B4 Signing — fail-loud verified, NO prod keystore/artifact
- Guard: `android/app/build.gradle.kts:124-156` throws on `*Prod*Release` without key.properties / missing storeFile / debug keystore. Mirrored in `tool/check_release_config.dart:111-133`, CI `release-config` job.
- Absent: `android/key.properties`, `*.jks`, prod AAB. `.gitignore` correctly ignores them.
- Plan: owner `keytool -genkeypair` off-repo → `key.properties` → GH Secrets wiring → Play `com.vantera.app` internal track → verify `bundleProdRelease` + guard fires without key. Also: CI prod has no `REVENUECAT_*` defines; APK 101.7MB vs 45MB ceiling (splits/AAB pass) is policy decision.

## B5 Provenance — audit done, NO re-publish yet
- 152 = `statusCounts.queued` stale header (actually 153 staged, 6 unavailable, 1 excluded, covered 2→3). 235 not reproducible locally (171 units + 65 ndjson + manifests; likely coordinator join — need source definition).
- Unattributed hash: `tool/publish_bundles.dart:91-93` emits `{format,builtAt,files[name,region,count,bbox,bytes]}` — no SHA/publisher/source/checksum/D1 status. Live staging manifest (2026-09-14) differs from local build (2026-09-17) → live run unattributable.
- Fix (staging-only, no data re-upload): extend manifest with `sha256,sourceUrl,sourceDate,checksum,d1ImportStatus,validationStatus,apiVerify*,gitSha,publisher`, re-stage + `wrangler r2 object put .../manifest.json`. Also: dedupe Bremen alias pair, stub policy for 9 zero-count bundles.
- New from B2: us-georgia index bbox row corrupt — include in same manifest fix.

## Owner unblocks (no ingestion)
1. B3: check WAIVE/SEED.
2. B4: generate keystore + CI secrets + first internal-track AAB; decide REVENUECAT defines + APK size policy.
3. B5: define 235 source; approve manifest-only republish (staging first) incl. us-georgia bbox fix + Bremen dedupe.
4. Docs: fix `cloudflare-deployment.md` §5 bbox URL scheme.
