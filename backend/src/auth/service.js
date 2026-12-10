import { randomUUID } from 'node:crypto';

import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { z } from 'zod';

const usernameSchema = z
  .string()
  .trim()
  .min(3)
  .max(32)
  .regex(/^[a-zA-Z0-9._-]+$/);

const emailSchema = z.string().trim().email().max(254);
const passwordSchema = z
  .string()
  .min(8)
  .refine((password) => Buffer.byteLength(password, 'utf8') <= 72);

export class AuthError extends Error {
  constructor(status, code, message) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

function publicUser(row) {
  return {
    id: row.id,
    username: row.username,
    email: row.email,
    role: row.role,
    partnerId: row.partner_id,
    partnerName: row.partner_name,
  };
}

export function createAuthService({ pool, jwtSecret, jwtExpiresIn }) {
  function createAccessToken(user) {
    return jwt.sign(
      { role: user.role },
      jwtSecret,
      { subject: user.id, expiresIn: jwtExpiresIn },
    );
  }

  async function getUserById(id) {
    const result = await pool.query(
      `SELECT users.id, users.username, users.email, users.role,
              COALESCE(users.partner_id, partner_accounts.partner_id) AS partner_id,
              COALESCE(customer_partners.name, account_partners.name) AS partner_name
       FROM users
       LEFT JOIN partners AS customer_partners
         ON customer_partners.id = users.partner_id
       LEFT JOIN partner_accounts ON partner_accounts.user_id = users.id
       LEFT JOIN partners AS account_partners
         ON account_partners.id = partner_accounts.partner_id
       WHERE users.id = $1`,
      [id],
    );
    return result.rows[0] ? publicUser(result.rows[0]) : null;
  }

  return {
    async listPartners() {
      const result = await pool.query(
        'SELECT id, name FROM partners WHERE active = TRUE ORDER BY name',
      );
      return result.rows.map(({ id, name }) => ({ id, name }));
    },

    async register({ username, email, password, partnerId }) {
      const normalizedUsername = usernameSchema.parse(username).toLowerCase();
      const normalizedEmail = emailSchema.parse(email).toLowerCase();
      const normalizedPassword = passwordSchema.parse(password);

      const partnerResult = await pool.query(
        'SELECT id FROM partners WHERE id = $1 AND active = TRUE',
        [partnerId],
      );
      if (partnerResult.rowCount === 0) {
        throw new AuthError(400, 'INVALID_PARTNER', 'Pilih mitra yang tersedia.');
      }

      const existing = await pool.query(
        'SELECT id FROM users WHERE username = $1 OR email = $2',
        [normalizedUsername, normalizedEmail],
      );
      if (existing.rowCount > 0) {
        throw new AuthError(
          409,
          'ACCOUNT_EXISTS',
          'Username atau email sudah digunakan.',
        );
      }

      const passwordHash = await bcrypt.hash(normalizedPassword, 12);
      const userId = randomUUID();

      try {
        await pool.query(
          `INSERT INTO users (id, username, email, password_hash, role, partner_id)
           VALUES ($1, $2, $3, $4, 'CUSTOMER', $5)`,
          [userId, normalizedUsername, normalizedEmail, passwordHash, partnerId],
        );
      } catch (error) {
        if (error.code === '23505') {
          throw new AuthError(
            409,
            'ACCOUNT_EXISTS',
            'Username atau email sudah digunakan.',
          );
        }
        throw error;
      }

      const user = await getUserById(userId);
      return { user, accessToken: createAccessToken(user) };
    },

    async login({ username, password }) {
      const normalizedUsername = usernameSchema.parse(username).toLowerCase();
      const normalizedPassword = passwordSchema.parse(password);
      const result = await pool.query(
        `SELECT users.id, users.username, users.email, users.password_hash,
                users.role,
                COALESCE(users.partner_id, partner_accounts.partner_id) AS partner_id,
                COALESCE(customer_partners.name, account_partners.name) AS partner_name
         FROM users
         LEFT JOIN partners AS customer_partners
           ON customer_partners.id = users.partner_id
         LEFT JOIN partner_accounts ON partner_accounts.user_id = users.id
         LEFT JOIN partners AS account_partners
           ON account_partners.id = partner_accounts.partner_id
         WHERE users.username = $1`,
        [normalizedUsername],
      );
      const row = result.rows[0];
      if (!row || !(await bcrypt.compare(normalizedPassword, row.password_hash))) {
        throw new AuthError(
          401,
          'INVALID_CREDENTIALS',
          'Username atau password salah.',
        );
      }

      const user = publicUser(row);
      return { user, accessToken: createAccessToken(user) };
    },

    async authenticate(token) {
      try {
        const claims = jwt.verify(token, jwtSecret);
        if (typeof claims === 'string' || typeof claims.sub !== 'string') {
          throw new AuthError(
            401,
            'INVALID_TOKEN',
            'Sesi tidak valid. Silakan login kembali.',
          );
        }
        const user = await getUserById(claims.sub);
        if (!user) {
          throw new AuthError(
            401,
            'INVALID_TOKEN',
            'Sesi tidak valid. Silakan login kembali.',
          );
        }
        return user;
      } catch (error) {
        if (error instanceof AuthError) throw error;
        throw new AuthError(
          401,
          'INVALID_TOKEN',
          'Sesi tidak valid. Silakan login kembali.',
        );
      }
    },
  };
}
