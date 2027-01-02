import "server-only";
import fs from "node:fs/promises";
import { createReadStream } from "node:fs";
import path from "node:path";
import { createHash } from "node:crypto";

import { minioClient, BUCKET_NAME as bucketName } from "./minio";
import type { Challenge } from "./load-challenge";

async function getFileHash(filePath: string): Promise<string> {
  const hash = createHash("sha256");

  for await (const chunk of createReadStream(filePath)) {
    hash.update(chunk);
  }

  return hash.digest("hex");
}

export async function uploadChallengeAttachments(
  challenges: Challenge[]
): Promise<void> {
  const assetsDir = await fs.realpath(
    path.resolve(process.cwd(), "assets")
  );

  for (const challenge of challenges) {
    if (!challenge.attachment) {
      continue;
    }

    const { source, objectKey } = challenge.attachment;

    const filePath = await fs.realpath(
      path.resolve(assetsDir, source)
    );

    const relativePath = path.relative(assetsDir, filePath);

    if (
      !relativePath ||
      relativePath === ".." ||
      relativePath.startsWith(`..${path.sep}`) ||
      path.isAbsolute(relativePath)
    ) {
      throw new Error("Invalid attachment path");
    }

    const fileStat = await fs.stat(filePath);

    if (!fileStat.isFile()) {
      throw new Error("Attachment must be a file");
    }

    const checksum = await getFileHash(filePath);

    let existingChecksum: string | undefined;

    try {
      const object = await minioClient.statObject(
        bucketName,
        objectKey
      );

      existingChecksum = Object.entries(object.metaData ?? {})
        .find(([key]) =>
          ["sha256", "x-amz-meta-sha256"].includes(key.toLowerCase())
        )?.[1];

    } catch (error) {
      const code = (error as { code?: string }).code;

      if (code !== "NoSuchKey" && code !== "NotFound") {
        throw error;
      }
    }

    if (existingChecksum === checksum) {
      continue;
    }

    await minioClient.fPutObject(
      bucketName,
      objectKey,
      filePath,
      {
        "Content-Type": "application/octet-stream",
        "X-Amz-Meta-Sha256": checksum,
      }
    );
  }
}