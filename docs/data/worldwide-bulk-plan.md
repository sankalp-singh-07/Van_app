# VANTERA worldwide BULK plan — 930 GB HDD workspace (deadline-optimized)

> Active workspace: `D:\vantera-bulk` on TOSHIBA EXT (931 GB free at setup).
> This doc EXTENDS `worldwide-service-pipeline.md`: steps 6–17 per unit are
> reused unchanged. Only steps 1–5 change (bulk stage + partition).
> Old ≤35 GB workspace cap and continent-file ban do NOT apply to `D:\`.
> Fallbacks retained: Overpass (lightweight) + PBF-per-unit
> (`tool/worldwide_process.ps1` untouched).

## Guards (HDD)

- `D:\` free must be ≥ 50 GB before any bulk download; abort otherwise.
- Projected peak = staged sources + 2× current source (extract tmp +
  elements) + 10 GB; abort if projected peak > free.
- Never fill to failure: re-check free after each source; stop queue on breach.
- Bounded memory preserved: streaming 2-pass extract, no full-PBF-in-RAM.
- Staging-only, no prod DB/worker, no MAX_SPAN_DEG / D1 schema / app-ID changes.

## Geofabrik hierarchy (verified 2026-09-07 via HEAD, redirect to ftp5 mirror)

All sources have sibling `.md5` checksums. Sizes are Content-Length at check
time (extracts rotate; orchestrator re-checks + verifies md5 per run).

| # | Source extract (authoritative) | Size | Covered manifest units (queued only) |
|---|---|---|---|
| S1 | `https://download.geofabrik.de/europe-latest.osm.pbf` | ~34.9 GB | germany, greece, serbia, montenegro, kosovo, macedonia, bosnia-herzegovina, croatia, slovenia, slovakia, hungary, romania, moldova, ukraine, belarus, poland, czech-republic, turkey, georgia, cyprus (20) |
| S2 | `https://download.geofabrik.de/north-america-latest.osm.pbf` | ~19.3 GB | canada, greenland, mexico, puerto-rico, us-virgin-islands (5; us-STATES-SEQUENTIAL handled separately — bulk candidates available but unit stays state-sequential until its bbox contract is defined) |
| S3 | `https://download.geofabrik.de/central-america-latest.osm.pbf` | ~0.79 GB | belize, guatemala, el-salvador, honduras, nicaragua, costa-rica, panama, bahamas, cuba, jamaica, haiti-and-domrep (11) |
| S4 | `https://download.geofabrik.de/south-america-latest.osm.pbf` | ~4.1 GB | brazil, argentina, chile, colombia, peru, venezuela, ecuador, bolivia, paraguay, uruguay, guyana, suriname (12) |
| S5 | `https://download.geofabrik.de/africa-latest.osm.pbf` | ~7.9 GB | south-africa, tanzania, algeria, angola, somalia, sudan, south-sudan, senegal-and-gambia, sierra-leone, seychelles, sao-tome-and-principe (11; africa-REMAINING-SEQUENTIAL stays sequential per-country) |
| S6 | `https://download.geofabrik.de/asia-latest.osm.pbf` | ~16.2 GB | armenia, azerbaijan, syria, lebanon, israel-and-palestine, jordan, iraq, iran, gcc-states, afghanistan, kazakhstan, uzbekistan, turkmenistan, kyrgyzstan, tajikistan, india, pakistan, bangladesh, nepal, bhutan, sri-lanka, maldives, china, japan, south-korea, north-korea, taiwan, mongolia, philippines, vietnam, laos, cambodia, thailand, myanmar, malaysia-singapore-brunei, indonesia, east-timor (37) |
| S7 | `https://download.geofabrik.de/australia-oceania-latest.osm.pbf` | ~1.6 GB | australia, new-zealand, papua-new-guinea, new-caledonia, fiji, solomon-islands, vanuatu, samoa, tonga, polynesie-francaise, american-oceania, cook-islands, kiribati, marshall-islands, micronesia, nauru, niue, palau, pitcairn-islands, tokelau, tuvalu, wallis-et-futuna, ile-de-clipperton (23) |
| S8 | `https://download.geofabrik.de/russia-latest.osm.pbf` | ~4.2 GB | russia (1; single-unit, no partition — PBF-per-unit path) |

Total staged if all held: ~89 GB. Peak with one source + artifacts: source
size + ~2× source transient + <1 GB elements/NDJSON. Fits in 931 GB with
>800 GB margin. Sources run in PARALLEL via
`tool/worldwide_bulk_parallel.ps1` (`-MaxParallel 3`, partition token pool 3:
S1/S2/S6 take 2 tokens, small sources 1; manifest updates mkdir+PID locked;
R2 manifest.json merged + uploaded once at the end). Default batch order:
S3, S7, S4, S5, S8, S6, S2, S1 (smallest first). Only parallel sources are
staged at once unless `--keep-sources` is passed.

Fallbacks (NOT in bulk sources): bermuda, saint-pierre-et-miquelon,
guadeloupe, martinique, guyane, falklands (tiny europe/france|uk sub-extracts,
PBF-per-unit); cayman-tbd, yemen, africa-REMAINING, us-STATES (Overpass or
sequential per-state/country). Completed units (24) are never reprocessed —
partitioner routes to them but the orchestrator skips completed units.

## Extraction strategy (per bulk source)

1. Download to `D:\vantera-bulk\sources\<name>-latest.osm.pbf` + `.md5`, verify
2. ONE streaming run of `tool/worldwide_bulk_partition.js --in SRC
   --manifest data/worldwide-coverage.json --units slug,... --outDir
   D:\vantera-bulk\elements` (2 passes, same bounded-memory model as
   `extract.js`: candidate nodes emitted, candidate ways deferred, coords only
   for `needed` ids). `keep()` semantics IMPORTED from `extract.js` — single
   definition, no drift.
3. Partition inside the same run: each candidate's lat/lon (node) or way-center
   (mean of resolved refs) is routed to the FIRST unit (smallest-bbox-area
   order) whose authoritative Geofabrik `<unit>.poly` polygon rings contain
   the point (antimeridian-safe point-in-polygon; bbox rectangle only as a
   fallback when no .poly resolves). Bbox rectangles MUST NOT route island
   archipelagos: antimeridian spans degenerate to full-longitude bands
   (kiribati/tuvalu) and multi-part min/max covers ocean plus other units
   (australia/fiji) — rectangles starved island units SILENTLY (proven
   2026-09-08: 232 kiribati + 57 tonga points misrouted, Holguín/Cuba POIs in
   the bahamas bundle). Unmatched go to `overflow-elements.json` (must be
   investigated; proves no silent loss). `audit_claim.js` proves every element
   inside its own polygon with no earlier unit starved (fail-closed).
4. Per-unit `<slug>-elements.json` written atomically (tmp + rename),
   deterministic sort (type, id). Stats printed: per-unit emitted, overflow
   count, waysNoCenter, neededRefs, RAM.

## Partition strategy / boundary integrity

- One owner per point (first-match in manifest order) → no duplicates.
- Overflow bucket + `partition-audit.json` (total candidates, per-unit counts,
  overflow count, sum check) → no silent loss: `sum(per-unit) + overflow ==
  total emitted`.
- Completed units receive partitioned files too but are SKIPPED downstream
  (no D1/R2/manifest writes) — keeps the audit sum exact.
- Determinism: same input + manifest → byte-identical per-unit files
  (sorted, atomic writes; verified by double-run hash in parity gate).

## Per-unit downstream (unchanged contract)

For each QUEUED covered unit with non-empty elements: normalize
(`ingest_services.dart --from`), validate, D1 chunks → staging import,
data-anchored ≤3° API verify, R2 `--remote` publish, HTTP byte compare,
parser/count/ODbL verify, atomic manifest update, cleanup of that unit's
elements. Empty-elements units fail closed (recorded, never marked complete).
Any unit failure records + continues; global infra failure aborts the source.
