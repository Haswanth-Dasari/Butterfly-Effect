import { Router } from 'express';
import { z } from 'zod';
import { withGm } from '../db.js';
import { issueToken, issueRefreshToken } from '../auth.js';
import { validate } from '../middleware.js';

const router = Router();

const joinSchema = z.object({
  name: z.string().trim().min(1, 'name is required').max(64),
  branchId: z.number().int().positive().optional(),
});

router.post('/join', validate(joinSchema), async (req, res) => {
  const { name, branchId } = req.validated;
  const branch = branchId ?? 1;
  try {
    const { rows } = await withGm((client) =>
      client.query('SELECT join_village($1, $2) AS actor_id', [branch, name])
    );
    const actorId = rows[0].actor_id;
    const token = issueToken(actorId, branch);
    const refreshToken = issueRefreshToken(actorId, branch);
    res.json({ token, refreshToken, actorId, branchId: branch });
  } catch (err) {
    res.status(400).json({ error: err.message, code: 'JOIN_FAILED', request_id: req.id });
  }
});

export default router;
