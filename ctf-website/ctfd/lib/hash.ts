import { createHash } from "node:crypto";

export function hashFlag(flag: string): string {
  return createHash("sha256").update(flag, "utf8").digest("hex");
}