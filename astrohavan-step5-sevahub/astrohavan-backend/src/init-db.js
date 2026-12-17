const fs = require('node:fs');
const path = require('node:path');
const { createPool } = require('./db');

(async () => {
  const db = createPool({ multipleStatements: true });
  await db.query(fs.readFileSync(path.join(__dirname, '..', 'schema.sql'), 'utf8'));
  // Older databases were made before password login existed.
  const [cols] = await db.query("SHOW COLUMNS FROM users LIKE 'password_hash'");
  if (!cols.length) await db.query('ALTER TABLE users ADD COLUMN password_hash VARCHAR(200) NULL');
  await db.end();
  console.log('Database tables are ready');
})().catch((err) => {
  console.error(err.message);
  process.exit(1);
});
