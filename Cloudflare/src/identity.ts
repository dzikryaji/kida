export type IdentityErrorCode =
  | "identity_invalid"
  | "identity_replayed"
  | "identity_required"
  | "identity_stale"
  | "identity_unavailable";

export class IdentityError extends Error {
  constructor(readonly code: IdentityErrorCode) {
    super(code);
    this.name = "IdentityError";
  }
}

export interface IdentityEvidence {
  keyId: string;
  assertion: string;
  challenge: string;
  issuedAt: string;
  requestHash: string;
}

export interface VerifiedIdentity {
  id: string;
}

export interface IdentityVerifier {
  verify(evidence: IdentityEvidence): Promise<VerifiedIdentity>;
}

function requiredHeader(headers: Headers, name: string, maximum: number): string {
  const value = headers.get(name)?.trim();
  if (value === undefined || value.length === 0 || value.length > maximum) {
    throw new IdentityError("identity_required");
  }
  return value;
}

export function identityEvidence(headers: Headers, requestHash: string): IdentityEvidence {
  return {
    keyId: requiredHeader(headers, "x-kida-key-id", 512),
    assertion: requiredHeader(headers, "x-kida-assertion", 8192),
    challenge: requiredHeader(headers, "x-kida-challenge", 512),
    issuedAt: requiredHeader(headers, "x-kida-issued-at", 64),
    requestHash,
  };
}

export const disabledIdentityVerifier: IdentityVerifier = {
  async verify(): Promise<never> {
    throw new IdentityError("identity_unavailable");
  },
};
