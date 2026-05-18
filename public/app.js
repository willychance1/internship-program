const reviewsContainer = document.getElementById('reviews');
const form = document.getElementById('review-form');
const message = document.getElementById('form-message');
const authArea = document.getElementById('auth-area');
const searchInput = document.getElementById('review-search');
const filterRating = document.getElementById('review-filter-rating');
const sortSelect = document.getElementById('review-sort');

let currentUser = null;
let token = localStorage.getItem('token') || null;
let allReviews = [];
let authMode = 'login';

try {
  currentUser = localStorage.getItem('user') ? JSON.parse(localStorage.getItem('user')) : null;
} catch (error) {
  currentUser = null;
}

function setAuth(user, jwt) {
  currentUser = user;
  token = jwt;
  if (user) {
    localStorage.setItem('user', JSON.stringify(user));
  } else {
    localStorage.removeItem('user');
  }
  if (jwt) {
    localStorage.setItem('token', jwt);
  } else {
    localStorage.removeItem('token');
  }
  renderAuthArea();
  loadReviews();
}

function switchAuthMode(mode) {
  authMode = mode;
  renderAuthArea();
}

function renderAuthArea() {
  if (!authArea) return;

  if (currentUser) {
    authArea.innerHTML = `
      <div class="auth-shell">
        <div>
          <p class="auth-copy">Welcome back, <strong>${escapeHtml(currentUser.username)}</strong>. You're ready to manage your book reviews.</p>
        </div>
        <button id="logout-btn">Logout</button>
      </div>
    `;
    document.getElementById('logout-btn').addEventListener('click', () => {
      setAuth(null, null);
    });
    return;
  }

  authArea.innerHTML = `
    <div class="auth-shell">
      <div class="auth-tabs">
        <button class="auth-tab ${authMode === 'login' ? 'active' : ''}" data-mode="login">Login</button>
        <button class="auth-tab ${authMode === 'register' ? 'active' : ''}" data-mode="register">Sign up</button>
      </div>
      <div>
        <p class="auth-copy">${authMode === 'login' ? 'Sign in to post reviews and edit your own entries.' : 'Create a secure account and start sharing favorite books.'}</p>
      </div>
      <div class="auth-fields">
        <label>
          Username
          <input id="auth-username" type="text" placeholder="username" autocomplete="username" />
        </label>
        <label>
          Password
          <input id="auth-password" type="password" placeholder="password" autocomplete="current-password" />
        </label>
        ${authMode === 'register' ? `
          <label>
            Confirm password
            <input id="auth-confirm-password" type="password" placeholder="confirm password" autocomplete="new-password" />
          </label>
        ` : ''}
      </div>
      <p class="auth-error" id="auth-error"></p>
      <button id="auth-submit">${authMode === 'login' ? 'Login' : 'Create account'}</button>
    </div>
  `;

  authArea.querySelectorAll('.auth-tab').forEach((button) => {
    button.addEventListener('click', () => switchAuthMode(button.dataset.mode));
  });

  document.getElementById('auth-submit').addEventListener('click', submitAuth);
}

function showAuthError(messageText) {
  const errorField = document.getElementById('auth-error');
  if (errorField) {
    errorField.textContent = messageText;
  }
}

async function submitAuth() {
  const username = document.getElementById('auth-username').value.trim();
  const password = document.getElementById('auth-password').value;
  const confirm = authMode === 'register' ? document.getElementById('auth-confirm-password').value : '';

  if (!username || !password || (authMode === 'register' && !confirm)) {
    return showAuthError('Please complete every auth field.');
  }

  if (authMode === 'register' && password !== confirm) {
    return showAuthError('Passwords do not match.');
  }

  try {
    const endpoint = authMode === 'login' ? '/api/auth/login' : '/api/auth/register';
    const response = await fetch(endpoint, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ username, password })
    });

    const data = await response.json();
    if (!response.ok) {
      throw new Error(data.error || 'Authentication failed.');
    }

    setAuth(data.user, data.token);
    showAuthError('');
  } catch (error) {
    showAuthError(error.message);
  }
}

async function loadReviews() {
  try {
    const response = await fetch('/api/reviews');
    const reviews = await response.json();
    allReviews = Array.isArray(reviews) ? reviews : [];
    renderReviews();
    updateStats();
  } catch (error) {
    if (reviewsContainer) {
      reviewsContainer.innerHTML = '<p class="error">Unable to load reviews. Please try again later.</p>';
    }
  }
}

function getFilteredReviews() {
  let results = allReviews.slice();
  const query = searchInput?.value.trim().toLowerCase();
  const rating = filterRating?.value;
  const sortValue = sortSelect?.value;

  if (query) {
    results = results.filter((review) => {
      return [review.title, review.author, review.author_name].some((field) =>
        field && field.toLowerCase().includes(query)
      );
    });
  }

  if (rating) {
    results = results.filter((review) => String(review.rating) === rating);
  }

  if (sortValue === 'newest') {
    results.sort((a, b) => new Date(b.created_at) - new Date(a.created_at));
  } else if (sortValue === 'oldest') {
    results.sort((a, b) => new Date(a.created_at) - new Date(b.created_at));
  } else if (sortValue === 'rating_high') {
    results.sort((a, b) => b.rating - a.rating);
  } else if (sortValue === 'rating_low') {
    results.sort((a, b) => a.rating - b.rating);
  }

  return results;
}

function renderReviews() {
  if (!reviewsContainer) return;

  const results = getFilteredReviews();
  if (results.length === 0) {
    reviewsContainer.innerHTML = '<p class="empty-state">No reviews matched your search yet. Be the first to add one.</p>';
    return;
  }

  reviewsContainer.innerHTML = results.map(createReviewCard).join('');
  attachReviewButtons();
}

function updateStats() {
  const total = allReviews.length;
  const average = total ? (allReviews.reduce((sum, review) => sum + review.rating, 0) / total).toFixed(1) : '0.0';
  const mine = currentUser ? allReviews.filter((review) => review.user_id === currentUser.id).length : 0;

  const totalEl = document.getElementById('total-reviews');
  const averageEl = document.getElementById('average-rating');
  const mineEl = document.getElementById('my-reviews');

  if (totalEl) totalEl.textContent = total;
  if (averageEl) averageEl.textContent = average;
  if (mineEl) mineEl.textContent = mine;
}

function createReviewCard(review) {
  const mine = currentUser && review.user_id === currentUser.id;
  const reviewer = review.author_name ? `${escapeHtml(review.author_name)} •` : '';

  return `
    <article class="review-card" data-id="${review.id}" data-author="${escapeHtml(review.author)}" data-rating="${review.rating}">
      <div class="review-meta">
        <span><strong>${escapeHtml(review.title)}</strong></span>
        <span class="star">${'★'.repeat(review.rating)}${'☆'.repeat(5 - review.rating)}</span>
      </div>
      <p>${escapeHtml(review.review)}</p>
      <div class="review-card-footer">
        <span>${escapeHtml(review.author)} ${reviewer}</span>
        <span><small>${formatDate(review.created_at)}</small></span>
      </div>
      ${mine ? `<div style="margin-top:14px;display:flex;gap:10px;flex-wrap:wrap;"><button class="button-outline edit-btn">Edit</button><button class="button-outline delete-btn">Delete</button></div>` : ''}
    </article>
  `;
}

function attachReviewButtons() {
  document.querySelectorAll('.edit-btn').forEach((button) => button.addEventListener('click', onEdit));
  document.querySelectorAll('.delete-btn').forEach((button) => button.addEventListener('click', onDelete));
}

function escapeHtml(text) {
  return String(text)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}

form.addEventListener('submit', async (event) => {
  event.preventDefault();

  if (!token) {
    message.textContent = 'Please login to submit a review.';
    message.style.color = '#fda4af';
    return;
  }

  const title = document.getElementById('title').value.trim();
  const author = document.getElementById('author').value.trim();
  const rating = document.getElementById('rating').value;
  const review = document.getElementById('review').value.trim();

  if (!title || !author || !rating || !review) {
    message.textContent = 'Please complete every field before submitting.';
    message.style.color = '#fda4af';
    return;
  }

  try {
    const response = await fetch('/api/reviews', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer ' + token
      },
      body: JSON.stringify({ title, author, rating, review })
    });

    if (!response.ok) {
      const error = await response.json();
      throw new Error(error.error || 'Unable to submit review.');
    }

    form.reset();
    message.textContent = 'Your review has been added successfully.';
    message.style.color = '#a7f3d0';
    loadReviews();
  } catch (error) {
    message.textContent = error.message;
    message.style.color = '#fda4af';
  }
});

async function onEdit(event) {
  const card = event.target.closest('.review-card');
  const id = card.dataset.id;
  const currentTitle = card.querySelector('strong').textContent;
  const currentReview = card.querySelector('p').textContent;
  const currentAuthor = card.dataset.author || '';
  const currentRating = card.dataset.rating || '5';

  const title = prompt('Edit title', currentTitle);
  if (title === null) return;
  const author = prompt('Edit author', currentAuthor);
  if (author === null) return;
  const rating = prompt('Rating (1-5)', currentRating);
  if (rating === null) return;
  const review = prompt('Edit review text', currentReview);
  if (review === null) return;

  const ratingValue = Number(rating);
  if (!Number.isInteger(ratingValue) || ratingValue < 1 || ratingValue > 5) {
    return alert('Rating must be an integer between 1 and 5.');
  }

  try {
    const res = await fetch('/api/reviews/' + id, {
      method: 'PUT',
      headers: {
        'Content-Type': 'application/json',
        Authorization: 'Bearer ' + token
      },
      body: JSON.stringify({ title: title.trim(), author: author.trim(), rating: ratingValue, review: review.trim() })
    });

    if (!res.ok) {
      const error = await res.json();
      throw new Error(error.error || 'Update failed');
    }

    await loadReviews();
  } catch (err) {
    alert(err.message);
  }
}

async function onDelete(event) {
  const card = event.target.closest('.review-card');
  const id = card.dataset.id;
  if (!confirm('Delete this review?')) return;

  try {
    const res = await fetch('/api/reviews/' + id, {
      method: 'DELETE',
      headers: { Authorization: 'Bearer ' + token }
    });

    if (!res.ok) {
      const error = await res.json();
      throw new Error(error.error || 'Delete failed');
    }

    await loadReviews();
  } catch (err) {
    alert(err.message);
  }
}

function formatDate(value) {
  if (!value) return 'Unknown date';
  const normalized = value.replace(' ', 'T');
  const date = new Date(normalized);
  if (Number.isNaN(date.getTime())) return value;
  return date.toLocaleDateString(undefined, { year: 'numeric', month: 'short', day: 'numeric' });
}

if (searchInput) searchInput.addEventListener('input', renderReviews);
if (filterRating) filterRating.addEventListener('change', renderReviews);
if (sortSelect) sortSelect.addEventListener('change', renderReviews);

renderAuthArea();
loadReviews();
