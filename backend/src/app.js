const http = require('node:http');
const crypto = require('node:crypto');

const store = {
  users: [
    { id: 1, user_id: 'usr_admin', full_name: 'ORCA Admin', phone: '+255700000001', email: 'admin@orca.local', role: 'admin', password: 'admin123' },
    { id: 2, user_id: 'usr_customer', full_name: 'Demo Customer', phone: '+255700000002', email: 'customer@orca.local', role: 'customer', password: 'customer123' },
  ],
  devices: [], loans: [], payments: [], identity_documents: [], agent_payments: [],
  next: { user: 3, device: 1, loan: 1, payment: 1 },
};

const secret = () => process.env.JWT_SECRET || 'orca-development-secret';
const publicUser = ({ password, ...user }) => user;
const tokenFor = (user) => {
  const payload = Buffer.from(JSON.stringify({ sub: user.user_id, role: user.role })).toString('base64url');
  return `${payload}.${crypto.createHmac('sha256', secret()).update(payload).digest('base64url')}`;
};

function authenticate(req, roles = []) {
  const token = (req.headers.authorization || '').replace(/^Bearer\s+/, '');
  const [payload, signature] = token.split('.');
  const expected = crypto.createHmac('sha256', secret()).update(payload || '').digest('base64url');
  if (!payload || signature !== expected) return { error: 'Authentication required', status: 401 };
  try {
    const data = JSON.parse(Buffer.from(payload, 'base64url').toString());
    const user = store.users.find((item) => item.user_id === data.sub);
    if (!user || (roles.length && !roles.includes(user.role))) return { error: 'Forbidden', status: 403 };
    return { user };
  } catch (_) { return { error: 'Invalid token', status: 401 }; }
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

const userById = (id) => store.users.find((item) => String(item.id) === String(id) || item.user_id === id);
const idOf = (item, id) => String(item.id) === String(id) || item.device_id === id;

function createApp() {
  return http.createServer(async (req, res) => {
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
      if (store.users.some((item) => item.phone === phone)) return send(res, 409, { error: 'Phone already registered' });
      const user = { id: store.next.user++, user_id: `usr_${crypto.randomUUID()}`, full_name, phone, email: email || null, role: 'customer', password };
      store.users.push(user);
      return send(res, 201, { user: publicUser(user) });
    }
    if (req.method === 'POST' && path === '/api/auth/login') {
      const user = store.users.find((item) => item.phone === body.phone && item.password === body.password);
      if (!user) return send(res, 401, { error: 'Invalid phone or password' });
      return send(res, 200, { token: tokenFor(user), user: publicUser(user) });
    }

    const session = authenticate(req);
    if (path === '/api/devices' && req.method === 'GET') {
      if (session.error) return send(res, session.status, { error: session.error });
      return send(res, 200, store.devices.filter((item) => item.customer_id === session.user.id));
    }
    if (path === '/api/loans' && req.method === 'GET') {
      if (session.error) return send(res, session.status, { error: session.error });
      return send(res, 200, store.loans.filter((item) => item.customer_id === session.user.id));
    }
    if (path === '/api/payments/history' && req.method === 'GET') {
      if (session.error) return send(res, session.status, { error: session.error });
      return send(res, 200, store.payments.filter((item) => item.customer_id === session.user.id));
    }
    if (path === '/api/payments/request' && req.method === 'POST') {
      if (session.error) return send(res, session.status, { error: session.error });
      const loan = store.loans.find((item) => item.id === Number(body.loan_id) && item.customer_id === session.user.id);
      const amount = Number(body.amount);
      if (!loan || !Number.isFinite(amount) || amount <= 0) return send(res, 400, { error: 'Valid loan_id and amount are required' });
      const payment = { id: store.next.payment++, payment_id: `pay_${crypto.randomUUID()}`, loan_id: loan.id, customer_id: session.user.id, amount, reference: `ORCA-${Date.now()}`, status: 'pending' };
      store.payments.push(payment);
      return send(res, 201, { reference: payment.reference, status: payment.status });
    }

    if (path === '/agent/v1/enroll' && req.method === 'POST') {
      if (!body.device_id) return send(res, 400, { error: 'device_id is required' });
      const device = store.devices.find((item) => item.device_id === body.device_id);
      if (!device) return send(res, 404, { error: 'Device not found' });
      device.public_key = body.public_key || device.public_key || null;
      return send(res, 200, { enrolled: true, device_id: device.device_id });
    }
    if (path === '/agent/v1/state' && req.method === 'GET') {
      const device = store.devices.find((item) => item.device_id === url.searchParams.get('device_id'));
      return send(res, 200, { device: device || null, status: device?.status || 'unknown' });
    }
    if (path === '/agent/v1/payments' && req.method === 'POST') {
      const payment = { id: crypto.randomUUID(), device_id: body.device_id, amount: Number(body.amount || 0), status: 'pending' };
      store.agent_payments.push(payment);
      return send(res, 201, payment);
    }
    if (parts[0] === 'agent' && parts[1] === 'v1' && parts[2] === 'payments' && parts[3] && req.method === 'GET') {
      const payment = store.agent_payments.find((item) => item.id === parts[3]);
      return payment ? send(res, 200, payment) : send(res, 404, { error: 'Payment not found' });
    }

    if (path.startsWith('/api/admin/')) {
      const admin = authenticate(req, ['admin', 'super_admin']);
      if (admin.error) return send(res, admin.status, { error: admin.error });
      if (path === '/api/admin/summary' && req.method === 'GET') return send(res, 200, { users: store.users.length, customers: store.users.filter((u) => u.role === 'customer').length, devices: store.devices.length, active_loans: store.loans.filter((l) => l.status === 'active').length, payments: store.payments.length });
      if (path === '/api/admin/users' && req.method === 'GET') {
        const limit = Math.min(Number(url.searchParams.get('limit') || 10), 100);
        const offset = Math.max(Number(url.searchParams.get('offset') || 0), 0);
        return send(res, 200, { users: store.users.slice(offset, offset + limit).map(publicUser), total: store.users.length });
      }
      if (path === '/api/admin/devices' && req.method === 'GET') return send(res, 200, { devices: store.devices });
      if (path === '/api/admin/payments' && req.method === 'GET') return send(res, 200, { payments: store.payments });
      if (parts[2] === 'users' && parts[3] && parts[4] === 'identity' && req.method === 'GET') return send(res, 200, store.identity_documents.find((item) => String(item.user_id) === String(userById(parts[3])?.id)) || null);
      if (parts[2] === 'users' && parts[3] && req.method === 'PATCH') {
        const user = userById(parts[3]);
        if (!user) return send(res, 404, { error: 'User not found' });
        if (!['admin', 'customer'].includes(body.role)) return send(res, 400, { error: 'Invalid role' });
        user.role = body.role;
        return send(res, 200, { user: publicUser(user) });
      }
      if (parts[2] === 'users' && parts[3] && req.method === 'DELETE') {
        const index = store.users.findIndex((item) => String(item.id) === parts[3] || item.user_id === parts[3]);
        if (index < 0) return send(res, 404, { error: 'User not found' });
        store.users.splice(index, 1);
        return send(res, 200, { deleted: true });
      }
      if (path === '/api/admin/devices' && req.method === 'POST') {
        const customer = store.users.find((item) => item.phone === body.phone);
        if (!customer) return send(res, 404, { error: 'Customer not found' });
        const device = { id: store.next.device++, device_id: `dev_${crypto.randomUUID()}`, public_code: `PC-${Date.now()}`, device_label: body.device_label, platform: body.platform, status: 'active', customer_id: customer.id, customer_phone: customer.phone };
        const loan = { id: store.next.loan++, loan_id: `loan_${crypto.randomUUID()}`, customer_id: customer.id, device_id: device.id, principal_amount: Number(body.principal_amount || 0), deposit_amount: Number(body.deposit_amount || 0), installment_amount: Number(body.installment_amount || 0), balance_amount: Number(body.principal_amount || 0) - Number(body.deposit_amount || 0), status: 'active' };
        store.devices.push(device); store.loans.push(loan);
        return send(res, 201, { device, loan });
      }
      if (parts[2] === 'devices' && parts[3] && req.method === 'DELETE') {
        const index = store.devices.findIndex((item) => idOf(item, parts[3]));
        if (index < 0) return send(res, 404, { error: 'Device not found' });
        store.devices.splice(index, 1);
        return send(res, 200, { deleted: true });
      }
    }
    return send(res, 404, { error: 'Not found' });
  });
}

module.exports = { createApp, store };
