const crypto = require('node:crypto');
const bcrypt = require('bcryptjs');

class PostgresRepository {
  constructor(pool) {
    this.pool = pool;
  }

  async login(phone, password) {
    const { rows } = await this.pool.query(
      `SELECT id, user_id, full_name, username, phone, email, role, avatar_url,
              password_hash
         FROM users
        WHERE phone = $1 AND deleted_at IS NULL`,
      [phone],
    );
    const user = rows[0];
    if (!user || !(await bcrypt.compare(password, user.password_hash))) {
      return null;
    }
    return this.publicUser(user);
  }

  async createUser({ full_name, phone, email, password }) {
    const passwordHash = await bcrypt.hash(password, 12);
    const { rows } = await this.pool.query(
      `INSERT INTO users (user_id, full_name, phone, email, role, password_hash)
       VALUES ($1, $2, $3, $4, 'customer', $5)
       RETURNING id, user_id, full_name, username, phone, email, role, avatar_url`,
      [`usr_${crypto.randomUUID()}`, full_name, phone, email || null, passwordHash],
    );
    return rows[0];
  }

  async getUserByUserId(userId) {
    const { rows } = await this.pool.query(
      `SELECT id, user_id, full_name, username, phone, email, role, avatar_url
         FROM users
        WHERE user_id = $1 AND deleted_at IS NULL`,
      [userId],
    );
    return rows[0] || null;
  }

  async getDevices(customerId) {
    const { rows } = await this.pool.query(
      `SELECT id, device_id, pc_id, public_code, device_label, platform, status,
              customer_id, customer_phone, created_at
         FROM devices
        WHERE customer_id = $1 AND status <> 'deleted'
        ORDER BY created_at DESC`,
      [customerId],
    );
    return rows;
  }

  async getLoans(customerId) {
    const { rows } = await this.pool.query(
      `SELECT id, loan_id, customer_id, device_id, principal_amount,
              deposit_amount, installment_amount, balance_amount, status, created_at
         FROM loans
        WHERE customer_id = $1
        ORDER BY created_at DESC`,
      [customerId],
    );
    return rows;
  }

  async getPayments(customerId) {
    const { rows } = await this.pool.query(
      `SELECT id, payment_id, loan_id, customer_id, amount, reference, currency,
              status, created_at
         FROM payments
        WHERE customer_id = $1
        ORDER BY created_at DESC`,
      [customerId],
    );
    return rows;
  }

  async getLoanForCustomer(loanId, customerId) {
    const { rows } = await this.pool.query(
      `SELECT id, loan_id, customer_id, balance_amount, status
         FROM loans
        WHERE id = $1 AND customer_id = $2`,
      [loanId, customerId],
    );
    return rows[0] || null;
  }

  async createPayment(payment) {
    const { rows } = await this.pool.query(
      `INSERT INTO payments
         (payment_id, loan_id, customer_id, amount, reference, currency,
          order_tracking_id, redirect_url, status)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8, 'pending')
       RETURNING *`,
      [
        `pay_${crypto.randomUUID()}`,
        payment.loan_id,
        payment.customer_id,
        payment.amount,
        payment.reference,
        payment.currency,
        payment.order_tracking_id,
        payment.redirect_url,
      ],
    );
    return rows[0];
  }

  async getPaymentByTrackingId(trackingId) {
    const { rows } = await this.pool.query(
      `SELECT * FROM payments WHERE order_tracking_id = $1`,
      [trackingId],
    );
    return rows[0] || null;
  }

  async getPaymentByReference(reference, customerId) {
    const { rows } = await this.pool.query(
      `SELECT * FROM payments WHERE reference = $1 AND customer_id = $2`,
      [reference, customerId],
    );
    return rows[0] || null;
  }

  async updatePaymentStatus(payment, result) {
    if (result.merchantReference && result.merchantReference !== payment.reference) {
      throw new Error('Pesapal payment reference does not match.');
    }
    if (result.amount != null && Number(result.amount) !== Number(payment.amount)) {
      throw new Error('Pesapal payment amount does not match.');
    }
    if (
      result.currency &&
      payment.currency &&
      result.currency.toUpperCase() !== payment.currency.toUpperCase()
    ) {
      throw new Error('Pesapal payment currency does not match.');
    }

    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const { rows } = await client.query(
        `SELECT * FROM payments WHERE id = $1 FOR UPDATE`,
        [payment.id],
      );
      const current = rows[0];
      if (!current) throw new Error('Payment not found.');

      if (result.status === 'completed' && !current.balance_applied) {
        await client.query(
          `UPDATE loans
              SET balance_amount = GREATEST(0, balance_amount - $1),
                  status = CASE WHEN GREATEST(0, balance_amount - $1) = 0
                                THEN 'paid' ELSE status END,
                  updated_at = NOW()
            WHERE id = $2`,
          [current.amount, current.loan_id],
        );
        current.balance_applied = true;
      } else if (result.status === 'reversed' && current.balance_applied) {
        await client.query(
          `UPDATE loans
              SET balance_amount = balance_amount + $1,
                  status = 'active',
                  updated_at = NOW()
            WHERE id = $2`,
          [current.amount, current.loan_id],
        );
        current.balance_applied = false;
      }

      const { rows: updated } = await client.query(
        `UPDATE payments
            SET status = $1, provider_status = $2, confirmation_code = $3,
                balance_applied = $4, updated_at = NOW()
          WHERE id = $5
          RETURNING *`,
        [
          result.status,
          result.description || null,
          result.confirmationCode || null,
          current.balance_applied,
          current.id,
        ],
      );
      await client.query('COMMIT');
      return updated[0];
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  async getAdminSummary() {
    const { rows } = await this.pool.query(
      `SELECT
         (SELECT COUNT(*) FROM users WHERE deleted_at IS NULL)::INT AS users,
         (SELECT COUNT(*) FROM users
           WHERE deleted_at IS NULL AND role = 'customer')::INT AS customers,
         (SELECT COUNT(*) FROM devices WHERE status <> 'deleted')::INT AS devices,
         (SELECT COUNT(*) FROM loans)::INT AS loans,
         (SELECT COUNT(*) FROM loans WHERE status = 'active')::INT AS active_loans,
         (SELECT COUNT(*) FROM payments)::INT AS payments,
         COALESCE((SELECT SUM(balance_amount) FROM loans), 0) AS outstanding,
         COALESCE((SELECT SUM(amount) FROM payments
                    WHERE status IN ('confirmed', 'completed')), 0)
           AS confirmed_payments`,
    );
    return rows[0];
  }

  async getAdminUsers(limit, offset) {
    const [usersResult, countResult] = await Promise.all([
      this.pool.query(
        `SELECT u.id, u.user_id, u.full_name, u.username, u.phone, u.email,
                u.role, u.avatar_url, u.created_at,
                i.identity_type, i.identity_number_masked
           FROM users u
           LEFT JOIN identity_documents i ON i.user_id = u.id
          WHERE u.deleted_at IS NULL
          ORDER BY u.created_at DESC
          LIMIT $1 OFFSET $2`,
        [limit, offset],
      ),
      this.pool.query(`SELECT COUNT(*)::INT AS total FROM users WHERE deleted_at IS NULL`),
    ]);
    return { users: usersResult.rows, total: countResult.rows[0].total };
  }

  async getAdminDevices() {
    const { rows } = await this.pool.query(
      `SELECT d.id, d.device_id, d.pc_id, d.public_code, d.device_label,
              d.platform, d.status, d.customer_id, d.customer_phone,
              u.full_name, u.phone, d.created_at
         FROM devices d
         LEFT JOIN users u ON u.id = d.customer_id
        WHERE d.status <> 'deleted'
        ORDER BY d.created_at DESC`,
    );
    return rows;
  }

  async getAdminPayments() {
    const { rows } = await this.pool.query(
      `SELECT p.id, p.payment_id, p.loan_id, p.customer_id, p.amount,
              p.reference, p.currency, p.status, p.provider_status,
              p.confirmation_code, p.created_at, u.phone, u.full_name
         FROM payments p
         LEFT JOIN users u ON u.id = p.customer_id
        ORDER BY p.created_at DESC`,
    );
    return rows;
  }

  async getIdentity(userId, reveal) {
    const { rows } = await this.pool.query(
      `SELECT i.identity_type, i.identity_number, i.identity_number_masked
         FROM identity_documents i
         JOIN users u ON u.id = i.user_id
        WHERE (u.id::TEXT = $1 OR u.user_id = $1)
          AND u.deleted_at IS NULL`,
      [String(userId)],
    );
    if (!rows[0]) return null;
    if (!reveal) {
      rows[0].identity_number = rows[0].identity_number_masked;
    }
    return rows[0];
  }

  async setUserRole(userId, role) {
    const { rows } = await this.pool.query(
      `UPDATE users
          SET role = $1, updated_at = NOW()
        WHERE (id::TEXT = $2 OR user_id = $2) AND deleted_at IS NULL
        RETURNING id, user_id, full_name, username, phone, email, role, avatar_url`,
      [role, String(userId)],
    );
    return rows[0] || null;
  }

  async deleteUser(userId) {
    const { rowCount } = await this.pool.query(
      `UPDATE users
          SET deleted_at = NOW(), updated_at = NOW()
        WHERE (id::TEXT = $1 OR user_id = $1) AND deleted_at IS NULL`,
      [String(userId)],
    );
    return rowCount > 0;
  }

  async createDeviceAndLoan(input) {
    const principal = Number(input.principal_amount);
    const deposit = Number(input.deposit_amount);
    const installment = Number(input.installment_amount);
    if (
      !input.device_label ||
      !input.platform ||
      !Number.isFinite(principal) ||
      !Number.isFinite(deposit) ||
      !Number.isFinite(installment) ||
      principal <= 0 ||
      deposit < 0 ||
      deposit > principal ||
      installment <= 0
    ) {
      throw new Error('Valid device and loan details are required.');
    }

    const client = await this.pool.connect();
    try {
      await client.query('BEGIN');
      const { rows: customers } = await client.query(
        `SELECT id, user_id, full_name, phone, email, role
           FROM users WHERE phone = $1 AND deleted_at IS NULL FOR UPDATE`,
        [input.phone],
      );
      const customer = customers[0];
      if (!customer) {
        await client.query('ROLLBACK');
        return null;
      }

      const deviceId = `dev_${crypto.randomUUID()}`;
      const { rows: devices } = await client.query(
        `INSERT INTO devices
           (device_id, public_code, device_label, platform, customer_id, customer_phone)
         VALUES ($1, $2, $3, $4, $5, $6)
         RETURNING id, device_id, pc_id, public_code, device_label, platform,
                   status, customer_id, customer_phone`,
        [
          deviceId,
          `PC-${crypto.randomUUID().slice(0, 8).toUpperCase()}`,
          input.device_label,
          input.platform,
          customer.id,
          customer.phone,
        ],
      );
      const device = devices[0];
      const { rows: loans } = await client.query(
        `INSERT INTO loans
           (loan_id, customer_id, device_id, principal_amount, deposit_amount,
            installment_amount, balance_amount, status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, 'active')
         RETURNING id, loan_id, customer_id, device_id, principal_amount,
                   deposit_amount, installment_amount, balance_amount, status`,
        [
          `loan_${crypto.randomUUID()}`,
          customer.id,
          device.id,
          principal,
          deposit,
          installment,
          principal - deposit,
        ],
      );
      const loan = loans[0];

      if (input.identity_number) {
        const identityNumber = input.identity_number.trim();
        const masked = `${'*'.repeat(Math.max(identityNumber.length - 4, 0))}${identityNumber.slice(-4)}`;
        await client.query(
          `INSERT INTO identity_documents
             (user_id, identity_type, identity_number, identity_number_masked)
           VALUES ($1, $2, $3, $4)
           ON CONFLICT (user_id) DO UPDATE
             SET identity_type = EXCLUDED.identity_type,
                 identity_number = EXCLUDED.identity_number,
                 identity_number_masked = EXCLUDED.identity_number_masked,
                 updated_at = NOW()`,
          [customer.id, input.identity_type, identityNumber, masked],
        );
      }
      await client.query('COMMIT');
      return { device, loan, customer: this.publicUser(customer) };
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }

  async deleteDevice(deviceId) {
    const { rowCount } = await this.pool.query(
      `UPDATE devices
          SET status = 'deleted', updated_at = NOW()
        WHERE (id::TEXT = $1 OR device_id = $1) AND status <> 'deleted'`,
      [String(deviceId)],
    );
    return rowCount > 0;
  }

  async enrollDevice(deviceId, publicKey) {
    const { rows } = await this.pool.query(
      `UPDATE devices
          SET public_key = COALESCE($2, public_key), updated_at = NOW()
        WHERE device_id = $1 AND status <> 'deleted'
        RETURNING device_id, public_key`,
      [deviceId, publicKey || null],
    );
    return rows[0] || null;
  }

  async getDeviceState(deviceId) {
    const { rows } = await this.pool.query(
      `SELECT id, device_id, pc_id, public_code, device_label, platform, status,
              customer_id, customer_phone, public_key
         FROM devices
        WHERE device_id = $1 AND status <> 'deleted'`,
      [deviceId],
    );
    return rows[0] || null;
  }

  async createAgentPayment(deviceId, amount) {
    const { rows } = await this.pool.query(
      `INSERT INTO agent_payments (id, device_id, amount)
       VALUES ($1, $2, $3)
       RETURNING id, device_id, amount, status`,
      [crypto.randomUUID(), deviceId, amount],
    );
    return rows[0];
  }

  async getAgentPayment(paymentId) {
    const { rows } = await this.pool.query(
      `SELECT id, device_id, amount, status
         FROM agent_payments WHERE id = $1`,
      [paymentId],
    );
    return rows[0] || null;
  }

  publicUser(user) {
    const { password_hash, deleted_at, ...publicFields } = user;
    return publicFields;
  }
}

module.exports = { PostgresRepository };
