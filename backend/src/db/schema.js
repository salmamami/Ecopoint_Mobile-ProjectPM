export const PARTNERS = [
  {
    id: '89eb2546-8388-4a2d-b1ab-d387f8a6c712',
    name: 'Magot Jaya Bu Nunuk',
  },
  {
    id: '7618e055-5b64-496f-8384-a377dc556eac',
    name: 'Mitra Magot Sejahtera',
  },
];

export async function initializeDatabase(pool) {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS partners (
      id UUID PRIMARY KEY,
      name TEXT NOT NULL UNIQUE,
      active BOOLEAN NOT NULL DEFAULT TRUE,
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE TABLE IF NOT EXISTS users (
      id UUID PRIMARY KEY,
      username TEXT NOT NULL UNIQUE,
      email TEXT NOT NULL UNIQUE,
      password_hash TEXT NOT NULL,
      role TEXT NOT NULL CHECK (role IN ('CUSTOMER', 'PARTNER')),
      partner_id UUID REFERENCES partners(id),
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
      CHECK (
        (role = 'CUSTOMER' AND partner_id IS NOT NULL)
        OR (role = 'PARTNER' AND partner_id IS NULL)
      )
    );

    CREATE INDEX IF NOT EXISTS users_partner_id_idx ON users(partner_id);

    CREATE TABLE IF NOT EXISTS partner_accounts (
      user_id UUID PRIMARY KEY REFERENCES users(id),
      partner_id UUID NOT NULL UNIQUE REFERENCES partners(id)
    );

    CREATE TABLE IF NOT EXISTS deposit_transactions (
      id UUID PRIMARY KEY,
      partner_id UUID NOT NULL REFERENCES partners(id),
      customer_id UUID NOT NULL REFERENCES users(id),
      recorded_by UUID NOT NULL REFERENCES users(id),
      weight_kg NUMERIC(12, 3) NOT NULL CHECK (weight_kg > 0),
      created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
    );

    CREATE INDEX IF NOT EXISTS deposits_customer_created_idx
      ON deposit_transactions(customer_id, created_at DESC);
    CREATE INDEX IF NOT EXISTS deposits_partner_created_idx
      ON deposit_transactions(partner_id, created_at DESC);
  `);

  for (const partner of PARTNERS) {
    await pool.query(
      `INSERT INTO partners (id, name)
       VALUES ($1, $2)
       ON CONFLICT (id) DO NOTHING`,
      [partner.id, partner.name],
    );
  }
}
