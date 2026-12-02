import { json } from "./http";
import template from "../static/dark.template.json";

/**
 * The map style for NATIVE offline packs, served as a URL.
 *
 * The iOS packager needs `mapStyleUrl` to parse as a URL: the inline style
 * JSON the renderer uses contains `{`, `"` and spaces, so `URL(string:)`
 * returns nil, the plugin's argument guard prints "unexpected arguments",
 * the setup future yields nil, and Dart's `json.decode` on it throws
 * `type 'Null' is not a subtype of type 'String'`. Rendering keeps the
 * inline document regardless — only the packager reads this URL.
 *
 * The template is generated from the single source of truth, the app's
 * `darkStyleJson` (`flutter test test/style_template_test.dart`), and
 * `__TILE_URL__` is substituted here per environment so pack tiles match
 * what the renderer reads. Regenerate + re-copy the template when the style
 * changes; the tile URL only needs the wrangler `TILE_URL` var.
 */

const TILE_URL_PLACEHOLDER = "__TILE_URL__";

interface TemplateSources {
  omt: { tiles: string[]; [k: string]: unknown };
}

/** The template with the environment tile URL baked in. Pure, for tests. */
export function renderPackStyle(tileUrl: string): string {
  const doc = JSON.parse(JSON.stringify(template)) as {
    sources: TemplateSources;
  };
  doc.sources.omt.tiles = [tileUrl];
  return JSON.stringify(doc);
}

/**
 * Serve `GET /styles/dark.json`. Public and unauthenticated, like the
 * bundles: it names no user data, and a pack that cannot fetch its style
 * is a failed download otherwise.
 */
export function servePackStyle(
  request: Request,
  tileUrl: string | undefined | null,
): Response {
  if (request.method !== "GET" || !tileUrl) {
    return json({ error: "not_found" }, 404);
  }
  return new Response(renderPackStyle(tileUrl), {
    headers: {
      "content-type": "application/json",
      // Versioned by deploy, not by view: same posture as region bundles.
      "cache-control": "public, max-age=3600, stale-while-revalidate=86400",
    },
  });
}
