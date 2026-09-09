import {
  PolicyError,
  type ProviderOperation,
  type UsageGuard,
} from "../../src/policy";

export interface UsageLimits {
  burstPerMinute: number;
  dailyPerIdentity: number;
  globalDaily: number;
}

export class InMemoryUsageGuard implements UsageGuard {
  private readonly burst = new Map<string, number[]>();
  private readonly dailyByIdentity = new Map<string, number>();
  private globalDaily = 0;
  private activeDay: string | undefined;

  constructor(
    private readonly limits: UsageLimits,
    private readonly now: () => number = Date.now,
  ) {}

  async consume(identityId: string, _operation: ProviderOperation): Promise<void> {
    const now = this.now();
    const day = new Date(now).toISOString().slice(0, 10);
    if (day !== this.activeDay) {
      this.activeDay = day;
      this.dailyByIdentity.clear();
      this.globalDaily = 0;
      this.burst.clear();
    }

    const recent = (this.burst.get(identityId) ?? []).filter(
      (timestamp) => now - timestamp < 60_000,
    );
    if (recent.length >= this.limits.burstPerMinute) {
      throw new PolicyError("rate_limited");
    }
    if ((this.dailyByIdentity.get(identityId) ?? 0) >= this.limits.dailyPerIdentity) {
      throw new PolicyError("identity_quota_exhausted");
    }
    if (this.globalDaily >= this.limits.globalDaily) {
      throw new PolicyError("daily_budget_exhausted");
    }

    recent.push(now);
    this.burst.set(identityId, recent);
    this.dailyByIdentity.set(identityId, (this.dailyByIdentity.get(identityId) ?? 0) + 1);
    this.globalDaily += 1;
  }
}
