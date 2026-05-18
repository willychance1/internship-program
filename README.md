# Book Review Hub

A presentable full-stack project with a Node.js backend, MySQL persistence, authentication, and a responsive browser frontend. Users can explore curated book reviews, register/login, and manage their own reviews.

## Features

- Browse curated book reviews
- Register and login with username/password (JWT)
- Full CRUD for reviews with ownership checks
- Search reviews by title, author, or reviewer
- Filter by rating and sort by date or score
- Live review stats including total reviews, average rating, and your contributions
- MySQL persistence via `mysql2`
- Dockerfile for containerized runs

## Setup

1. Open a terminal in the `book-review-hub` folder.
2. Install dependencies:

```bash
npm install
```

3. Run database migrations:

```bash
npm run migrate
```

4. Copy `.env.example` to `.env` and set `JWT_SECRET`.

5. Start the server:

```bash
npm start
```

6. Open `http://localhost:3000` in your browser.

## Development

Run with auto-restart using:

```bash
npm run dev
```

## Docker

Build and run the container:

```bash
docker build -t book-review-hub .
docker run -p 3000:3000 --env JWT_SECRET=your_secret book-review-hub
```

## Project structure

- `server.js` — backend Express server, authentication, and REST API
- `db.sql` — MySQL schema and migrations
- `public/` — frontend UI assets

## Notes

This demo stores data in a MySQL database configured by `.env`. For production, use a managed database and secure `JWT_SECRET`.
