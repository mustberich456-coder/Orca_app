require('./scripts/load_env');
const { createApp } = require('./app');
const { Pool } = require('pg');
const { PostgresRepository } = require('./services/postgres_repository');

const port = Number(process.env.PORT || 3100);
if (!process.env.DATABASE_URL) {
  throw new Error('DATABASE_URL is required; refusing to start with volatile in-memory storage.');
}
if (!process.env.JWT_SECRET || process.env.JWT_SECRET.length < 32) {
  throw new Error('JWT_SECRET must contain at least 32 characters.');
}

const pool = new Pool({ connectionString: process.env.DATABASE_URL });
const server = createApp({
  repository: new PostgresRepository(pool),
  jwtSecret: process.env.JWT_SECRET,
}).listen(port, () => {
  console.log(`ORCA backend listening on port ${port}`);
});

pool.on('error', (error) => {
  console.error('Unexpected PostgreSQL pool error:', error.message);
});

for (const signal of ['SIGINT', 'SIGTERM']) {
  process.once(signal, () => {
    server.close(async (error) => {
      if (error) console.error('HTTP server shutdown failed:', error.message);
      await pool.end();
      process.exitCode = error ? 1 : 0;
    });
  });
}

module.exports = server;
