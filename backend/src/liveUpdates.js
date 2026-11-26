import { WebSocketServer } from 'ws';
import jwt from 'jsonwebtoken';
import 'dotenv/config';
import { createListenerClient, gmPool } from './db.js';

/**
 * Relays db/procedures/13_live_updates.sql's pg_notify('world_updates', ...)
 * to connected browsers over WebSocket — only to actors who witnessed that event.
 * Supports reconnect catch-up via `?since_event_id=<cursor>`.
 */
export function attachLiveUpdates(httpServer) {
  const wss = new WebSocketServer({ server: httpServer, path: '/ws' });

  /** @type {Map<import('ws').WebSocket, {actorId: number, branchId: number}>} */
  const clients = new Map();

  wss.on('connection', async (socket, req) => {
    const url = new URL(req.url, 'http://localhost');
    const token = url.searchParams.get('token');
    let claim;
    try {
      claim = jwt.verify(token, process.env.SESSION_SECRET);
      clients.set(socket, { actorId: claim.actorId, branchId: claim.branchId });
    } catch {
      socket.close(4001, 'invalid or missing token');
      return;
    }
    socket.on('close', () => clients.delete(socket));

    const sinceRaw = url.searchParams.get('since_event_id');
    if (sinceRaw !== null && /^\d+$/.test(sinceRaw)) {
      const sinceId = Number(sinceRaw);
      try {
        const { rows } = await gmPool.query(
          `SELECT e.branch_id, e.event_id, e.tick, e.action_type, e.payload
             FROM event e
             JOIN event_witness w ON w.branch_id = e.branch_id AND w.event_id = e.event_id
            WHERE e.branch_id = $1
              AND w.actor_id = $2
              AND e.event_id > $3
            ORDER BY e.event_id ASC
            LIMIT 100`,
          [claim.branchId, claim.actorId, sinceId]
        );
        for (const r of rows) {
          if (socket.readyState === socket.OPEN) {
            socket.send(JSON.stringify({ type: 'event', catchup: true, ...r }));
          }
        }
      } catch (err) {
        console.error('live-updates catchup error', err.message);
      }
    }
  });

  let listener;
  const startListener = (attempt = 0) => {
    listener = createListenerClient();
    listener.on('notification', (m) => onNotification(m).catch((e) => console.error('live-updates relay error', e.message)));
    listener.on('error', (err) => { console.error('live-updates listener error', err.message); });
    listener.on('end', () => setTimeout(() => startListener(Math.min(attempt + 1, 6)), Math.min(10000, 500 * 2 ** attempt)));
    listener.connect().then(() => { attempt = 0; return listener.query('LISTEN world_updates'); })
      .catch((err) => { console.error('live-updates connect failed', err.message); listener.end().catch(() => {}); });
  };

  async function onNotification(msg) {
    let update;
    try {
      update = JSON.parse(msg.payload);
    } catch {
      return;
    }
    const { branch_id, event_id } = update;

    const candidateActorIds = [...clients.values()]
      .filter((c) => c.branchId === branch_id)
      .map((c) => c.actorId);
    if (candidateActorIds.length === 0) return;

    const { rows } = await gmPool.query(
      'SELECT actor_id FROM event_witness WHERE branch_id = $1 AND event_id = $2 AND actor_id = ANY($3::int[])',
      [branch_id, event_id, candidateActorIds]
    );
    const witnessed = new Set(rows.map((r) => r.actor_id));
    if (witnessed.size === 0) return;

    const payload = JSON.stringify({ type: 'event', ...update });
    for (const [socket, claim] of clients) {
      if (claim.branchId === branch_id && witnessed.has(claim.actorId) && socket.readyState === socket.OPEN) {
        socket.send(payload);
      }
    }
  }

  startListener();
  return wss;
}
