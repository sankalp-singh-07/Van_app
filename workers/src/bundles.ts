import { json } from "./http";

/**
 * Static service bundles out of private R2, read-only.
 *
 * The bucket itself is never public. `VANTERA_BUNDLE_URL` is
 * `https://<worker-host>/bundles/v1`, and the app resolves a `<slug>.ndjson`
 * name from `manifest.json` — so this route serves exactly the keys the
 * publisher writes (`bundles/v1/manifest.json`, `bundles/v1/*.ndjson`) and
 * nothing else. `manifest.json` is additive: it is the index the client
 * resolves through, and old cached bundle objects keep serving unchanged.
 *
 * Public and unauthenticated, like the tiles: the data is a projection of
 * OpenStreetMap and the licence travels inside every file.
 */

/** R2 key prefix every bundle object lives under. */
const PREFIX = "bundles/v1/";

/** Only these names ever resolve: the index, or one slug/region bundle. */
const ALLOWED = /^(manifest\.json|[A-Za-z0-9][A-Za-z0-9_,.\-]*\.ndjson)$/;

/** The smallest R2 surface this handler needs — stubbed in tests. */
export interface BundleBucket {
  get(key: string): Promise<R2ObjectBody | null>;
}

/**
 * Serve `GET /bundles/v1/<file>` from R2. Anything else under the prefix —
 * traversal, nesting, unknown extensions — is a 404, and a missing binding
 * or key is a 404 rather than a 500: an unpublished region is "no point
 * source here", not a server error.
 */
export async function serveBundle(
  request: Request,
  bucket: BundleBucket | undefined | null,
): Promise<Response> {
  const pathname = new URL(request.url).pathname;
  const marker = "/bundles/v1/";
  const index = pathname.indexOf(marker);
  const name = index < 0 ? "" : pathname.slice(index + marker.length);

  if (request.method !== "GET" || !name || !ALLOWED.test(name) || name.includes("/")) {
    return json({ error: "not_found" }, 404);
  }
  if (!bucket) return json({ error: "not_found" }, 404);

  const object = await bucket.get(PREFIX + name);
  if (!object) return json({ error: "not_found" }, 404);

  const isManifest = name === "manifest.json";
  return new Response(object.body, {
    headers: {
      "content-type": isManifest ? "application/json" : "application/x-ndjson",
      // Bundles refresh on publish, not on view: the index is cheap to
      // refetch, region files are effectively immutable between publishes.
      "cache-control": isManifest
        ? "public, max-age=300, stale-while-revalidate=3600"
        : "public, max-age=3600, stale-while-revalidate=86400",
    },
  });
}
