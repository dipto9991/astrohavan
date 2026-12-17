// Needs an empty test database (DB_NAME ending in _test). Run with: npm test
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');

test('password sign up, log in, wrong password, account without password, health', async (t) => {
  assert.match(process.env.DB_NAME || '', /_test$/, 'DB_NAME must end in _test (tables are dropped)');
  const { createPool } = require('../src/db');
  const { createApp } = require('../src/app');
  const db = createPool({ multipleStatements: true });
  await db.query('DROP TABLE IF EXISTS bookings, sessions, otps, consultants, users');
  await db.query(fs.readFileSync(path.join(__dirname, '..', 'schema.sql'), 'utf8'));
  const app = createApp({
    db, sendCode: async () => {}, secret: 'y'.repeat(40),
    adminUser: 'admin', adminPassword: 'test-password-123', passwordLogin: true,
  });
  const server = app.listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  const base = `http://127.0.0.1:${server.address().port}`;
  t.after(async () => { server.close(); await db.end(); });
  const call = async (url, body, headers = {}) => {
    const res = await fetch(base + url, {
      method: body ? 'POST' : 'GET',
      headers: { 'Content-Type': 'application/json', ...headers },
      body: body && JSON.stringify(body),
    });
    return { status: res.status, body: await res.json() };
  };

  assert.deepEqual((await call('/api/health')).body, { ok: true, passwordLogin: true });

  const details = { email: 'Ravi@Example.com', password: 'secret123', name: 'Ravi', mobile: '9876543210', role: 'user' };
  const reg = await call('/api/password/register', details);
  assert.equal(reg.status, 201);
  assert.equal((await call('/api/password/register', details)).body.error, 'already_registered');

  const ok = await call('/api/password/login', { email: 'ravi@example.com', password: 'secret123' });
  assert.equal(ok.status, 200);
  const me = await call('/api/me', null, { Authorization: `Bearer ${ok.body.token}` });
  assert.equal(me.body.email, 'ravi@example.com');

  const bad = await call('/api/password/login', { email: 'ravi@example.com', password: 'wrong-one' });
  assert.deepEqual([bad.status, bad.body.error], [401, 'wrong_login']);
  assert.equal((await call('/api/password/login', { email: 'nobody@example.com', password: 'secret123' })).body.error, 'wrong_login');

  // Account created without a password (the email-code way)
  await db.query("INSERT INTO users (email, name, mobile, role) VALUES ('otp@example.com', 'Otp', '9876543210', 'user')");
  const noPw = await call('/api/password/login', { email: 'otp@example.com', password: 'secret123' });
  assert.deepEqual([noPw.status, noPw.body.error], [401, 'no_password']);
});
