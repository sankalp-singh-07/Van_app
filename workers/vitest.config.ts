import { cloudflareTest } from "@cloudflare/vitest-pool-workers";
import { defineConfig } from "vitest/config";

/**
 * Tests run inside workerd against a real (local) D1, not against a mock.
 *
 * That is the whole point: what these tests assert — idempotency, cursor
 * ordering, the claim, out-of-order webhooks — is SQL behaviour, and a mocked
 * database would prove only that the mock agrees with itself.
 */
export default defineConfig({
  plugins: [
    cloudflareTest({
      wrangler: { configPath: "./wrangler.jsonc" },
      miniflare: {
        d1Databases: { DB: "vantera-test" },
        bindings: { ENVIRONMENT: "test", REVENUECAT_WEBHOOK_SECRET: "test-secret" },
      },
    }),
  ],
});
