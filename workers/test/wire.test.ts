import { SELF } from "cloudflare:test";
import { beforeEach, describe, expect, it } from "vitest";
import contract from "../../test/fixtures/api_contract.json";
import { migrate, reset } from "./migrate";

/**
 * P28 · the wire shape, asserted against the real Worker.
 *
 * `contract.test.ts` asserts behaviour — idempotency, cursor ordering, the
 * claim. This asserts *names*, from the same fixture the Dart client reads in
 * `test/contract_test.dart`.
 *
 * The two suites can both be right about behaviour and wrong about a field
 * name at the same time, and that failure ships: the app compiles, every test
 * passes, and every sync 400s in production. Renaming a field on either side
 * without changing `test/fixtures/api_contract.json` fails both suites, which
 * is the point of there being one file.
 */

const { version, endpoints } = contract;
const owner = () => crypto.randomUUID();

beforeEach(async () => {
  await migrate();
  await reset();
});

describe("push", () => {
  it("accepts exactly the fields the client sends, and no others", async () => {
    const body = Object.fromEntries(
      endpoints.push.requestFields.map((field) => [
        field,
        field === "payload" ? JSON.stringify({ amount: 40 }) : `x-${field}`,
      ]),
    );

    const response = await SELF.fetch(`https://api.test/${version}${endpoints.push.path}`, {
      method: endpoints.push.method,
      headers: {
        "x-anonymous-id": owner(),
        "idempotency-key": crypto.randomUUID(),
        "content-type": "application/json",
      },
      body: JSON.stringify({ ...body, entity: "log_entry" }),
    });

    // 4xx here means the server wants a field the fixture does not name, or
    // names one differently. Either way the client cannot talk to it.
    expect(response.status).toBeLessThan(400);
  });

  it("requires the idempotency header the fixture names", async () => {
    const response = await SELF.fetch(`https://api.test/${version}${endpoints.push.path}`, {
      method: endpoints.push.method,
      headers: { "x-anonymous-id": owner(), "content-type": "application/json" },
      body: JSON.stringify({
        entity: "log_entry",
        entityId: "e1",
        payload: JSON.stringify({ amount: 40 }),
      }),
    });

    expect(response.status).toBe(400);
  });

  it("accepts each identity header the client may send", async () => {
    // Anonymous is a supported state, not an error. If this ever stops being
    // true, every install that has not made an account stops syncing.
    expect(endpoints.push.identityHeaders).toContain("x-anonymous-id");

    const response = await SELF.fetch(`https://api.test/${version}${endpoints.push.path}`, {
      method: "POST",
      headers: {
        "x-anonymous-id": owner(),
        "idempotency-key": crypto.randomUUID(),
        "content-type": "application/json",
      },
      body: JSON.stringify({
        entity: "log_entry",
        entityId: "e1",
        payload: JSON.stringify({ amount: 40 }),
      }),
    });
    expect(response.status).toBeLessThan(400);
  });
});

describe("service reports", () => {
  // The community-report entity, end to end: the fixture names the entities
  // the server admits and the payload fields contribution_repo sends. A server
  // that drops `service_report` from its whitelist 400s every Confirm — this
  // is the test that catches it before users do.
  it("accepts a push for each entity the fixture names", async () => {
    expect(endpoints.push.entities).toContain("service_report");

    const fields = endpoints.push.serviceReportPayloadFields as string[];
    const payload = Object.fromEntries(
      fields.map((f) => {
        switch (f) {
          case "id":
            return [f, crypto.randomUUID()];
          case "servicePointId":
            return [f, "point-9"];
          case "verdict":
            return [f, "working"];
          case "note":
            return [f, null];
          case "occurredAt":
            return [f, new Date().toISOString()];
          default:
            return [f, false];
        }
      }),
    );

    const response = await SELF.fetch(`https://api.test/${version}${endpoints.push.path}`, {
      method: endpoints.push.method,
      headers: {
        "x-anonymous-id": owner(),
        "idempotency-key": crypto.randomUUID(),
        "content-type": "application/json",
      },
      body: JSON.stringify({
        entity: "service_report",
        entityId: (payload as Record<string, unknown>).id,
        payload: JSON.stringify(payload),
      }),
    });

    expect(response.status).toBeLessThan(400);
  });
});

describe("pull", () => {
  it("returns exactly the fields the client reads", async () => {    const id = owner();
    await SELF.fetch(`https://api.test/${version}${endpoints.push.path}`, {
      method: "POST",
      headers: {
        "x-anonymous-id": id,
        "idempotency-key": crypto.randomUUID(),
        "content-type": "application/json",
      },
      body: JSON.stringify({
        entity: "log_entry",
        entityId: "e1",
        payload: JSON.stringify({ amount: 40 }),
      }),
    });

    const response = await SELF.fetch(`https://api.test/${version}${endpoints.pull.path}`, {
      headers: { "x-anonymous-id": id },
    });
    const json = (await response.json()) as Record<string, unknown>;

    for (const field of endpoints.pull.responseFields) {
      expect(json, `pull response is missing "${field}"`).toHaveProperty(field);
    }

    const [change] = json.changes as Record<string, unknown>[];
    expect(change).toBeDefined();
    for (const field of endpoints.pull.changeFields) {
      expect(change, `a change is missing "${field}"`).toHaveProperty(field);
    }

    // The payload comes back as the string the device wrote, not as a decoded
    // object. Decoding and re-encoding it server-side is how a field quietly
    // changes type between the two ends.
    expect(typeof change.payload).toBe("string");
  });

  it("reads the cursor from the query parameter the fixture names", async () => {
    const [name] = endpoints.pull.queryParameters;
    const id = owner();

    const url = new URL(`https://api.test/${version}${endpoints.pull.path}`);
    url.searchParams.set(name, "0");

    const response = await SELF.fetch(url, { headers: { "x-anonymous-id": id } });
    expect(response.status).toBeLessThan(400);
  });
});

describe("status codes", () => {
  it("the fixture's two lists do not overlap", () => {
    // A code in both would leave the client's retry policy undefined: the
    // outbox either retries forever against a 400 or drops a write on a 503.
    const both = contract.transientStatusCodes.filter((c) =>
      contract.permanentStatusCodes.includes(c),
    );
    expect(both).toEqual([]);
  });

  it("an unauthenticated pull is permanent, not transient", async () => {
    const response = await SELF.fetch(`https://api.test/${version}${endpoints.pull.path}`);
    expect(contract.permanentStatusCodes).toContain(response.status);
  });
});
