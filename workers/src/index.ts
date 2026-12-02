import * as auth from "./auth";
import * as billing from "./billing";
import * as bundles from "./bundles";
import * as diagnostics from "./diagnostics";
import * as forecast from "./forecast";
import * as service from "./service";
import * as styles from "./styles";
import * as sync from "./sync";
import { ApiError, identify, json, logRequest, tooMany, type Caller } from "./http";

/**
 * The whole API surface, versioned in the path.
 *
 * Old app versions will exist in the wild for years — a van conversion is a
 * five-year relationship with a phone that may never be updated — so `/v1`
 * is a promise, not a formality. The deprecation policy is in README.md and
 * amounts to: a version is supported for 24 months after its successor ships,
 * and it is retired by a documented, announced date rather than by a deploy.
 */

type Handler = (
  request: Request,
  env: Env,
  caller: Caller,
) => Promise<Response>;

/** Routes that must not require a session — sign-in and the store's webhook. */
const PUBLIC: Record<string, (request: Request, env: Env) => Promise<Response>> = {
  "POST /v1/auth/email": (request, env) => auth.requestEmailLink(request, env.DB),
  "POST /v1/auth/session": (request, env) => auth.signIn(request, env.DB, env),
  "POST /v1/billing/webhook": (request, env) => billing.webhook(request, env.DB, env),
};

const ROUTES: Record<string, Handler> = {
  "POST /v1/sync/push": (request, env, caller) => sync.push(request, env.DB, caller),
  "GET /v1/sync/pull": (request, env, caller) => sync.pull(request, env.DB, caller),
  "POST /v1/auth/signout": (request, env, caller) => auth.signOut(request, env.DB, caller),
  "DELETE /v1/account": (_request, env, caller) => auth.deleteAccount(env.DB, caller),
  "GET /v1/service/points": (request, env) => service.points(request, env.DB),
  "POST /v1/service/reports": (request, env, caller) => service.report(request, env.DB, caller),
  "POST /v1/diagnostics": (request, env, caller) => diagnostics.report(request, env.DB, caller),
  "GET /v1/forecast": (request, env, caller) => forecast.forecast(request, env, caller),
  "POST /v1/push/register": (request, env, caller) =>
    forecast.registerPush(request, env.DB, caller),
  "GET /v1/billing/entitlement": (_request, env, caller) =>
    billing.entitlement(env.DB, caller),
};

export default {
  async fetch(request: Request, env: Env, ctx: ExecutionContext): Promise<Response> {    const started = Date.now();
    const requestId = crypto.randomUUID();
    const url = new URL(request.url);
    // Normalize trailing slash so /v1/sync/push/ matches /v1/sync/push.
    const pathname =
      url.pathname.length > 1 && url.pathname.endsWith("/")
        ? url.pathname.slice(0, -1)
        : url.pathname;
    const route = `${request.method} ${pathname}`;

    let status = 500;
    let owner: string | undefined;
    let error: string | undefined;

    try {
      if (pathname === "/health") {
        status = 200;
        return json({ ok: true, environment: env.ENVIRONMENT });
      }

      // The pack style for native offline downloads (see `src/styles.ts`):
      // a URL the packager can fetch, which the inline render document
      // can never be on iOS. Same public posture as the bundles below.
      if (pathname === "/styles/dark.json") {
        const response = styles.servePackStyle(request, env.TILE_URL);
        status = response.status;
        return response;
      }

      // Static service bundles out of private R2 — public by design (it is
      // OSM data with the licence inside), served by this Worker rather than
      // a public bucket so the bucket itself stays private. No session, no
      // rate limit: same precedent as the tiles.
      if (pathname === "/bundles/v1" || pathname.startsWith("/bundles/v1/")) {
        const response = await bundles.serveBundle(request, env.BUNDLES);
        status = response.status;
        return response;
      }

      const publicHandler = PUBLIC[route];
      if (publicHandler) {
        // Keyed by IP, not by identity: the whole point of these endpoints is
        // that the caller does not have one yet.
        //
        // The store's webhook is deliberately exempt. It arrives from a small
        // set of the provider's IPs in bursts, and throttling it would drop
        // *revenue events* — a rate limit that turns a refund into a user who
        // keeps access is worse than the flood it prevents. It is protected
        // instead by a shared secret checked before any database work, and by
        // the platform's own DDoS layer in front of that.
        if (route !== "POST /v1/billing/webhook") {
          await limit(env.AUTH_LIMIT, clientIp(request));
        }
        const response = await publicHandler(request, env);
        status = response.status;
        return response;
      }

      const handler = ROUTES[route];
      if (!handler) {
        status = 404;
        return json({ error: "not_found" }, 404);
      }

      const caller = await identify(request, env.DB);
      owner = caller.owner;
      await limit(env.SYNC_LIMIT, caller.owner);

      const response = await handler(request, env, caller);
      status = response.status;

      // Cheap and useful, and it must not delay the response: "when did this
      // device last sync" is the first question of every support thread.
      if (caller.kind === "account") {
        ctx.waitUntil(touchDevice(env.DB, caller.deviceId));
      }
      return response;
    } catch (thrown) {
      // Explicit handling rather than `passThroughOnException`, which hides
      // the bug and returns something nobody chose.
      if (thrown instanceof ApiError) {
        status = thrown.status;
        error = thrown.code;
        return json({ error: thrown.code, detail: thrown.message }, thrown.status);
      }
      status = 500;
      error = thrown instanceof Error ? thrown.message : String(thrown);
      return json({ error: "internal", requestId }, 500);
    } finally {
      logRequest({
        requestId,
        method: request.method,
        route: pathname,
        status,
        ms: Date.now() - started,
        owner,
        error,
      });
    }
  },

  /**
   * Nightly housekeeping, on a cron trigger — free tier, no paid scheduler.
   *
   * Billing first: webhooks are at-least-once, which also means "occasionally
   * never", so expiry is swept locally and anything still claiming to be live
   * is checked upstream. Then diagnostics retention: crash payloads are worth
   * a month of debugging and not one day more.
   */
  async scheduled(_controller: ScheduledController, env: Env, ctx: ExecutionContext): Promise<void> {
    ctx.waitUntil(
      (async () => {
        await billing.reconcileAll(env.DB, env);
        await env.DB.prepare(`DELETE FROM diagnostics WHERE received_at < ?1`)
          .bind(new Date(Date.now() - 30 * 86_400_000).toISOString())
          .run();
      })(),
    );
  },
} satisfies ExportedHandler<Env>;

/**
 * Rate limiting through the platform's own binding rather than a counter in
 * D1: a write per request to enforce a read limit is the wrong shape, and a
 * KV-based window is eventually consistent in exactly the way a limit must not
 * be.
 *
 * The binding is optional at runtime so `wrangler dev` and the test pool work
 * without it — absent means unlimited, which is correct for both.
 */
async function limit(limiter: RateLimit | undefined, key: string): Promise<void> {
  if (!limiter) return;
  const { success } = await limiter.limit({ key });
  if (!success) throw tooMany();
}

/** Cloudflare sets this on every request; the header is not client-settable. */
function clientIp(request: Request): string {
  return request.headers.get("cf-connecting-ip") ?? "unknown";
}

async function touchDevice(db: D1Database, deviceId: string): Promise<void> {
  await db
    .prepare(`UPDATE devices SET last_seen_at = ?2 WHERE id = ?1`)
    .bind(deviceId, new Date().toISOString())
    .run();
}
