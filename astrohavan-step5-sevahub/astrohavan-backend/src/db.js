const mysql = require('mysql2/promise');
const { required } = require('./config');

function createPool(extra = {}) {
  return mysql.createPool({
    host: process.env.DB_HOST || '127.0.0.1',
    port: Number(process.env.DB_PORT || 3306),
    user: required('DB_USER'),
    password: process.env.DB_PASSWORD || '',
    database: required('DB_NAME'),
    timezone: 'Z',
    ...extra,
  });
}

module.exports = { createPool };
