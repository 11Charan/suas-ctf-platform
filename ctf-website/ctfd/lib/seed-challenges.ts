import "server-only";

import pool  from "./db";
import { hashFlag } from "./hash";
import type { Challenge } from "./load-challenge";

export async function seedChallenges(
  challenges: Challenge[]
): Promise<void> {
  const connection = await pool.getConnection();

  try {
    await connection.beginTransaction();

    for (const challenge of challenges) {
      await connection.execute(
        `
        INSERT INTO challenges (
          slug,
          category,
          title,
          description,
          points,
          difficulty,
          attachment_key,
          flag_hash,
          is_active
        )
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?) AS incoming

        ON DUPLICATE KEY UPDATE
          category = incoming.category,
          title = incoming.title,
          description = incoming.description,
          points = incoming.points,
          difficulty = incoming.difficulty,
          attachment_key = incoming.attachment_key,
          is_active = incoming.is_active
        `,
        [
          challenge.slug,
          challenge.category,
          challenge.title,
          challenge.description,
          challenge.points,
          challenge.difficulty,
          challenge.attachment?.objectKey ?? null,
          hashFlag(challenge.flag),
          challenge.isActive ? 1 : 0,
        ]
      );
    }

    await connection.commit();

  } catch (error) {
    await connection.rollback();
    throw error;

  } finally {
    connection.release();
  }
}