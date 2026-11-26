// i18n scaffold: all UI strings centralized in one place for easy localization.
export const STRINGS = {
  en: {
    appTitle: 'Butterfly Effect',
    endDay: 'End day',
    leave: 'Leave',
    underTheHood: 'Under the hood',
    settings: 'Settings',
    verifyChain: 'Verify hash chain',
    explainAskWhy: 'Explain Ask Why SQL',
    isolationLab: 'Run Isolation Lab',
    rlsPlayer: 'Your view (RLS: player_role)',
    rlsVillager: 'Villager memory (NPC witness)',
    textSize: 'Reader text size',
    soundLabel: 'Ambient & bell sound',
    reducedMotion: 'Reduce motion',
    language: 'Language',
    exportEdition: 'Export Your Edition (HTML)',
  },
};

let currentLang = localStorage.getItem('butterfly.lang') || 'en';

export function setLang(lang) {
  if (STRINGS[lang]) {
    currentLang = lang;
    localStorage.setItem('butterfly.lang', lang);
  }
}

export function getLang() {
  return currentLang;
}

export function t(key) {
  return STRINGS[currentLang]?.[key] ?? STRINGS.en[key] ?? key;
}
