const test = require('node:test');
const assert = require('node:assert/strict');
const { createApp, store } = require('../src/app');

async function startServer(options) {
  const server = createApp(options).listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  return {
    server,
    baseUrl: `http://127.0.0.1:${server.address().port}`,
  };
}

test('health endpoint responds', async (t) => {
  const { server, baseUrl } = await startServer();
  t.after(() => server.close());
  const response = await fetch(`${baseUrl}/health`);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { status: 'ok' });
});

test('customer can log in and access devices', async (t) => {
  const { server, baseUrl } = await startServer();
  t.after(() => server.close());
  const login = await fetch(`${baseUrl}/api/auth/login`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ phone: '+255700000002', password: 'customer123' }),
  });
  assert.equal(login.status, 200);
  const { token } = await login.json();
  const devices = await fetch(`${baseUrl}/api/devices`, { headers: { Authorization: `Bearer ${token}` } });
  assert.equal(devices.status, 200);
  assert.deepEqual(await devices.json(), []);
});

test('admin user list includes masked identities and admins cannot change their own role', async (t) => {
  const admin = {
    id: 77,
    user_id: 'usr_test_admin',
    full_name: 'Test Admin',
    phone: '+255700000077',
    email: 'admin-test@orca.local',
    role: 'admin',
    password: 'admin-test-password',
  };
  store.users.push(admin);
  store.identity_documents.push({
    user_id: admin.id,
    identity_type: 'nida',
    identity_number: '123456789',
    identity_number_masked: '*****6789',
  });
  t.after(() => {
    store.users = store.users.filter((user) => user.id !== admin.id);
    store.identity_documents = store.identity_documents.filter(
      (document) => document.user_id !== admin.id,
    );
  });

  const { server, baseUrl } = await startServer();
  t.after(() => server.close());
  const login = await fetch(`${baseUrl}/api/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      phone: admin.phone,
      password: admin.password,
    }),
  });
  assert.equal(login.status, 200);
  const { token } = await login.json();
  const headers = {
    Authorization: `Bearer ${token}`,
    'Content-Type': 'application/json',
  };

  const usersResponse = await fetch(`${baseUrl}/api/admin/users?limit=100`, {
    headers,
  });
  assert.equal(usersResponse.status, 200);
  const { users } = await usersResponse.json();
  const listedAdmin = users.find((user) => user.id === admin.id);
  assert.equal(listedAdmin.identity_type, 'nida');
  assert.equal(listedAdmin.identity_number_masked, '*****6789');
  assert.equal('identity_number' in listedAdmin, false);

  const roleResponse = await fetch(`${baseUrl}/api/admin/users/${admin.id}`, {
    method: 'PATCH',
    headers,
    body: JSON.stringify({ role: 'customer' }),
  });
  assert.equal(roleResponse.status, 400);
});

test('customer starts Pesapal checkout and status updates loan balance once', async (t) => {
  store.loans.push({
    id: 321,
    customer_id: 2,
    balance_amount: 50000,
    status: 'active',
  });
  t.after(() => {
    store.loans = store.loans.filter((loan) => loan.id !== 321);
    store.payments = store.payments.filter((payment) => payment.loan_id !== 321);
  });
  let verifiedStatus = { status: 'pending', description: 'Pending Payment' };
  const pesapalService = {
    async createOrder(order) {
      assert.equal(order.amount, 10000);
      assert.equal(order.customer.phone, '+255700000002');
      return {
        trackingId: 'track-321',
        redirectUrl: 'https://cybqa.pesapal.com/pay/track-321',
      };
    },
    async getOrderStatus(trackingId) {
      assert.equal(trackingId, 'track-321');
      return verifiedStatus;
    },
  };
  const { server, baseUrl } = await startServer({ pesapalService });
  t.after(() => server.close());

  const login = await fetch(`${baseUrl}/api/auth/login`, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ phone: '+255700000002', password: 'customer123' }),
  });
  const { token } = await login.json();
  const headers = {
    Authorization: `Bearer ${token}`,
    'Content-Type': 'application/json',
  };
  const checkout = await fetch(`${baseUrl}/api/payments/request`, {
    method: 'POST',
    headers,
    body: JSON.stringify({ loan_id: 321, amount: 10000 }),
  });
  assert.equal(checkout.status, 201);
  const order = await checkout.json();
  assert.equal(order.status, 'pending');
  assert.equal(order.redirect_url, 'https://cybqa.pesapal.com/pay/track-321');

  const tooLarge = await fetch(`${baseUrl}/api/payments/request`, {
    method: 'POST',
    headers,
    body: JSON.stringify({ loan_id: 321, amount: 50001 }),
  });
  assert.equal(tooLarge.status, 400);

  verifiedStatus = { status: 'completed', description: 'Completed', confirmationCode: '123' };
  const statusUrl = `${baseUrl}/api/payments/${encodeURIComponent(order.reference)}/status`;
  const firstCheck = await fetch(statusUrl, { headers });
  assert.equal((await firstCheck.json()).status, 'completed');
  const repeatedCheck = await fetch(statusUrl, { headers });
  assert.equal((await repeatedCheck.json()).status, 'completed');
  assert.equal(store.loans.find((loan) => loan.id === 321).balance_amount, 40000);

  verifiedStatus = {
    status: 'completed',
    description: 'Completed',
    merchantReference: 'different-order',
    amount: 10000,
    currency: 'TZS',
  };
  const mismatchedStatus = await fetch(statusUrl, { headers });
  assert.equal(mismatchedStatus.status, 502);
  assert.equal(store.loans.find((loan) => loan.id === 321).balance_amount, 40000);

  verifiedStatus = { status: 'reversed', description: 'Reversed' };
  const reversal = await fetch(statusUrl, { headers });
  assert.equal((await reversal.json()).status, 'reversed');
  assert.equal(store.loans.find((loan) => loan.id === 321).balance_amount, 50000);
  const repeatedReversal = await fetch(statusUrl, { headers });
  assert.equal((await repeatedReversal.json()).status, 'reversed');
  assert.equal(store.loans.find((loan) => loan.id === 321).balance_amount, 50000);
});

test('Pesapal credentials are required and remain server-side', async () => {
  const { createPesapalService } = require('../src/services/pesapal_service');
  const service = createPesapalService({
    env: {},
    fetchImpl: async () => {
      throw new Error('Fetch should not happen without credentials');
    },
  });
  await assert.rejects(
    service.createOrder({
      reference: 'ORCA-test',
      amount: 100,
      description: 'test',
      customer: { phone: '+255700000002' },
    }),
    /PESAPAL_CONSUMER_KEY/,
  );
});

test('Pesapal service submits configured orders and treats status code zero as pending', async () => {
  const { createPesapalService } = require('../src/services/pesapal_service');
  const calls = [];
  const service = createPesapalService({
    env: {
      PESAPAL_ENV: 'sandbox',
      PESAPAL_CONSUMER_KEY: 'test-key',
      PESAPAL_CONSUMER_SECRET: 'test-secret',
      PESAPAL_IPN_ID: 'test-ipn',
      PESAPAL_CALLBACK_URL: 'https://api.example.test/api/payments/pesapal/callback',
      PESAPAL_CURRENCY: 'TZS',
      PESAPAL_COUNTRY_CODE: 'TZ',
    },
    fetchImpl: async (url, options) => {
      calls.push({ url, options });
      if (url.endsWith('/api/Auth/RequestToken')) {
        return Response.json({ token: 'server-only-token', status: '200' });
      }
      if (url.endsWith('/api/Transactions/SubmitOrderRequest')) {
        return Response.json({
          order_tracking_id: 'test-tracking-id',
          redirect_url: 'https://cybqa.pesapal.com/pay/test-tracking-id',
          status: '200',
        });
      }
      return Response.json({
        status_code: 0,
        status: '500',
        payment_status_description: 'INVALID',
        error: { message: 'Pending Payment' },
      });
    },
  });

  const order = await service.createOrder({
    reference: 'ORCA-test',
    amount: 1000,
    description: 'ORCA test order',
    customer: { full_name: 'Demo Customer', phone: '+255700000002' },
  });
  assert.equal(order.trackingId, 'test-tracking-id');
  const submit = calls.find((call) => call.url.endsWith('/SubmitOrderRequest'));
  const body = JSON.parse(submit.options.body);
  assert.equal(body.currency, 'TZS');
  assert.equal(body.notification_id, 'test-ipn');
  assert.equal(body.billing_address.country_code, 'TZ');
  assert.equal(body.billing_address.phone_number, '+255700000002');
  assert.equal(submit.options.headers.Authorization, 'Bearer server-only-token');

  const status = await service.getOrderStatus(order.trackingId);
  assert.equal(status.status, 'pending');
  assert.equal(status.amount, null);
  assert.match(calls.at(-1).url, /orderTrackingId=test-tracking-id/);
});

test('Pesapal IPN URL is registered once and its ID is added to orders', async () => {
  const { createPesapalService } = require('../src/services/pesapal_service');
  const calls = [];
  const service = createPesapalService({
    env: {
      PESAPAL_CONSUMER_KEY: 'test-key',
      PESAPAL_CONSUMER_SECRET: 'test-secret',
      PESAPAL_IPN_URL: 'https://api.example.test/api/payments/pesapal/ipn',
      PESAPAL_CALLBACK_URL: 'https://api.example.test/api/payments/pesapal/callback',
    },
    fetchImpl: async (url, options) => {
      calls.push({ url, options });
      if (url.endsWith('/api/Auth/RequestToken')) {
        return Response.json({ token: 'server-only-token', status: '200' });
      }
      if (url.endsWith('/api/URLSetup/RegisterIPN')) {
        return Response.json({ ipn_id: 'registered-ipn-id', status: '200' });
      }
      return Response.json({
        order_tracking_id: `tracking-${calls.length}`,
        redirect_url: 'https://cybqa.pesapal.com/pay',
        status: '200',
      });
    },
  });

  await service.createOrder({
    reference: 'ORCA-first',
    amount: 100,
    description: 'First',
    customer: { phone: '+255700000002' },
  });
  await service.createOrder({
    reference: 'ORCA-second',
    amount: 100,
    description: 'Second',
    customer: { phone: '+255700000002' },
  });
  assert.equal(calls.filter((call) => call.url.endsWith('/RegisterIPN')).length, 1);
  const orders = calls.filter((call) => call.url.endsWith('/SubmitOrderRequest'));
  assert.equal(JSON.parse(orders[0].options.body).notification_id, 'registered-ipn-id');
  assert.equal(JSON.parse(orders[1].options.body).notification_id, 'registered-ipn-id');
});
