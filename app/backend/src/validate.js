const CATEGORIES = ['water', 'electricity', 'wifi', 'cleaning', 'food', 'other'];
const STATUSES = ['open', 'in_progress', 'resolved'];

function validateComplaint(body = {}) {
  const errors = [];
  const title = (body.title || '').trim();
  const description = (body.description || '').trim();
  const category = body.category || 'other';
  const roomNo = (body.roomNo || '').trim();

  if (title.length < 3) errors.push('title must be at least 3 characters');
  if (title.length > 100) errors.push('title must be at most 100 characters');
  if (description.length < 5) errors.push('description must be at least 5 characters');
  if (!CATEGORIES.includes(category)) errors.push(`category must be one of: ${CATEGORIES.join(', ')}`);
  if (!roomNo) errors.push('roomNo is required');

  return { valid: errors.length === 0, errors, value: { title, description, category, roomNo } };
}

function validateStatus(status) {
  return STATUSES.includes(status);
}

module.exports = { validateComplaint, validateStatus, CATEGORIES, STATUSES };
