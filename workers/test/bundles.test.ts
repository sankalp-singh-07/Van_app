import { SELF } from "cloudflare:test";
import { describe, expect, it } from "vitest";
import { serveBundle, type BundleBucket } from "../src/bundles";

/**
 * The bundle route is a dumb allowlist over private R2: the index and
 * `*.ndjson`, nothing else. Anything else is 404, and a missing key or
 * binding is 404 rather than 500 — an unpublished region is "no point
 * source here", not a server error.
 */

const text = (s: string) =>
  new ReadableStream({
    start(c) {
      c.enqueue(new TextEncoder().encode(s));
      c.close();
    },
  });

const stubBucket = (files: Record<string, string>): BundleBucket => ({
  get: async (key: string) =>
    files[key] === undefined ? null : ({ body: text(files[key]) } as R2ObjectBody),
});

const get = (path: string, method = "GET") =>
  serveBundle(
    new Request(`https://api.test${path}`, { method }),
    stubBucket({
      "bundles/v1/manifest.json": `{"format":1}`,
      "bundles/v1/ci.ndjson": `{"format":1,"region":"ci"}\n`,
    }),
  );

describe("bundles", () => {
  it("serves the manifest as JSON", async () => {
    const response = await get("/bundles/v1/manifest.json");
    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toContain("application/json");
    expect(await response.text()).toBe(`{"format":1}`);
  });

  it("serves region bundles as NDJSON", async () => {
    const response = await get("/bundles/v1/ci.ndjson");
    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toContain(
      "application/x-ndjson",
    );
  });

  it("serves slug-named bundles — the client's actual request shape", async () => {
    const bucket = stubBucket({
      "bundles/v1/nouvelle-aquitaine.ndjson": `{"format":1}\n`,
    });
    const response = await serveBundle(
      new Request("https://api.test/bundles/v1/nouvelle-aquitaine.ndjson"),
      bucket,
    );
    expect(response.status).toBe(200);
  });

  it("keeps same-name geographies on distinct keys", async () => {
    const bucket = stubBucket({
      "bundles/v1/georgia.ndjson": `{"format":1,"region":"georgia"}\n`,
      "bundles/v1/us-georgia.ndjson": `{"format":1,"region":"us-georgia"}\n`,
    });
    for (const slug of ["georgia", "us-georgia"]) {
      const response = await serveBundle(
        new Request(`https://api.test/bundles/v1/${slug}.ndjson`),
        bucket,
      );
      expect(response.status).toBe(200);
      expect(await response.text()).toContain(`"region":"${slug}"`);
    }
  });

  it("404s traversal, nesting, unknown extensions and methods", async () => {
    for (const path of [
      "/bundles/v1/../schema.sql",
      "/bundles/v1/a/b.ndjson",
      "/bundles/v1/x.txt",
      "/bundles/v1/",
      "/v1/sync/pull",
    ]) {
      expect((await get(path)).status).toBe(404);
    }
    expect((await get("/bundles/v1/ci.ndjson", "POST")).status).toBe(404);
  });

  it("404s a missing key or a missing binding, never 500s", async () => {
    expect((await get("/bundles/v1/nope.ndjson")).status).toBe(404);
    expect(
      (
        await serveBundle(
          new Request("https://api.test/bundles/v1/ci.ndjson"),
          undefined,
        )
      ).status,
    ).toBe(404);
  });

  it("unpublished regions 404 through the whole Worker", async () => {
    const response = await SELF.fetch(
      "https://api.test/bundles/v1/0,0,1,1.ndjson",
    );
    expect(response.status).toBe(404);
  });
});
