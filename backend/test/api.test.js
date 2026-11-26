import { describe, it, after } from 'node:test';
import assert from 'node:assert/strict';
import request from 'supertest';

process.env.NODE_ENV = 'test';
process.env.SESSION_SECRET ||= 'test-session-secret-for-ci-and-local';

const { createApp } = await import('../src/server.js');
const { appPool, gmPool } = await import('../src/db.js');

const app = createApp();

after(async () => {
  await appPool.end().catch(() => {});
  await gmPool.end().catch(() => {});
});

describe('Butterfly Effect Backend API', () => {
  it('GET /healthz verifies DB and event hash chain', async () => {
    const res = await request(app).get('/healthz');
    assert.equal(res.status, 200);
    assert.equal(res.body.ok, true);
    assert.equal(res.body.db, true);
    assert.equal(res.body.chain_ok, true);
    assert.ok(res.headers['x-request-id']);
  });

  it('GET /api/openapi.json returns OpenAPI 3.0.3 spec', async () => {
    const res = await request(app).get('/api/openapi.json');
    assert.equal(res.status, 200);
    assert.equal(res.body.openapi, '3.0.3');
    assert.ok(res.body.paths['/healthz']);
    assert.ok(res.body.paths['/api/actions']);
  });

  it('POST /api/join validates input and issues access + refresh JWTs', async () => {
    const bad = await request(app).post('/api/join').send({ name: '' });
    assert.equal(bad.status, 400);
    assert.equal(bad.body.code, 'VALIDATION_ERROR');
    assert.ok(bad.body.request_id);

    const good = await request(app).post('/api/join').send({ name: `Tester_${Date.now()}` });
    assert.equal(good.status, 200);
    assert.ok(good.body.token);
    assert.ok(good.body.refreshToken);
    assert.ok(Number.isInteger(good.body.actorId));

    const refreshed = await request(app)
      .post('/api/admin/auth/refresh')
      .send({ refreshToken: good.body.refreshToken });
    assert.equal(refreshed.status, 200);
    assert.ok(refreshed.body.token);
    assert.ok(refreshed.body.refreshToken);

    const badAction = await request(app)
      .post('/api/actions')
      .set('Authorization', `Bearer ${good.body.token}`)
      .send({ action: 'fly', payload: {} });
    assert.equal(badAction.status, 400);
    assert.equal(badAction.body.code, 'VALIDATION_ERROR');

    const okAction = await request(app)
      .post('/api/actions')
      .set('Authorization', `Bearer ${good.body.token}`)
      .send({ action: 'help_harvest', payload: { place_id: 6, qty: 2 } });
    assert.equal(okAction.status, 200);
    assert.ok(okAction.body.eventId);
  });

  it('Story bookshelf, playthrough, journal, character, turn-back, export, and validator work end-to-end', async () => {
    const shelf = await request(app).get('/api/story/bookshelf');
    assert.equal(shelf.status, 200);
    assert.ok(shelf.body.scenarios.some((s) => s.scenario_key === 'mystery'));
    assert.ok(shelf.body.scenarios.some((s) => s.scenario_key === 'frost'));

    const start = await request(app)
      .post('/api/story/start')
      .send({ scenario: 'frost', trait: 'kind', guided: true, pronouns: 'they' });
    assert.equal(start.status, 200);
    const { token, branchId } = start.body;

    const charRes = await request(app)
      .get(`/api/story/character?branch_id=${branchId}`)
      .set('Authorization', `Bearer ${token}`);
    assert.equal(charRes.status, 200);
    assert.equal(charRes.body.trait, 'kind');

    const expRes = await request(app)
      .get(`/api/story/export?branch_id=${branchId}`)
      .set('Authorization', `Bearer ${token}`);
    assert.equal(expRes.status, 200);
    assert.match(expRes.headers['content-type'], /text\/html/);

    const turnBack = await request(app)
      .post('/api/story/turn-back')
      .set('Authorization', `Bearer ${token}`)
      .send({ branch_id: branchId, tick: 0, name: 'Test Edition' });
    assert.equal(turnBack.status, 201);
    assert.ok(turnBack.body.branch_id);

    const val = await request(app).get('/api/admin/validate-scenario?scenario=frost');
    assert.equal(val.status, 200);
    assert.equal(val.body.valid, true);
  });

  it('Admin observability and isolation lab endpoints work', async () => {
    const explain = await request(app).get('/api/admin/explain?fn=story_chose');
    assert.equal(explain.status, 200);
    assert.ok(Array.isArray(explain.body.plan));

    const stale = await request(app).get('/api/admin/mv-staleness');
    assert.equal(stale.status, 200);
    assert.ok(Array.isArray(stale.body.views));

    const lab = await request(app).post('/api/admin/isolation-lab').send({});
    assert.equal(lab.status, 200);
    assert.equal(lab.body.serializable.oversold, false);
  });
});
