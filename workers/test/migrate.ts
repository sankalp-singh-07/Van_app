import { env } from "cloudflare:test";
import schema from "../schema.sql?raw";

/**
 * Apply `schema.sql` — the same file the deploy applies — to the test D1.
 *
 * Comments are stripped before splitting rather than passed through: D1's
 * `prepare` takes one statement, and an apostrophe in a `--` comment ("the
 * app's promise") is enough to make the parser call the fragment an
 * unterminated string.
 */
export async function migrate(): Promise<void> {
  const sql = schema
    .split("\n")
    .filter((line) => !line.trimStart().startsWith("--"))
    .join("\n");

  for (const statement of sql.split(";")) {
    const trimmed = statement.trim();
    if (trimmed) await env.DB.prepare(trimmed).run();
  }
}

/** Empty every table, keeping the schema. Cheaper than re-creating it. */
export async function reset(): Promise<void> {
  for (const table of [
    "records",
    "idempotency",
    "sessions",
    "credentials",
    "devices",
    "accounts",
    "subscriptions",
    "billing_events",
    "email_links",
    "service_reports",
    "service_points",
    "diagnostics",
  ]) {
    await env.DB.prepare(`DELETE FROM ${table}`).run();
  }
  await env.DB.prepare(`UPDATE counters SET value = 0 WHERE name = 'seq'`).run();
}
