/**
 * Secrets, declared for the type checker.
 *
 * `wrangler types` generates `Env` from the bindings in wrangler.jsonc, and
 * secrets are deliberately not in wrangler.jsonc — they are set with
 * `wrangler secret put`, per environment, and never live in the repository.
 * This interface merge is the documented way to give them types without
 * hand-writing the binding half of `Env`, which would drift.
 *
 * Set for each environment:
 *   wrangler secret put REVENUECAT_WEBHOOK_SECRET
 *   wrangler secret put REVENUECAT_API_KEY
 *   wrangler secret put EMAIL_LINK_SIGNING_KEY
 */
declare global {
  interface Env {
    /** The `Authorization` value RevenueCat sends with every webhook. */
    REVENUECAT_WEBHOOK_SECRET?: string;

    /** Server key, for reconciliation reads. Never shipped in the app. */
    REVENUECAT_API_KEY?: string;

    /** HMAC key for magic-link tokens. */
    EMAIL_LINK_SIGNING_KEY?: string;
  }
}

export {};
