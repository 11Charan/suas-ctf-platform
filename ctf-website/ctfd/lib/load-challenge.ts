import "server-only";
import fs from "node:fs/promises";
import path from "node:path";

export type Difficulty = "EASY" | "MEDIUM" | "HARD";

export interface Attachment {
  source: string;
  objectKey: string;
}

export interface Challenge {
  slug: string;
  category: string;
  title: string;
  description: string;
  points: number;
  difficulty: Difficulty;
  attachment?: Attachment | null;
  flag: string;
  isActive: boolean;
}

function isSafePath(value: unknown): value is string {
  return (
    typeof value === "string" && value.length > 0 && !value.includes("\\") && !value.includes("\0") && !/^[A-Za-z]:/.test(value) &&
    value.split("/").every(
      (part) => part !== "" && part !== "." && part !== ".."
    )
  );
}

export async function loadChallenges(): Promise<Challenge[]> {
  const manifestPath = path.join(
    process.cwd(),
    "database",
    "seed",
    "challenge.json"
  );

  const content = await fs.readFile(manifestPath, "utf-8");
  const challenges = JSON.parse(content);

  if (!Array.isArray(challenges)) {
    throw new Error("Challenge manifest must be an array");
  }

  const slugs = new Set<string>();
  const objectKeys = new Set<string>();

  for (const [index, challenge] of challenges.entries()) {
    if (!challenge || typeof challenge !== "object") {
      throw new Error(`Invalid challenge at index ${index}`);
    }

    const requiredFields = [
      "slug",
      "category",
      "title",
      "description",
      "flag",
    ];

    for (const field of requiredFields) {
      if (
        typeof challenge[field] !== "string" ||
        !challenge[field].trim()
      ) {
        throw new Error(`Challenge ${index}: invalid ${field}`);
      }
    }

    if (
      challenge.slug.length > 100 ||
      challenge.category.length > 100 ||
      challenge.title.length > 255
    ) {
      throw new Error(`Challenge ${index}: field too long`);
    }

    if (slugs.has(challenge.slug)) {
      throw new Error(`Duplicate challenge slug at index ${index}`);
    }

    slugs.add(challenge.slug);

    if (!["EASY", "MEDIUM", "HARD"].includes(challenge.difficulty)) {
      throw new Error(`Challenge ${index}: invalid difficulty`);
    }

    if (
      !Number.isInteger(challenge.points) ||
      challenge.points < 0 ||
      challenge.points > 2147483647
    ) {
      throw new Error(`Challenge ${index}: invalid points`);
    }

    if (typeof challenge.isActive !== "boolean") {
      throw new Error(`Challenge ${index}: invalid isActive`);
    }

    if (challenge.attachment != null) {
      const { source, objectKey } = challenge.attachment;

      if (
        !isSafePath(source) ||
        !isSafePath(objectKey) ||
        objectKey.length > 500
      ) {
        throw new Error(`Challenge ${index}: invalid attachment`);
      }

      if (objectKeys.has(objectKey)) {
        throw new Error(`Challenge ${index}: duplicate object key`);
      }

      objectKeys.add(objectKey);
    }
  }

  return challenges as Challenge[];
}