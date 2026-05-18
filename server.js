require('dotenv').config();
const express = require('express');
const path = require('path');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const dbModule = require('./db');

const app = express();
const port = process.env.PORT || 3000;
const JWT_SECRET = process.env.JWT_SECRET || 'dev-secret';

app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));

function signToken(user) {
  return jwt.sign({ id: user.id, username: user.username }, JWT_SECRET, { expiresIn: '7d' });
}

function authenticateToken(req, res, next) {
  const auth = req.headers.authorization;
  if (!auth) return res.status(401).json({ error: 'Missing authorization header' });
  const parts = auth.split(' ');
  if (parts.length !== 2 || parts[0] !== 'Bearer') return res.status(401).json({ error: 'Invalid authorization format' });
  const token = parts[1];
  try {
    const payload = jwt.verify(token, JWT_SECRET);
    req.user = payload;
    next();
  } catch (err) {
    return res.status(401).json({ error: 'Invalid or expired token' });
  }
}

async function getOne(sql, params = []) {
  const rows = await dbModule.query(sql, params);
  return Array.isArray(rows) && rows.length ? rows[0] : null;
}

async function getAll(sql, params = []) {
  return await dbModule.query(sql, params);
}

async function startServer() {
  await dbModule.migrate();

  app.post('/api/auth/register', async (req, res) => {
    const { username, password } = req.body;
    if (!username || !password) return res.status(400).json({ error: 'username and password required' });
    const existing = await getOne('SELECT id FROM users WHERE username = ?', [username]);
    if (existing) return res.status(409).json({ error: 'Username already exists' });
    const hash = bcrypt.hashSync(password, 10);
    const result = await dbModule.execute('INSERT INTO users (username, password_hash) VALUES (?, ?)', [username, hash]);
    const user = { id: result.insertId, username };
    const token = signToken(user);
    res.json({ token, user });
  });

  app.post('/api/auth/login', async (req, res) => {
    const { username, password } = req.body;
    if (!username || !password) return res.status(400).json({ error: 'username and password required' });
    const row = await getOne('SELECT id, username, password_hash FROM users WHERE username = ?', [username]);
    if (!row) return res.status(401).json({ error: 'Invalid credentials' });
    const ok = bcrypt.compareSync(password, row.password_hash);
    if (!ok) return res.status(401).json({ error: 'Invalid credentials' });
    const user = { id: row.id, username: row.username };
    const token = signToken(user);
    res.json({ token, user });
  });

  app.get('/api/reviews', async (req, res) => {
    const rows = await getAll(
      'SELECT r.id, r.title, r.author, r.rating, r.review, r.user_id, u.username as author_name, r.created_at FROM reviews r LEFT JOIN users u ON r.user_id = u.id ORDER BY r.created_at DESC'
    );
    res.json(rows);
  });

  app.post('/api/reviews', authenticateToken, async (req, res) => {
    const { title, author, rating, review } = req.body;
    if (!title || !author || !rating || !review) return res.status(400).json({ error: 'All fields are required.' });
    const result = await dbModule.execute(
      'INSERT INTO reviews (title, author, rating, review, user_id, created_at) VALUES (?, ?, ?, ?, ?, NOW())',
      [title.trim(), author.trim(), Number(rating), review.trim(), req.user.id]
    );
    const newReview = await getOne(
      'SELECT r.id, r.title, r.author, r.rating, r.review, r.user_id, u.username as author_name, r.created_at FROM reviews r LEFT JOIN users u ON r.user_id = u.id WHERE r.id = ?',
      [result.insertId]
    );
    res.status(201).json(newReview);
  });

  app.put('/api/reviews/:id', authenticateToken, async (req, res) => {
    const id = Number(req.params.id);
    const existing = await getOne('SELECT * FROM reviews WHERE id = ?', [id]);
    if (!existing) return res.status(404).json({ error: 'Review not found' });
    if (existing.user_id !== req.user.id) return res.status(403).json({ error: 'Forbidden' });
    const { title, author, rating, review } = req.body;
    await dbModule.execute('UPDATE reviews SET title = ?, author = ?, rating = ?, review = ?, updated_at = NOW() WHERE id = ?', [
      title.trim(),
      author.trim(),
      Number(rating),
      review.trim(),
      id,
    ]);
    const updated = await getOne(
      'SELECT r.id, r.title, r.author, r.rating, r.review, r.user_id, u.username as author_name, r.created_at FROM reviews r LEFT JOIN users u ON r.user_id = u.id WHERE r.id = ?',
      [id]
    );
    res.json(updated);
  });

  app.delete('/api/reviews/:id', authenticateToken, async (req, res) => {
    const id = Number(req.params.id);
    const existing = await getOne('SELECT * FROM reviews WHERE id = ?', [id]);
    if (!existing) return res.status(404).json({ error: 'Review not found' });
    if (existing.user_id !== req.user.id) return res.status(403).json({ error: 'Forbidden' });
    await dbModule.execute('DELETE FROM reviews WHERE id = ?', [id]);
    res.json({ success: true });
  });

  app.get('*', (req, res) => {
    res.sendFile(path.join(__dirname, 'public', 'index.html'));
  });

  app.listen(port, () => {
    console.log(`Book Review Hub is running at http://localhost:${port}`);
  });
}

startServer().catch((error) => {
  console.error('Failed to start server:', error.message);
  process.exit(1);
});