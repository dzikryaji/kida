import { describe, expect, it } from "vitest";

import understandRequest from "../../Contracts/Fixtures/object-understand-request.json" with { type: "json" };
import worker from "../src/index";

describe("gateway health", () => {
  it("runs locally with every provider disabled", async () => {
    const response = await worker.fetch(new Request("https://kida.invalid/health"));

    expect(response.status).toBe(200);
    expect(response.headers.get("content-type")).toBe(
      "application/json; charset=utf-8",
    );
    await expect(response.json()).resolves.toEqual({
      ok: true,
      providersEnabled: false,
    });
  });

  it("keeps protected default composition fail closed", async () => {
    const response = await worker.fetch(
      new Request("https://kida.invalid/v1/object/understand", {
        method: "POST",
        headers: {
          "content-type": "application/json",
          "x-kida-key-id": "synthetic-key",
          "x-kida-assertion": "synthetic-assertion",
          "x-kida-challenge": "synthetic-challenge",
          "x-kida-issued-at": "2026-09-09T13:00:00.000Z",
        },
        body: JSON.stringify(understandRequest),
      }),
    );

    expect(response.status).toBe(503);
    await expect(response.json()).resolves.toEqual(
      expect.objectContaining({ code: "identity_unavailable", retryable: true }),
    );
  });
});
