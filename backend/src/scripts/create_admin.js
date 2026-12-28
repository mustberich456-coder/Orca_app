require('./load_env');

const crypto = require('node:crypto');
const { Pool } = require('pg');
const bcrypt = require('bcryptjs');

async function createAdmin() {
  const args = process.argv.slice(2);
  const phoneIndex = args.indexOf('--phone');
  const nameIndex = args.indexOf('--name');
  const emailIndex = args.indexOf('--email');
  const phone = phoneIndex >= 0 ? args[phoneIndex + 1] : null;
  const fullName = nameIndex >= 0 ? args[nameIndex + 1] : 'ORCA Administrator';
  const email = emailIndex >= 0 ? args[emailIndex + 1] : null;

  if (!process.env.DATABASE_URL) {
    throw new Error('DATABASE_URL must be set before creating an admin account.');
  }
  if (!phone) {
    throw new Error('Usage: npm run admin:create -- --phone +255700000000 [--name "Admin Name"] [--email admin@example.com]');
  }

  const password = crypto.randomBytes(24).toString('base64url');
  const passwordHash = await bcrypt.hash(password, 12);
  const pool = new Pool({ connectionString: process.env.DATABASE_URL });
  try {
    const { rows } = await pool.query(
      `INSERT INTO users (user_id, full_name, phone, email, role, password_hash)
       VALUES ($1, $2, $3, $4, 'super_admin', $5)
       ON CONFLICT (phone) DO UPDATE
         SET full_name = EXCLUDED.full_name,
             email = EXCLUDED.email,
             role = 'super_admin',
             password_hash = EXCLUDED.password_hash,
             deleted_at = NULL,
             updated_at = NOW()
       RETURNING phone`,
      [`usr_${crypto.randomUUID()}`, fullName, phone, email, passwordHash],
    );
    console.log(`Admin account created for ${rows[0].phone}`);
    console.log(`Temporary password (shown once): ${password}`);
    console.log('Sign in with this phone and password, then change the password before production use.');
  } finally {
    await pool.end();
  }
}

createAdmin().catch((error) => {
  console.error('Admin account creation failed:', error.message);
  process.exitCode = 1;
});
