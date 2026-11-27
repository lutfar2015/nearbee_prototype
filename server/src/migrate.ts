import 'dotenv/config';

import { readdir, readFile } from 'node:fs/promises';
import { join } from 'node:path';
import { fileURLToPath } from 'node:url';
import { Pool } from 'pg';

import { loadDatabaseUrl } from './config.js';

const pool = new Pool({ connectionString: loadDatabaseUrl() });
const migrationsDirectory = fileURLToPath(new URL('../migrations/', import.meta.url));
const client = await pool.connect();

try {
  await client.query('SELECT pg_advisory_lock($1)', [74120528]);
  await client.query(`
    CREATE TABLE IF NOT EXISTS schema_migrations (
      version text PRIMARY KEY,
      applied_at timestamptz NOT NULL DEFAULT now()
    )
  `);

  const files = (await readdir(migrationsDirectory))
    .filter((file) => /^\d+_[a-z0-9_]+\.sql$/.test(file))
    .sort();
  for (const file of files) {
    const alreadyApplied = await client.query(
      'SELECT 1 FROM schema_migrations WHERE version = $1',
      [file],
    );
    if (alreadyApplied.rowCount) continue;

    await client.query('BEGIN');
    try {
      await client.query(await readFile(join(migrationsDirectory, file), 'utf8'));
      await client.query('INSERT INTO schema_migrations (version) VALUES ($1)', [
        file,
      ]);
      await client.query('COMMIT');
      console.info(`Applied migration ${file}`);
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    }
  }
} finally {
  try {
    await client.query('SELECT pg_advisory_unlock($1)', [74120528]);
  } finally {
    client.release();
    await pool.end();
  }
}
