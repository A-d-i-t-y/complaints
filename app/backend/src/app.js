const express = require('express');
const cors = require('cors');
const client = require('@prometheus-io/client');
const { validateComplaint, validateStatus } = require('./validate');

function createApp(store) {
  const app = express();
  app.use(cors());
  app.use(express.json());

  // Prometheus metrics: process stats plus a request counter
  const registry = new client.Registry();
  client.collectDefaultMetrics({ register: registry });
  const requests = new client.Counter({
    name: 'http_requests_total',
    help: 'Total HTTP requests',
    labelNames: ['method', 'status'],
    registers: [registry],
  });
  app.use((req, res, next) => {
    res.on('finish', () => requests.inc({ method: req.method, status: res.statusCode }));
    next();
  });
  app.get('/metrics', async (_req, res) => {
    res.set('Content-Type', registry.contentType);
    res.end(await registry.metrics());
  });

  app.use((req, _res, next) => {
    console.log(`${new Date().toISOString()} ${req.method} ${req.url}`);
    next();
  });

  // liveness: is the process up?
  app.get(['/health', '/api/health'], (_req, res) => res.json({ status: 'ok', uptime: process.uptime() }));

  // readiness: can it talk to its storage?
  app.get(['/ready', '/api/ready'], async (_req, res) => {
    try {
      await store.ping();
      res.json({ status: 'ready', store: store.kind });
    } catch (err) {
      res.status(503).json({ status: 'not ready', error: err.message });
    }
  });

  app.get('/api/complaints', async (req, res, next) => {
    try { res.json(await store.list(req.query.status)); } catch (e) { next(e); }
  });

  app.post('/api/complaints', async (req, res, next) => {
    try {
      const { valid, errors, value } = validateComplaint(req.body);
      if (!valid) return res.status(400).json({ errors });
      res.status(201).json(await store.create(value));
    } catch (e) { next(e); }
  });

  app.patch('/api/complaints/:id/status', async (req, res, next) => {
    try {
      const id = Number(req.params.id);
      if (!validateStatus(req.body?.status)) {
        return res.status(400).json({ errors: ['status must be open, in_progress or resolved'] });
      }
      const row = await store.updateStatus(id, req.body?.status);
      if (!row) return res.status(404).json({ error: 'complaint not found' });
      res.json(row);
    } catch (e) { next(e); }
  });

  app.delete('/api/complaints/:id', async (req, res, next) => {
    try {
      const ok = await store.remove(Number(req.params.id));
      if (!ok) return res.status(404).json({ error: 'complaint not found' });
      res.status(204).end();
    } catch (e) { next(e); }
  });

  app.use((_req, res) => res.status(404).json({ error: 'route not found' }));
  app.use((err, _req, res, _next) => {
    console.error(err);
    res.status(500).json({ error: 'internal server error' });
  });

  return app;
}

module.exports = { createApp };