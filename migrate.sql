-- Run this with: sqlite3 data.db < migrate.sql

PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS users (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  username TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL
);

CREATE TABLE IF NOT EXISTS reviews (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  author TEXT NOT NULL,
  rating INTEGER NOT NULL,
  review TEXT NOT NULL,
  user_id INTEGER,
  created_at TEXT,
  FOREIGN KEY(user_id) REFERENCES users(id)
);

-- Optionally insert a demo user and reviews
-- INSERT INTO users (username, password_hash) VALUES ('demo', 'demo-hash');
-- INSERT INTO reviews (title, author, rating, review, user_id, created_at) VALUES ('Demo Book','Jane Doe',5,'A delightful read',1,datetime('now'));
