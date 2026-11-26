import { Router } from 'express';
import { z } from 'zod';
import { withAppActor } from '../db.js';
import { requireAuth } from '../auth.js';
import { validate } from '../middleware.js';

const router = Router();

const PLAYER_ACTIONS = [
  'gift', 'trade', 'steal', 'rumor', 'build',
  'hire', 'set_price', 'help_harvest', 'sabotage', 'feast',
];

const actionSchema = z.object({
  action: z.enum(PLAYER_ACTIONS),
  payload: z.record(z.unknown()),
  visibility: z.enum(['secret', 'private', 'public']).nullable().optional(),
});

router.post('/actions', requireAuth, validate(actionSchema), async (req, res) => {
  const { action, payload, visibility } = req.validated;
  const { actorId, branchId } = req.actor;
  try {
    const eventId = await withAppActor(actorId, async (client) => {
      const { rows } = await client.query(
        'SELECT apply_action($1, $2, $3, $4::jsonb, $5) AS event_id',
        [branchId, actorId, action, JSON.stringify(payload), visibility ?? null]
      );
      return rows[0].event_id;
    });
    res.json({ eventId });
  } catch (err) {
    res.status(400).json({ error: err.message, code: 'ACTION_REJECTED', request_id: req.id });
  }
});

export default router;
