import { ApiError, badRequest, json, type Caller } from "./http";

/**
 * Crash and non-fatal reports from the app's `PostingCrashSink`.
 *
 * Identified, not authenticated: the caller proves nothing but possession of
 * its own anonymous id — the same rules `identify` applies to sync. The
 * payload arrives already scrubbed client-side (coordinates, emails, tokens,
 * paths); it is stored verbatim because a second scrubber here would be two
 * opinions about what a leak looks like, and the payload is capped well below
 * anything that matters.
 */
const MAX_BYTES = 32 * 1024;

export async function report(
  request: Request,
  db: D1Database,
  caller: Caller,
): Promise<Response> {
  const body = await request.text();
  if (new TextEncoder().encode(body).byteLength > MAX_BYTES) {
    throw new ApiError(413, "payload_too_large", "report exceeds 32 KiB");
  }

  let parsed: { kind?: unknown; fatal?: unknown };
  try {
    parsed = JSON.parse(body) as { kind?: unknown; fatal?: unknown };
  } catch {
    throw badRequest("payload is not JSON");
  }

  await db
    .prepare(
      `INSERT INTO diagnostics (id, owner, kind, fatal, payload, received_at)
       VALUES (?1, ?2, ?3, ?4, ?5, ?6)`,
    )
    .bind(
      crypto.randomUUID(),
      // The identity that sent it, never one a body claimed.
      caller.owner,
      typeof parsed.kind === "string" ? parsed.kind : "unknown",
      parsed.fatal === true ? 1 : 0,
      body,
      new Date().toISOString(),
    )
    .run();

  return json({ ok: true });
}
