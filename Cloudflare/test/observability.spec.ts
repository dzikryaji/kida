import { describe, expect, it, vi } from "vitest";

import understandRequest from "../../Contracts/Fixtures/object-understand-request.json" with { type: "json" };
import understandResponse from "../../Contracts/Fixtures/object-understand-success.json" with { type: "json" };
import { createGateway } from "../src/gateway";
import type { SafeEventLogger } from "../src/observability";

const identityVerifier = { verify: async () => ({ id: "private-device-id" }) };
const usageGuard = { consume: async () => undefined };
const headers = {
  "content-type": "application/json",
  "x-kida-key-id": "private-key-id",
  "x-kida-assertion": "private-assertion",
  "x-kida-challenge": "private-challenge",
  "x-kida-issued-at": "2026-09-09T13:00:00.000Z",
};

function request(): Request {
  return new Request("https://kida.invalid/v1/object/understand", {
    method: "POST",
    headers,
    body: JSON.stringify(understandRequest),
  });
}

describe("privacy-safe observability", () => {
  it("records only allowlisted success metadata", async () => {
    const write = vi.fn<SafeEventLogger["write"]>();
    const response = await createGateway({
      dispatchUnderstand: async () => understandResponse,
      identityVerifier,
      usageGuard,
      logger: { write },
    }).fetch(request());

    expect(response.status).toBe(200);
    expect(write).toHaveBeenCalledWith({
      event: "request_completed",
      operation: "object-understanding",
      outcome: "success",
      status: 200,
    });
    expect(JSON.stringify(write.mock.calls)).not.toMatch(
      /cup|fictional-frame|private-device|private-key|private-assertion|private-challenge/i,
    );
  });

  it("does not leak a thrown provider-shaped value", async () => {
    const write = vi.fn<SafeEventLogger["write"]>();
    const response = await createGateway({
      dispatchUnderstand: async () => {
        throw {
          prompt: "private child question",
          image: "private image bytes",
          token: "provider-secret",
        };
      },
      identityVerifier,
      usageGuard,
      logger: { write },
    }).fetch(request());

    expect(response.status).toBe(503);
    expect(write).toHaveBeenCalledWith({
      event: "request_rejected",
      operation: "object-understanding",
      outcome: "provider_unavailable",
      status: 503,
    });
    expect(JSON.stringify(write.mock.calls)).not.toMatch(
      /private child|private image|provider-secret/i,
    );
  });
});
