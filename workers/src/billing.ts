import { ApiError, json, secretEquals, unauthorised, type Caller } from "./http";

/**
 * P24 · revenue integrity.
 *
 * The server's copy of entitlement exists for three things the client cannot
 * do for itself: hear about a refund without asking, survive a reinstall with
 * no store round trip, and be counted. It is never the *authority* over access
 * — that is the cached entitlement on the device, evaluated offline — which is
 * what keeps a user in a valley working.
 */

/** The five states the app reasons about. Same set as the client's enum. */
type State = "none" | "trial" | "active" | "grace" | "expired";

interface RevenueCatEvent {
  id?: string;
  type?: string;
  app_user_id?: string;
  original_app_user_id?: string;
  product_id?: string;
  period_type?: string;
  store?: string;
  event_timestamp_ms?: number;
  expiration_at_ms?: number | null;
  cancel_reason?: string | null;
  // TRANSFER is delivered to *both* ids involved; these name who lost and who
  // gained. The id this event was sent about appears in exactly one of them.
  transferred_from?: string[];
  transferred_to?: string[];
}

/**
 * RevenueCat event type → what it means for access.
 *
 * Anything unrecognised leaves the row alone rather than guessing. A new event
 * type from the provider must not be able to revoke a paying user's access
 * just because this file has not been updated yet.
 *
 * STRATEGY 5 · trial is annual-only by store config (7-day on Annual, none
 * on Monthly). The server stays truthful to `period_type`: a TRIAL webhook
 * records trial regardless of product. Monthly must never arrive as TRIAL —
 * enforced in StoreKit/Play Console + suppressed client-side, not remapped
 * here (see billing.test.ts annual-only guard).
 */
function stateFor(event: RevenueCatEvent): State | null {
  switch (event.type) {
    case "INITIAL_PURCHASE":
    case "RENEWAL":
    case "PRODUCT_CHANGE":
    case "UNCANCELLATION":
    case "TRANSFER":
      // The transfer's *sender* lost the entitlement — marking them active too
      // meant both sides of a move kept access forever. The recipient falls
      // through to the normal active/trial answer.
      if (event.type === "TRANSFER" && event.transferred_from?.includes(event.app_user_id ?? "")) {
        return "expired";
      }
      return event.period_type === "TRIAL" ? "trial" : "active";

    // Cancellation is *not* expiry. The user has paid through the period and
    // keeps it; only `will_renew` changes. This is the single most commonly
    // mis-implemented webhook in subscription apps.
    case "CANCELLATION":
      return null;

    case "BILLING_ISSUE":
      return "grace";

    case "EXPIRATION":
      return "expired";

    case "REFUND":
      // Revoke immediately. A refunded user keeps nothing; the soft lock on
      // the client preserves rows, but access ends here.
      return "expired";

    default:
      return null;
  }
}

/**
 * Whether this event type carries a will_renew opinion.
 *
 * Unknown types must not touch will_renew: defaulting them to true revived
 * renewal on events the state machine does not understand, and a provider
 * adding a type must never be able to flip billing state by itself.
 */
function willRenewFor(event: RevenueCatEvent): number | null {
  switch (event.type) {
    case "CANCELLATION":
    case "EXPIRATION":
    case "REFUND":
      return 0;
    case "INITIAL_PURCHASE":
    case "RENEWAL":
    case "PRODUCT_CHANGE":
    case "UNCANCELLATION":
    case "BILLING_ISSUE":
    case "TRANSFER":
      return 1;
    default:
      return null;
  }
}

/**
 * The webhook.
 *
 * Idempotent on the store's own event id, and ordered by the store's own
 * timestamp — webhooks arrive more than once and out of order, and an older
 * event overwriting a newer state is how a refunded user keeps access and a
 * renewed one loses it.
 */
export async function webhook(
  request: Request,
  db: D1Database,
  env: Env,
): Promise<Response> {
  const secret = env.REVENUECAT_WEBHOOK_SECRET;
  const presented = request.headers.get("authorization") ?? "";
  // Timing-safe: `===` on a shared secret leaks its prefix.
  if (!secret || !(await secretEquals(presented, secret))) throw unauthorised();

  const body = await request.json<{ event?: RevenueCatEvent }>();
  const event = body.event;
  if (!event?.id || !event.type) throw new ApiError(400, "bad_request", "no event");

  const accountId = event.app_user_id ?? event.original_app_user_id ?? null;
  const hasTimestamp = typeof event.event_timestamp_ms === "number";
  const eventAt = new Date(
    hasTimestamp ? event.event_timestamp_ms! : Date.now(),
  ).toISOString();
  const now = new Date().toISOString();

  // Recorded first and unconditionally. The ledger is the audit trail when a
  // user disputes a charge, and it has to hold the events this file did not
  // understand as much as the ones it did.
  const inserted = await db
    .prepare(
      `INSERT OR IGNORE INTO billing_events (id, account_id, type, event_at, payload, received_at)
       VALUES (?1, ?2, ?3, ?4, ?5, ?6)`,
    )
    .bind(event.id, accountId, event.type, eventAt, JSON.stringify(event), now)
    .run();

  // Already seen. Replaying the whole year must not move anything twice.
  if (inserted.meta.changes === 0) return json({ deduped: true });
  if (!accountId) return json({ ok: true, note: "no app_user_id" });

  // Read before write, because "this event does not change access" has to mean
  // *keep what is there* — and a CASE in the upsert cannot express that
  // against a NOT NULL column without inventing a sentinel state.
  const current = await db
    .prepare(
      `SELECT state, will_renew, event_at FROM subscriptions WHERE account_id = ?1`,
    )
    .bind(accountId)
    .first<{ state: State; will_renew: number; event_at: string | null }>();

  // Missing store timestamp with an existing newer row: reject the write.
  // Defaulting to `now` would make a timestamp-less replay newer than every
  // real event and revive/overwrite settled state. Ledger above still records
  // it for audit; access state stays where the newest timestamped event left
  // it.
  if (!hasTimestamp && current?.event_at) {
    return json({ ok: true, note: "missing timestamp; kept current state" });
  }

  const state = stateFor(event) ?? current?.state ?? "none";
  // Only known types carry a will_renew opinion. Unknown types preserve the
  // row's current value rather than defaulting to renewing.
  const willRenewOpinion = willRenewFor(event);
  const willRenew =
    willRenewOpinion ?? (current?.will_renew ?? (state === "expired" ? 0 : 1));
  const expiresAt = event.expiration_at_ms
    ? new Date(event.expiration_at_ms).toISOString()
    : null;

  await db
    .prepare(
      `INSERT INTO subscriptions
         (account_id, product_id, state, expires_at, will_renew, store, event_at, updated_at)
       VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?7, ?8)
       ON CONFLICT(account_id) DO UPDATE SET
         product_id = CASE WHEN excluded.event_at >= subscriptions.event_at
                           THEN excluded.product_id ELSE subscriptions.product_id END,
         state      = CASE WHEN excluded.event_at >= subscriptions.event_at
                           THEN excluded.state ELSE subscriptions.state END,
         expires_at = CASE WHEN excluded.event_at >= subscriptions.event_at
                           THEN excluded.expires_at ELSE subscriptions.expires_at END,
         will_renew = CASE WHEN excluded.event_at >= subscriptions.event_at
                           THEN excluded.will_renew ELSE subscriptions.will_renew END,
         event_at   = MAX(excluded.event_at, subscriptions.event_at),
         updated_at = excluded.updated_at`,
    )
    .bind(
      accountId,
      event.product_id ?? null,
      state,
      expiresAt,
      willRenew,
      event.store ?? null,
      eventAt,
      now,
    )
    .run();

  return json({ ok: true });
}

/**
 * What the server believes about this account.
 *
 * The app reads it opportunistically — after a reinstall, or when the store
 * SDK is unreachable but the network is not. It is never required for access.
 */
export async function entitlement(
  db: D1Database,
  caller: Caller,
): Promise<Response> {
  if (caller.kind !== "account") {
    // An anonymous install's entitlement lives with the store, keyed by its
    // anonymous id. The server has never been told about it and says so.
    return json({ state: "none", source: "anonymous" });
  }

  const row = await db
    .prepare(
      `SELECT product_id, state, expires_at, will_renew, store, updated_at
         FROM subscriptions WHERE account_id = ?1`,
    )
    .bind(caller.accountId)
    .first<{
      product_id: string | null;
      state: string;
      expires_at: string | null;
      will_renew: number;
      store: string | null;
      updated_at: string;
    }>();

  if (!row) return json({ state: "none", source: "server" });

  return json({
    state: row.state,
    productId: row.product_id,
    expiresAt: row.expires_at,
    willRenew: row.will_renew === 1,
    store: row.store,
    checkedAt: row.updated_at,
    source: "server",
  });
}

/**
 * Reconciliation: ask RevenueCat what it thinks, and correct the row.
 *
 * Webhooks are delivered at-least-once, which also means "occasionally not at
 * all" — a dropped `EXPIRATION` leaves an account entitled forever, and
 * nothing in the webhook path can notice. This is the periodic check that
 * does, and it is why `subscriptions` is derived state rather than the truth.
 */
export async function reconcile(
  db: D1Database,
  env: Env,
  accountId: string,
): Promise<{ corrected: boolean }> {
  if (!env.REVENUECAT_API_KEY) throw new ApiError(503, "unconfigured");

  const response = await fetch(
    `https://api.revenuecat.com/v1/subscribers/${encodeURIComponent(accountId)}`,
    { headers: { authorization: `Bearer ${env.REVENUECAT_API_KEY}` } },
  );
  if (!response.ok) throw new ApiError(502, "upstream", `RevenueCat ${response.status}`);

  const body = await response.json<{
    subscriber?: {
      entitlements?: Record<string, { expires_date?: string | null; product_identifier?: string }>;
      subscriptions?: Record<
        string,
        {
          expires_date?: string | null;
          period_type?: string;
          billing_issues_detected_at?: string | null;
          unsubscribe_detected_at?: string | null;
          is_sandbox?: boolean;
        }
      >;
    };
  }>();

  const pro = body.subscriber?.entitlements?.pro;
  const expiresAt = pro?.expires_date ?? null;
  const nowIso = new Date().toISOString();
  // Preserve trial/grace from the subscription entry matching the entitlement's
  // product: the entitlement alone only says "pro is live", while period_type
  // says trial vs normal and billing_issues_detected_at says grace. Without
  // this a trial reconciled as active loses its trial state, and a card
  // failure reconciled as active hides grace.
  const sub = pro?.product_identifier
    ? body.subscriber?.subscriptions?.[pro.product_identifier]
    : undefined;
  const billingIssue = sub?.billing_issues_detected_at != null;
  const periodType = (sub?.period_type ?? "").toUpperCase();
  const state: State = !pro
    ? "none"
    : billingIssue
      ? "grace"
      : periodType === "TRIAL"
        ? "trial"
        : expiresAt && expiresAt <= nowIso
          ? "expired"
          : "active";
  // will_renew: an explicit unsubscribe or an expiry ends renewal; a billing
  // issue keeps renewal intent (the store is retrying). Default true for live
  // states, false for dead ones.
  const willRenew =
    !pro || (expiresAt && expiresAt <= nowIso)
      ? 0
      : sub?.unsubscribe_detected_at != null
        ? 0
        : 1;

  const previous = await db
    .prepare(`SELECT state, will_renew FROM subscriptions WHERE account_id = ?1`)
    .bind(accountId)
    .first<{ state: string; will_renew: number }>();

  await db
    .prepare(
      `INSERT INTO subscriptions (account_id, product_id, state, expires_at, will_renew, event_at, updated_at)
       VALUES (?1, ?2, ?3, ?4, ?5, ?6, ?6)
       ON CONFLICT(account_id) DO UPDATE SET
         product_id = excluded.product_id,
         state = excluded.state,
         expires_at = excluded.expires_at,
         will_renew = excluded.will_renew,
         updated_at = excluded.updated_at`,
    )
    .bind(
      accountId,
      pro?.product_identifier ?? null,
      state,
      expiresAt,
      willRenew,
      new Date().toISOString(),
    )
    .run();

  return {
    corrected:
      (previous?.state ?? "none") !== state ||
      (previous?.will_renew ?? 0) !== willRenew,
  };
}

/**
 * The cron half of reconciliation: the part that needs no network first, then
 * the upstream check for whatever is still live.
 *
 * A dropped `EXPIRATION` webhook leaves a row active forever, and nothing in
 * the webhook path can notice. The local sweep below catches every case where
 * the row carries an `expires_at` that has passed — no API call, free-tier
 * safe — and only rows still claiming to be alive after it go upstream.
 */
export async function reconcileAll(
  db: D1Database,
  env: Env,
): Promise<{ swept: number; reconciled: number }> {
  const now = new Date().toISOString();

  const sweep = await db
    .prepare(
      `UPDATE subscriptions
          SET state = 'expired', will_renew = 0, updated_at = ?1
        WHERE expires_at IS NOT NULL AND expires_at <= ?1
          AND state IN ('active', 'trial', 'grace')`,
    )
    .bind(now)
    .run();

  if (!env.REVENUECAT_API_KEY) {
    return { swept: sweep.meta.changes ?? 0, reconciled: 0 };
  }

  // ponytail: sequential fetches capped at 100 accounts per day — fine at
  // beta scale; page by cursor across multiple cron runs when it isn't.
  const { results } = await db
    .prepare(
      `SELECT account_id FROM subscriptions
        WHERE state IN ('active', 'trial', 'grace') LIMIT 100`,
    )
    .all<{ account_id: string }>();

  let reconciled = 0;
  for (const { account_id } of results) {
    try {
      if ((await reconcile(db, env, account_id)).corrected) reconciled++;
    } catch {
      // One unreachable read must not stop the rest; tomorrow's run retries.
    }
  }

  return { swept: sweep.meta.changes ?? 0, reconciled };
}
