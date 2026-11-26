// Settings panel: text size, sound, reduced motion, language, and printable edition export.
import { h, store } from './util.js';
import { sound } from './sound.js';
import { t, getLang, setLang } from './i18n.js';

export function createSettingsPanel() {
  const panel = h('aside#settings-panel.drawer.hidden', {
    role: 'region',
    'aria-label': t('settings'),
  });

  const savedSize = localStorage.getItem('butterfly.textSize') || '16px';
  document.documentElement.style.setProperty('--reader-size', savedSize);

  const sizeSelect = h('select', {
    'aria-label': t('textSize'),
    onchange: (e) => {
      document.documentElement.style.setProperty('--reader-size', e.target.value);
      localStorage.setItem('butterfly.textSize', e.target.value);
    },
  },
  h('option', { value: '15px', selected: savedSize === '15px' }, 'Compact (15px)'),
  h('option', { value: '16px', selected: savedSize === '16px' }, 'Standard (16px)'),
  h('option', { value: '18px', selected: savedSize === '18px' }, 'Large (18px)'),
  h('option', { value: '20px', selected: savedSize === '20px' }, 'Extra Large (20px)'));

  const motionCheck = h('input', {
    type: 'checkbox',
    checked: localStorage.getItem('butterfly.reducedMotion') === '1',
    onchange: (e) => {
      document.body.classList.toggle('reduce-motion', e.target.checked);
      localStorage.setItem('butterfly.reducedMotion', e.target.checked ? '1' : '0');
    },
  });
  if (motionCheck.checked) document.body.classList.add('reduce-motion');

  const langSelect = h('select', {
    'aria-label': t('language'),
    onchange: (e) => setLang(e.target.value),
  }, h('option', { value: 'en', selected: getLang() === 'en' }, 'English (en)'));

  const soundBtn = h('button.btn.sm', {
    type: 'button',
    onclick: () => {
      sound.toggle?.();
    },
  }, t('soundLabel'));

  const exportBtn = h('button.btn.sm.primary', {
    type: 'button',
    onclick: () => {
      const branchId = store.session?.branchId || 1;
      window.open(`/api/story/export?branch_id=${branchId}`, '_blank', 'noopener');
    },
  }, t('exportEdition'));

  const closeBtn = h('button.btn.sm.ghost', { type: 'button', 'aria-label': 'Close settings' }, '✕');
  closeBtn.onclick = () => panel.classList.add('hidden');

  panel.replaceChildren(
    h('div.drawer-head', h('h3', t('settings')), closeBtn),
    h('div.settings-grid',
      h('label', t('textSize'), sizeSelect),
      h('label', t('language'), langSelect),
      h('label.check-row', motionCheck, ' ', t('reducedMotion')),
      h('div.hood-actions', soundBtn, exportBtn)
    )
  );

  return {
    el: panel,
    toggle: () => panel.classList.toggle('hidden'),
  };
}
