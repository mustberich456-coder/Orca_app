const crypto = require('node:crypto');

class MemoryRepository {
  constructor(store) {
    this.store = store;
  }

  async login(phone, password) {
    const user = this.store.users.find(
      (item) => item.phone === phone && item.password === password,
    );
    return user ? this.publicUser(user) : null;
  }

  async createUser({ full_name, phone, email, password }) {
    const user = {
      id: this.store.next.user++,
      user_id: `usr_${crypto.randomUUID()}`,
      full_name,
      phone,
      email: email || null,
      role: 'customer',
      password,
    };
    this.store.users.push(user);
    return this.publicUser(user);
  }

  async getUserByUserId(userId) {
    const user = this.store.users.find((item) => item.user_id === userId);
    return user || null;
  }

  async getDevices(customerId) {
    return this.store.devices.filter((item) => item.customer_id === customerId);
  }

  async getLoans(customerId) {
    return this.store.loans.filter((item) => item.customer_id === customerId);
  }

  async getPayments(customerId) {
    return this.store.payments.filter((item) => item.customer_id === customerId);
  }

  async getLoanForCustomer(loanId, customerId) {
    return this.store.loans.find(
      (item) => item.id === loanId && item.customer_id === customerId,
    ) || null;
  }

  async createPayment(payment) {
    const saved = {
      id: this.store.next.payment++,
      payment_id: `pay_${crypto.randomUUID()}`,
      ...payment,
      balance_applied: false,
      created_at: new Date().toISOString(),
    };
    this.store.payments.push(saved);
    return saved;
  }

  async getPaymentByTrackingId(trackingId) {
    return this.store.payments.find(
      (item) => item.order_tracking_id === trackingId,
    ) || null;
  }

  async getPaymentByReference(reference, customerId) {
    return this.store.payments.find(
      (item) => item.reference === reference && item.customer_id === customerId,
    ) || null;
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

    const loan = this.store.loans.find((item) => item.id === payment.loan_id);
    if (result.status === 'completed' && !payment.balance_applied && loan) {
      loan.balance_amount = Math.max(
        0,
        Number(loan.balance_amount) - Number(payment.amount),
      );
      if (loan.balance_amount === 0) loan.status = 'paid';
      payment.balance_applied = true;
    } else if (result.status === 'reversed' && payment.balance_applied && loan) {
      loan.balance_amount =
        Number(loan.balance_amount) + Number(payment.amount);
      loan.status = 'active';
      payment.balance_applied = false;
    }
    payment.status = result.status;
    payment.provider_status = result.description;
    payment.confirmation_code = result.confirmationCode;
    payment.updated_at = new Date().toISOString();
    return payment;
  }

  async getAdminSummary() {
    const loans = this.store.loans;
    return {
      users: this.store.users.length,
      customers: this.store.users.filter((user) => user.role === 'customer').length,
      devices: this.store.devices.length,
      loans: loans.length,
      active_loans: loans.filter((loan) => loan.status === 'active').length,
      payments: this.store.payments.length,
      outstanding: loans.reduce(
        (total, loan) => total + Number(loan.balance_amount || 0),
        0,
      ),
      confirmed_payments: this.store.payments
        .filter((payment) => ['confirmed', 'completed'].includes(payment.status))
        .reduce((total, payment) => total + Number(payment.amount || 0), 0),
    };
  }

  async getAdminUsers(limit, offset) {
    return {
      users: this.store.users.slice(offset, offset + limit).map((user) => {
        const identity = this.store.identity_documents.find(
          (document) => String(document.user_id) === String(user.id),
        );
        return {
          ...this.publicUser(user),
          identity_type: identity?.identity_type || null,
          identity_number_masked: identity?.identity_number_masked || null,
        };
      }),
      total: this.store.users.length,
    };
  }

  async getAdminDevices() {
    return this.store.devices;
  }

  async getAdminPayments() {
    return this.store.payments.map((payment) => {
      const customer = this.store.users.find((user) => user.id === payment.customer_id);
      return { ...payment, phone: customer?.phone, full_name: customer?.full_name };
    });
  }

  async getIdentity(userId, reveal) {
    const user = this.findUser(userId);
    if (!user) return null;
    const document = this.store.identity_documents.find(
      (item) => String(item.user_id) === String(user.id),
    );
    if (!document) return null;
    return reveal
      ? document
      : { ...document, identity_number: document.identity_number_masked };
  }

  async setUserRole(userId, role) {
    const user = this.findUser(userId);
    if (!user) return null;
    user.role = role;
    return this.publicUser(user);
  }

  async deleteUser(userId) {
    const index = this.store.users.findIndex(
      (item) => String(item.id) === String(userId) || item.user_id === userId,
    );
    if (index < 0) return false;
    this.store.users.splice(index, 1);
    return true;
  }

  async createDeviceAndLoan(input) {
    const customer = this.store.users.find((user) => user.phone === input.phone);
    if (!customer) return null;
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

    const device = {
      id: this.store.next.device++,
      device_id: `dev_${crypto.randomUUID()}`,
      public_code: `PC-${Date.now()}`,
      device_label: input.device_label,
      platform: input.platform,
      status: 'active',
      customer_id: customer.id,
      customer_phone: customer.phone,
    };
    const loan = {
      id: this.store.next.loan++,
      loan_id: `loan_${crypto.randomUUID()}`,
      customer_id: customer.id,
      device_id: device.id,
      principal_amount: principal,
      deposit_amount: deposit,
      installment_amount: installment,
      balance_amount: principal - deposit,
      status: 'active',
    };
    this.store.devices.push(device);
    this.store.loans.push(loan);
    if (input.identity_number) {
      const identityNumber = input.identity_number.trim();
      this.store.identity_documents.push({
        user_id: customer.id,
        identity_type: input.identity_type,
        identity_number: identityNumber,
        identity_number_masked: `${'*'.repeat(Math.max(identityNumber.length - 4, 0))}${identityNumber.slice(-4)}`,
      });
    }
    return { device, loan, customer: this.publicUser(customer) };
  }

  async deleteDevice(deviceId) {
    const index = this.store.devices.findIndex(
      (item) =>
        String(item.id) === String(deviceId) || item.device_id === deviceId,
    );
    if (index < 0) return false;
    this.store.devices.splice(index, 1);
    return true;
  }

  async enrollDevice(deviceId, publicKey) {
    const device = this.store.devices.find((item) => item.device_id === deviceId);
    if (!device) return null;
    device.public_key = publicKey || device.public_key || null;
    return device;
  }

  async getDeviceState(deviceId) {
    return this.store.devices.find((item) => item.device_id === deviceId) || null;
  }

  async createAgentPayment(deviceId, amount) {
    const payment = {
      id: crypto.randomUUID(),
      device_id: deviceId,
      amount,
      status: 'pending',
    };
    this.store.agent_payments.push(payment);
    return payment;
  }

  async getAgentPayment(paymentId) {
    return this.store.agent_payments.find((item) => item.id === paymentId) || null;
  }

  publicUser(user) {
    const { password, password_hash, ...publicFields } = user;
    return publicFields;
  }

  findUser(id) {
    return this.store.users.find(
      (item) => String(item.id) === String(id) || item.user_id === id,
    ) || null;
  }
}

module.exports = { MemoryRepository };
