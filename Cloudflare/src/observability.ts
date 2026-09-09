import type { GatewayErrorCode } from "./errors";
import type { ProviderOperation } from "./policy";

export type SafeOperation = ProviderOperation | "gateway";

export interface SafeEvent {
  event: "request_completed" | "request_rejected";
  operation: SafeOperation;
  outcome: "success" | GatewayErrorCode;
  status: number;
}

export interface SafeEventLogger {
  write(event: SafeEvent): void;
}

export const noopLogger: SafeEventLogger = {
  write(): void {},
};

export function recordSafeEvent(logger: SafeEventLogger, event: SafeEvent): void {
  try {
    logger.write(event);
  } catch {
    // Diagnostics must never alter user-visible behavior.
  }
}
