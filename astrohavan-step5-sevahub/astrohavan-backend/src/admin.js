const crypto = require('node:crypto');
const express = require('express');

const escape = (v) =>
  String(v).replace(/[&<>"']/g, (c) => `&#${c.charCodeAt(0)};`);
const digest = (v) => crypto.createHash('sha256').update(v).digest();

module.exports = function adminRoutes({ db, secret, adminUser, adminPassword }) {
  const router = express.Router();
  const csrf = crypto.createHmac('sha256', secret).update('admin-form').digest('hex');
  let failures = 0;
  let windowStart = Date.now();

  router.use((req, res, next) => {
    if (Date.now() - windowStart > 15 * 60 * 1000) {
      failures = 0;
      windowStart = Date.now();
    }
    if (failures >= 20) return res.status(429).send('Too many attempts. Try again later.');
    const encoded = /^Basic (.+)$/.exec(req.headers.authorization || '')?.[1];
    const given = encoded ? Buffer.from(encoded, 'base64').toString() : '';
    if (!crypto.timingSafeEqual(digest(given), digest(`${adminUser}:${adminPassword}`))) {
      if (encoded) failures++;
      return res.set('WWW-Authenticate', 'Basic realm="AstroHavan admin"').status(401).send('Login required');
    }
    res.set('Cache-Control', 'no-store');
    next();
  });

  router.get('/', async (req, res) => {
    const [rows] = await db.query(
      `SELECT u.id, u.name, u.email, u.mobile, c.speciality, c.experience, c.fee_per_minute, c.status
       FROM consultants c JOIN users u ON u.id = c.user_id
       ORDER BY c.status = 'pending' DESC, u.id DESC`);
    const body = rows.map((r) => `<tr>
<td>${escape(r.name)}</td><td>${escape(r.email)}<br>${escape(r.mobile)}</td>
<td>${escape(r.speciality)}, ${r.experience} yrs</td>
<td><form method="post" action="/admin/consultants/${r.id}">
<input type="hidden" name="csrf" value="${csrf}">
₹<input name="fee" type="number" min="1" max="10000" value="${r.fee_per_minute}" required>
<select name="status">${['pending', 'approved', 'rejected']
    .map((s) => `<option${s === r.status ? ' selected' : ''}>${s}</option>`).join('')}</select>
<button>Save</button></form></td></tr>`).join('');
    res.send(`<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">
<title>AstroHavan Admin</title>
<style>body{font-family:sans-serif;background:#fffaf0;color:#3a1d00;padding:16px}
h1{background:linear-gradient(135deg,#ffe259,#ff8a1f);padding:16px;border-radius:12px}
table{width:100%;border-collapse:collapse}td,th{border-bottom:1px solid #f5d373;padding:8px;text-align:left}
input[type=number]{width:80px}</style>
<h1>AstroHavan: Consultants</h1><div style="overflow-x:auto"><table>
<tr><th>Name</th><th>Contact</th><th>Speciality</th><th>Fee per minute and status</th></tr>
${body || '<tr><td colspan="4">No consultant has registered yet</td></tr>'}</table></div>`);
  });

  router.post('/consultants/:id', express.urlencoded({ extended: false }), async (req, res) => {
    const { csrf: sent, status } = req.body ?? {};
    const fee = Number(req.body?.fee);
    if (sent !== csrf) return res.status(403).send('Form expired. Reload the page.');
    if (!['pending', 'approved', 'rejected'].includes(status) || !Number.isInteger(fee) || fee < 1 || fee > 10000) {
      return res.status(400).send('Invalid value');
    }
    await db.query('UPDATE consultants SET status = ?, fee_per_minute = ? WHERE user_id = ?',
      [status, fee, Number(req.params.id)]);
    res.redirect(303, '/admin');
  });

  return router;
};
