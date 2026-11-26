// Hidden "Under the hood" DBMS drawer: hash chain verification, EXPLAIN JSON, RLS toggle, and live isolation lab.
import { h, store } from './util.js';
import { t } from './i18n.js';

export function createHoodDrawer() {
  const drawer = h('aside#hood-drawer.drawer.hidden', {
    role: 'region',
    'aria-label': t('underTheHood'),
  });

  const out = h('pre.hood-out', 'Open any check below to inspect PostgreSQL live.');
  const hashEl = h('code.hood-hash', '—');
  let rlsMode = 'player';
  const rlsBtn = h('button.btn.sm', { type: 'button' }, t('rlsPlayer'));

  async function runChainCheck() {
    out.textContent = 'Running verify_event_chain(1) in PostgreSQL...';
    try {
      const res = await fetch('/healthz');
      const data = await res.json();
      out.textContent = JSON.stringify(data, null, 2);
    } catch (e) {
      out.textContent = `Error: ${e.message}`;
    }
  }

  async function runExplain() {
    out.textContent = 'Running EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON) for ask_why...';
    try {
      const res = await fetch('/api/admin/explain?fn=ask_why');
      const data = await res.json();
      out.textContent = JSON.stringify(data, null, 2);
    } catch (e) {
      out.textContent = `Error: ${e.message}`;
    }
  }

  async function runIsolation() {
    out.textContent = 'Running concurrent Last Loaf transactions (READ COMMITTED vs SERIALIZABLE)...';
    try {
      const res = await fetch('/api/admin/isolation-lab', { method: 'POST', headers: { 'Content-Type': 'application/json' }, body: '{}' });
      const data = await res.json();
      out.textContent = JSON.stringify(data, null, 2);
    } catch (e) {
      out.textContent = `Error: ${e.message}`;
    }
  }

  async function toggleRls() {
    rlsMode = rlsMode === 'player' ? 'villager' : 'player';
    rlsBtn.textContent = rlsMode === 'player' ? t('rlsPlayer') : t('rlsVillager');
    const branchId = store.session?.branchId || 1;
    try {
      if (rlsMode === 'player') {
        const res = await fetch(`/api/story/journal?branch_id=${branchId}`, {
          headers: store.session?.token ? { Authorization: `Bearer ${store.session.token}` } : {},
        });
        out.textContent = JSON.stringify(await res.json(), null, 2);
      } else {
        const res = await fetch(`/api/story/npc-memory/2?branch_id=${branchId}`);
        out.textContent = JSON.stringify(await res.json(), null, 2);
      }
    } catch (e) {
      out.textContent = `Error: ${e.message}`;
    }
  }

  rlsBtn.onclick = toggleRls;

  const closeBtn = h('button.btn.sm.ghost', { type: 'button', 'aria-label': 'Close drawer' }, '✕');
  closeBtn.onclick = () => drawer.classList.add('hidden');

  drawer.replaceChildren(
    h('div.drawer-head', h('h3', t('underTheHood')), closeBtn),
    h('div.hood-row', h('span', 'Latest event hash: '), hashEl),
    h('div.hood-actions',
      h('button.btn.sm', { type: 'button', onclick: runChainCheck }, t('verifyChain')),
      h('button.btn.sm', { type: 'button', onclick: runExplain }, t('explainAskWhy')),
      h('button.btn.sm', { type: 'button', onclick: runIsolation }, t('isolationLab')),
      rlsBtn
    ),
    out
  );

  function updateHash(hashHex) {
    hashEl.textContent = hashHex ? String(hashHex).slice(0, 24) + '…' : '—';
  }

  function toggle() {
    drawer.classList.toggle('hidden');
  }

  return { el: drawer, toggle, updateHash };
}
