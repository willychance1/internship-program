-- ============================================
-- SCHEMA MIGRATIONS TABLE
-- Tracks executed migrations
-- ============================================
CREATE TABLE IF NOT EXISTS schema_migrations (
  id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(255) NOT NULL UNIQUE,
  applied_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================
-- USERS TABLE (Enhanced)
-- Core user data with profile information
-- ============================================
CREATE TABLE IF NOT EXISTS users (
  id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(100) NOT NULL UNIQUE,
  email VARCHAR(100) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(255),
  bio TEXT,
  profile_image_url VARCHAR(500),
  cover_image_url VARCHAR(500),
  phone VARCHAR(20),
  location VARCHAR(255),
  website VARCHAR(255),
  preferred_language VARCHAR(50) DEFAULT 'English',
  theme_preference ENUM('light', 'dark', 'system') DEFAULT 'system',
  two_factor_enabled BOOLEAN DEFAULT FALSE,
  account_status ENUM('active', 'suspended', 'deleted') DEFAULT 'active',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  last_login DATETIME
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);
CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);
CREATE INDEX IF NOT EXISTS idx_users_created_at ON users(created_at);

-- ============================================
-- USER PREFERENCES TABLE
-- Personalized user settings
-- ============================================
CREATE TABLE IF NOT EXISTS user_preferences (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL UNIQUE,
  notifications_email BOOLEAN DEFAULT TRUE,
  notifications_due_books BOOLEAN DEFAULT TRUE,
  notifications_recommendations BOOLEAN DEFAULT TRUE,
  notifications_social BOOLEAN DEFAULT TRUE,
  max_checkouts INT DEFAULT 10,
  preferred_genres VARCHAR(500),
  reading_speed VARCHAR(50),
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================
-- BOOKS/EBOOKS TABLE
-- Comprehensive catalog with metadata
-- ============================================
CREATE TABLE IF NOT EXISTS books (
  id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  author VARCHAR(255) NOT NULL,
  isbn VARCHAR(20) UNIQUE,
  isbn13 VARCHAR(20) UNIQUE,
  genre VARCHAR(100),
  subgenre VARCHAR(100),
  publisher VARCHAR(255),
  publication_date DATE,
  edition VARCHAR(100),
  language VARCHAR(50) DEFAULT 'English',
  pages INT,
  word_count INT,
  description LONGTEXT,
  cover_image_url VARCHAR(500),
  cover_image_file_path VARCHAR(500),
  book_type ENUM('physical', 'ebook', 'audiobook', 'both') DEFAULT 'physical',
  is_bestseller BOOLEAN DEFAULT FALSE,
  is_featured BOOLEAN DEFAULT FALSE,
  average_rating DECIMAL(3, 2) DEFAULT 0.00,
  rating_count INT DEFAULT 0,
  review_count INT DEFAULT 0,
  download_count INT DEFAULT 0,
  maturity_rating ENUM('all_ages', 'teen', 'adult') DEFAULT 'all_ages',
  series_id INT,
  book_series_number INT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_books_title ON books(title);
CREATE INDEX IF NOT EXISTS idx_books_author ON books(author);
CREATE INDEX IF NOT EXISTS idx_books_isbn ON books(isbn);
CREATE INDEX IF NOT EXISTS idx_books_genre ON books(genre);
CREATE INDEX IF NOT EXISTS idx_books_is_featured ON books(is_featured);
CREATE INDEX IF NOT EXISTS idx_books_average_rating ON books(average_rating);

-- ============================================
-- BOOK SERIES TABLE
-- Track book series and sequences
-- ============================================
CREATE TABLE IF NOT EXISTS book_series (
  id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  author VARCHAR(255) NOT NULL,
  description TEXT,
  cover_image_url VARCHAR(500),
  total_books INT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================
-- EBOOK FILES TABLE
-- Store ebook file information
-- ============================================
CREATE TABLE IF NOT EXISTS ebook_files (
  id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  file_format ENUM('pdf', 'epub', 'mobi', 'azw3', 'txt') NOT NULL,
  file_path VARCHAR(500) NOT NULL,
  file_size INT,
  uploaded_by INT,
  is_approved BOOLEAN DEFAULT FALSE,
  download_count INT DEFAULT 0,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE,
  FOREIGN KEY (uploaded_by) REFERENCES users(id)
) ENGINE=InnoDB;

-- ============================================
-- BOOK COPIES TABLE
-- Individual physical book copies
-- ============================================
CREATE TABLE IF NOT EXISTS book_copies (
  id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  copy_number INT NOT NULL,
  barcode VARCHAR(50) UNIQUE,
  status ENUM('available', 'checked_out', 'reserved', 'damaged', 'lost', 'maintenance') DEFAULT 'available',
  location VARCHAR(100),
  condition ENUM('new', 'good', 'fair', 'poor') DEFAULT 'good',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE,
  UNIQUE KEY unique_book_copy (book_id, copy_number)
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_book_copies_book_id ON book_copies(book_id);
CREATE INDEX IF NOT EXISTS idx_book_copies_status ON book_copies(status);

-- ============================================
-- CHECKOUTS TABLE
-- Track library book checkouts and returns
-- ============================================
CREATE TABLE IF NOT EXISTS checkouts (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  book_copy_id INT,
  book_id INT NOT NULL,
  ebook_file_id INT,
  checkout_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  due_date DATETIME NOT NULL,
  return_date DATETIME,
  late_fees DECIMAL(10, 2) DEFAULT 0.00,
  renewal_count INT DEFAULT 0,
  status ENUM('active', 'returned', 'overdue') DEFAULT 'active',
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_copy_id) REFERENCES book_copies(id),
  FOREIGN KEY (book_id) REFERENCES books(id),
  FOREIGN KEY (ebook_file_id) REFERENCES ebook_files(id)
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_checkouts_user_id ON checkouts(user_id);
CREATE INDEX IF NOT EXISTS idx_checkouts_book_id ON checkouts(book_id);
CREATE INDEX IF NOT EXISTS idx_checkouts_status ON checkouts(status);
CREATE INDEX IF NOT EXISTS idx_checkouts_due_date ON checkouts(due_date);

-- ============================================
-- RESERVATIONS TABLE
-- Book reservations and waitlist
-- ============================================
CREATE TABLE IF NOT EXISTS reservations (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  book_id INT NOT NULL,
  reservation_date DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  expiration_date DATETIME,
  queue_position INT,
  priority ENUM('normal', 'high') DEFAULT 'normal',
  status ENUM('pending', 'notified', 'ready', 'cancelled') DEFAULT 'pending',
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_reservations_user_id ON reservations(user_id);
CREATE INDEX IF NOT EXISTS idx_reservations_book_id ON reservations(book_id);
CREATE INDEX IF NOT EXISTS idx_reservations_status ON reservations(status);

-- ============================================
-- READING PROGRESS TABLE
-- Track user reading progress on ebooks
-- ============================================
CREATE TABLE IF NOT EXISTS reading_progress (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  book_id INT NOT NULL,
  ebook_file_id INT,
  pages_read INT DEFAULT 0,
  total_pages INT,
  percentage_complete DECIMAL(5, 2) DEFAULT 0.00,
  current_location VARCHAR(255),
  last_read DATETIME,
  total_reading_time INT DEFAULT 0,
  reading_streaks INT DEFAULT 0,
  bookmarks TEXT,
  highlights TEXT,
  notes TEXT,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE,
  FOREIGN KEY (ebook_file_id) REFERENCES ebook_files(id),
  UNIQUE KEY unique_user_book (user_id, book_id)
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_reading_progress_user_id ON reading_progress(user_id);

-- ============================================
-- READING LISTS TABLE
-- User's reading status tracking
-- ============================================
CREATE TABLE IF NOT EXISTS reading_lists (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  book_id INT NOT NULL,
  status ENUM('want_to_read', 'reading', 'completed', 'abandoned', 'on_hold') DEFAULT 'want_to_read',
  list_type ENUM('reading_list', 'wishlist', 'favorites', 'custom') DEFAULT 'reading_list',
  date_added DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  date_started DATETIME,
  date_completed DATETIME,
  priority ENUM('low', 'medium', 'high') DEFAULT 'medium',
  personal_notes TEXT,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE,
  UNIQUE KEY unique_user_book (user_id, book_id)
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_reading_lists_user_id ON reading_lists(user_id);
CREATE INDEX IF NOT EXISTS idx_reading_lists_status ON reading_lists(status);

-- ============================================
-- BOOK RATINGS & REVIEWS TABLE
-- User ratings and detailed reviews
-- ============================================
CREATE TABLE IF NOT EXISTS book_reviews (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  book_id INT NOT NULL,
  rating TINYINT NOT NULL CHECK (rating >= 1 AND rating <= 5),
  review_title VARCHAR(255),
  review_text LONGTEXT,
  helpful_count INT DEFAULT 0,
  unhelpful_count INT DEFAULT 0,
  spoiler_warning BOOLEAN DEFAULT FALSE,
  verified_purchase BOOLEAN DEFAULT FALSE,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE,
  UNIQUE KEY unique_user_book_review (user_id, book_id)
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_book_reviews_book_id ON book_reviews(book_id);
CREATE INDEX IF NOT EXISTS idx_book_reviews_user_id ON book_reviews(user_id);
CREATE INDEX IF NOT EXISTS idx_book_reviews_rating ON book_reviews(rating);

-- ============================================
-- REVIEWS TABLE (Legacy)
-- Original review system
-- ============================================
CREATE TABLE IF NOT EXISTS reviews (
  id INT AUTO_INCREMENT PRIMARY KEY,
  title VARCHAR(255) NOT NULL,
  author VARCHAR(255) NOT NULL,
  rating TINYINT NOT NULL CHECK (rating >= 1 AND rating <= 5),
  review TEXT NOT NULL,
  user_id INT,
  book_id INT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE SET NULL,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_reviews_user_id ON reviews(user_id);
CREATE INDEX IF NOT EXISTS idx_reviews_book_id ON reviews(book_id);

-- ============================================
-- READING GOALS TABLE
-- Annual reading challenges
-- ============================================
CREATE TABLE IF NOT EXISTS reading_goals (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  goal_year INT NOT NULL,
  target_books INT DEFAULT 12,
  target_pages INT DEFAULT 3650,
  books_completed INT DEFAULT 0,
  pages_read INT DEFAULT 0,
  goal_status ENUM('active', 'completed', 'abandoned') DEFAULT 'active',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  completed_at DATETIME,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  UNIQUE KEY unique_user_year (user_id, goal_year)
) ENGINE=InnoDB;

-- ============================================
-- WISHLISTS TABLE
-- Books users want to read/library to add
-- ============================================
CREATE TABLE IF NOT EXISTS wishlists (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  book_id INT NOT NULL,
  list_name VARCHAR(100) DEFAULT 'Default',
  date_added DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  priority ENUM('low', 'medium', 'high') DEFAULT 'medium',
  notes TEXT,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_wishlists_user_id ON wishlists(user_id);
CREATE INDEX IF NOT EXISTS idx_wishlists_book_id ON wishlists(book_id);

-- ============================================
-- FAVORITES TABLE
-- User's favorite books
-- ============================================
CREATE TABLE IF NOT EXISTS favorites (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  book_id INT NOT NULL,
  date_added DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE,
  UNIQUE KEY unique_user_book_fav (user_id, book_id)
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_favorites_user_id ON favorites(user_id);

-- ============================================
-- NOTIFICATIONS TABLE
-- User alerts and reminders
-- ============================================
CREATE TABLE IF NOT EXISTS notifications (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  type ENUM('due_soon', 'overdue', 'book_available', 'review_reminder', 'recommendation', 'system', 'friend_activity') DEFAULT 'system',
  title VARCHAR(255) NOT NULL,
  message LONGTEXT,
  related_book_id INT,
  related_user_id INT,
  action_url VARCHAR(500),
  is_read BOOLEAN DEFAULT FALSE,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (related_book_id) REFERENCES books(id) ON DELETE SET NULL,
  FOREIGN KEY (related_user_id) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON notifications(user_id);
CREATE INDEX IF NOT EXISTS idx_notifications_is_read ON notifications(is_read);

-- ============================================
-- READING STATISTICS TABLE
-- User reading analytics
-- ============================================
CREATE TABLE IF NOT EXISTS reading_stats (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  stat_year INT NOT NULL,
  total_books_read INT DEFAULT 0,
  total_pages_read INT DEFAULT 0,
  total_ebooks_read INT DEFAULT 0,
  average_rating DECIMAL(3, 2) DEFAULT 0.00,
  favorite_genre VARCHAR(100),
  favorite_author VARCHAR(255),
  total_reading_hours INT DEFAULT 0,
  reading_speed_wpm INT DEFAULT 0,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  UNIQUE KEY unique_user_year_stats (user_id, stat_year)
) ENGINE=InnoDB;

-- ============================================
-- SOCIAL FOLLOWING TABLE
-- User network and follows
-- ============================================
CREATE TABLE IF NOT EXISTS user_follows (
  id INT AUTO_INCREMENT PRIMARY KEY,
  follower_id INT NOT NULL,
  following_id INT NOT NULL,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (follower_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (following_id) REFERENCES users(id) ON DELETE CASCADE,
  UNIQUE KEY unique_follow (follower_id, following_id)
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_follows_follower ON user_follows(follower_id);
CREATE INDEX IF NOT EXISTS idx_follows_following ON user_follows(following_id);

-- ============================================
-- RECOMMENDATIONS TABLE
-- Personalized book recommendations
-- ============================================
CREATE TABLE IF NOT EXISTS recommendations (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  book_id INT NOT NULL,
  recommended_by INT,
  reason ENUM('reading_history', 'genre_match', 'rating', 'friends', 'trending', 'similar_author') DEFAULT 'reading_history',
  score DECIMAL(5, 2) DEFAULT 0.00,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE,
  FOREIGN KEY (recommended_by) REFERENCES users(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_recommendations_user_id ON recommendations(user_id);

-- ============================================
-- USER ACTIVITY LOG TABLE
-- Track user interactions for analytics
-- ============================================
CREATE TABLE IF NOT EXISTS user_activity_log (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  activity_type ENUM('book_view', 'book_checkout', 'book_return', 'review_created', 'review_updated', 'book_rated', 'bookmark_added', 'highlight_added', 'search', 'login', 'logout') DEFAULT 'login',
  book_id INT,
  details JSON,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE SET NULL
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_activity_user_id ON user_activity_log(user_id);
CREATE INDEX IF NOT EXISTS idx_activity_type ON user_activity_log(activity_type);

-- ============================================
-- BADGES & ACHIEVEMENTS TABLE
-- Gamification elements
-- ============================================
CREATE TABLE IF NOT EXISTS badges (
  id INT AUTO_INCREMENT PRIMARY KEY,
  badge_name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT,
  icon_url VARCHAR(500),
  badge_type ENUM('achievement', 'milestone', 'social') DEFAULT 'achievement',
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

-- ============================================
-- USER BADGES TABLE
-- Badges earned by users
-- ============================================
CREATE TABLE IF NOT EXISTS user_badges (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT NOT NULL,
  badge_id INT NOT NULL,
  earned_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (user_id) REFERENCES users(id) ON DELETE CASCADE,
  FOREIGN KEY (badge_id) REFERENCES badges(id) ON DELETE CASCADE,
  UNIQUE KEY unique_user_badge (user_id, badge_id)
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_user_badges_user_id ON user_badges(user_id);

-- ============================================
-- BOOK RATINGS SUMMARY TABLE
-- Aggregate rating data for performance
-- ============================================
CREATE TABLE IF NOT EXISTS book_rating_summary (
  id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL UNIQUE,
  total_ratings INT DEFAULT 0,
  five_star INT DEFAULT 0,
  four_star INT DEFAULT 0,
  three_star INT DEFAULT 0,
  two_star INT DEFAULT 0,
  one_star INT DEFAULT 0,
  average_rating DECIMAL(3, 2) DEFAULT 0.00,
  updated_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (book_id) REFERENCES books(id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- ============================================
-- SEARCH HISTORY TABLE
-- Track user searches for recommendations
-- ============================================
CREATE TABLE IF NOT EXISTS search_history (
  id INT AUTO_INCREMENT PRIMARY KEY,
  user_id INT,
  search_query VARCHAR(500) NOT NULL,
  search_type ENUM('books', 'authors', 'genres') DEFAULT 'books',
  result_count INT,
  created_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_search_history_user_id ON search_history(user_id);

-- ============================================
-- GENRES TABLE
-- Master genre list
-- ============================================
CREATE TABLE IF NOT EXISTS genres (
  id INT AUTO_INCREMENT PRIMARY KEY,
  genre_name VARCHAR(100) NOT NULL UNIQUE,
  description TEXT,
  icon_url VARCHAR(500),
  book_count INT DEFAULT 0
) ENGINE=InnoDB;

-- ============================================
-- AUTHORS TABLE
-- Master author list with profiles
-- ============================================
CREATE TABLE IF NOT EXISTS authors (
  id INT AUTO_INCREMENT PRIMARY KEY,
  author_name VARCHAR(255) NOT NULL UNIQUE,
  bio LONGTEXT,
  profile_image_url VARCHAR(500),
  birth_date DATE,
  nationality VARCHAR(100),
  website VARCHAR(255),
  book_count INT DEFAULT 0,
  average_rating DECIMAL(3, 2) DEFAULT 0.00
) ENGINE=InnoDB;

CREATE INDEX IF NOT EXISTS idx_authors_name ON authors(author_name);

-- ============================================
-- VIEWS FOR ANALYTICS
-- ============================================

-- Overall library statistics
CREATE VIEW IF NOT EXISTS library_stats AS
SELECT
  COUNT(DISTINCT b.id) AS total_books,
  COUNT(DISTINCT u.id) AS total_users,
  COUNT(DISTINCT c.id) AS total_checkouts,
  COUNT(DISTINCT b_r.id) AS total_reviews,
  ROUND(AVG(b_r.rating), 2) AS average_library_rating
FROM books b
CROSS JOIN users u
LEFT JOIN checkouts c ON 1=1
LEFT JOIN book_reviews b_r ON 1=1;

-- User reading statistics view
CREATE VIEW IF NOT EXISTS user_reading_stats AS
SELECT
  u.id,
  u.username,
  COUNT(DISTINCT rl.book_id) AS books_in_lists,
  COUNT(DISTINCT CASE WHEN rl.status = 'completed' THEN rl.book_id END) AS books_completed,
  COUNT(DISTINCT rp.book_id) AS ebooks_reading,
  ROUND(AVG(CASE WHEN br.rating IS NOT NULL THEN br.rating END), 2) AS average_rating_given,
  COUNT(DISTINCT br.id) AS reviews_written,
  COUNT(DISTINCT uf.following_id) AS following_count,
  COUNT(DISTINCT uf2.follower_id) AS follower_count
FROM users u
LEFT JOIN reading_lists rl ON u.id = rl.user_id
LEFT JOIN reading_progress rp ON u.id = rp.user_id
LEFT JOIN book_reviews br ON u.id = br.user_id
LEFT JOIN user_follows uf ON u.id = uf.follower_id
LEFT JOIN user_follows uf2 ON u.id = uf2.following_id
GROUP BY u.id, u.username;

-- Popular books view
CREATE VIEW IF NOT EXISTS popular_books AS
SELECT
  b.id,
  b.title,
  b.author,
  b.average_rating,
  b.rating_count,
  b.review_count,
  b.download_count,
  COUNT(DISTINCT rl.user_id) AS wishlist_count,
  COUNT(DISTINCT c.user_id) AS checkout_count
FROM books b
LEFT JOIN reading_lists rl ON b.id = rl.book_id AND rl.status = 'want_to_read'
LEFT JOIN checkouts c ON b.id = c.book_id AND c.status = 'active'
GROUP BY b.id, b.title, b.author, b.average_rating, b.rating_count, b.review_count, b.download_count
ORDER BY b.average_rating DESC, b.rating_count DESC;
GROUP BY u.id, u.username;