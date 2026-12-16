// Veri tabanı bağlantısı. Ayarlar ortam değişkenlerinden okunur:
//   DB_HOST (127.0.0.1), DB_PORT (3306), DB_USER (root), DB_PASS (""), DB_NAME (otel_rezervasyon)
const mysql = require('mysql2/promise');

const ayar = {
  host: process.env.DB_HOST || '127.0.0.1',
  port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASS || '',
  database: process.env.DB_NAME || 'otel_rezervasyon',
  charset: 'utf8mb4',
  dateStrings: true,
  multipleStatements: false,
  connectionLimit: 10
};

const pool = mysql.createPool(ayar);

module.exports = { pool, ayar };
