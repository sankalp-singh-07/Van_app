/**
 * The small shared middle: identity, errors, logging, hashing.
 *
 * Every route in `index.ts` goes through `identify`. There is deliberately no
 * way to reach a handler with a user id that came out of a request body.
 */

/** An authenticated caller, or an anonymous one. Never a claim from a body. */
export type Caller =
  | { kind: "account"; owner: string; accountId: string; deviceId: string }
  | { kind: "anonymous"; owner: string };

/** Thrown by handlers; turned into a response by `index.ts`. */
export class ApiError extends Error {
  constructor(
    readonly status: number,
    readonly code: string,
    message?: string,
  ) {
    super(message ?? code);
  }
}

/**
 * How long a device session lasts, and it is a *sliding* window: every
 * authenticated request extends it (throttled to one D1 write per session per
 * day), so a van that syncs even once every few months never sees a 401. The
 * constant lives here rather than in `auth.ts` because the renewal happens in
 * `identify` below, on the one path every authenticated request already walks.
 */
export const SESSION_DAYS = 180;

/** Renew only when less than this much lifetime is left: one write/day max. */
const RENEW_WHEN_BELOW_MS = (SESSION_DAYS - 1) * 86_400_000;

export const badRequest = (why: string) => new ApiError(400, "bad_request", why);
export const unauthorised = () => new ApiError(401, "unauthorised");
export const tooMany = () => new ApiError(429, "rate_limited");

export function json(body: unknown, status = 200, headers: HeadersInit = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "content-type": "application/json", ...headers },
  });
}

/**
 * SHA-256, hex. Used for every secret this database stores about a person:
 * session tokens, magic-link tokens, and email addresses.
 *
 * Not a password hash and not pretending to be one — there is no password
 * here, and the inputs are either 256-bit random tokens (where a slow KDF buys
 * nothing) or addresses being pseudonymised rather than protected against a
 * dictionary attack.
 */
export async function sha256(value: string): Promise<string> {
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(value),
  );
  return [...new Uint8Array(digest)]
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

/**
 * Constant-time comparison for shared secrets.
 *
 * `a === b` on a webhook secret leaks its length and prefix through timing.
 * `timingSafeEqual` needs equal-length buffers, so both sides are hashed first
 * — which also makes the comparison length-independent.
 */
export async function secretEquals(a: string, b: string): Promise<boolean> {
  const encoder = new TextEncoder();
  const [x, y] = await Promise.all([
    crypto.subtle.digest("SHA-256", encoder.encode(a)),
    crypto.subtle.digest("SHA-256", encoder.encode(b)),
  ]);
  return crypto.subtle.timingSafeEqual(x, y);
}

/**
 * Who is calling.
 *
 * Two supported identities, and the app relies on both:
 *
 *  * a bearer token, resolved against `sessions` — the server decides which
 *    account it belongs to, and there is no code path in which a request body
 *    can influence that;
 *  * an anonymous id, which is a secret UUIDv7 the device minted offline and
 *    has never published. It authorises nothing but its own rows, which is
 *    exactly the amount of authority an anonymous install needs, and it is
 *    what lets the app work for years without an account.
 */
export async function identify(
  request: Request,
  db: D1Database,
): Promise<Caller> {
  const auth = request.headers.get("authorization");

  if (auth?.startsWith("Bearer ")) {
    const tokenHash = await sha256(auth.slice(7));
    const row = await db
      .prepare(
        `SELECT s.account_id, s.device_id, s.expires_at
           FROM sessions s
           JOIN accounts a ON a.id = s.account_id
          WHERE s.token_hash = ?1
            AND s.expires_at > ?2
            AND a.deleted_at IS NULL`,
      )
      .bind(tokenHash, new Date().toISOString())
      .first<{ account_id: string; device_id: string; expires_at: string }>();

    if (!row) throw unauthorised();

    // Sliding expiry. A client maps 401 to "give up on this row", so an
    // expired session does not just log the device out — it bricks sync. The
    // write is throttled: with `expires_at` always `now + SESSION_DAYS`, less
    // than SESSION_DAYS-1 remaining means more than a day has passed since
    // the last renewal, which bounds this to one D1 write per session per day.
    if (Date.parse(row.expires_at) - Date.now() < RENEW_WHEN_BELOW_MS) {
      await db
        .prepare(`UPDATE sessions SET expires_at = ?2 WHERE token_hash = ?1`)
        .bind(tokenHash, new Date(Date.now() + SESSION_DAYS * 86_400_000).toISOString())
        .run();
    }

    return {
      kind: "account",
      owner: row.account_id,
      accountId: row.account_id,
      deviceId: row.device_id,
    };
  }

  const anonymous = request.headers.get("x-anonymous-id");
  // Shaped like a UUID or not at all. A short or attacker-chosen "anonymous
  // id" would be a namespace anyone could squat.
  if (anonymous && /^[0-9a-f-]{36}$/i.test(anonymous)) {
    return { kind: "anonymous", owner: anonymous };
  }

  throw unauthorised();
}

/**
 * One structured line per request. JSON so it is searchable in the dashboard
 * rather than grep-able by eye.
 *
 * Never logs a token, an email address, a coordinate or a payload — the log
 * pipeline is a second copy of everything it touches, and it is the copy
 * nobody remembers to include in a deletion request.
 *
 * `owner` is pseudonymised with a synchronous FNV-1a hash (not the raw
 * account/anonymous id): raw ids in logs are a second copy of identity that
 * survives deletion requests. Async SHA-256 is unavailable here — logRequest
 * runs in `finally` without awaiting — and a stable non-cryptographic hash
 * preserves per-owner grouping without preserving the owner.
 */
export function hashOwnerSync(owner: string): string {
  let h = 0x811c9dc5;
  for (let i = 0; i < owner.length; i++) {
    h ^= owner.charCodeAt(i);
    h = Math.imul(h, 0x01000193) >>> 0;
  }
  return `h${h.toString(16).padStart(8, "0")}`;
}

export function logRequest(fields: {
  requestId: string;
  method: string;
  route: string;
  status: number;
  ms: number;
  owner?: string;
  error?: string;
}) {
  const line = {
    ts: new Date().toISOString(),
    ...fields,
    ...(fields.owner ? { owner: hashOwnerSync(fields.owner) } : {}),
  };
  if (fields.status >= 500) console.error(JSON.stringify(line));
  else if (fields.status >= 400) console.warn(JSON.stringify(line));
  else console.log(JSON.stringify(line));
}
