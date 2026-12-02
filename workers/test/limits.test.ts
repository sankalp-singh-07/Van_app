import { SELF } from "cloudflare:test";
import { beforeEach, describe, expect, it } from "vitest";
import { migrate, reset } from "./migrate";

/**
 * The limits that stop one caller ruining it for everyone, asserted rather
 * than configured and hoped for.
 */
beforeEach(async () => {
  await migrate();
  await reset();
});

describe("rate limiting", () => {
  it("lets a NAT campsite of phones through the auth limiter", async () => {
    const ip = crypto.randomUUID();
    const attempt = () =>
      SELF.fetch("https://api.test/v1/auth/session", {
        method: "POST",
        headers: { "content-type": "application/json", "cf-connecting-ip": ip },
        body: JSON.stringify({ method: "email", credential: "nope", deviceId: "d1" }),
      });

    // Fifteen sign-in attempts from one address is one campsite's worth of
    // vans sharing an exit node — every one of them must at least reach
    // authentication rather than being 429'd into a brick wall.
    const statuses: number[] = [];
    for (let i = 0; i < 15; i++) statuses.push((await attempt()).status);

    expect(statuses.every((s) => s === 401)).toBe(true);
  });

  it("still throttles one address past sixty a minute", async () => {
    const ip = crypto.randomUUID();
    const attempt = () =>
      SELF.fetch("https://api.test/v1/auth/session", {
        method: "POST",
        headers: { "content-type": "application/json", "cf-connecting-ip": ip },
        body: JSON.stringify({ method: "email", credential: "nope", deviceId: "d1" }),
      });

    const statuses: number[] = [];
    for (let i = 0; i < 70; i++) statuses.push((await attempt()).status);

    expect(statuses).toContain(429);
    // The refusals come after the limit, not before it.
    expect(statuses.indexOf(429)).toBeGreaterThan(55);
  });

  it("does not throttle one identity's sync into another's", async () => {
    const push = (owner: string) =>
      SELF.fetch("https://api.test/v1/sync/push", {
        method: "POST",
        headers: {
          "x-anonymous-id": owner,
          "idempotency-key": crypto.randomUUID(),
          "content-type": "application/json",
        },
        body: JSON.stringify({
          entity: "log_entry",
          entityId: crypto.randomUUID(),
          payload: JSON.stringify({ type: "fillFresh", resource: "fresh", amount: 1 }),
        }),
      });

    const noisy = crypto.randomUUID();
    for (let i = 0; i < 20; i++) await push(noisy);

    // A second van must be unaffected by the first one's bad day. The sync
    // limiter is keyed by owner precisely so that it cannot become a
    // denial-of-service against everybody sharing an exit node.
    const quiet = await push(crypto.randomUUID());
    expect(quiet.status).toBe(200);
  });
});

describe("health", () => {
  it("answers without a database read or an identity", async () => {
    const response = await SELF.fetch("https://api.test/health");
    expect(response.status).toBe(200);
    expect(await response.json()).toMatchObject({ ok: true });
  });
});
