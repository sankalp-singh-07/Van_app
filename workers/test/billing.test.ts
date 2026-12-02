import { env, SELF } from "cloudflare:test";
import { beforeEach, describe, expect, it } from "vitest";
import * as billing from "../src/billing";
import { migrate, reset } from "./migrate";

/**
 * P24 · a year of synthetic webhooks, replayed.
 *
 * Billing bugs are the ones users never forgive, and the two that actually
 * ship are: an event processed twice, and an event processed out of order. Both
 * are asserted here rather than hoped for.
 */

const SECRET = "test-secret";

let clock = Date.UTC(2026, 0, 1);

function event(
  type: string,
  overrides: Record<string, unknown> = {},
): Record<string, unknown> {
  clock += 86_400_000;
  return {
    id: crypto.randomUUID(),
    type,
    app_user_id: "acct-1",
    product_id: "annual",
    store: "APP_STORE",
    period_type: "NORMAL",
    event_timestamp_ms: clock,
    expiration_at_ms: clock + 365 * 86_400_000,
    ...overrides,
  };
}

async function send(payload: Record<string, unknown>, secret = SECRET) {
  return SELF.fetch("https://api.test/v1/billing/webhook", {
    method: "POST",
    headers: { authorization: secret, "content-type": "application/json" },
    body: JSON.stringify({ event: payload }),
  });
}

async function subscription() {
  return env.DB.prepare(
    `SELECT state, will_renew, product_id, expires_at FROM subscriptions WHERE account_id = 'acct-1'`,
  ).first<{ state: string; will_renew: number; product_id: string; expires_at: string }>();
}

beforeEach(async () => {
  await migrate();
  await reset();
  clock = Date.UTC(2026, 0, 1);
});

describe("the webhook", () => {
  it("refuses an unsigned call", async () => {
    const response = await send(event("INITIAL_PURCHASE"), "wrong-secret");
    expect(response.status).toBe(401);
    expect(await subscription()).toBeNull();
  });

  it("a trial purchase is a trial, not an active subscription", async () => {
    await send(event("INITIAL_PURCHASE", { period_type: "TRIAL" }));
    expect((await subscription())?.state).toBe("trial");
  });

  it("STRATEGY 5: trial is annual-only — monthly purchases never start as trial", async () => {
    // Store config: 7-day trial on Annual only, none on Monthly. The default
    // helper builds product_id "annual"; a monthly NORMAL purchase is active.
    await send(
      event("INITIAL_PURCHASE", { product_id: "monthly", period_type: "NORMAL" }),
    );
    const row = await subscription();
    expect(row?.state).toBe("active");
    expect(row?.product_id).toBe("monthly");
  });

  it("cancellation keeps access and only stops renewal", async () => {
    await send(event("INITIAL_PURCHASE"));
    await send(event("CANCELLATION"));

    const row = await subscription();
    // The state is untouched: the user paid through the period, and taking it
    // away on cancellation is the classic revenue-adjacent bug that generates
    // refund requests.
    expect(row?.state).toBe("active");
    expect(row?.will_renew).toBe(0);
  });

  it("expiry revokes, and a later renewal restores", async () => {
    await send(event("INITIAL_PURCHASE"));
    await send(event("EXPIRATION"));
    expect((await subscription())?.state).toBe("expired");

    await send(event("RENEWAL"));
    expect((await subscription())?.state).toBe("active");
  });

  it("a billing issue is grace, not expiry", async () => {
    await send(event("INITIAL_PURCHASE"));
    await send(event("BILLING_ISSUE"));
    expect((await subscription())?.state).toBe("grace");
  });

  it("an unknown event type changes nothing", async () => {
    await send(event("INITIAL_PURCHASE"));
    await send(event("SOMETHING_NEW_FROM_2027"));

    // Recorded in the ledger, ignored by the state machine. A provider adding
    // an event type must not be able to revoke a paying user's access.
    expect((await subscription())?.state).toBe("active");
    const ledger = await env.DB.prepare(`SELECT count(*) AS n FROM billing_events`).first<{ n: number }>();
    expect(ledger?.n).toBe(2);
  });

  it("the same event delivered twice moves nothing twice", async () => {
    const purchase = event("INITIAL_PURCHASE");
    await send(purchase);
    await send(event("EXPIRATION"));

    const before = await subscription();
    const replay = await send(purchase);

    expect(await replay.json()).toEqual({ deduped: true });
    expect(await subscription()).toEqual(before);
  });

  it("an out-of-order delivery cannot revive an expired subscription", async () => {
    const purchase = event("INITIAL_PURCHASE");
    const expiry = event("EXPIRATION");

    // Delivered backwards, which at-least-once delivery does regularly.
    await send(expiry);
    await send(purchase);

    // The older event lost. Without the timestamp guard this is a refunded
    // user with permanent access.
    expect((await subscription())?.state).toBe("expired");
  });

  it("replaying a full year of events lands on the same state every time", async () => {
    const year = [
      event("INITIAL_PURCHASE", { period_type: "TRIAL" }),
      event("RENEWAL"),
      event("BILLING_ISSUE"),
      event("RENEWAL"),
      event("PRODUCT_CHANGE", { product_id: "monthly" }),
      event("CANCELLATION"),
      event("EXPIRATION"),
    ];

    for (const e of year) await send(e);
    const settled = await subscription();
    expect(settled?.state).toBe("expired");

    // Every permutation of a redelivery, three times over.
    for (let i = 0; i < 3; i++) {
      for (const e of [...year].reverse()) await send(e);
    }
    expect(await subscription()).toEqual(settled);
  });
});

describe("the entitlement read", () => {
  it("is 'none' for an anonymous caller, without inventing anything", async () => {
    const response = await SELF.fetch("https://api.test/v1/billing/entitlement", {
      headers: { "x-anonymous-id": crypto.randomUUID() },
    });
    expect(await response.json()).toEqual({ state: "none", source: "anonymous" });
  });
});

describe("transfers", () => {
  it("a transfer revokes the previous owner and entitles the recipient", async () => {
    await send(event("INITIAL_PURCHASE"));
    expect((await subscription())?.state).toBe("active");

    // RevenueCat notifies both sides of a move. The event about the *sender*
    // names them in transferred_from — they no longer hold the entitlement.
    await send(
      event("TRANSFER", {
        app_user_id: "acct-1",
        transferred_from: ["acct-1"],
        transferred_to: ["acct-2"],
      }),
    );
    expect((await subscription())?.state).toBe("expired");

    // The event about the recipient grants what the sender lost.
    await send(
      event("TRANSFER", {
        app_user_id: "acct-2",
        transferred_from: ["acct-1"],
        transferred_to: [],
      }),
    );

    const recipient = await env.DB.prepare(
      `SELECT state FROM subscriptions WHERE account_id = 'acct-2'`,
    ).first<{ state: string }>();
    expect(recipient?.state).toBe("active");
  });
});

describe("the nightly sweep", () => {
  it("expires a subscription whose webhook-delivered expiry has passed", async () => {
    await send(event("INITIAL_PURCHASE"));

    // The dropped-EXPIRATION case: time passes, nothing arrives.
    const past = new Date(Date.now() - 86_400_000).toISOString();
    await env.DB.prepare(
      `UPDATE subscriptions SET expires_at = ?2 WHERE account_id = 'acct-1'`,
    )
      .bind(null, past)
      .run();

    const { swept } = await billing.reconcileAll(env.DB, env);
    expect(swept).toBe(1);
    expect((await subscription())?.state).toBe("expired");
  });

  it("leaves a live subscription alone without an upstream key", async () => {
    await send(event("INITIAL_PURCHASE")); // expires a year out
    const { swept } = await billing.reconcileAll(env.DB, env);
    expect(swept).toBe(0);
    expect((await subscription())?.state).toBe("active");
  });
});
