import {
  CONTRACT_VERSION,
  ContractError,
  type UnderstandRequest,
  parseUnderstandRequest,
  validateUnderstandResponse,
} from "./contracts";
import { type GatewayErrorCode, errorBody } from "./errors";
import {
  IdentityError,
  type IdentityVerifier,
  type VerifiedIdentity,
  identityEvidence,
} from "./identity";
import {
  OBJECT_UNDERSTANDING_OPERATION,
  PolicyError,
  type UsageGuard,
} from "./policy";
import {
  type SafeEventLogger,
  type SafeOperation,
  recordSafeEvent,
} from "./observability";

const UNDERSTAND_PATH = "/v1/object/understand";
const MAX_REQUEST_BYTES = 12 * 1024 * 1024;

export interface GatewayDependencies {
  identityVerifier: IdentityVerifier;
  usageGuard: UsageGuard;
  logger: SafeEventLogger;
  dispatchUnderstand(request: UnderstandRequest, identity: VerifiedIdentity): Promise<unknown>;
}

export interface Gateway {
  fetch(request: Request): Promise<Response>;
}

const responseHeaders = {
  "content-type": "application/json; charset=utf-8",
  "kida-contract-version": String(CONTRACT_VERSION),
} as const;

function jsonResponse(body: unknown, status = 200): Response {
  return Response.json(body, { status, headers: responseHeaders });
}

function failure(
  status: number,
  code: GatewayErrorCode,
  retryable = false,
): Response {
  return jsonResponse(errorBody(code, retryable), status);
}

function isJson(request: Request): boolean {
  return request.headers.get("content-type")?.split(";", 1)[0]?.trim().toLowerCase() === "application/json";
}

interface ParsedBody {
  value: unknown;
  hash: string;
}

function hexadecimal(bytes: ArrayBuffer): string {
  return Array.from(new Uint8Array(bytes), (byte) => byte.toString(16).padStart(2, "0")).join("");
}

async function readJson(request: Request): Promise<ParsedBody> {
  const declaredLength = Number(request.headers.get("content-length") ?? "0");
  if (Number.isFinite(declaredLength) && declaredLength > MAX_REQUEST_BYTES) {
    throw new ContractError("payload_too_large", "$");
  }
  const text = await request.text();
  if (new TextEncoder().encode(text).byteLength > MAX_REQUEST_BYTES) {
    throw new ContractError("payload_too_large", "$");
  }
  try {
    const hash = hexadecimal(await crypto.subtle.digest("SHA-256", new TextEncoder().encode(text)));
    return { value: JSON.parse(text) as unknown, hash };
  } catch {
    throw new SyntaxError("invalid_json");
  }
}

export function createGateway(dependencies: GatewayDependencies): Gateway {
  return {
    async fetch(request: Request): Promise<Response> {
      const path = new URL(request.url).pathname;
      const operation: SafeOperation = path === UNDERSTAND_PATH ? OBJECT_UNDERSTANDING_OPERATION : "gateway";
      const reject = (
        status: number,
        code: GatewayErrorCode,
        retryable = false,
      ): Response => {
        recordSafeEvent(dependencies.logger, {
          event: "request_rejected",
          operation,
          outcome: code,
          status,
        });
        return failure(status, code, retryable);
      };

      if (request.method === "GET" && path === "/health") {
        return jsonResponse({ ok: true, providersEnabled: false });
      }
      if (path !== UNDERSTAND_PATH) {
        return reject(404, "not_found");
      }
      if (request.method !== "POST") {
        return reject(405, "method_not_allowed");
      }
      if (!isJson(request)) {
        return reject(415, "unsupported_media_type");
      }

      let parsed: UnderstandRequest;
      let requestHash: string;
      try {
        const body = await readJson(request);
        parsed = parseUnderstandRequest(body.value);
        requestHash = body.hash;
      } catch (error) {
        if (error instanceof SyntaxError) return reject(400, "invalid_json");
        if (error instanceof ContractError) {
          const status = error.code === "payload_too_large" ? 413 : 400;
          return reject(status, error.code);
        }
        return reject(400, "invalid_json");
      }

      let identity: VerifiedIdentity;
      try {
        identity = await dependencies.identityVerifier.verify(
          identityEvidence(request.headers, requestHash),
        );
      } catch (error) {
        if (error instanceof IdentityError) {
          const status = error.code === "identity_replayed" ? 409 : error.code === "identity_unavailable" ? 503 : 401;
          return reject(status, error.code, error.code === "identity_unavailable");
        }
        return reject(503, "identity_unavailable", true);
      }

      try {
        await dependencies.usageGuard.consume(identity.id, OBJECT_UNDERSTANDING_OPERATION);
      } catch (error) {
        if (error instanceof PolicyError) {
          const status = error.code === "policy_unavailable" ? 503 : 429;
          return reject(status, error.code, true);
        }
        return reject(503, "policy_unavailable", true);
      }

      try {
        const result = await dependencies.dispatchUnderstand(parsed, identity);
        if (!validateUnderstandResponse(result)) {
          return reject(502, "invalid_provider_response", true);
        }
        recordSafeEvent(dependencies.logger, {
          event: "request_completed",
          operation,
          outcome: "success",
          status: 200,
        });
        return jsonResponse(result);
      } catch {
        return reject(503, "provider_unavailable", true);
      }
    },
  };
}
