const crypto = require('node:crypto');
const express = require('express');
const adminRoutes = require('./admin');
const { computeKundli } = require('./kundli');
const { searchPlaces } = require('./places');

const SPECIALITIES = ['horoscope', 'numerology', 'palmistry', 'vastu', 'tantra'];
const TOPICS = {
  horoscope: ['horoscope', 'marriage', 'business', 'career'],
  numerology: ['numerology', 'business', 'career'],
  palmistry: ['palmistry', 'marriage'],
  vastu: ['vastu', 'business'],
  tantra: ['tantra', 'shatru', 'numerology'],
};
const MINUTE = 60 * 1000;

function createApp({ db, sendCode, secret, adminUser, adminPassword, passwordLogin = false }) {
  const app = express();
  // aaPanel puts Nginx in front, on the same machine.
  app.set('trust proxy', 'loopback');
  app.use(express.json({ limit: '10kb' }));

  const hmac = (text) => crypto.createHmac('sha256', secret).update(text).digest('hex');
  const same = (a, b) => crypto.timingSafeEqual(Buffer.from(a), Buffer.from(b));
  const fail = (res, status, error) => res.status(status).json({ error });
  const cleanEmail = (v) => {
    const email = typeof v === 'string' ? v.trim().toLowerCase() : '';
    return email.length <= 190 && /^[^\s@<>,;"]+@[^\s@<>,;"]+\.[^\s@<>,;"]+$/.test(email) ? email : null;
  };
  const intIn = (v, min, max) => (Number.isInteger(v) && v >= min && v <= max ? v : null);

  // Per IP limits (kept in memory).
  function makeLimiter(max) {
    const hits = new Map();
    return (ip) => {
      const now = Date.now();
      if (hits.size > 10000) hits.clear();
      const hit = hits.get(ip);
      if (!hit || now - hit.start > 60 * MINUTE) {
        hits.set(ip, { start: now, count: 1 });
        return true;
      }
      return ++hit.count <= max;
    };
  }
  const ipAllowed = makeLimiter(20); // requesting email codes
  const pwAllowed = makeLimiter(60); // password sign up and log in

  const scrypt = (password, salt) => new Promise((resolve, reject) =>
    crypto.scrypt(password, salt, 64, (err, key) => (err ? reject(err) : resolve(key))));
  async function hashPassword(password) {
    const salt = crypto.randomBytes(16);
    return `${salt.toString('hex')}:${(await scrypt(password, salt)).toString('hex')}`;
  }
  async function checkPassword(password, stored) {
    const [salt, hash] = stored.split(':');
    const key = await scrypt(password, Buffer.from(salt, 'hex'));
    return crypto.timingSafeEqual(key, Buffer.from(hash, 'hex'));
  }
  const goodPassword = (v) => typeof v === 'string' && v.length >= 6 && v.length <= 100;

  // Open this in a browser to check that the server is up: https://your-api-domain/api/health
  app.get('/api/health', (req, res) => res.json({ ok: true, passwordLogin }));

  app.post('/api/otp/request', async (req, res) => {
    const email = cleanEmail(req.body?.email);
    if (!email) return fail(res, 400, 'invalid_email');
    if (!ipAllowed(req.ip)) return fail(res, 429, 'too_many_requests');

    const code = String(crypto.randomInt(0, 1000000)).padStart(6, '0');
    const conn = await db.getConnection();
    try {
      await conn.beginTransaction();
      // Creating the row first lets the lock below cover brand new emails too.
      await conn.query(
        `INSERT IGNORE INTO otps (email, code_hash, expires_at, sent_at, window_start, window_count)
         VALUES (?, '', '2000-01-01', '2000-01-01', '2000-01-01', 0)`, [email]);
      const [[row]] = await conn.query('SELECT * FROM otps WHERE email = ? FOR UPDATE', [email]);
      const now = new Date();
      const newWindow = now - row.window_start > 60 * MINUTE;
      if (now - row.sent_at < MINUTE || (!newWindow && row.window_count >= 5)) {
        await conn.rollback();
        return fail(res, 429, 'too_many_requests');
      }
      await conn.query(
        `UPDATE otps SET code_hash = ?, expires_at = ?, attempts = 0, sent_at = ?,
         window_start = ?, window_count = ? WHERE email = ?`,
        [hmac(`${email}:${code}`), new Date(now.getTime() + 10 * MINUTE), now,
          newWindow ? now : row.window_start, newWindow ? 1 : row.window_count + 1, email]);
      await conn.commit();
    } catch (err) {
      await conn.rollback();
      throw err;
    } finally {
      conn.release();
    }

    try {
      await sendCode(email, code);
    } catch (err) {
      console.error('Mail failed:', err.message);
      return fail(res, 502, 'mail_failed');
    }
    res.json({ ok: true });
  });

  async function startSession(userId) {
    const token = crypto.randomBytes(32).toString('hex');
    await db.query('INSERT INTO sessions (token_hash, user_id, expires_at) VALUES (?, ?, ?)',
      [hmac(token), userId, new Date(Date.now() + 30 * 24 * 60 * MINUTE)]);
    return token;
  }

  // Proof that an email was verified, valid for 30 minutes, used for registration.
  function signupToken(email) {
    const body = Buffer.from(JSON.stringify({ email, exp: Date.now() + 30 * MINUTE })).toString('base64url');
    return `${body}.${hmac(`signup:${body}`)}`;
  }
  function readSignupToken(token) {
    const [body, sig] = typeof token === 'string' ? token.split('.') : [];
    const expected = body && hmac(`signup:${body}`);
    if (!sig || Buffer.byteLength(sig) !== expected.length || !same(sig, expected)) return null;
    const data = JSON.parse(Buffer.from(body, 'base64url'));
    return data.exp > Date.now() ? data.email : null;
  }

  app.post('/api/otp/verify', async (req, res) => {
    const email = cleanEmail(req.body?.email);
    const code = String(req.body?.code ?? '');
    if (!email || !/^\d{6}$/.test(code)) return fail(res, 400, 'invalid_code');

    // Count the attempt first, so parallel guesses cannot pass the limit.
    const [counted] = await db.query(
      'UPDATE otps SET attempts = attempts + 1 WHERE email = ? AND attempts < 5 AND expires_at > ?',
      [email, new Date()]);
    if (!counted.affectedRows) return fail(res, 400, 'code_expired');
    const [used] = await db.query(
      `UPDATE otps SET expires_at = '2000-01-01' WHERE email = ? AND code_hash = ? AND expires_at > ?`,
      [email, hmac(`${email}:${code}`), new Date()]);
    if (!used.affectedRows) return fail(res, 400, 'invalid_code');

    const [[user]] = await db.query('SELECT id, name, role FROM users WHERE email = ?', [email]);
    if (!user) return res.json({ registered: false, signupToken: signupToken(email) });
    res.json({ registered: true, token: await startSession(user.id), user });
  });

  app.post('/api/register', async (req, res) => {
    const b = req.body ?? {};
    const email = readSignupToken(b.signupToken);
    if (!email) return fail(res, 401, 'verify_email_again');
    return createAccount(res, email, b, null);
  });

  // Shared by email-code sign up and (test) password sign up.
  async function createAccount(res, email, b, passwordHash) {
    const name = typeof b.name === 'string' ? b.name.trim() : '';
    const mobile = typeof b.mobile === 'string' ? b.mobile : '';
    const role = b.role;
    if (!name || name.length > 100 || !/^\d{10}$/.test(mobile) || !['user', 'consultant'].includes(role)) {
      return fail(res, 400, 'invalid_details');
    }
    const experience = intIn(b.experience, 0, 80);
    const fee = intIn(b.fee, 1, 10000);
    if (role === 'consultant' && (!SPECIALITIES.includes(b.speciality) || experience === null || fee === null)) {
      return fail(res, 400, 'invalid_details');
    }

    const conn = await db.getConnection();
    let userId;
    try {
      await conn.beginTransaction();
      const [result] = await conn.query(
        'INSERT INTO users (email, name, mobile, role, password_hash) VALUES (?, ?, ?, ?, ?)',
        [email, name, mobile, role, passwordHash]);
      userId = result.insertId;
      if (role === 'consultant') {
        await conn.query(
          'INSERT INTO consultants (user_id, speciality, experience, fee_per_minute) VALUES (?, ?, ?, ?)',
          [userId, b.speciality, experience, fee]);
      }
      await conn.commit();
    } catch (err) {
      await conn.rollback();
      if (err.code === 'ER_DUP_ENTRY') return fail(res, 409, 'already_registered');
      throw err;
    } finally {
      conn.release();
    }
    res.status(201).json({ token: await startSession(userId), user: { id: userId, name, role } });
  }

  // Test mode: sign up and log in with email + password, no email code.
  // Off unless PASSWORD_LOGIN=on in .env.
  app.post('/api/password/register', async (req, res) => {
    if (!passwordLogin) return fail(res, 403, 'password_login_off');
    if (!pwAllowed(req.ip)) return fail(res, 429, 'too_many_requests');
    const b = req.body ?? {};
    const email = cleanEmail(b.email);
    if (!email) return fail(res, 400, 'invalid_email');
    if (!goodPassword(b.password)) return fail(res, 400, 'weak_password');
    return createAccount(res, email, b, await hashPassword(b.password));
  });

  app.post('/api/password/login', async (req, res) => {
    if (!passwordLogin) return fail(res, 403, 'password_login_off');
    if (!pwAllowed(req.ip)) return fail(res, 429, 'too_many_requests');
    const email = cleanEmail(req.body?.email);
    const password = req.body?.password;
    if (!email || !goodPassword(password)) return fail(res, 401, 'wrong_login');
    const [[row]] = await db.query(
      'SELECT id, name, role, password_hash FROM users WHERE email = ?', [email]);
    // Hash even for unknown emails, so timing does not reveal which emails exist.
    const ok = row?.password_hash ? await checkPassword(password, row.password_hash)
      : (await hashPassword(password), false);
    // Account made with the email code has no password yet: say so, instead of a confusing "wrong password".
    if (!ok && row && !row.password_hash) return fail(res, 401, 'no_password');
    if (!ok) return fail(res, 401, 'wrong_login');
    res.json({ token: await startSession(row.id), user: { id: row.id, name: row.name, role: row.role } });
  });

  async function auth(req, res, next) {
    const token = /^Bearer ([0-9a-f]{64})$/.exec(req.headers.authorization || '')?.[1];
    if (!token) return fail(res, 401, 'login_required');
    const [[user]] = await db.query(
      `SELECT u.id, u.name, u.email, u.mobile, u.role FROM sessions s JOIN users u ON u.id = s.user_id
       WHERE s.token_hash = ? AND s.expires_at > ?`, [hmac(token), new Date()]);
    if (!user) return fail(res, 401, 'login_required');
    req.user = user;
    next();
  }

  app.get('/api/me', auth, async (req, res) => {
    const [[consultant]] = await db.query(
      'SELECT fee_per_minute AS feePerMinute, status FROM consultants WHERE user_id = ?', [req.user.id]);
    res.json({ ...req.user, ...consultant });
  });

  app.post('/api/logout', auth, async (req, res) => {
    await db.query('DELETE FROM sessions WHERE token_hash = ?', [hmac(req.headers.authorization.slice(7))]);
    res.json({ ok: true });
  });

  app.post('/api/bookings', auth, async (req, res) => {
    const { expertId, topic, startsAt } = req.body ?? {};
    const when = new Date(typeof startsAt === 'string' ? startsAt : NaN);
    const ahead = when - Date.now();
    if (req.user.role !== 'user' || !Number.isInteger(expertId) || !Object.values(TOPICS).flat().includes(topic)
        || !(ahead > 0 && ahead < 60 * 24 * 60 * MINUTE)) {
      return fail(res, 400, 'invalid_details');
    }
    const [[expert]] = await db.query(
      `SELECT speciality FROM consultants WHERE user_id = ? AND status = 'approved'`, [expertId]);
    if (!expert || !TOPICS[expert.speciality].includes(topic)) return fail(res, 400, 'invalid_details');
    const [[{ open }]] = await db.query(
      `SELECT COUNT(*) AS open FROM bookings WHERE user_id = ? AND status = 'requested' AND starts_at > ?`,
      [req.user.id, new Date()]);
    if (open >= 5) return fail(res, 429, 'too_many_requests');
    await db.query('INSERT INTO bookings (user_id, expert_id, topic, starts_at) VALUES (?, ?, ?, ?)',
      [req.user.id, expertId, topic, when]);
    res.status(201).json({ ok: true });
  });

  // Each side sees only the other person's name, never email or mobile.
  app.get('/api/bookings', auth, async (req, res) => {
    const [mine, other] = req.user.role === 'consultant' ? ['expert_id', 'user_id'] : ['user_id', 'expert_id'];
    const [rows] = await db.query(
      `SELECT b.id, u.name, b.topic, b.starts_at AS startsAt, b.status
       FROM bookings b JOIN users u ON u.id = b.${other}
       WHERE b.${mine} = ? ORDER BY b.starts_at DESC LIMIT 100`, [req.user.id]);
    res.json(rows);
  });

  app.put('/api/bookings/:id', auth, async (req, res) => {
    const status = req.body?.status;
    if (!['accepted', 'declined'].includes(status)) return fail(res, 400, 'invalid_details');
    const [result] = await db.query(
      `UPDATE bookings SET status = ? WHERE id = ? AND expert_id = ? AND status = 'requested'`,
      [status, Number(req.params.id) || 0, req.user.id]);
    if (!result.affectedRows) return fail(res, 404, 'bad_request');
    res.json({ ok: true });
  });

  app.put('/api/me/fee', auth, async (req, res) => {
    const fee = intIn(req.body?.fee, 1, 10000);
    if (req.user.role !== 'consultant' || fee === null) return fail(res, 400, 'invalid_details');
    await db.query('UPDATE consultants SET fee_per_minute = ? WHERE user_id = ?', [fee, req.user.id]);
    res.json({ ok: true });
  });

  // Public list. Email and mobile are deliberately never selected.
  app.get('/api/experts', async (req, res) => {
    const topic = String(req.query.topic || '');
    const wanted = SPECIALITIES.filter((s) => TOPICS[s].includes(topic));
    if (!wanted.length) return res.json([]);
    const [rows] = await db.query(
      `SELECT u.id, u.name, c.speciality, c.experience, c.fee_per_minute AS feePerMinute
       FROM consultants c JOIN users u ON u.id = c.user_id
       WHERE c.status = 'approved' AND c.speciality IN (?) ORDER BY c.experience DESC LIMIT 100`, [wanted]);
    res.json(rows);
  });

  app.get('/api/places', auth, (req, res) => res.json(searchPlaces(req.query.q)));

  app.post('/api/kundli', auth, (req, res) => {
    const b = req.body ?? {};
    const date = /^(\d{4})-(\d{2})-(\d{2})$/.exec(b.date);
    const clock = /^([01]\d|2[0-3]):([0-5]\d)$/.exec(b.time);
    const [year, month, day] = date ? date.slice(1).map(Number) : [];
    const real = date && new Date(Date.UTC(year, month - 1, day)).toISOString().startsWith(b.date);
    // Houses are undefined near the poles, hence the latitude limit.
    if (!real || !clock || year < 1900 || year > 2100 || !(Math.abs(b.lat) <= 66) || !(Math.abs(b.lon) <= 180)) {
      return fail(res, 400, 'invalid_details');
    }
    res.json(computeKundli({ year, month, day, hour: Number(clock[1]), minute: Number(clock[2]), lat: b.lat, lon: b.lon }));
  });

  app.use('/admin', adminRoutes({ db, secret, adminUser, adminPassword }));

  app.use((err, req, res, next) => {
    if (res.headersSent) return next(err);
    if (err.status >= 400 && err.status < 500) return fail(res, err.status, 'bad_request');
    console.error(err);
    fail(res, 500, 'server_error');
  });
  return app;
}

module.exports = { createApp };
