# Service search load notes (staging)

Method: single-sample operator curls against the staging Worker
(`GET /v1/service/points`), `x-anonymous-id` header, 2026-09-05, D1 at
2166 rows. These are existence proofs and regression tripwires, not a load
test — p95 needs a real harness (k6 or the device farm) and is NOT claimed
here.

| Viewport | Points | Bytes | Single-sample latency |
|---|---|---|---|
| Bremen `52.9,8.0,53.7,9.1` (254 stops, cold) | 254/254 | ~60 KB | 22.9 s (cold start: Worker + D1) |
| DC `38.79,-77.12,39.0,-76.9` (247 stops) | 247/247 | ~59 KB | 550 ms |
| Tokyo `35.5,139.6,35.8,140.0` (1659 stops) | 500/1659 (cap) | ~119 KB | 880 ms |
| Oversize 5° × 20° | 400, no rows read | — | — |

Server caps that bound every load story: 3° bbox span (else 400), 500 rows
per response, `blocked_at IS NULL` filter, 60 s edge cache
(`stale-while-revalidate=600`). D1 `size_after` at 2166 rows: 507,904 bytes.

Re-run the table after each staging data load; any 200→non-200 change or
order-of-magnitude latency move is a release blocker. Before claiming
production readiness for ~1,000 users: run a scripted sweep (dense + sparse
+ oversize viewports, sustained 5 min) and record p95 per viewport class.
