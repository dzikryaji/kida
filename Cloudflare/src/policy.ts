export const OBJECT_UNDERSTANDING_OPERATION = "object-understanding" as const;
export type ProviderOperation = typeof OBJECT_UNDERSTANDING_OPERATION;

export type PolicyErrorCode =
  | "daily_budget_exhausted"
  | "identity_quota_exhausted"
  | "policy_unavailable"
  | "rate_limited";

export class PolicyError extends Error {
  constructor(readonly code: PolicyErrorCode) {
    super(code);
    this.name = "PolicyError";
  }
}

export interface UsageGuard {
  consume(identityId: string, operation: ProviderOperation): Promise<void>;
}

export const disabledUsageGuard: UsageGuard = {
  async consume(): Promise<never> {
    throw new PolicyError("policy_unavailable");
  },
};
