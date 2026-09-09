import { describe, expect, it, vi } from "vitest";

import understandRequest from "../../Contracts/Fixtures/object-understand-request.json" with { type: "json" };
import { createGateway } from "../src/gateway";
import {
  PolicyError,
  type UsageGuard,
} from "../src/policy";
import { InMemoryUsageGuard } from "./support/in-memory-usage-guard";

const identityVerifier = { verify: async () => ({ id: "device-123" }) };
const logger = { write: () => undefined };
const allowingUsageGuard = { consume: async () => undefined };
const identityHeaders = {
  "content-type": "application/json",
  "x-kida-key-id": "key",
  "x-kida-assertion": "assertion",
  "x-kida-challenge": "challenge",
  "x-kida-issued-at": "2026-09-09T13:00:00.000Z",
};

function request(body: unknown = understandRequest): Request {
  return new Request("https://kida.invalid/v1/object/understand", {
    method: "POST",
    headers: identityHeaders,
    body: JSON.stringify(body),
  });
}

describe("provider and spend policy", () => {
  it.each([
    [{ model: "attacker/model" }],
    [{ voice: "attacker-voice" }],
    [{ upstreamUrl: "https://attacker.invalid" }],
  ])("rejects client-controlled provider selection %o", async (selection) => {
    const dispatchUnderstand = vi.fn();
    const response = await createGateway({
      dispatchUnderstand,
      identityVerifier,
      usageGuard: allowingUsageGuard,
      logger,
    }).fetch(request({ ...understandRequest, ...selection }));

    expect(response.status).toBe(400);
    expect(await response.json()).toEqual(expect.objectContaining({ code: "unknown_field" }));
    expect(dispatchUnderstand).not.toHaveBeenCalled();
  });

  it("enforces per-identity burst and daily limits", async () => {
    let now = Date.parse("2026-09-09T13:00:00.000Z");
    const guard = new InMemoryUsageGuard(
      { burstPerMinute: 2, dailyPerIdentity: 3, globalDaily: 20 },
      () => now,
    );

    await guard.consume("device-123", "object-understanding");
    await guard.consume("device-123", "object-understanding");
    await expect(guard.consume("device-123", "object-understanding")).rejects.toMatchObject({
      code: "rate_limited",
    });
    now += 60_001;
    await guard.consume("device-123", "object-understanding");
    await expect(guard.consume("device-123", "object-understanding")).rejects.toMatchObject({
      code: "identity_quota_exhausted",
    });
  });

  it("enforces the global daily budget before dispatch", async () => {
    const usageGuard: UsageGuard = {
      consume: vi.fn().mockRejectedValue(new PolicyError("daily_budget_exhausted")),
    };
    const dispatchUnderstand = vi.fn();
    const response = await createGateway({
      dispatchUnderstand,
      identityVerifier,
      usageGuard,
      logger,
    }).fetch(request());

    expect(response.status).toBe(429);
    expect(await response.json()).toEqual(
      expect.objectContaining({ code: "daily_budget_exhausted", retryable: true }),
    );
    expect(dispatchUnderstand).not.toHaveBeenCalled();
  });
});
