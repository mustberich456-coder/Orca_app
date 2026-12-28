const http = require('node:http');
const crypto = require('node:crypto');
const { createPesapalService } = require('./services/pesapal_service');
const { MemoryRepository } = require('./services/memory_repository');

const store = {
  users: [
    { id: 2, user_id: 'usr_customer', full_name: 'Demo Customer', phone: '+255700000002', email: 'customer@orca.local', role: 'customer', password: 'customer123' },
  ],
  devices: [], loans: [], payments: [], identity_documents: [], agent_payments: [],
  next: { user: 3, device: 1, loan: 1, payment: 1 },
};

const tokenFor = (user, secret) => {
  const now = Math.floor(Date.now() / 1000);
  const payload = Buffer.from(JSON.stringify({
    sub: user.user_id,
    iat: now,
    exp: now + 12 * 60 * 60,
  })).toString('base64url');
  return `${payload}.${crypto.createHmac('sha256', secret).update(payload).digest('base64url')}`;
};

async function authenticate(req, repository, secret, roles = []) {
  const token = (req.headers.authorization || '').replace(/^Bearer\s+/, '');
  const [payload, signature] = token.split('.');
  if (!payload || !signature) {
    return { error: 'Authentication required', status: 401 };
  }
  const expected = crypto.createHmac('sha256', secret).update(payload).digest();
  const supplied = Buffer.from(signature, 'base64url');
  if (expected.length !== supplied.length || !crypto.timingSafeEqual(expected, supplied)) {
    return { error: 'Authentication required', status: 401 };
  }
  try {
    const data = JSON.parse(Buffer.from(payload, 'base64url').toString());
    if (!Number.isInteger(data.exp) || data.exp <= Math.floor(Date.now() / 1000)) {
      return { error: 'Session expired', status: 401 };
    }
    const user = await repository.getUserByUserId(data.sub);
    if (!user || (roles.length && !roles.includes(user.role))) return { error: 'Forbidden', status: 403 };
    return { user };
  } catch (error) {
    if (error instanceof SyntaxError) {
      return { error: 'Invalid token', status: 401 };
    }
    throw error;
  }
}

function send(res, status, body) {
  res.statusCode = status;
  res.setHeader('Content-Type', 'application/json');
  res.end(JSON.stringify(body));
}

function bodyOf(req) {
  return new Promise((resolve, reject) => {
    let raw = '';
    req.on('data', (chunk) => { raw += chunk; });
    req.on('end', () => {
      try { resolve(raw ? JSON.parse(raw) : {}); } catch (_) { reject(new Error('Invalid JSON body')); }
    });
    req.on('error', reject);
  });
}

function createApp({
  pesapalService = createPesapalService(),
  repository = new MemoryRepository(store),
  jwtSecret = process.env.JWT_SECRET || 'orca-development-secret',
} = {}) {
  return http.createServer((req, res) => {
    handleRequest(req, res, { pesapalService, repository, jwtSecret }).catch((error) => {
      console.error('Request failed:', error.message);
      if (!res.writableEnded) send(res, 500, { error: 'Internal server error' });
    });
  });
}

async function handleRequest(req, res, { pesapalService, repository, jwtSecret }) {
    res.setHeader('Access-Control-Allow-Origin', '*');
    res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');
    res.setHeader('Access-Control-Allow-Methods', 'GET, POST, PATCH, DELETE, OPTIONS');
    if (req.method === 'OPTIONS') return send(res, 204, {});
    const url = new URL(req.url, 'http://localhost');
    const path = url.pathname;
    const parts = path.split('/').filter(Boolean);
    let body = {};
    try { if (['POST', 'PATCH', 'PUT'].includes(req.method)) body = await bodyOf(req); } catch (error) { return send(res, 400, { error: error.message }); }

    if (req.method === 'GET' && path === '/health') return send(res, 200, { status: 'ok' });
    if (req.method === 'POST' && path === '/api/auth/register') {
      const { full_name, phone, email, password } = body;
      if (!full_name || !phone || !password) return send(res, 400, { error: 'full_name, phone and password are required' });
      try {
        const user = await repository.createUser({ full_name, phone, email, password });
        return send(res, 201, { user });
      } catch (error) {
        if (error.code === '23505') return send(res, 409, { error: 'Phone already registered' });
        throw error;
      }
    }
    if (req.method === 'POST' && path === '/api/auth/login') {
      if (!body.phone || !body.password) return send(res, 400, { error: 'phone and password are required' });
      const user = await repository.login(body.phone, body.password);
      if (!user) return send(res, 401, { error: 'Invalid phone or password' });
      return send(res, 200, { token: tokenFor(user, jwtSecret), user });
    }

    if (req.method === 'GET' && path === '/api/payments/pesapal/ipn') {
      const trackingId = url.searchParams.get('OrderTrackingId');
      const payment = trackingId ? await repository.getPaymentByTrackingId(trackingId) : null;
      if (!trackingId || !payment) return send(res, 404, { error: 'Payment not found' });
      try {
        await repository.updatePaymentStatus(
          payment,
          await pesapalService.getOrderStatus(trackingId),
        );
        return send(res, 200, {
          orderNotificationType: url.searchParams.get('OrderNotificationType'),
          orderTrackingId: trackingId,
          orderMerchantReference: url.searchParams.get('OrderMerchantReference'),
          status: 200,
        });
      } catch (error) {
        console.error('Pesapal IPN verification failed:', error.message);
        return send(res, 502, { error: 'Unable to verify Pesapal notification' });
      }
    }

    if (req.method === 'GET' && path === '/api/payments/pesapal/callback') {
      res.statusCode = 200;
      res.setHeader('Content-Type', 'text/html; charset=utf-8');
      return res.end('<!doctype html><title>ORCA payment</title><p>Payment status is being verified. Return to ORCA and refresh the payment status.</p>');
    }

    const session = await authenticate(req, repository, jwtSecret);
    if (path === '/api/devices' && req.method === 'GET') {
      if (session.error) return send(res, session.status, { error: session.error });
      return send(res, 200, await repository.getDevices(session.user.id));
    }
    if (path === '/api/loans' && req.method === 'GET') {
      if (session.error) return send(res, session.status, { error: session.error });
      return send(res, 200, await repository.getLoans(session.user.id));
    }
    if (path === '/api/payments/history' && req.method === 'GET') {
      if (session.error) return send(res, session.status, { error: session.error });
      return send(res, 200, await repository.getPayments(session.user.id));
    }
    if (path === '/api/payments/request' && req.method === 'POST') {
      if (session.error) return send(res, session.status, { error: session.error });
      const loan = await repository.getLoanForCustomer(Number(body.loan_id), session.user.id);
      const amount = Number(body.amount);
      if (!loan || !Number.isFinite(amount) || amount <= 0 || amount > Number(loan.balance_amount)) {
        return send(res, 400, { error: 'Valid loan_id and an amount within the outstanding balance are required' });
      }
      const reference = `ORCA-${crypto.randomUUID()}`;
      let order;
      try {
        order = await pesapalService.createOrder({
          reference,
          amount,
          description: `ORCA loan payment ${loan.id}`,
          customer: session.user,
        });
      } catch (error) {
        console.error('Pesapal order creation failed:', error.message);
        return send(res, 502, { error: `Unable to start Pesapal payment: ${error.message}` });
      }
      const payment = await repository.createPayment({
        loan_id: loan.id,
        customer_id: session.user.id,
        amount,
        reference,
        currency: order.currency || process.env.PESAPAL_CURRENCY || 'TZS',
        order_tracking_id: order.trackingId,
        redirect_url: order.redirectUrl,
      });
      return send(res, 201, {
        reference: payment.reference,
        status: payment.status,
        redirect_url: payment.redirect_url,
      });
    }
    if (req.method === 'GET' && parts[0] === 'api' && parts[1] === 'payments' && parts[3] === 'status') {
      if (session.error) return send(res, session.status, { error: session.error });
      const reference = decodeURIComponent(parts[2] || '');
      const payment = await repository.getPaymentByReference(reference, session.user.id);
      if (!payment) return send(res, 404, { error: 'Payment not found' });
      try {
        const updatedPayment = await repository.updatePaymentStatus(
          payment,
          await pesapalService.getOrderStatus(payment.order_tracking_id),
        );
        return send(res, 200, {
          reference: updatedPayment.reference,
          status: updatedPayment.status,
          provider_status: updatedPayment.provider_status,
          confirmation_code: updatedPayment.confirmation_code,
        });
      } catch (error) {
        console.error('Pesapal status check failed:', error.message);
        return send(res, 502, { error: `Unable to check Pesapal payment: ${error.message}` });
      }
    }

    if (path === '/agent/v1/enroll' && req.method === 'POST') {
      if (!body.device_id) return send(res, 400, { error: 'device_id is required' });
      const device = await repository.enrollDevice(body.device_id, body.public_key);
      if (!device) return send(res, 404, { error: 'Device not found' });
      return send(res, 200, { enrolled: true, device_id: device.device_id });
    }
    if (path === '/agent/v1/state' && req.method === 'GET') {
      const device = await repository.getDeviceState(url.searchParams.get('device_id'));
      return send(res, 200, { device: device || null, status: device?.status || 'unknown' });
    }
    if (path === '/agent/v1/payments' && req.method === 'POST') {
      if (!body.device_id || !Number.isFinite(Number(body.amount)) || Number(body.amount) < 0) {
        return send(res, 400, { error: 'device_id and a valid non-negative amount are required' });
      }
      const payment = await repository.createAgentPayment(body.device_id, Number(body.amount));
      return send(res, 201, payment);
    }
    if (parts[0] === 'agent' && parts[1] === 'v1' && parts[2] === 'payments' && parts[3] && req.method === 'GET') {
      const payment = await repository.getAgentPayment(parts[3]);
      return payment ? send(res, 200, payment) : send(res, 404, { error: 'Payment not found' });
    }

    if (path.startsWith('/api/admin/')) {
      const admin = await authenticate(req, repository, jwtSecret, ['admin', 'super_admin']);
      if (admin.error) return send(res, admin.status, { error: admin.error });
      if (path === '/api/admin/summary' && req.method === 'GET') {
        return send(res, 200, await repository.getAdminSummary());
      }
      if (path === '/api/admin/users' && req.method === 'GET') {
        const rawLimit = Number(url.searchParams.get('limit') || 10);
        const rawOffset = Number(url.searchParams.get('offset') || 0);
        const limit = Math.min(Math.max(Number.isFinite(rawLimit) ? rawLimit : 10, 1), 100);
        const offset = Math.max(Number.isFinite(rawOffset) ? rawOffset : 0, 0);
        return send(res, 200, await repository.getAdminUsers(limit, offset));
      }
      if (path === '/api/admin/devices' && req.method === 'GET') {
        return send(res, 200, { devices: await repository.getAdminDevices() });
      }
      if (path === '/api/admin/payments' && req.method === 'GET') {
        return send(res, 200, { payments: await repository.getAdminPayments() });
      }
      if (parts[2] === 'users' && parts[3] && parts[4] === 'identity' && req.method === 'GET') {
        const identity = await repository.getIdentity(parts[3], url.searchParams.get('reveal') === 'true');
        return send(res, 200, identity);
      }
      if (parts[2] === 'users' && parts[3] && req.method === 'PATCH') {
        if (!['admin', 'customer'].includes(body.role)) return send(res, 400, { error: 'Invalid role' });
        if (String(admin.user.id) === parts[3] || admin.user.user_id === parts[3]) {
          return send(res, 400, { error: 'You cannot change your own role' });
        }
        const user = await repository.setUserRole(parts[3], body.role);
        return user
          ? send(res, 200, { user })
          : send(res, 404, { error: 'User not found' });
      }
      if (parts[2] === 'users' && parts[3] && req.method === 'DELETE') {
        if (String(admin.user.id) === parts[3] || admin.user.user_id === parts[3]) {
          return send(res, 400, { error: 'You cannot delete your own account' });
        }
        return await repository.deleteUser(parts[3])
          ? send(res, 200, { deleted: true })
          : send(res, 404, { error: 'User not found' });
      }
      if (path === '/api/admin/devices' && req.method === 'POST') {
        if (!body.phone) return send(res, 400, { error: 'Customer phone is required' });
        const result = await repository.createDeviceAndLoan(body);
        return result
          ? send(res, 201, result)
          : send(res, 404, { error: 'Customer not found' });
      }
      if (parts[2] === 'devices' && parts[3] && req.method === 'DELETE') {
        return await repository.deleteDevice(parts[3])
          ? send(res, 200, { deleted: true })
          : send(res, 404, { error: 'Device not found' });
      }
    }
    return send(res, 404, { error: 'Not found' });
}

module.exports = { createApp, store };
