import { env, SELF } from "cloudflare:test";
import { beforeEach, describe, expect, it } from "vitest";
import { migrate, reset } from "./migrate";

/**
 * The same three assertions the Dart suite makes against `FakeServer`, run
 * against the real Worker and a real D1.
 *
 * If these two ever disagree, one of them is wrong — and the client's fake is
 * the one every Flutter test depends on, so a divergence here is the earliest
 * warning that the app's model of the server has drifted from the server.
 */

const anonymous = () => crypto.randomUUID();

async function push(
  owner: string,
  entity: string,
  entityId: string,
  payload: Record<string, unknown>,
  key = crypto.randomUUID(),
) {
  return SELF.fetch("https://api.test/v1/sync/push", {
    method: "POST",
    headers: {
      "x-anonymous-id": owner,
      "idempotency-key": key,
      "content-type": "application/json",
    },
    body: JSON.stringify({ entity, entityId, payload: JSON.stringify(payload) }),
  });
}

async function pull(headers: HeadersInit, cursor?: string) {
  const url = new URL("https://api.test/v1/sync/pull");
  if (cursor) url.searchParams.set("cursor", cursor);
  const response = await SELF.fetch(url, { headers });
  return response.json<{
    changes: { entity: string; entityId: string; payload: string; deleted: boolean }[];
    cursor: string;
    hasMore: boolean;
  }>();
}

/** Sign in by email, which is the one method the server can verify alone. */
async function signIn(anonymousId: string, email: string, deviceId = crypto.randomUUID()) {
  // The link is minted directly rather than through the mail-less endpoint;
  // what is under test is the session and the claim, not the inbox.
  const token = crypto.randomUUID();
  const digest = await crypto.subtle.digest("SHA-256", new TextEncoder().encode(token));
  const hash = [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, "0")).join("");

  await env.DB.prepare(
    `INSERT INTO email_links (token_hash, email_hash, expires_at) VALUES (?1, ?2, ?3)`,
  )
    .bind(hash, email, new Date(Date.now() + 600_000).toISOString())
    .run();

  const response = await SELF.fetch("https://api.test/v1/auth/session", {
    method: "POST",
    // A distinct client IP per sign-in, because the sign-in limiter is keyed
    // by IP and ten fixtures from one address is exactly what it exists to
    // stop. Cloudflare sets this header itself in production; a client cannot.
    headers: { "content-type": "application/json", "cf-connecting-ip": crypto.randomUUID() },
    body: JSON.stringify({
      method: "email",
      credential: token,
      anonymousId,
      deviceId,
    }),
  });

  expect(response.status).toBe(200);
  return response.json<{ accountId: string; token: string; isNewAccount: boolean }>();
}

beforeEach(async () => {
  await migrate();
  await reset();
});

describe("idempotency", () => {
  it("replaying the same outbox three times leaves identical state", async () => {
    const owner = anonymous();
    const key = crypto.randomUUID();
    const payload = { id: "e1", type: "fillFresh", resource: "fresh", amount: 40 };

    for (let i = 0; i < 3; i++) {
      const response = await push(owner, "log_entry", "e1", payload, key);
      expect(response.status).toBe(200);
    }

    const rows = await env.DB.prepare(`SELECT count(*) AS n FROM records WHERE owner = ?1`)
      .bind(owner)
      .first<{ n: number }>();
    expect(rows?.n).toBe(1);
  });

  it("dedupes on the entity id even with fresh idempotency keys", async () => {
    const owner = anonymous();
    const payload = { id: "e1", type: "fillFresh", resource: "fresh", amount: 40 };

    // The worst case: a client that rebuilt its outbox and lost its keys. Only
    // the entity-id layer can save it.
    for (let i = 0; i < 3; i++) await push(owner, "log_entry", "e1", payload);

    const rows = await env.DB.prepare(`SELECT count(*) AS n FROM records WHERE owner = ?1`)
      .bind(owner)
      .first<{ n: number }>();
    expect(rows?.n).toBe(1);
  });

  it("rejects a push with no idempotency key", async () => {
    const response = await SELF.fetch("https://api.test/v1/sync/push", {
      method: "POST",
      headers: { "x-anonymous-id": anonymous(), "content-type": "application/json" },
      body: JSON.stringify({ entity: "log_entry", entityId: "e1", payload: "{}" }),
    });
    expect(response.status).toBe(400);
  });
});

describe("cursors", () => {
  it("pull returns only what the caller has not seen, oldest first", async () => {
    const { accountId, token } = await signIn(anonymous(), "cursor@test");
    const headers = { authorization: `Bearer ${token}` };

    for (const id of ["a", "b", "c"]) {
      await SELF.fetch("https://api.test/v1/sync/push", {
        method: "POST",
        headers: { ...headers, "idempotency-key": crypto.randomUUID(), "content-type": "application/json" },
        body: JSON.stringify({
          entity: "log_entry",
          entityId: id,
          payload: JSON.stringify({ id, type: "fillFresh", resource: "fresh", amount: 10 }),
        }),
      });
    }

    const first = await pull(headers);
    expect(first.changes.map((c: { entityId: string }) => c.entityId)).toEqual(["a", "b", "c"]);

    const second = await pull(headers, first.cursor);
    expect(second.changes).toHaveLength(0);
    expect(second.cursor).toBe(first.cursor);
    expect(accountId).toBeTruthy();
  });

  it("a tombstone travels as a change, not as an absence", async () => {
    const { token } = await signIn(anonymous(), "tomb@test");
    const headers = { authorization: `Bearer ${token}` };

    const send = (payload: Record<string, unknown>) =>
      SELF.fetch("https://api.test/v1/sync/push", {
        method: "POST",
        headers: { ...headers, "idempotency-key": crypto.randomUUID(), "content-type": "application/json" },
        body: JSON.stringify({
          entity: "log_entry",
          entityId: "e1",
          payload: JSON.stringify(payload),
        }),
      });

    await send({ id: "e1", type: "fillFresh", resource: "fresh", amount: 40 });
    await send({ id: "e1", deletedAt: "2026-06-02T00:00:00.000Z" });

    const { changes } = await pull(headers);
    expect(changes).toHaveLength(1);
    expect(changes[0].deleted).toBe(true);
    // Merged, not replaced: a device that never saw the creation still gets
    // enough to materialise the row it is being told to tombstone.
    const merged = JSON.parse(changes[0].payload) as Record<string, unknown>;
    expect(merged.type).toBe("fillFresh");
    expect(merged.deletedAt).toBeTruthy();
  });
});

describe("the claim", () => {
  it("links an anonymous install with zero loss and zero duplicates", async () => {
    const owner = anonymous();
    for (const id of ["a", "b", "c"]) {
      await push(owner, "log_entry", id, { id, type: "fillFresh", resource: "fresh", amount: 10 });
    }
    await push(owner, "van_profile", "1", { fresh: 100, updatedAt: "2026-06-01T10:00:00.000Z" });

    const { accountId } = await signIn(owner, "claim@test");

    const mine = await env.DB.prepare(
      `SELECT entity, count(*) AS n FROM records WHERE owner = ?1 GROUP BY entity`,
    )
      .bind(accountId)
      .all<{ entity: string; n: number }>();

    expect(Object.fromEntries(mine.results.map((r: { entity: string; n: number }) => [r.entity, r.n]))).toEqual({
      log_entry: 3,
      van_profile: 1,
    });

    // Nothing left behind under the old owner — a row owned by an id nobody
    // will ever sync as again is a row that is gone.
    const orphans = await env.DB.prepare(`SELECT count(*) AS n FROM records WHERE owner = ?1`)
      .bind(owner)
      .first<{ n: number }>();
    expect(orphans?.n).toBe(0);
  });

  it("two devices under one account converge, later profile edit winning", async () => {
    const phoneA = anonymous();
    const phoneB = anonymous();

    await push(phoneA, "van_profile", "1", { fresh: 120, updatedAt: "2026-06-01T10:00:00.000Z" });
    await push(phoneB, "van_profile", "1", { fresh: 150, updatedAt: "2026-06-01T12:00:00.000Z" });

    const first = await signIn(phoneA, "van@test");
    const second = await signIn(phoneB, "van@test");
    expect(second.accountId).toBe(first.accountId);
    expect(second.isNewAccount).toBe(false);

    const row = await env.DB.prepare(
      `SELECT payload FROM records WHERE owner = ?1 AND entity = 'van_profile'`,
    )
      .bind(first.accountId)
      .first<{ payload: string }>();

    expect((JSON.parse(row!.payload) as { fresh: number }).fresh).toBe(150);
  });

  it("the reverse claim order gives the same answer", async () => {
    const phoneA = anonymous();
    const phoneB = anonymous();

    await push(phoneA, "van_profile", "1", { fresh: 120, updatedAt: "2026-06-01T10:00:00.000Z" });
    await push(phoneB, "van_profile", "1", { fresh: 150, updatedAt: "2026-06-01T12:00:00.000Z" });

    // B first this time. Convergence means the order of arrival cannot change
    // the outcome; anything else is just "last write wins" wearing a hat.
    const first = await signIn(phoneB, "reverse@test");
    await signIn(phoneA, "reverse@test");

    const row = await env.DB.prepare(
      `SELECT payload FROM records WHERE owner = ?1 AND entity = 'van_profile'`,
    )
      .bind(first.accountId)
      .first<{ payload: string }>();

    expect((JSON.parse(row!.payload) as { fresh: number }).fresh).toBe(150);
  });
});

describe("authorisation", () => {
  it("refuses a request with no identity at all", async () => {
    const response = await SELF.fetch("https://api.test/v1/sync/pull");
    expect(response.status).toBe(401);
  });

  it("refuses a made-up bearer token", async () => {
    const response = await SELF.fetch("https://api.test/v1/sync/pull", {
      headers: { authorization: "Bearer not-a-real-token" },
    });
    expect(response.status).toBe(401);
  });

  it("never lets a body name the account it writes to", async () => {
    const victim = await signIn(anonymous(), "victim@test");
    const attacker = await signIn(anonymous(), "attacker@test");

    await SELF.fetch("https://api.test/v1/sync/push", {
      method: "POST",
      headers: {
        authorization: `Bearer ${attacker.token}`,
        "idempotency-key": crypto.randomUUID(),
        "content-type": "application/json",
      },
      body: JSON.stringify({
        entity: "log_entry",
        entityId: "e1",
        // The fields a naive server would trust.
        accountId: victim.accountId,
        owner: victim.accountId,
        payload: JSON.stringify({ id: "e1", type: "fillFresh", resource: "fresh", amount: 10 }),
      }),
    });

    const stolen = await env.DB.prepare(`SELECT count(*) AS n FROM records WHERE owner = ?1`)
      .bind(victim.accountId)
      .first<{ n: number }>();
    expect(stolen?.n).toBe(0);
  });

  it("a deleted account's token stops working immediately", async () => {
    const { token } = await signIn(anonymous(), "gone@test");

    const deleted = await SELF.fetch("https://api.test/v1/account", {
      method: "DELETE",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(deleted.status).toBe(200);

    const after = await SELF.fetch("https://api.test/v1/sync/pull", {
      headers: { authorization: `Bearer ${token}` },
    });
    expect(after.status).toBe(401);
  });

  it("deletion removes the rows, the sessions and the credential", async () => {
    const owner = anonymous();
    await push(owner, "log_entry", "a", { id: "a", type: "fillFresh", resource: "fresh", amount: 1 });
    const { accountId, token } = await signIn(owner, "erase@test");

    await SELF.fetch("https://api.test/v1/account", {
      method: "DELETE",
      headers: { authorization: `Bearer ${token}` },
    });

    for (const table of ["records", "sessions", "credentials", "devices"]) {
      const column = table === "records" ? "owner" : "account_id";
      const left = await env.DB.prepare(
        `SELECT count(*) AS n FROM ${table} WHERE ${column} = ?1`,
      )
        .bind(accountId)
        .first<{ n: number }>();
      expect(left?.n, `${table} still holds rows`).toBe(0);
    }

    // And the credential cannot resurrect it: signing in with the same address
    // makes a *new* account rather than reopening the deleted one.
    const again = await signIn(anonymous(), "erase@test");
    expect(again.accountId).not.toBe(accountId);
    expect(again.isNewAccount).toBe(true);
  });
});

describe("validation", () => {
  it("rejects an unknown entity rather than storing it", async () => {
    const response = await push(anonymous(), "not_a_thing", "x", { a: 1 });
    expect(response.status).toBe(400);
  });

  it("rejects a payload that is not JSON", async () => {
    const response = await SELF.fetch("https://api.test/v1/sync/push", {
      method: "POST",
      headers: {
        "x-anonymous-id": anonymous(),
        "idempotency-key": crypto.randomUUID(),
        "content-type": "application/json",
      },
      body: JSON.stringify({ entity: "log_entry", entityId: "e1", payload: "not json" }),
    });
    expect(response.status).toBe(400);
  });

  it("rejects a bounding box big enough to be a scrape", async () => {
    const response = await SELF.fetch(
      "https://api.test/v1/service/points?south=0&west=0&north=40&east=40",
      { headers: { "x-anonymous-id": anonymous() } },
    );
    expect(response.status).toBe(400);
  });

  it("rejects a bounding box with missing parameters", async () => {
    const response = await SELF.fetch(
      "https://api.test/v1/service/points?south=46.0&west=7.0",
      { headers: { "x-anonymous-id": anonymous() } },
    );
    expect(response.status).toBe(400);
  });
});

describe("service reports", () => {
  // The exact payload lib/repo/contribution_repo.dart enqueues for the
  // one-tap Confirm. If either side drifts from this shape, this is the test
  // that says so before every push starts 400ing.
  const payload = (over: Record<string, unknown> = {}) => ({
    id: "sr1",
    servicePointId: "point-9",
    verdict: "working",
    occurredAt: "2026-08-20T10:00:00.000Z",
    hasPhoto: false,
    ...over,
  });

  it("accepts the shape contribution_repo enqueues and stores it", async () => {
    const owner = anonymous();
    const response = await push(owner, "service_report", "sr1", payload());
    expect(response.status).toBe(200);

    const row = await env.DB.prepare(
      `SELECT entity, payload FROM records WHERE owner = ?1 AND entity_id = 'sr1'`,
    )
      .bind(owner)
      .first<{ entity: string; payload: string }>();
    expect(row?.entity).toBe("service_report");
    expect((JSON.parse(row!.payload) as Record<string, unknown>).verdict).toBe("working");
  });

  it("travels back down the pull feed to the same identity", async () => {
    const owner = anonymous();
    await push(owner, "service_report", "sr1", payload());
    await push(owner, "log_entry", "a", { id: "a", type: "fillFresh", resource: "fresh", amount: 1 });

    const { changes } = await pull({ "x-anonymous-id": owner });
    expect(changes.map((c: { entity: string }) => c.entity)).toContain("service_report");
  });

  it("survives the claim merge like any other entity", async () => {
    const owner = anonymous();
    await push(owner, "service_report", "sr1", payload());
    const { accountId } = await signIn(owner, "report@test");

    const rows = await env.DB.prepare(
      `SELECT count(*) AS n FROM records WHERE owner = ?1 AND entity = 'service_report'`,
    )
      .bind(accountId)
      .first<{ n: number }>();
    expect(rows?.n).toBe(1);
  });

  it.each(["verdict", "id", "occurredAt"])("refuses a report with an invalid %s", async (field) => {
    const bad =
      field === "verdict"
        ? payload({ verdict: "excellent" })
        : field === "id"
          ? payload({ id: "different" })
          : payload({ occurredAt: "the day before yesterday" });
    const response = await push(anonymous(), "service_report", "sr1", bad);
    expect(response.status).toBe(400);
  });
});
