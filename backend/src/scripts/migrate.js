require('./load_env');

const fs = require('node:fs');
const path = require('node:path');
const { Pool } = require('pg');

async function migrate() {
  if (!process.env.DATABASE_URL) {
    throw new Error('DATABASE_URL must be set before running migrations.');
  }

  const pool = new Pool({ connectionString: process.env.DATABASE_URL });
  const migrationsPath = path.resolve(__dirname, '..', '..', '..', 'database', 'migrations');
  const migrations = fs.readdirSync(migrationsPath)
    .filter((file) => /^\d+_.+\.sql$/.test(file))
    .sort();

  try {
    await pool.query(`
      CREATE TABLE IF NOT EXISTS schema_migrations (
        migration VARCHAR(255) PRIMARY KEY,
        applied_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      )
    `);
    for (const migration of migrations) {
      const { rowCount } = await pool.query(
        'SELECT 1 FROM schema_migrations WHERE migration = $1',
        [migration],
      );
      if (rowCount) continue;

      const client = await pool.connect();
      try {
        await client.query('BEGIN');
        const sql = fs.readFileSync(path.join(migrationsPath, migration), 'utf8');
        await client.query(sql);
        await client.query(
          'INSERT INTO schema_migrations (migration) VALUES ($1)',
          [migration],
        );
        await client.query('COMMIT');
        console.log(`Applied ${migration}`);
      } catch (error) {
        await client.query('ROLLBACK');
        throw error;
      } finally {
        client.release();
      }
    }
  } finally {
    await pool.end();
  }
}

migrate().catch((error) => {
  console.error('Database migration failed:', error.message);
  process.exitCode = 1;
});
