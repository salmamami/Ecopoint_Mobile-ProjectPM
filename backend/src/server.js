import 'dotenv/config';

import { randomUUID } from 'node:crypto';
import bcrypt from 'bcryptjs';
import { Pool } from 'pg';

import { createApp } from './app.js';
import { loadConfig } from './config.js';
import { initializeDatabase, PARTNERS } from './db/schema.js';

const config = loadConfig();
const pool = new Pool({ connectionString: config.databaseUrl });

async function seedInitialPartnerAccount() {
  if (!config.initialPartnerUsername) return;

  const username = config.initialPartnerUsername.trim().toLowerCase();
  const email = config.initialPartnerEmail.trim().toLowerCase();
  const existing = await pool.query(
    'SELECT id, role FROM users WHERE username = $1 OR email = $2',
    [username, email],
  );
  let partnerUserId;

  if (existing.rowCount > 0) {
    const user = existing.rows[0];
    if (user.role !== 'PARTNER') {
      throw new Error('Initial partner credentials already belong to a customer account.');
    }
    partnerUserId = user.id;
  } else {
    partnerUserId = randomUUID();
    const passwordHash = await bcrypt.hash(config.initialPartnerPassword, 12);
    await pool.query(
      `INSERT INTO users (id, username, email, password_hash, role, partner_id)
       VALUES ($1, $2, $3, $4, 'PARTNER', NULL)`,
      [partnerUserId, username, email, passwordHash],
    );
  }

  await pool.query(
    `INSERT INTO partner_accounts (user_id, partner_id)
     VALUES ($1, $2)
     ON CONFLICT (user_id) DO NOTHING`,
    [partnerUserId, PARTNERS[0].id],
  );
}

async function start() {
  await pool.query('SELECT 1');
  await initializeDatabase(pool);
  await seedInitialPartnerAccount();

  const app = createApp({
    pool,
    jwtSecret: config.jwtSecret,
    jwtExpiresIn: config.jwtExpiresIn,
    corsOrigins: config.corsOrigins,
  });
  const server = app.listen(config.port, '0.0.0.0', () => {
    console.log(`EcoPoint API listening on port ${config.port}`);
    console.log(`Available partner records: ${PARTNERS.length}`);
  });

  const shutdown = async () => {
    server.close(async () => {
      await pool.end();
      process.exit(0);
    });
  };
  process.on('SIGINT', shutdown);
  process.on('SIGTERM', shutdown);
}

start().catch(async (error) => {
  console.error('Failed to start EcoPoint API:', error);
  await pool.end();
  process.exitCode = 1;
});
