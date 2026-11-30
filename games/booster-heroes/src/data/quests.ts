export type QuestMetric = 'packs' | 'kills' | 'wave' | 'spells' | 'heroes' | 'rare' | 'cursor';
export interface QuestDef { id: string; name: string; metric: QuestMetric; target: number; bonus: number }

/** Jede erfüllte Quest erhöht das Coin-Einkommen dauerhaft fuer den Run. */
export const QUESTS: QuestDef[] = [
  { id: 'p5', name: 'Öffne 5 Packs', metric: 'packs', target: 5, bonus: 0.1 },
  { id: 'p20', name: 'Öffne 20 Packs', metric: 'packs', target: 20, bonus: 0.2 },
  { id: 'p50', name: 'Öffne 50 Packs', metric: 'packs', target: 50, bonus: 0.4 },
  { id: 'k50', name: 'Besiege 50 Monster', metric: 'kills', target: 50, bonus: 0.1 },
  { id: 'k300', name: 'Besiege 300 Monster', metric: 'kills', target: 300, bonus: 0.3 },
  { id: 'w5', name: 'Erreiche Welle 5', metric: 'wave', target: 5, bonus: 0.1 },
  { id: 'w10', name: 'Erreiche Welle 10', metric: 'wave', target: 10, bonus: 0.2 },
  { id: 'w20', name: 'Erreiche Welle 20', metric: 'wave', target: 20, bonus: 0.4 },
  { id: 's3', name: 'Wirke 3 Zauber', metric: 'spells', target: 3, bonus: 0.1 },
  { id: 's15', name: 'Wirke 15 Zauber', metric: 'spells', target: 15, bonus: 0.2 },
  { id: 'h8', name: 'Habe 8 Helden gleichzeitig', metric: 'heroes', target: 8, bonus: 0.15 },
  { id: 'r1', name: 'Ziehe eine epische Karte', metric: 'rare', target: 1, bonus: 0.15 },
  { id: 'c200', name: 'Triff 200x mit dem Cursor', metric: 'cursor', target: 200, bonus: 0.15 }
];
