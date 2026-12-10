import { randomUUID } from 'node:crypto';

export class DepositError extends Error {
  constructor(status, code, message) {
    super(message);
    this.status = status;
    this.code = code;
  }
}

export function createTransactionService(pool) {
  async function findMember(customerId, partnerId) {
    const result = await pool.query(
      `SELECT users.id, users.username,
              COALESCE(SUM(deposit_transactions.weight_kg), 0) AS total_weight_kg
       FROM users
       LEFT JOIN deposit_transactions
         ON deposit_transactions.customer_id = users.id
       WHERE users.id = $1
         AND users.role = 'CUSTOMER'
         AND users.partner_id = $2
       GROUP BY users.id, users.username`,
      [customerId, partnerId],
    );
    const member = result.rows[0];
    if (!member) {
      throw new DepositError(
        404,
        'CUSTOMER_NOT_FOUND',
        'Nasabah tidak ditemukan di mitra ini.',
      );
    }
    return {
      id: member.id,
      username: member.username,
      totalWeightKg: Number(member.total_weight_kg),
    };
  }

  function requirePartner(user) {
    if (user.role !== 'PARTNER' || !user.partnerId) {
      throw new DepositError(
        403,
        'PARTNER_REQUIRED',
        'Akun mitra belum terhubung ke bank sampah.',
      );
    }
    return user.partnerId;
  }

  return {
    async getMemberForPartner(user, customerId) {
      return findMember(customerId, requirePartner(user));
    },

    async recordDeposit(user, { customerId, weightKg }) {
      const partnerId = requirePartner(user);
      await findMember(customerId, partnerId);

      const result = await pool.query(
        `INSERT INTO deposit_transactions
           (id, partner_id, customer_id, recorded_by, weight_kg)
         VALUES ($1, $2, $3, $4, $5)
         RETURNING id, customer_id, weight_kg, created_at`,
        [randomUUID(), partnerId, customerId, user.id, weightKg],
      );
      const deposit = result.rows[0];
      const customer = await pool.query(
        'SELECT username FROM users WHERE id = $1',
        [deposit.customer_id],
      );

      return {
        id: deposit.id,
        customerId: deposit.customer_id,
        customerName: customer.rows[0].username,
        weightKg: Number(deposit.weight_kg),
        createdAt: deposit.created_at,
      };
    },

    async listDeposits(user) {
      let whereClause;
      let values;
      if (user.role === 'CUSTOMER') {
        whereClause = 'deposit_transactions.customer_id = $1';
        values = [user.id];
      } else {
        const partnerId = requirePartner(user);
        whereClause = 'deposit_transactions.partner_id = $1';
        values = [partnerId];
      }

      const result = await pool.query(
        `SELECT deposit_transactions.id, deposit_transactions.customer_id,
                users.username AS customer_name, deposit_transactions.weight_kg,
                deposit_transactions.created_at, partners.name AS partner_name
         FROM deposit_transactions
         JOIN users ON users.id = deposit_transactions.customer_id
         JOIN partners ON partners.id = deposit_transactions.partner_id
         WHERE ${whereClause}
         ORDER BY deposit_transactions.created_at DESC`,
        values,
      );
      return result.rows.map((deposit) => ({
        id: deposit.id,
        customerId: deposit.customer_id,
        customerName: deposit.customer_name,
        weightKg: Number(deposit.weight_kg),
        createdAt: deposit.created_at,
        partnerName: deposit.partner_name,
      }));
    },
  };
}
