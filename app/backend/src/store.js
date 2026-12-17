const { Pool } = require('pg');

// ---------- In-memory store (used when DATABASE_URL is not set) ----------
function createMemoryStore() {
  let items = [];
  let nextId = 1;
  return {
    kind: 'memory',
    async init() {},
    async ping() { return true; },
    async list(status) {
      const rows = status ? items.filter((c) => c.status === status) : items;
      return [...rows].sort((a, b) => b.id - a.id);
    },
    async create(data) {
      const now = new Date().toISOString();
      const row = { id: nextId++, ...data, status: 'open', createdAt: now, updatedAt: now };
      items.push(row);
      return row;
    },
    async updateStatus(id, status) {
      const row = items.find((c) => c.id === id);
      if (!row) return null;
      row.status = status;
      row.updatedAt = new Date().toISOString();
      return row;
    },
    async remove(id) {
      const before = items.length;
      items = items.filter((c) => c.id !== id);
      return items.length < before;
    },
  };
}

// ---------- PostgreSQL store ----------
function createPgStore(connectionString) {
  const pool = new Pool({ connectionString });
  const map = (r) => ({
    id: r.id, title: r.title, description: r.description, category: r.category,
    roomNo: r.room_no, status: r.status, createdAt: r.created_at, updatedAt: r.updated_at,
  });

  return {
    kind: 'postgres',
    async init() {
      // retry because DB may not be ready yet (useful when DB starts alongside the API)
      const maxTries = 15;
      for (let i = 1; i <= maxTries; i++) {
        try {
          await pool.query(`
            CREATE TABLE IF NOT EXISTS complaints (
              id SERIAL PRIMARY KEY,
              title VARCHAR(100) NOT NULL,
              description TEXT NOT NULL,
              category VARCHAR(30) NOT NULL DEFAULT 'other',
              room_no VARCHAR(20) NOT NULL,
              status VARCHAR(20) NOT NULL DEFAULT 'open',
              created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
              updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
            )`);
          console.log('[db] connected and table ready');
          return;
        } catch (err) {
          console.log(`[db] not ready (try ${i}/${maxTries}): ${err.message}`);
          if (i === maxTries) throw err;
          await new Promise((r) => setTimeout(r, 2000));
        }
      }
    },
    async ping() { await pool.query('SELECT 1'); return true; },
    async list(status) {
      const { rows } = status
        ? await pool.query('SELECT * FROM complaints WHERE status=$1 ORDER BY id DESC', [status])
        : await pool.query('SELECT * FROM complaints ORDER BY id DESC');
      return rows.map(map);
    },
    async create({ title, description, category, roomNo }) {
      const { rows } = await pool.query(
        'INSERT INTO complaints (title, description, category, room_no) VALUES ($1,$2,$3,$4) RETURNING *',
        [title, description, category, roomNo]
      );
      return map(rows[0]);
    },
    async updateStatus(id, status) {
      const { rows } = await pool.query(
        'UPDATE complaints SET status=$1, updated_at=NOW() WHERE id=$2 RETURNING *', [status, id]);
      return rows[0] ? map(rows[0]) : null;
    },
    async remove(id) {
      const { rowCount } = await pool.query('DELETE FROM complaints WHERE id=$1', [id]);
      return rowCount > 0;
    },
  };
}

function createStore() {
  const url = process.env.DATABASE_URL;
  if (!url) {
    console.log('[db] DATABASE_URL not set -> using in-memory store (data resets on restart)');
    return createMemoryStore();
  }
  return createPgStore(url);
}

module.exports = { createStore, createMemoryStore };
