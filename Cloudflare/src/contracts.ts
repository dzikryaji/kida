import versionManifest from "../../Contracts/contract-version.json" with { type: "json" };

export const CONTRACT_VERSION = versionManifest.currentVersion;
export const MAX_IMAGE_BYTES = 8 * 1024 * 1024;
const MAX_IMAGE_BASE64_LENGTH = 4 * Math.ceil(MAX_IMAGE_BYTES / 3);

export type ContractErrorCode =
  | "invalid_type"
  | "missing_field"
  | "unknown_field"
  | "invalid_value"
  | "payload_too_large";

export class ContractError extends Error {
  constructor(
    readonly code: ContractErrorCode,
    readonly path: string,
  ) {
    super(`Invalid contract at ${path}.`);
    this.name = "ContractError";
  }
}

export interface UnderstandRequest {
  image: {
    mimeType: "image/jpeg" | "image/png";
    data: string;
  };
  detector: {
    label: string;
    confidence: number;
    alternatives: string[];
    visualContext?: string;
    focusRegion?: {
      x: number;
      y: number;
      width: number;
      height: number;
      description: string;
    };
  };
}

function record(value: unknown, path: string): Record<string, unknown> {
  if (typeof value !== "object" || value === null || Array.isArray(value)) {
    throw new ContractError("invalid_type", path);
  }
  return value as Record<string, unknown>;
}

function exactKeys(
  value: Record<string, unknown>,
  allowed: readonly string[],
  path: string,
): void {
  const unknown = Object.keys(value).find((key) => !allowed.includes(key));
  if (unknown !== undefined) {
    throw new ContractError("unknown_field", `${path}.${unknown}`);
  }
}

function required(value: Record<string, unknown>, key: string, path = "$."): unknown {
  if (!(key in value)) {
    throw new ContractError("missing_field", `${path}${key}`);
  }
  return value[key];
}

function boundedString(value: unknown, path: string, maximum: number): string {
  if (typeof value !== "string") {
    throw new ContractError("invalid_type", path);
  }
  const normalized = value.trim();
  if (normalized.length === 0 || normalized.length > maximum) {
    throw new ContractError("invalid_value", path);
  }
  return value;
}

function unitNumber(value: unknown, path: string): number {
  if (typeof value !== "number" || !Number.isFinite(value) || value < 0 || value > 1) {
    throw new ContractError("invalid_value", path);
  }
  return value;
}

function stringArray(value: unknown, path: string): string[] {
  if (!Array.isArray(value) || value.length > 10) {
    throw new ContractError("invalid_type", path);
  }
  return value.map((item, index) => boundedString(item, `${path}[${index}]`, 120));
}

function parseFocusRegion(value: unknown): UnderstandRequest["detector"]["focusRegion"] {
  const focus = record(value, "$.detector.focusRegion");
  exactKeys(focus, ["x", "y", "width", "height", "description"], "$.detector.focusRegion");
  return {
    x: unitNumber(required(focus, "x", "$.detector.focusRegion."), "$.detector.focusRegion.x"),
    y: unitNumber(required(focus, "y", "$.detector.focusRegion."), "$.detector.focusRegion.y"),
    width: unitNumber(required(focus, "width", "$.detector.focusRegion."), "$.detector.focusRegion.width"),
    height: unitNumber(required(focus, "height", "$.detector.focusRegion."), "$.detector.focusRegion.height"),
    description: boundedString(
      required(focus, "description", "$.detector.focusRegion."),
      "$.detector.focusRegion.description",
      240,
    ),
  };
}

export function parseUnderstandRequest(value: unknown): UnderstandRequest {
  const payload = record(value, "$");
  exactKeys(payload, ["image", "detector"], "$");

  const image = record(required(payload, "image"), "$.image");
  exactKeys(image, ["mimeType", "data"], "$.image");
  const mimeType = required(image, "mimeType", "$.image.");
  if (mimeType !== "image/jpeg" && mimeType !== "image/png") {
    throw new ContractError("invalid_value", "$.image.mimeType");
  }
  const rawData = required(image, "data", "$.image.");
  if (typeof rawData !== "string") {
    throw new ContractError("invalid_type", "$.image.data");
  }
  if (rawData.length === 0) {
    throw new ContractError("invalid_value", "$.image.data");
  }
  const data = rawData;
  if (data.length > MAX_IMAGE_BASE64_LENGTH) {
    throw new ContractError("payload_too_large", "$.image.data");
  }
  try {
    if (atob(data).length > MAX_IMAGE_BYTES) {
      throw new ContractError("payload_too_large", "$.image.data");
    }
  } catch (error) {
    if (error instanceof ContractError) throw error;
    throw new ContractError("invalid_value", "$.image.data");
  }

  const detector = record(required(payload, "detector"), "$.detector");
  exactKeys(
    detector,
    ["label", "confidence", "alternatives", "visualContext", "focusRegion"],
    "$.detector",
  );
  const parsedDetector: UnderstandRequest["detector"] = {
    label: boundedString(required(detector, "label", "$.detector."), "$.detector.label", 120),
    confidence: unitNumber(
      required(detector, "confidence", "$.detector."),
      "$.detector.confidence",
    ),
    alternatives: stringArray(
      required(detector, "alternatives", "$.detector."),
      "$.detector.alternatives",
    ),
  };
  if (detector.visualContext !== undefined) {
    parsedDetector.visualContext = boundedString(
      detector.visualContext,
      "$.detector.visualContext",
      500,
    );
  }
  if (detector.focusRegion !== undefined) {
    parsedDetector.focusRegion = parseFocusRegion(detector.focusRegion);
  }

  return { image: { mimeType, data }, detector: parsedDetector };
}

export function validateUnderstandResponse(value: unknown): boolean {
  try {
    const payload = record(value, "$");
    const card = record(required(payload, "objectIntelligence"), "$.objectIntelligence");
    boundedString(required(card, "primaryLabel", "$.objectIntelligence."), "$.objectIntelligence.primaryLabel", 120);
    const confidence = required(card, "confidence", "$.objectIntelligence.");
    if (
      !(typeof confidence === "number" && Number.isFinite(confidence)) &&
      !(typeof confidence === "string" && confidence.trim() !== "" && Number.isFinite(Number(confidence)))
    ) {
      throw new ContractError("invalid_type", "$.objectIntelligence.confidence");
    }
    for (const key of ["visualSummary", "colors", "readableText", "likelyUses", "safetyNotes"]) {
      required(card, key, "$.objectIntelligence.");
    }
    return true;
  } catch {
    return false;
  }
}
