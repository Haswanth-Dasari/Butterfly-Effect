import { Router } from 'express';
import { z } from 'zod';
import { gmPool, appPool, withAppActor } from '../db.js';
import { requireAuth, issueToken, issueRefreshToken, verifyRefreshToken } from '../auth.js';
import { validate } from '../middleware.js';

const router = Router();

const authSchema = z.object({
  username: z.string().trim().min(3).max(64),
  password: z.string().min(6).max(128),
});

const refreshSchema = z.object({
  refreshToken: z.string().min(10),
});

router.get('/explain', async (req, res, next) => {
  try {
    const fn = String(req.query.fn || '').trim();
    const branchId = Number(req.query.branch_id || 1);
    const actorId = Number(req.query.actor_id || 1);
    if (!fn) return res.status(400).json({ error: 'fn query parameter is required', code: 'VALIDATION_ERROR', request_id: req.id });
    const { rows } = await gmPool.query(
      'SELECT explain_hot_function($1, $2, $3) AS plan',
      [fn, branchId, actorId]
    );
    res.json({ fn, plan: rows[0]?.plan ?? null });
  } catch (err) {
    if (err.message && err.message.includes('unsupported function')) {
      return res.status(400).json({ error: err.message, code: 'VALIDATION_ERROR', request_id: req.id });
    }
    next(err);
  }
});

router.get('/slow-queries', async (req, res, next) => {
  try {
    const { rows } = await gmPool.query('SELECT * FROM v_slow_queries');
    res.json({ queries: rows });
  } catch (err) {
    next(err);
  }
});

router.get('/mv-staleness', async (req, res, next) => {
  try {
    const { rows } = await gmPool.query('SELECT * FROM mv_staleness()');
    res.json({ views: rows });
  } catch (err) {
    next(err);
  }
});

router.get('/bitemporal', async (req, res, next) => {
  try {
    const branchId = Number(req.query.branch_id || 1);
    const tick = Number(req.query.tick ?? 0);
    const asOf = req.query.as_of ? new Date(String(req.query.as_of)) : new Date();
    const { rows } = await gmPool.query(
      'SELECT * FROM village_belief_as_of($1, $2, $3)',
      [branchId, tick, asOf]
    );
    res.json({ branch_id: branchId, tick, as_of: asOf.toISOString(), entities: rows });
  } catch (err) {
    next(err);
  }
});

router.post('/isolation-lab', async (req, res, next) => {
  const runPair = async (isolation) => {
    await gmPool.query('SELECT lab_reset_loaves(1)');
    const c1 = await gmPool.connect();
    const c2 = await gmPool.connect();
    let sold = 0;
    let serializationFailures = 0;
    try {
      const attempt = async (client) => {
        try {
          await client.query(`BEGIN ISOLATION LEVEL ${isolation}`);
          const r = await client.query('SELECT lab_buy_loaf_naive(0.05) AS bought');
          await client.query('COMMIT');
          if (r.rows[0]?.bought) sold += 1;
        } catch (e) {
          await client.query('ROLLBACK').catch(() => {});
          if (e.code === '40001') serializationFailures += 1;
          else throw e;
        }
      };
      await Promise.all([attempt(c1), attempt(c2)]);
      const { rows } = await gmPool.query('SELECT qty FROM lab_loaf WHERE id = 1');
      const finalQty = rows[0]?.qty ?? 0;
      return {
        isolation,
        initial_qty: 1,
        sold,
        final_qty: finalQty,
        serialization_failures: serializationFailures,
        oversold: sold > 1,
      };
    } finally {
      c1.release();
      c2.release();
    }
  };

  try {
    const readCommitted = await runPair('READ COMMITTED');
    const serializable = await runPair('SERIALIZABLE');
    res.json({ read_committed: readCommitted, serializable });
  } catch (err) {
    next(err);
  }
});

router.post('/auth/register', validate(authSchema), async (req, res, next) => {
  try {
    const { username, password } = req.validated;
    const { rows } = await gmPool.query(
      'SELECT register_user($1, $2) AS user_id',
      [username, password]
    );
    res.status(201).json({ user_id: rows[0].user_id, username });
  } catch (err) {
    if (err.code === '23505') return res.status(409).json({ error: 'username already taken', code: 'CONFLICT', request_id: req.id });
    next(err);
  }
});

router.post('/auth/login', validate(authSchema), async (req, res, next) => {
  try {
    const { username, password } = req.validated;
    const { rows } = await appPool.query(
      'SELECT authenticate_user($1, $2) AS user_id',
      [username, password]
    );
    const uid = rows[0]?.user_id ?? null;
    if (!uid) return res.status(401).json({ error: 'invalid credentials', code: 'UNAUTHORIZED', request_id: req.id });
    res.json({
      user_id: uid,
      username,
      token: issueToken(null, 1, uid),
      refreshToken: issueRefreshToken(null, 1, uid),
    });
  } catch (err) {
    next(err);
  }
});

router.post('/auth/refresh', validate(refreshSchema), async (req, res) => {
  try {
    const claim = verifyRefreshToken(req.validated.refreshToken);
    res.json({
      token: issueToken(claim.actorId, claim.branchId, claim.userId ?? null),
      refreshToken: issueRefreshToken(claim.actorId, claim.branchId, claim.userId ?? null),
    });
  } catch {
    res.status(401).json({ error: 'invalid or expired refresh token', code: 'UNAUTHORIZED', request_id: req.id });
  }
});

router.get('/journal/search', requireAuth, async (req, res, next) => {
  try {
    const branchId = Number(req.query.branch_id || req.actor.branchId || 1);
    const q = String(req.query.q || '').trim();
    if (!q) return res.json({ results: [] });
    const rows = await withAppActor(req.actor.actorId, async (client) => {
      const { rows } = await client.query('SELECT * FROM search_journal($1, $2)', [branchId, q]);
      return rows;
    });
    res.json({ results: rows });
  } catch (err) {
    next(err);
  }
});

router.get('/validate-scenario', async (req, res, next) => {
  try {
    const scenario = String(req.query.scenario || 'mystery').trim();
    const { rows } = await gmPool.query('SELECT * FROM validate_scenario($1)', [scenario]);
    res.json({ scenario, valid: !rows.some((r) => r.severity === 'error'), issues: rows });
  } catch (err) {
    next(err);
  }
});

export default router;
