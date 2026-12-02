import { SELF } from "cloudflare:test";
import { describe, expect, it } from "vitest";

/**
 * Step-11 regression: the Faroe pilot failed with `{"error":"not_found"}`
 * because tool/worldwide_process.ps1 called `$StagingWorker/api/points`,
 * which is not a Worker route, and sent no identity header.
 * (The script side is pinned by test/worldwide_process_step11_test.dart;
 * workerd's fs shim cannot read repo files, so that assertion lives in Dart.)
 *
 * Route lookup runs before identification, and identification runs before any
 * query, so without touching D1: unknown path -> 404 even with identity,
 * known path -> 401 without it.
 */

describe("step-11 API-verification path", () => {
  it("the legacy path is not a route (the old 404)", async () => {
    const response = await SELF.fetch(
      "https://api.test/api/points?south=61.3&west=-7.6&north=62.4&east=-6.0",
      { headers: { "x-anonymous-id": crypto.randomUUID() } },
    );
    expect(response.status).toBe(404);
  });

  it("the versioned route exists (401 without identity, not 404)", async () => {
    const response = await SELF.fetch(
      "https://api.test/v1/service/points?south=61.3&west=-7.6&north=62.4&east=-6.0",
    );
    expect(response.status).toBe(401);
  });
});
