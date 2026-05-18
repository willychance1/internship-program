const mysql = require('mysql2/promise');
const fs = require('fs');
const path = require('path');
require('dotenv').config();

const DB_HOST = process.env.DB_HOST || '127.0.0.1';
const DB_PORT = Number(process.env.DB_PORT) || 3306;
const DB_USER = process.env.DB_USER || 'root';
const DB_PASSWORD = process.env.DB_PASSWORD || '';
const bookreview = process.env.bookreview || 'book_review_hub';

let pool;

async function ensureDatabase() {
  const connection = await mysql.createConnection({
    host: DB_HOST,
    port: DB_PORT,
    user: DB_USER,
    password: DB_PASSWORD,
    multipleStatements: true,
  });

  await connection.query(
    `CREATE DATABASE IF NOT EXISTS \`${bookreview}\` CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;`
  );
  await connection.end();
}

async function getPool() {
  if (!pool) {
    await ensureDatabase();
    pool = mysql.createPool({
      host: DB_HOST,
      port: DB_PORT,
      user: DB_USER,
      password: DB_PASSWORD,
      database: bookreview,
      waitForConnections: true,
      connectionLimit: 10,
      queueLimit: 0,
      multipleStatements: true,
    });
  }
  return pool;
}

async function migrate() {
  const sqlPath = path.join(__dirname, 'db.sql');
  const sql = fs.readFileSync(sqlPath, 'utf8');
  const dbPool = await getPool();
  await dbPool.query(sql);
}

async function query(sql, params = []) {
  const dbPool = await getPool();
  const [rows] = await dbPool.execute(sql, params);
  return rows;
}

async function execute(sql, params = []) {
  const dbPool = await getPool();
  const [result] = await dbPool.execute(sql, params);
  return result;
}

if (require.main === module) {
  if (process.argv.includes('--migrate')) {
    migrate()
      .then(() => console.log('Migration complete.'))
      .catch((err) => {
        console.error('Migration failed:', err.message);
        process.exit(1);
      });
  } else {
    console.log('Usage: node db.js --migrate');
  }
}

module.exports = { query, execute, migrate };
