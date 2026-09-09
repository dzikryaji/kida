import { CONTRACT_VERSION, ContractError } from "./contracts";
import type { IdentityErrorCode } from "./identity";
import type { PolicyErrorCode } from "./policy";

export type GatewayErrorCode =
  | "invalid_json"
  | "invalid_provider_response"
  | "method_not_allowed"
  | "not_found"
  | "payload_too_large"
  | "provider_unavailable"
  | "unsupported_media_type"
  | IdentityErrorCode
  | PolicyErrorCode
  | ContractError["code"];

export interface GatewayErrorBody {
  error: string;
  code: GatewayErrorCode;
  retryable: boolean;
  contractVersion: number;
}

const safeMessages: Record<GatewayErrorCode, string> = {
  invalid_json: "Request body must be valid JSON.",
  invalid_provider_response: "The service returned an invalid response.",
  invalid_type: "Request payload has an invalid type.",
  invalid_value: "Request payload has an invalid value.",
  identity_invalid: "App identity could not be verified.",
  identity_replayed: "App identity evidence was already used.",
  identity_required: "App identity evidence is required.",
  identity_stale: "App identity evidence has expired.",
  identity_unavailable: "App identity verification is temporarily unavailable.",
  method_not_allowed: "Method not allowed.",
  missing_field: "Request payload is missing a required field.",
  not_found: "Route not found.",
  payload_too_large: "Request payload is too large.",
  provider_unavailable: "Object understanding is temporarily unavailable.",
  daily_budget_exhausted: "The daily service allowance is exhausted.",
  identity_quota_exhausted: "The daily device allowance is exhausted.",
  policy_unavailable: "Usage policy is temporarily unavailable.",
  rate_limited: "Too many requests. Try again later.",
  unknown_field: "Request payload contains an unknown field.",
  unsupported_media_type: "Content-Type must be application/json.",
};

export function errorBody(
  code: GatewayErrorCode,
  retryable = false,
): GatewayErrorBody {
  return {
    error: safeMessages[code],
    code,
    retryable,
    contractVersion: CONTRACT_VERSION,
  };
}
