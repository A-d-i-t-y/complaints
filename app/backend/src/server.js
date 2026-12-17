require('dotenv').config();
const { createApp } = require('./app');
const { createStore } = require('./store');

const PORT = process.env.PORT || 5000;

async function main() {
  const store = createStore();
  await store.init();
  const app = createApp(store);
  const server = app.listen(PORT, () => console.log(`[api] listening on port ${PORT}`));

  // graceful shutdown (important in containers / k8s)
  const shutdown = (sig) => {
    console.log(`[api] ${sig} received, shutting down`);
    server.close(() => process.exit(0));
  };
  process.on('SIGTERM', () => shutdown('SIGTERM'));
  process.on('SIGINT', () => shutdown('SIGINT'));
}

main().catch((err) => {
  console.error('[api] failed to start:', err);
  process.exit(1);
});
