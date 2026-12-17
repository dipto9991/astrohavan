const { required } = require('./config');
const { createApp } = require('./app');
const { createPool } = require('./db');
const { attachCalls } = require('./calls');
const { createMailer } = require('./mail');

const secret = required('APP_SECRET');
const adminPassword = required('ADMIN_PASSWORD');
if (secret.length < 32) throw new Error('APP_SECRET must be at least 32 characters');
if (adminPassword.length < 12) throw new Error('ADMIN_PASSWORD must be at least 12 characters');

const db = createPool();
const app = createApp({
  db,
  sendCode: createMailer(),
  secret,
  adminUser: process.env.ADMIN_USER || 'admin',
  adminPassword,
  passwordLogin: process.env.PASSWORD_LOGIN !== 'off',
});

const port = Number(process.env.PORT || 3000);
// Only Nginx on this server should reach the app.
const server = app.listen(port, '127.0.0.1', () => console.log(`AstroHavan API on port ${port}`));
attachCalls(server, {
  db,
  secret,
  turn: { host: process.env.TURN_HOST, secret: process.env.TURN_SECRET, port: process.env.TURN_PORT },
});
