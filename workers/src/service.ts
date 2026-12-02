import { badRequest, json, type Caller } from "./http";

/** Bounding boxes bigger than this are a scrape, not a map viewport. */
const MAX_SPAN_DEG = 3;

const MAX_POINTS = 500;

/**
 * Public infrastructure in a viewport.
 *
 * Unauthenticated-but-identified: the app reads this anonymously, and the only
 * thing the caller's identity is used for is the rate limit. There is nothing
 * here to authorise — the data is a projection of OpenStreetMap plus community
 * confirmations, and the licence (ODbL) travels with every row.
 */
export async function points(request: Request, db: D1Database): Promise<Response> {
  const q = new URL(request.url).searchParams;
  const raw = ["south", "west", "north", "east"].map((k) => q.get(k));
  if (raw.some((v) => v === null || v.trim() === "" || !Number.isFinite(Number(v))))
    throw badRequest("bbox required");
  const nums = raw.map((v) => Number(v));
  const [south, west, north, east] = nums;

  if (north - south > MAX_SPAN_DEG || east - west > MAX_SPAN_DEG) {
    throw badRequest("bbox too large");
  }

  const { results } = await db
    .prepare(
      `SELECT id, name, lat, lon, services, is_free, height_barrier_cm,
              last_confirmed_at, confirmations, blocked_at, source, licence
         FROM service_points
        WHERE lat BETWEEN ?1 AND ?2 AND lon BETWEEN ?3 AND ?4
          AND blocked_at IS NULL
        LIMIT ?5`,
    )
    .bind(south, north, west, east, MAX_POINTS)
    .all();

  return json(
    { points: results, licence: "ODbL", attribution: "© OpenStreetMap contributors" },
    200,
    // Public, identical for everyone, and changes slowly. Cached at the edge
    // so a popular valley is one D1 read per minute rather than per viewer.
    { "cache-control": "public, max-age=60, stale-while-revalidate=600" },
  );
}

/**
 * A community report about a point.
 *
 * `dedupeKey` is minted on the phone and is the primary key, so an outbox
 * replay lands once. The reporter is recorded as the caller's owner id — never
 * as anything the body claims — which is what makes moderation and abuse
 * limits possible without storing who anybody is.
 */
export async function report(
  request: Request,
  db: D1Database,
  caller: Caller,
): Promise<Response> {
  const body = await request.json<{
    dedupeKey?: string;
    pointId?: string;
    kind?: string;
    payload?: unknown;
  }>();

  if (!body.dedupeKey || !body.pointId || !body.kind) {
    throw badRequest("dedupeKey, pointId and kind are required");
  }

  const result = await db
    .prepare(
      `INSERT OR IGNORE INTO service_reports
         (dedupe_key, point_id, kind, payload, reporter, created_at)
       VALUES (?1, ?2, ?3, ?4, ?5, ?6)`,
    )
    .bind(
      body.dedupeKey,
      body.pointId,
      body.kind,
      JSON.stringify(body.payload ?? {}),
      caller.owner,
      new Date().toISOString(),
    )
    .run();

  // A confirmation is the one report that changes the point itself, and only
  // the first one from a given reporter counts — which `INSERT OR IGNORE`
  // above has already decided.
  if (result.meta.changes > 0 && body.kind === "confirm") {
    await db
      .prepare(
        `UPDATE service_points
            SET confirmations = confirmations + 1,
                last_confirmed_at = ?2,
                updated_at = ?2
          WHERE id = ?1`,
      )
      .bind(body.pointId, new Date().toISOString())
      .run();
  }

  return json({ ok: true, deduped: result.meta.changes === 0 });
}
