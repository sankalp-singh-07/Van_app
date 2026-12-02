import { badRequest, json, type Caller } from "./http";

/**
 * The solar/weather proxy.
 *
 * Two reasons it exists rather than the app calling Open-Meteo directly:
 *
 *  * **Privacy.** The app's one unavoidable disclosure is roughly where the
 *    van is. Sending it to one host we control, at two decimal places
 *    (~1.1 km, the same resolution ADR 0010 rounds stored anchors to), is
 *    strictly better than sending it to a third party we cannot audit.
 *  * **Cost.** A cache key of (cell, day) collapses every van in a valley into
 *    one upstream request.
 *
 * It is a proxy and not a rewrite: the response body is passed through
 * untouched, because the client already parses it and two parsers that must
 * agree forever is a bug generator.
 */
const DECIMALS = 2;

/** Six hours, matching the client's own forecast TTL. */
const TTL_SECONDS = 6 * 60 * 60;

export async function forecast(
  request: Request,
  env: Env,
  _caller: Caller,
): Promise<Response> {
  const q = new URL(request.url).searchParams;
  // Two naming schemes on purpose: the app's original `lat/lon/days`, and —
  // since weather_api.dart points at this proxy instead of at the provider —
  // Open-Meteo's own `latitude/longitude/forecast_days`, so the client's URL
  // builder needed no second dialect. The daily series and timezone are fixed
  // here rather than trusted from the query: they are the only values the
  // client parses, and a proxy that forwards arbitrary upstream params is an
  // open relay with extra steps.
  const lat = Number(q.get("lat") ?? q.get("latitude"));
  const lon = Number(q.get("lon") ?? q.get("longitude"));
  const rawDays = q.get("days") ?? q.get("forecast_days");
  const days = rawDays === null ? 7 : Number(rawDays);

  if (!Number.isFinite(lat) || !Number.isFinite(lon)) throw badRequest("lat and lon required");
  if (!Number.isInteger(days) || days < 1 || days > 16) throw badRequest("days must be an integer in 1..16");
  if (lat < -90 || lat > 90 || lon < -180 || lon > 180) throw badRequest("out of range");

  // Rounded here as well as on the client. The client rounds because it
  // promised to; this rounds because a floor that holds when a caller forgets
  // is worth more than a promise that only one side keeps — and because it is
  // what makes the cache key coarse enough to be worth having.
  const upstream = new URL("/v1/forecast", env.FORECAST_ORIGIN);
  upstream.searchParams.set("latitude", lat.toFixed(DECIMALS));
  upstream.searchParams.set("longitude", lon.toFixed(DECIMALS));
  upstream.searchParams.set(
    "daily",
    "shortwave_radiation_sum,temperature_2m_mean,temperature_2m_min",
  );
  upstream.searchParams.set("timezone", "UTC");
  upstream.searchParams.set("forecast_days", String(days));

  const cacheKey = new Request(upstream.toString(), { method: "GET" });
  const cache = caches.default;

  const hit = await cache.match(cacheKey);
  if (hit) return hit;

  const response = await fetch(upstream.toString(), {
    // Cloudflare's own edge cache on the subrequest, so two colos asking at
    // the same second still only cost one upstream call each at worst.
    cf: { cacheTtl: TTL_SECONDS, cacheEverything: true },
  });

  if (!response.ok) {
    // Never fabricate weather. The client's forecast ladder has a documented
    // climatology fallback and labels itself as such; a made-up number here
    // would be indistinguishable from a measured one.
    return json({ error: "forecast_unavailable" }, 503);
  }

  const cached = new Response(response.body, response);
  cached.headers.set("cache-control", `public, max-age=${TTL_SECONDS}`);
  await cache.put(cacheKey, cached.clone());
  return cached;
}

/**
 * Push registration.
 *
 * The token is stored against the device, not the account, because that is
 * what it addresses — and it is deleted with the device on sign-out or
 * deletion. Nothing else about a notification lives on the server: P18's
 * notifications are all computed on the phone, from data the phone already
 * has, which is why they arrive with no signal.
 */
export async function registerPush(
  request: Request,
  db: D1Database,
  caller: Caller,
): Promise<Response> {
  const body = await request.json<{
    deviceId?: string;
    token?: string;
    platform?: string;
  }>();

  if (!body.deviceId || !body.token) throw badRequest("deviceId and token required");
  // A device may only register itself. Without this, any caller could point
  // another account's push token at their own.
  if (caller.kind === "account" && body.deviceId !== caller.deviceId) {
    throw badRequest("deviceId does not match this session");
  }

  const now = new Date().toISOString();
  await db
    .prepare(
      `INSERT INTO devices (id, account_id, platform, push_token, created_at, last_seen_at)
       VALUES (?1, ?2, ?3, ?4, ?5, ?5)
       ON CONFLICT(id) DO UPDATE SET
         platform = excluded.platform,
         push_token = excluded.push_token,
         last_seen_at = excluded.last_seen_at`,
    )
    .bind(
      body.deviceId,
      caller.kind === "account" ? caller.accountId : null,
      body.platform ?? null,
      body.token,
      now,
    )
    .run();

  return json({ ok: true });
}
