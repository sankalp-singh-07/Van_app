import { ApiError, badRequest, json, SESSION_DAYS, sha256, unauthorised, type Caller } from "./http";
import { claim } from "./sync";

const METHODS = new Set(["passkey", "apple", "google", "email", "device"]);

/**
 * Ask for a magic link.
 *
 * There is no mailer, and the constraint is structural — Workers' free tier
 * allows cron and D1 but no outbound mail service. Answering `{sent: true}`
 * here was a lie that left a user waiting for an email nobody would ever send.
 * So the endpoint says what is true: not implemented. When a sender domain
 * exists, add the send below the insert and this becomes honest again.
 */
export async function requestEmailLink(
  request: Request,
  db: D1Database,
): Promise<Response> {
  const { email } = await request.json<{ email?: string }>();
  if (!email || !email.includes("@")) throw badRequest("email required");

  // ponytail: no mail provider wired (free tier — no paid email service), so
  // the link row is not even written; storing tokens for mail that cannot go
  // out is a table of junk to purge. Add the INSERT + send when there is a
  // sender domain.
  throw new ApiError(501, "email_unavailable", "email sign-in is not available yet");
}

/**
 * Exchange a credential for a session, and claim the anonymous rows.
 *
 * The account id is decided *here*, from a verified credential. Nothing in the
 * request body can name an account — `anonymousId` is a claim request, not an
 * identity assertion, and it is honoured only because it is a secret UUID the
 * device minted offline and has never published.
 */
export async function signIn(
  request: Request,
  db: D1Database,
  env: Env,
): Promise<Response> {
  const body = await request.json<{
    method?: string;
    credential?: string;
    anonymousId?: string;
    deviceId?: string;
  }>();

  if (!body.method || !METHODS.has(body.method)) throw badRequest("bad method");
  if (!body.deviceId) throw badRequest("deviceId required");

  let accountId: string;
  let isNewAccount = false;

  if (body.method === "device") {
    // The silent re-handshake. A session that dies anyway (device idle past
    // the sliding window) must not brick sync, and it cannot ask the user to
    // re-verify an email link they no longer have.
    //
    // The secret is the (deviceId, anonymousId) pair — both UUIDs the device
    // minted offline and has never published anywhere but here, which is
    // exactly the trust `x-anonymous-id` auth already rests on. It recovers
    // only the account *this device* linked; sign-out and account deletion
    // remove the device row and close the door behind them.
    const device = await db
      .prepare(
        `SELECT d.account_id FROM devices d
           JOIN accounts a ON a.id = d.account_id
          WHERE d.id = ?1 AND d.anonymous_id = ?2 AND a.deleted_at IS NULL`,
      )
      .bind(body.deviceId, body.anonymousId ?? "")
      .first<{ account_id: string }>();
    if (!device) throw unauthorised();
    accountId = device.account_id;
  } else {
    const subject = await verify(body.method, body.credential ?? "", db, env);
    const subjectHash = await sha256(`${body.method}:${subject}`);
    const now = new Date().toISOString();

    const existing = await db
      .prepare(
        `SELECT c.account_id FROM credentials c
           JOIN accounts a ON a.id = c.account_id
          WHERE c.subject_hash = ?1 AND a.deleted_at IS NULL`,
      )
      .bind(subjectHash)
      .first<{ account_id: string }>();

    accountId = existing?.account_id ?? crypto.randomUUID();
    isNewAccount = !existing;
    if (!existing) {
      await db.batch([
        db
          .prepare(`INSERT INTO accounts (id, created_at) VALUES (?1, ?2)`)
          .bind(accountId, now),
        db
          .prepare(
            `INSERT INTO credentials (subject_hash, account_id, method, created_at)
             VALUES (?1, ?2, ?3, ?4)`,
          )
          .bind(subjectHash, accountId, body.method, now),
      ]);
    }
  }

  const now = new Date().toISOString();

  // The merge, before the session exists — so a client that gets a token has
  // already had its rows claimed, and there is no window in which it can pull
  // an account that is missing its own data.
  if (body.anonymousId) await claim(db, body.anonymousId, accountId);

  const token = crypto.randomUUID() + crypto.randomUUID();
  await db.batch([
    db
      .prepare(
        `INSERT INTO sessions (token_hash, account_id, device_id, created_at, expires_at)
         VALUES (?1, ?2, ?3, ?4, ?5)`,
      )
      .bind(
        await sha256(token),
        accountId,
        body.deviceId,
        now,
        new Date(Date.now() + SESSION_DAYS * 86_400_000).toISOString(),
      ),
    db
      .prepare(
        `INSERT INTO devices (id, account_id, anonymous_id, created_at, last_seen_at)
         VALUES (?1, ?2, ?3, ?4, ?4)
         ON CONFLICT(id) DO UPDATE SET account_id = excluded.account_id,
                                       anonymous_id = excluded.anonymous_id,
                                       last_seen_at = excluded.last_seen_at`,
      )
      .bind(body.deviceId, accountId, body.anonymousId ?? null, now),
  ]);

  return json({ accountId, token, isNewAccount });
}

/**
 * Turn a credential into a stable subject.
 *
 * Only the email path is implemented, because it is the only one that can be
 * verified with nothing but this database. Apple, Google and WebAuthn each
 * need a signature check against a provider's keys, and a stub that returned a
 * subject without checking would be an authentication bypass wearing a TODO.
 * So they refuse.
 */
// ponytail: email links only — add Apple/Google JWKS verification and WebAuthn
// assertion checks when there is an app bundle registered with each provider.
async function verify(
  method: string,
  credential: string,
  db: D1Database,
  _env: Env,
): Promise<string> {
  if (method !== "email") {
    throw new ApiError(501, "method_unavailable", `${method} is not enabled yet`);
  }
  if (!credential) throw unauthorised();

  const hash = await sha256(credential);
  const row = await db
    .prepare(
      `SELECT email_hash FROM email_links
        WHERE token_hash = ?1 AND used_at IS NULL AND expires_at > ?2`,
    )
    .bind(hash, new Date().toISOString())
    .first<{ email_hash: string }>();

  if (!row) throw unauthorised();

  // Single use. A link that works twice is a link that works for whoever else
  // read the inbox.
  await db
    .prepare(`UPDATE email_links SET used_at = ?2 WHERE token_hash = ?1`)
    .bind(hash, new Date().toISOString())
    .run();

  return row.email_hash;
}

export async function signOut(
  request: Request,
  db: D1Database,
  caller: Caller,
): Promise<Response> {
  if (caller.kind !== "account") throw unauthorised();

  const auth = request.headers.get("authorization") ?? "";
  const tokenHash = await sha256(auth.slice(7));
  // Delete the session AND the device row. Leaving the device row behind
  // kept the (deviceId, anonymousId) restore secret alive, so a signed-out
  // device could silently mint a fresh session via the `device` method —
  // sign-out that does not close the restore door is not sign-out.
  await db.batch([
    db
      .prepare(`DELETE FROM sessions WHERE token_hash = ?1`)
      .bind(tokenHash),
    db.prepare(`DELETE FROM devices WHERE id = ?1`).bind(caller.deviceId),
  ]);

  return json({ ok: true });
}

/**
 * GDPR Art. 17.
 *
 * The account is unusable from the moment this returns — sessions and
 * credentials are gone, so no sign-in can resurrect it — and every row it owns
 * is purged in the same batch. What remains is the backup retention window,
 * which is documented in ADR 0018 rather than pretended away, because a
 * database with no backups is a different and worse promise.
 */
export async function deleteAccount(
  db: D1Database,
  caller: Caller,
): Promise<Response> {
  if (caller.kind !== "account") throw unauthorised();
  const now = new Date().toISOString();

  await db.batch([
    db.prepare(`UPDATE accounts SET deleted_at = ?2 WHERE id = ?1`).bind(caller.accountId, now),
    db.prepare(`DELETE FROM records WHERE owner = ?1`).bind(caller.accountId),
    db.prepare(`DELETE FROM sessions WHERE account_id = ?1`).bind(caller.accountId),
    db.prepare(`DELETE FROM credentials WHERE account_id = ?1`).bind(caller.accountId),
    db.prepare(`DELETE FROM devices WHERE account_id = ?1`).bind(caller.accountId),
    db.prepare(`DELETE FROM subscriptions WHERE account_id = ?1`).bind(caller.accountId),
    // Billing events are kept, with the account id nulled. The rows are a
    // financial record with its own statutory retention; what is deleted is
    // the link between them and a person.
    db.prepare(`UPDATE billing_events SET account_id = NULL WHERE account_id = ?1`).bind(caller.accountId),
  ]);

  return json({ deleted: true, completesWithinDays: 30 });
}
