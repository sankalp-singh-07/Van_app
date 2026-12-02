import { env, SELF } from "cloudflare:test";
import { beforeEach, describe, expect, it } from "vitest";
import { migrate, reset } from "./migrate";

/**
 * Sign-out must close the restore door, not just delete the session.
 *
 * Leaving the `devices` row behind kept the (deviceId, anonymousId) secret
 * alive, so a signed-out device could silently mint a fresh session via the
 * `device` restore method. Regression for E1: sign-out deletes both rows,
 * and a restore afterwards answers 401.
 */

const anonymous = () => crypto.randomUUID();

/** Sign in by email, which is the one method the server can verify alone. */
async function signIn(
  anonymousId: string,
  email: string,
  deviceId = crypto.randomUUID(),
) {
  // The link is minted directly rather than through the mail-less endpoint;
  // what is under test is the session and the device row, not the inbox.
  const token = crypto.randomUUID();
  const digest = await crypto.subtle.digest(
    "SHA-256",
    new TextEncoder().encode(token),
  );
  const hash = [...new Uint8Array(digest)]
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");

  await env.DB.prepare(
    `INSERT INTO email_links (token_hash, email_hash, expires_at) VALUES (?1, ?2, ?3)`,
  )
    .bind(hash, email, new Date(Date.now() + 600_000).toISOString())
    .run();

  const response = await SELF.fetch("https://api.test/v1/auth/session", {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "cf-connecting-ip": crypto.randomUUID(),
    },
    body: JSON.stringify({
      method: "email",
      credential: token,
      anonymousId,
      deviceId,
    }),
  });

  expect(response.status).toBe(200);
  const session = await response.json<{
    accountId: string;
    token: string;
    isNewAccount: boolean;
  }>();
  return { ...session, deviceId, anonymousId };
}

function restore(deviceId: string, anonymousId: string) {
  return SELF.fetch("https://api.test/v1/auth/session", {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "cf-connecting-ip": crypto.randomUUID(),
    },
    body: JSON.stringify({ method: "device", deviceId, anonymousId }),
  });
}

beforeEach(async () => {
  await migrate();
  await reset();
});

describe("signout closes the restore door", () => {
  it("deletes the session and the device row", async () => {
    const { token, deviceId, accountId } = await signIn(
      anonymous(),
      "bye@test",
    );

    const out = await SELF.fetch("https://api.test/v1/auth/signout", {
      method: "POST",
      headers: { authorization: `Bearer ${token}` },
    });
    expect(out.status).toBe(200);

    const session = await env.DB.prepare(
      `SELECT 1 AS x FROM sessions WHERE account_id = ?1`,
    )
      .bind(accountId)
      .first();
    expect(session).toBeNull();

    const device = await env.DB.prepare(
      `SELECT 1 AS x FROM devices WHERE id = ?1`,
    )
      .bind(deviceId)
      .first();
    expect(device).toBeNull();
  });

  it("rejects device restore after signout with 401", async () => {
    const { token, deviceId, anonymousId } = await signIn(
      anonymous(),
      "gone@test",
    );

    await SELF.fetch("https://api.test/v1/auth/signout", {
      method: "POST",
      headers: { authorization: `Bearer ${token}` },
    });

    const retry = await restore(deviceId, anonymousId);
    expect(retry.status).toBe(401);
  });
});
