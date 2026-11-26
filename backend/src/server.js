import express from 'express';
import http from 'node:http';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import helmet from 'helmet';
import 'dotenv/config';

import joinRouter from './routes/join.js';
import actionsRouter from './routes/actions.js';
import queriesRouter from './routes/queries.js';
import worldRouter from './routes/world.js';
import storyRouter from './routes/story.js';
import adminRouter from './routes/admin.js';
import { attachLiveUpdates } from './liveUpdates.js';
import { appPool, gmPool } from './db.js';
import { requestIdMiddleware, structuredLogger, errorHandler } from './middleware.js';
import { buildOpenApiSpec } from './openapi.js';

if (!process.env.SESSION_SECRET || process.env.SESSION_SECRET.length < 8) {
  console.error('SESSION_SECRET is missing or too short. Set a long random value in backend/.env');
  process.exit(1);
}

export function createApp() {
  const app = express();
  app.disable('x-powered-by');
  app.use(requestIdMiddleware);
  app.use(structuredLogger);
  app.use(express.json({ limit: '32kb' }));

  app.use(helmet({
    referrerPolicy: { policy: 'no-referrer' },
    contentSecurityPolicy: {
      directives: {
        defaultSrc: ["'self'"],
        imgSrc: ["'self'", 'data:'],
        styleSrc: ["'self'", "'unsafe-inline'"],
        scriptSrc: ["'self'"],
        connectSrc: ["'self'", 'ws:', 'wss:'],
        fontSrc: ["'self'"],
        frameAncestors: ["'none'"],
      },
    },
  }));

  const WINDOW_MS = 10_000;
  const MAX_REQ = Number(process.env.RATE_LIMIT_PER_10S || 200);
  const hits = new Map();
  app.use('/api', (req, res, next) => {
    const now = Date.now();
    const key = req.ip;
    const rec = hits.get(key);
    if (!rec || now - rec.start > WINDOW_MS) { hits.set(key, { start: now, n: 1 }); return next(); }
    rec.n += 1;
    if (rec.n > MAX_REQ) {
      return res.status(429).json({ error: 'the village needs a moment — slow down', code: 'RATE_LIMITED', request_id: req.id });
    }
    next();
  });
  setInterval(() => { const t = Date.now(); for (const [k, v] of hits) if (t - v.start > WINDOW_MS) hits.delete(k); }, 30_000).unref();

  app.get('/healthz', async (req, res) => {
    try {
      await appPool.query('SELECT 1');
      const { rows } = await gmPool.query('SELECT * FROM verify_event_chain(1)');
      const chainOk = rows.length === 0;
      res.status(chainOk ? 200 : 503).json({
        ok: chainOk,
        db: true,
        sampled_branch: 1,
        chain_ok: chainOk,
        problems: rows,
      });
    } catch {
      res.status(503).json({ ok: false, db: false, chain_ok: false });
    }
  });

  app.get('/api/health', async (req, res) => {
    try { await appPool.query('SELECT 1'); res.json({ ok: true, db: true }); }
    catch { res.status(503).json({ ok: false, db: false }); }
  });

  app.get('/api/openapi.json', (req, res) => {
    res.json(buildOpenApiSpec());
  });

  app.use('/api', joinRouter);
  app.use('/api', actionsRouter);
  app.use('/api', queriesRouter);
  app.use('/api', worldRouter);
  app.use('/api', storyRouter);
  app.use('/api/admin', adminRouter);
  app.use('/api', (req, res) => res.status(404).json({ error: 'no such endpoint', code: 'NOT_FOUND', request_id: req.id }));

  const here = path.dirname(fileURLToPath(import.meta.url));
  app.use(express.static(path.resolve(here, '../../frontend'), { extensions: ['html'] }));

  app.use(errorHandler);
  return app;
}

const isMain = process.argv[1] && path.resolve(process.argv[1]) === fileURLToPath(import.meta.url);
if (isMain) {
  const app = createApp();
  const server = http.createServer(app);
  attachLiveUpdates(server);

  const port = Number(process.env.PORT || 4000);
  server.listen(port, () => {
    console.log(`Butterfly Effect listening on http://localhost:${port}`);
  });

  for (const sig of ['SIGINT', 'SIGTERM']) {
    process.on(sig, () => { server.close(() => process.exit(0)); setTimeout(() => process.exit(0), 2000).unref(); });
  }
}
