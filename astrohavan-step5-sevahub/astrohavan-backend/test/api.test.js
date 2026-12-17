// Needs an empty test database. Set DB_USER, DB_PASSWORD and DB_NAME (name ending in _test).
const test = require('node:test');
const assert = require('node:assert');
const fs = require('node:fs');
const path = require('node:path');
const { SMTPServer } = require('smtp-server');

test('email OTP, registration, admin approval and expert list', async (t) => {
  assert.match(process.env.DB_NAME || '', /_test$/, 'DB_NAME must end in _test (tables are dropped)');
  const { createPool } = require('../src/db');
  const { createApp } = require('../src/app');
  const nodemailer = require('nodemailer');

  const db = createPool({ multipleStatements: true });
  await db.query('DROP TABLE IF EXISTS bookings, sessions, otps, consultants, users');
  await db.query(fs.readFileSync(path.join(__dirname, '..', 'schema.sql'), 'utf8'));

  let inbox = '';
  const smtp = new SMTPServer({
    authOptional: true,
    disabledCommands: ['STARTTLS', 'AUTH'],
    onData(stream, session, done) {
      inbox = '';
      stream.on('data', (d) => (inbox += d));
      stream.on('end', done);
    },
  });
  await new Promise((r) => smtp.listen(0, '127.0.0.1', r));
  const transport = nodemailer.createTransport({ host: '127.0.0.1', port: smtp.server.address().port, ignoreTLS: true });

  const app = createApp({
    db,
    sendCode: (to, code) => transport.sendMail({ from: 'a@b.test', to, text: `code is ${code}.` }),
    secret: 'x'.repeat(40),
    adminUser: 'admin',
    adminPassword: 'test-password-123',
    passwordLogin: true,
  });
  const server = app.listen(0, '127.0.0.1');
  await new Promise((r) => server.once('listening', r));
  const base = `http://127.0.0.1:${server.address().port}`;
  t.after(async () => {
    server.close();
    transport.close();
    smtp.close();
    await db.end();
  });

  const call = async (url, body, headers = {}, method = body ? 'POST' : 'GET') => {
    const res = await fetch(base + url, {
      method,
      headers: { 'Content-Type': 'application/json', ...headers },
      body: body && JSON.stringify(body),
    });
    return { status: res.status, body: await res.json() };
  };
  const mailedCode = () => /code is (\d{6})/.exec(inbox)[1];
  const email = 'guru@example.com';

  assert.equal((await call('/api/otp/request', { email: 'bad' })).status, 400);
  assert.equal((await call('/api/otp/request', { email })).status, 200);
  assert.equal((await call('/api/otp/request', { email })).status, 429, 'resend cooldown');

  const code = mailedCode();
  const wrong = code === '000000' ? '000001' : '000000';
  assert.equal((await call('/api/otp/verify', { email, code: wrong })).body.error, 'invalid_code');
  const verified = await call('/api/otp/verify', { email, code });
  assert.equal(verified.body.registered, false);
  assert.equal((await call('/api/otp/verify', { email, code })).status, 400, 'code works once');

  const details = {
    signupToken: verified.body.signupToken, name: '<b>Guru</b>', mobile: '9876543210',
    role: 'consultant', speciality: 'horoscope', experience: 8, fee: 20,
  };
  assert.equal((await call('/api/register', { ...details, signupToken: 'a.b' })).status, 401);
  const registered = await call('/api/register', details);
  assert.equal(registered.status, 201);
  assert.equal((await call('/api/register', details)).status, 409);
  const auth = { Authorization: `Bearer ${registered.body.token}` };
  assert.equal((await call('/api/me', null, auth)).body.email, email);
  assert.equal((await call('/api/me')).status, 401);

  assert.deepEqual((await call('/api/experts?topic=marriage')).body, [], 'pending is hidden');

  const basic = { Authorization: 'Basic ' + Buffer.from('admin:test-password-123').toString('base64') };
  assert.equal((await fetch(`${base}/admin`)).status, 401);
  const page = await (await fetch(`${base}/admin`, { headers: basic })).text();
  assert.ok(page.includes('&#60;b&#62;Guru') && !page.includes('<b>Guru'), 'names are escaped');
  const csrf = /name="csrf" value="(\w+)"/.exec(page)[1];
  const save = (token) => fetch(`${base}/admin/consultants/${registered.body.user.id}`, {
    method: 'POST', redirect: 'manual',
    headers: { ...basic, 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ csrf: token, status: 'approved', fee: '25' }),
  });
  assert.equal((await save('nope')).status, 403);
  assert.equal((await save(csrf)).status, 303);

  assert.equal((await call('/api/me/fee', { fee: 30 }, auth, 'PUT')).status, 200);
  const list = (await call('/api/experts?topic=marriage')).body;
  assert.equal(list.length, 1);
  assert.equal(list[0].feePerMinute, 30);
  assert.ok(!('mobile' in list[0]) && !('email' in list[0]), 'contact stays private');

  // Booking between a user and the approved consultant.
  const client = 'client@example.com';
  await call('/api/otp/request', { email: client });
  const proof = (await call('/api/otp/verify', { email: client, code: mailedCode() })).body.signupToken;
  const user = await call('/api/register', { signupToken: proof, name: 'Client', mobile: '9000000000', role: 'user' });
  const userAuth = { Authorization: `Bearer ${user.body.token}` };
  const booking = {
    expertId: registered.body.user.id, topic: 'marriage',
    startsAt: new Date(Date.now() + 3600000).toISOString(),
  };
  assert.equal((await call('/api/bookings', { ...booking, startsAt: '2000-01-01T00:00:00Z' }, userAuth)).status, 400);
  assert.equal((await call('/api/bookings', { ...booking, topic: 'vastu' }, userAuth)).status, 400);
  assert.equal((await call('/api/bookings', booking, userAuth)).status, 201);
  const [incoming] = (await call('/api/bookings', null, auth)).body;
  assert.equal(incoming.name, 'Client');
  assert.ok(!('mobile' in incoming) && !('email' in incoming));
  assert.equal((await call(`/api/bookings/${incoming.id}`, { status: 'accepted' }, userAuth, 'PUT')).status, 404);
  assert.equal((await call(`/api/bookings/${incoming.id}`, { status: 'accepted' }, auth, 'PUT')).status, 200);
  assert.equal((await call('/api/bookings', null, userAuth)).body[0].status, 'accepted');
  assert.equal((await call('/api/me', null, auth)).body.feePerMinute, 30);

  // Call signaling: only the two people of an accepted booking, near its time.
  const { attachCalls } = require('../src/calls');
  const WebSocket = require('ws');
  const wss = attachCalls(server, { db, secret: 'x'.repeat(40), turn: { host: 'turn.test', secret: 's' } });
  const connect = async (token, bookingId) => {
    const ws = new WebSocket(`${base.replace('http', 'ws')}/ws`);
    const queue = [];
    let wake;
    ws.on('message', (m) => { queue.push(JSON.parse(m)); wake?.(); });
    await new Promise((r) => ws.on('open', r));
    ws.next = async () => {
      while (!queue.length) await new Promise((r) => (wake = r));
      return queue.shift();
    };
    ws.send(JSON.stringify({ type: 'join', token, bookingId }));
    return ws;
  };
  const stranger = await connect('0'.repeat(64), incoming.id);
  assert.equal((await stranger.next()).code, 'call_not_allowed');
  await db.query('UPDATE bookings SET starts_at = ? WHERE id = ?', [new Date(Date.now() + 3600000), incoming.id]);
  const early = await connect(user.body.token, incoming.id);
  assert.equal((await early.next()).code, 'call_not_open');
  await db.query('UPDATE bookings SET starts_at = ? WHERE id = ?', [new Date(), incoming.id]);
  const a = await connect(user.body.token, incoming.id);
  const first = await a.next();
  assert.ok(first.caller && first.relayOnly && first.iceServers[0].credential);
  const b = await connect(registered.body.token, incoming.id);
  assert.equal((await b.next()).caller, false);
  assert.equal((await a.next()).type, 'ready');
  assert.equal((await b.next()).type, 'ready');
  a.send(JSON.stringify({ type: 'offer', sdp: 'v=0' }));
  assert.equal((await b.next()).sdp, 'v=0');
  b.close();
  assert.equal((await a.next()).type, 'left');
  a.close();
  wss.close();
  const birth = { date: '1990-08-15', time: '10:30', lat: 22.57, lon: 88.36 };
  assert.equal((await call('/api/kundli', birth)).status, 401);
  assert.equal((await call('/api/kundli', { ...birth, date: '1990-02-30' }, userAuth)).status, 400);
  assert.equal((await call('/api/kundli', birth, userAuth)).body.planets.length, 9);
  assert.equal((await call('/api/places?q=kolk', null, userAuth)).body[0].name, 'Kolkata');
  assert.equal((await call('/api/logout', {}, userAuth)).status, 200);
  assert.equal((await call('/api/me', null, userAuth)).status, 401);

  // Test mode: password sign up and log in.
  const pwBody = { email: 'pw@example.com', password: 'secret1', name: 'Pw', mobile: '9111111111', role: 'user' };
  assert.equal((await call('/api/password/register', { ...pwBody, password: '123' })).body.error, 'weak_password');
  const pwUser = await call('/api/password/register', pwBody);
  assert.equal(pwUser.status, 201);
  assert.equal((await call('/api/password/register', pwBody)).status, 409);
  assert.equal((await call('/api/password/login', { email: pwBody.email, password: 'wrong-one' })).body.error, 'wrong_login');
  assert.equal((await call('/api/password/login', { email: 'nobody@example.com', password: 'secret1' })).status, 401);
  const pwLogin = await call('/api/password/login', { email: pwBody.email, password: 'secret1' });
  assert.equal((await call('/api/me', null, { Authorization: `Bearer ${pwLogin.body.token}` })).body.email, pwBody.email);
  assert.equal((await call('/api/password/login', { email: email, password: 'secret1' })).status, 401, 'code-only account');

  // Five wrong tries lock the code, even if the sixth is right.
  const other = 'u@example.com';
  await call('/api/otp/request', { email: other });
  const real = mailedCode();
  const bad = real === '000000' ? '000001' : '000000';
  for (let i = 0; i < 5; i++) await call('/api/otp/verify', { email: other, code: bad });
  assert.equal((await call('/api/otp/verify', { email: other, code: real })).body.error, 'code_expired');
});
