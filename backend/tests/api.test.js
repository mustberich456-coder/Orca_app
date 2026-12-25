const test = require('node:test');
const assert = require('node:assert/strict');
const { createApp } = require('../src/app');

let server;
let baseUrl;

test.before(async () => {
  server = createApp().listen(0);
  await new Promise((resolve) => server.once('listening', resolve));
  baseUrl = `http://127.0.0.1:${server.address().port}`;
});

test.after(() => server.close());

test('health endpoint responds', async () => {
  const response = await fetch(`${baseUrl}/health`);
  assert.equal(response.status, 200);
  assert.deepEqual(await response.json(), { status: 'ok' });
});

test('customer can log in and access devices', async () => {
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
