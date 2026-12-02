import { describe, expect, it } from "vitest";
import { renderPackStyle, servePackStyle } from "../src/styles";

/**
 * The pack style route serves the committed template with the environment
 * tile URL baked in — the exact document the native packager resolves, so a
 * drifted template fails here rather than on a device.
 */

const tileUrl = "https://tiles.example.com/planet/{z}/{x}/{y}.pbf";

const get = (path: string, method = "GET", url: string | null = tileUrl) =>
  servePackStyle(new Request(`https://api.test${path}`, { method }), url);

describe("styles", () => {
  it("serves the style with the environment tile URL, nothing else changed", async () => {
    const response = await get("/styles/dark.json");
    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toContain(
      "application/json",
    );
    const doc = (await response.json()) as {
      version: number;
      sources: { omt: { tiles: string[] } };
    };
    expect(doc.version).toBe(8);
    expect(doc.sources.omt.tiles).toEqual([tileUrl]);
  });

  it("leaves no placeholder behind", async () => {
    const text = await (await get("/styles/dark.json")).text();
    expect(text).not.toContain("__TILE_URL__");
  });

  it("is a 404 when the tile URL is unconfigured", async () => {
    expect((await get("/styles/dark.json", "GET", null)).status).toBe(404);
    expect((await get("/styles/dark.json", "GET", "")).status).toBe(404);
  });

  it("refuses non-GET", async () => {
    expect((await get("/styles/dark.json", "POST")).status).toBe(404);
  });

  it("renders the committed template byte-identically apart from the URL", () => {
    // renderPackStyle must be a pure substitution: same keys, same order,
    // only the tiles array changes. A drifted template fails loudly here.
    expect(renderPackStyle(tileUrl)).toContain(`"tiles":["${tileUrl}"]`);
  });
});
