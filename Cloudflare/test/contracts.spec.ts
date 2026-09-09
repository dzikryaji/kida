import { describe, expect, it } from "vitest";

import contractVersion from "../../Contracts/contract-version.json" with { type: "json" };
import lenientCard from "../../Contracts/Fixtures/object-card-lenient.json" with { type: "json" };
import understandRequest from "../../Contracts/Fixtures/object-understand-request.json" with { type: "json" };
import understandResponse from "../../Contracts/Fixtures/object-understand-success.json" with { type: "json" };
import {
  CONTRACT_VERSION,
  ContractError,
  parseUnderstandRequest,
  validateUnderstandResponse,
} from "../src/contracts";

describe("versioned shared contracts", () => {
  it("uses the authoritative repository contract version", () => {
    expect(CONTRACT_VERSION).toBe(contractVersion.currentVersion);
  });

  it("accepts the shared understanding request fixture", () => {
    expect(parseUnderstandRequest(understandRequest)).toEqual(understandRequest);
  });

  it("accepts strict and intentionally lenient shared response fixtures", () => {
    expect(validateUnderstandResponse(understandResponse)).toBe(true);
    expect(validateUnderstandResponse(lenientCard)).toBe(true);
  });

  it.each([
    ["missing image", { detector: understandRequest.detector }, "missing_field"],
    ["malformed payload", [], "invalid_type"],
    [
      "unknown field",
      { ...understandRequest, extra: true },
      "unknown_field",
    ],
    [
      "oversized image",
      {
        ...understandRequest,
        image: { ...understandRequest.image, data: "A".repeat(11_184_813) },
      },
      "payload_too_large",
    ],
  ] as const)("rejects %s deterministically", (_name, payload, code) => {
    expect(() => parseUnderstandRequest(payload)).toThrowError(
      expect.objectContaining<Partial<ContractError>>({ code }),
    );
  });
});
