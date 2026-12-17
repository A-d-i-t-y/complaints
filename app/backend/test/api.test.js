const test = require('node:test');
const assert = require('node:assert');
const { validateComplaint } = require('../src/validate');
const { createMemoryStore } = require('../src/store');
const { createApp } = require('../src/app');

test('validateComplaint rejects short title', () => {
  const r = validateComplaint({ title: 'ab', description: 'valid description', roomNo: '101' });
  assert.strictEqual(r.valid, false);
});

test('validateComplaint accepts valid input', () => {
  const r = validateComplaint({ title: 'No water', description: 'Tap is dry since morning', category: 'water', roomNo: 'B-204' });
  assert.strictEqual(r.valid, true);
});

test('API: create, list, update, delete', async () => {
  const app = createApp(createMemoryStore());
  const server = app.listen(0);
  const base = `http://127.0.0.1:${server.address().port}`;
  const json = { 'Content-Type': 'application/json' };

  try {
    let res = await fetch(`${base}/api/complaints`, {
      method: 'POST', headers: json,
      body: JSON.stringify({ title: 'WiFi down', description: 'No internet in block A', category: 'wifi', roomNo: 'A-12' }),
    });
    assert.strictEqual(res.status, 201);
    const created = await res.json();

    res = await fetch(`${base}/api/complaints`);
    assert.strictEqual((await res.json()).length, 1);

    res = await fetch(`${base}/api/complaints/${created.id}/status`, {
      method: 'PATCH', headers: json, body: JSON.stringify({ status: 'resolved' }),
    });
    assert.strictEqual((await res.json()).status, 'resolved');

    res = await fetch(`${base}/api/complaints/${created.id}`, { method: 'DELETE' });
    assert.strictEqual(res.status, 204);

    res = await fetch(`${base}/health`);
    assert.strictEqual((await res.json()).status, 'ok');
  } finally {
    server.close();
  }
});
