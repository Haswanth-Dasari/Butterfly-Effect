// The Reckoning: after the story ends, the village lays out the whole chain, including what you never saw.
import { h } from './util.js';
import { api, flavor } from './api.js';
import { modal } from './ui.js';
import { iconSvg } from './narrate.js';

export async function openReckoning() {
  const body = h('div.reck', h('div.skeleton'), h('div.skeleton', { style: { width: '70%' } }));
  const close = modal(h('div.reck-modal', h('div.reck-k', 'The Reckoning'), h('h2', 'You asked the village why.'), h('p.sub', 'This is what it remembers, including what you never saw.'), body,
    h('div.modal-actions', h('button.btn', { onclick: () => close() }, 'Close'))));
  try {
    const lines = await api.storyReckoning();
    body.replaceChildren(...lines.map((l, i) => h('div.reck-line', { class: l.who, style: { animationDelay: `${i * 160}ms` } },
      h('div.reck-day', `Day ${l.tick}`, h('span.reck-who', l.who === 'you' ? 'what you did' : 'what happened')), h('p', l.text))),
      h('div.reck-end', iconSvg('ask', 18), 'And that is the whole of it. The village remembers.'));
  } catch (err) { body.replaceChildren(h('div.cold', flavor(err))); }
}
