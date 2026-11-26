import { Router } from 'express';
import { withAppActor, withGm } from '../db.js';
import { requireAuth, issueToken } from '../auth.js';

const router = Router();

// Stories that exist now, and the ones that are planned (shown as locked cards in the UI).
const COMING_SOON = [
  { key: 'drama', title: 'The Newcomer\u2019s Inheritance', genre: 'Drama', tagline: 'A failing farm, a secret debt, and three families who each want something.', locked: true },
  { key: 'survival', title: 'The Long Winter', genre: 'Survival', tagline: 'The harvest failed. The granary will not last until spring. Someone has to decide who eats.', locked: true },
];

// GET /api/story/scenarios — public: the story shelf.
router.get('/story/scenarios', async (req, res, next) => {
  try {
    const rows = await withGm(async (client) => {
      const r = await client.query(
        `SELECT scenario_key AS key, title, genre, tagline, slice_end_day FROM scenario ORDER BY scenario_key`);
      return r.rows.map((s) => ({ ...s, locked: false }));
    });
    res.json([...rows, ...COMING_SOON]);
  } catch (err) {
    next(err);
  }
});

// POST /api/story/start { scenario, trait, guided, pronouns } — public: begins a private playthrough.
router.post('/story/start', async (req, res) => {
  const { scenario, trait, guided, pronouns } = req.body || {};
  if (typeof scenario !== 'string' || !['kind', 'sharp', 'quiet'].includes(trait)) {
    return res.status(400).json({ error: 'scenario and trait (kind|sharp|quiet) are required' });
  }
  const pr = ['she', 'he', 'they'].includes(pronouns) ? pronouns : 'they';
  try {
    const out = await withGm(async (client) => {
      const r = await client.query('SELECT start_playthrough($1, $2, $3, $4) AS r', [scenario, trait, !!guided, pr]);
      return r.rows[0].r;
    });
    res.json({ token: issueToken(out.actor_id, out.branch_id), actorId: out.actor_id, branchId: out.branch_id });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/story/scene — everything for one screen of the story (scenes on offer, meters, history).
router.get('/story/scene', requireAuth, async (req, res) => {
  const { actorId, branchId } = req.actor;
  const scene = await withAppActor(actorId, async (client) => {
    const r = await client.query('SELECT story_scene($1, $2) AS s', [branchId, actorId]);
    return r.rows[0].s;
  });
  if (!scene) return res.status(404).json({ error: 'no story in progress' });
  res.json(scene);
});

// POST /api/story/choose { beat, option }
router.post('/story/choose', requireAuth, async (req, res) => {
  const { beat, option } = req.body || {};
  if (typeof beat !== 'string' || typeof option !== 'string') return res.status(400).json({ error: 'beat and option are required' });
  const { actorId, branchId } = req.actor;
  try {
    const out = await withAppActor(actorId, async (client) => {
      const r = await client.query('SELECT story_choose($1, $2, $3, $4) AS r', [branchId, actorId, beat, option]);
      return r.rows[0].r;
    });
    res.json(out);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/story/board — the player's case board (seven links and the clues found).
router.get('/story/board', requireAuth, async (req, res) => {
  const { actorId, branchId } = req.actor;
  const board = await withAppActor(actorId, async (client) => (await client.query('SELECT story_board($1, $2) AS b', [branchId, actorId])).rows[0].b);
  res.json(board);
});

// GET /api/story/reckoning — the whole causal chain, including what you never saw. Only once the story has ended.
router.get('/story/reckoning', requireAuth, async (req, res) => {
  const { actorId, branchId } = req.actor;
  try {
    const lines = await withAppActor(actorId, async (client) => (await client.query('SELECT story_reckoning($1, $2) AS r', [branchId, actorId])).rows[0].r);
    res.json(lines);
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

// GET /api/story/compass — guidance (only if the player turned it on).
router.get('/story/compass', requireAuth, async (req, res) => {
  const { actorId, branchId } = req.actor;
  const c = await withAppActor(actorId, async (client) => (await client.query('SELECT story_compass($1, $2) AS c', [branchId, actorId])).rows[0].c);
  res.json(c);
});

// POST /api/story/guidance { guided } — switch the Compass on or off at any time.
router.post('/story/guidance', requireAuth, async (req, res) => {
  const { actorId, branchId } = req.actor;
  const guided = !!req.body?.guided;
  await withGm(async (client) => {
    await client.query('UPDATE playthrough SET guided = $3 WHERE branch_id = $1 AND actor_id = $2', [branchId, actorId, guided]);
  });
  res.json({ guided });
});

router.get('/story/journal/search', requireAuth, async (req, res, next) => {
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

router.get('/actors/search', async (req, res, next) => {
  try {
    const q = String(req.query.q || '').trim();
    if (!q) return res.json({ actors: [] });
    const { rows } = await withGm((client) => client.query('SELECT * FROM search_actors_fuzzy($1, 10)', [q]));
    res.json({ actors: rows });
  } catch (err) {
    next(err);
  }
});

router.get('/story/bookshelf', async (req, res, next) => {
  try {
    const { rows } = await withGm((client) => client.query('SELECT * FROM story_bookshelf()'));
    res.json({ scenarios: rows });
  } catch (err) {
    next(err);
  }
});

router.get('/story/chapters/:scenarioKey', async (req, res, next) => {
  try {
    const { rows } = await withGm((client) =>
      client.query('SELECT * FROM story_chapters($1)', [String(req.params.scenarioKey)])
    );
    res.json({ chapters: rows });
  } catch (err) {
    next(err);
  }
});

router.get('/story/journal', requireAuth, async (req, res, next) => {
  try {
    const branchId = Number(req.query.branch_id || req.actor.branchId || 1);
    const rows = await withAppActor(req.actor.actorId, async (client) => {
      const { rows } = await client.query(
        'SELECT * FROM story_journal_entries($1, $2)',
        [branchId, req.actor.actorId]
      );
      return rows;
    });
    res.json({ entries: rows });
  } catch (err) {
    next(err);
  }
});

router.get('/story/character', requireAuth, async (req, res, next) => {
  try {
    const branchId = Number(req.query.branch_id || req.actor.branchId || 1);
    const sheet = await withAppActor(req.actor.actorId, async (client) => {
      const { rows } = await client.query(
        'SELECT story_character_sheet($1, $2) AS sheet',
        [branchId, req.actor.actorId]
      );
      return rows[0]?.sheet;
    });
    res.json(sheet);
  } catch (err) {
    next(err);
  }
});

router.get('/story/npc-memory/:npcId', async (req, res, next) => {
  try {
    const branchId = Number(req.query.branch_id || 1);
    const npcId = Number(req.params.npcId);
    const { rows } = await withGm((client) =>
      client.query('SELECT * FROM npc_memory($1, $2)', [branchId, npcId])
    );
    res.json({ npc_id: npcId, memories: rows });
  } catch (err) {
    next(err);
  }
});

router.post('/story/turn-back', requireAuth, async (req, res, next) => {
  try {
    const branchId = Number(req.body?.branch_id || req.actor.branchId || 1);
    const tick = Number(req.body?.tick ?? 0);
    if (!Number.isInteger(tick) || tick < 0) {
      return res.status(400).json({ error: 'tick must be a non-negative integer', code: 'VALIDATION_ERROR', request_id: req.id });
    }
    const name = String(req.body?.name || `Page ${tick} Edition`).slice(0, 80);
    const { rows } = await withGm((client) =>
      client.query('SELECT story_turn_back($1, $2, $3) AS edition', [branchId, tick, name])
    );
    res.status(201).json(rows[0].edition);
  } catch (err) {
    next(err);
  }
});

router.get('/story/editions', async (req, res, next) => {
  try {
    const branchId = Number(req.query.branch_id || 1);
    const { rows } = await withGm((client) =>
      client.query('SELECT * FROM story_editions($1)', [branchId])
    );
    res.json({ editions: rows });
  } catch (err) {
    next(err);
  }
});

function escHtml(s) {
  return String(s ?? '')
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

router.get('/story/export', requireAuth, async (req, res, next) => {
  try {
    const branchId = Number(req.query.branch_id || req.actor.branchId || 1);
    const actorId = req.actor.actorId;
    const out = await withGm(async (client) => {
      const ptRows = (await client.query(
        'SELECT p.*, s.title AS scenario_title, s.tagline FROM playthrough p JOIN scenario s ON s.scenario_key = p.scenario_key WHERE p.branch_id = $1',
        [branchId]
      )).rows;
      const pt = ptRows[0];
      if (!pt) return null;
      const jRows = (await client.query('SELECT * FROM story_journal_entries($1, $2)', [branchId, actorId])).rows;
      const recRows = await client.query('SELECT story_reckoning($1, $2) AS rec', [branchId, actorId])
        .then((r) => r.rows)
        .catch(() => [{ rec: null }]);
      return { pt, jRows, rec: recRows[0]?.rec };
    });
    if (!out) return res.status(404).json({ error: 'playthrough not found', code: 'NOT_FOUND', request_id: req.id });
    const { pt, jRows, rec } = out;

    const entriesHtml = jRows.map((e) => (
      `<article class="entry ${escHtml(e.entry_kind)}">` +
      `<div class="meta">Day ${e.tick} · ${escHtml(e.entry_kind)}</div>` +
      `<h3>${escHtml(e.title)}</h3><p>${escHtml(e.body)}</p></article>`
    )).join('\n');

    const unseenHtml = rec?.unseen?.length
      ? `<h2>What You Never Saw</h2><ul>${rec.unseen.map((u) => `<li><strong>Day ${u.tick}:</strong> ${escHtml(u.text || u.kind)}</li>`).join('')}</ul>`
      : '';

    const html = `<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>${escHtml(pt.scenario_title)} — Your Edition</title>
<style>
  body { font-family: Georgia, serif; max-width: 68ch; margin: 3rem auto; padding: 0 1.5rem; line-height: 1.65; color: #1f1b16; }
  h1, h2, h3 { font-weight: normal; }
  .tagline { font-style: italic; color: #5c5346; margin-bottom: 2rem; }
  .entry { border-left: 2px solid #c9b99b; padding-left: 1rem; margin: 1.25rem 0; }
  .meta { font-size: 0.85rem; color: #6e6253; text-transform: uppercase; letter-spacing: 0.05em; }
  @media print { body { margin: 1.5cm; } .entry { break-inside: avoid; } }
</style></head><body>
<h1>${escHtml(pt.scenario_title)}</h1>
<p class="tagline">${escHtml(pt.tagline)}</p>
<p><strong>Edition:</strong> Branch #${branchId} · <strong>Temperament:</strong> ${escHtml(pt.trait)} (${escHtml(pt.pronouns)})</p>
<hr>
<h2>Chronicle &amp; Margin Journal</h2>
${entriesHtml || '<p>No entries recorded yet.</p>'}
${unseenHtml}
</body></html>`;

    res.setHeader('Content-Type', 'text/html; charset=utf-8');
    res.setHeader('Content-Disposition', `inline; filename="butterfly-edition-${branchId}.html"`);
    res.send(html);
  } catch (err) {
    next(err);
  }
});

export default router;
