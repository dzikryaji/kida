import { createGateway } from "./gateway";
import { disabledIdentityVerifier } from "./identity";
import { disabledUsageGuard } from "./policy";
import { noopLogger } from "./observability";

const worker = createGateway({
  identityVerifier: disabledIdentityVerifier,
  usageGuard: disabledUsageGuard,
  logger: noopLogger,
  async dispatchUnderstand(): Promise<never> {
    throw new Error("provider_disabled");
  },
});

export default worker;
