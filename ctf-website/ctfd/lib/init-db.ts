
import { readFile } from "node:fs/promises";
import path from "node:path";
import pool from "@/lib/db";

export async function initializeDatabase() {
  const sqlPath = path.join(
    process.cwd(),
    "database",
    "schema.sql"
  );

  const sql = await readFile(sqlPath, "utf-8");

  for (let attempt = 1; attempt <= 10; attempt++) {
    try {
      await pool.query(sql);

      console.log(
        "Operation Mole database initialized!!"
      );

      return;
    } catch (error) {
        console.log(error);

      await new Promise((resolve) =>
        setTimeout(resolve, 2000)
      );
    }
  }
}
