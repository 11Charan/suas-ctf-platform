import { readFile } from "node:fs/promises";
import path from "node:path";
import pool from "@/lib/db";

export async function initializeDatabase(): Promise<void> {
  const sqlPath = path.join(
    process.cwd(),
    "database",
    "schema.sql"
  );

  const sql = await readFile(sqlPath, "utf-8");

  const statements = sql.split(";").map((statement) => statement.trim()).filter(Boolean);

  for (let attempt = 1; attempt <= 10; attempt++) {
    try {
      for (const statement of statements) {
        await pool.query(statement);
      }

      console.log("Operation Mole database initialized!!");

      return;

    } catch (error) {
      if (attempt === 10) {
        throw error;
      }

      await new Promise((resolve) =>
        setTimeout(resolve, 2000)
      );
    }
  }
}