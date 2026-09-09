import { describe, expect, it, vi } from "vitest";

import understandRequest from "../../Contracts/Fixtures/object-understand-request.json" with { type: "json" };
import understandResponse from "../../Contracts/Fixtures/object-understand-success.json" with { type: "json" };
import { createGateway } from "../src/gateway";

const identityVerifier = {
  verify: async () => ({ id: "test-device" }),
};
const usageGuard = { consume: async () => undefined };
const logger = { write: () => undefined };

function jsonRequest(body: unknown, init: RequestInit = {}): Request {
  return new Request("https://kida.invalid/v1/object/understand", {
    method: "POST",
    headers: {
      "content-type": "application/json",
      "x-kida-key-id": "test-key",
      "x-kida-assertion": "test-assertion",
      "x-kida-challenge": "test-challenge",
      "x-kida-issued-at": "2026-09-09T13:00:00.000Z",
    },
    body: JSON.stringify(body),
    ...init,
  });
}

describe("gateway transport boundary", () => {
  it.each([
    ["unknown path", new Request("https://kida.invalid/unknown"), 404, "not_found"],
    [
      "wrong method",
      new Request("https://kida.invalid/v1/object/understand", { method: "GET" }),
      405,
      "method_not_allowed",
    ],
    [
      "wrong media type",
      new Request("https://kida.invalid/v1/object/understand", {
        method: "POST",
        headers: { "content-type": "text/plain" },
        body: "secret child text",
      }),
      415,
      "unsupported_media_type",
    ],
    [
      "declared oversized body",
      new Request("https://kida.invalid/v1/object/understand", {
        method: "POST",
        headers: {
          "content-type": "application/json",
          "content-length": "13000000",
        },
        body: "{}",
      }),
      413,
      "payload_too_large",
    ],
    ["malformed JSON", jsonRequest({}, { body: "{" }), 400, "invalid_json"],
    ["invalid schema", jsonRequest({}), 400, "missing_field"],
  ])("rejects %s before dispatch", async (_name, request, status, code) => {
    const dispatchUnderstand = vi.fn();
    const response = await createGateway({ dispatchUnderstand, identityVerifier, usageGuard, logger }).fetch(request);

    expect(response.status).toBe(status);
    expect(response.headers.get("kida-contract-version")).toBe("1");
    expect(await response.json()).toEqual({
      error: expect.any(String),
      code,
      retryable: false,
      contractVersion: 1,
    });
    expect(dispatchUnderstand).not.toHaveBeenCalled();
  });

  it("dispatches one validated request and serializes the response", async () => {
    const dispatchUnderstand = vi.fn().mockResolvedValue(understandResponse);
    const response = await createGateway({ dispatchUnderstand, identityVerifier, usageGuard, logger }).fetch(
      jsonRequest(understandRequest),
    );

    expect(dispatchUnderstand).toHaveBeenCalledOnce();
    expect(dispatchUnderstand).toHaveBeenCalledWith(understandRequest, { id: "test-device" });
    expect(response.status).toBe(200);
    expect(response.headers.get("kida-contract-version")).toBe("1");
    expect(await response.json()).toEqual(understandResponse);
  });
});
