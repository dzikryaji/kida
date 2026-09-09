import { describe, expect, it, vi } from "vitest";

import understandRequest from "../../Contracts/Fixtures/object-understand-request.json" with { type: "json" };
import understandResponse from "../../Contracts/Fixtures/object-understand-success.json" with { type: "json" };
import { createGateway } from "../src/gateway";
import { IdentityError, type IdentityVerifier } from "../src/identity";

const validHeaders = {
  "content-type": "application/json",
  "x-kida-key-id": "test-key",
  "x-kida-assertion": "test-assertion",
  "x-kida-challenge": "one-time-challenge",
  "x-kida-issued-at": "2026-09-09T13:00:00.000Z",
};
const usageGuard = { consume: async () => undefined };
const logger = { write: () => undefined };

function request(headers: Record<string, string> = validHeaders): Request {
  return new Request("https://kida.invalid/v1/object/understand", {
    method: "POST",
    headers,
    body: JSON.stringify(understandRequest),
  });
}

describe("app/device identity seam", () => {
  it.each([
    ["invalid", "identity_invalid", 401],
    ["replayed", "identity_replayed", 409],
    ["stale", "identity_stale", 401],
  ] as const)("rejects %s identity before provider dispatch", async (_name, code, status) => {
    const dispatchUnderstand = vi.fn();
    const identityVerifier: IdentityVerifier = {
      verify: vi.fn().mockRejectedValue(new IdentityError(code)),
    };
    const response = await createGateway({ dispatchUnderstand, identityVerifier, usageGuard, logger }).fetch(request());

    expect(response.status).toBe(status);
    expect(await response.json()).toEqual(expect.objectContaining({ code }));
    expect(dispatchUnderstand).not.toHaveBeenCalled();
  });

  it("rejects missing evidence without calling verifier or dispatch", async () => {
    const dispatchUnderstand = vi.fn();
    const identityVerifier: IdentityVerifier = { verify: vi.fn() };
    const response = await createGateway({ dispatchUnderstand, identityVerifier, usageGuard, logger }).fetch(
      request({ "content-type": "application/json" }),
    );

    expect(response.status).toBe(401);
    expect(await response.json()).toEqual(expect.objectContaining({ code: "identity_required" }));
    expect(identityVerifier.verify).not.toHaveBeenCalled();
    expect(dispatchUnderstand).not.toHaveBeenCalled();
  });

  it("passes only verified identity to dispatch", async () => {
    const identityVerifier: IdentityVerifier = {
      verify: vi.fn().mockResolvedValue({ id: "device-123" }),
    };
    const dispatchUnderstand = vi.fn().mockResolvedValue(understandResponse);
    const response = await createGateway({ dispatchUnderstand, identityVerifier, usageGuard, logger }).fetch(request());

    expect(response.status).toBe(200);
    expect(dispatchUnderstand).toHaveBeenCalledWith(understandRequest, { id: "device-123" });
  });
});
