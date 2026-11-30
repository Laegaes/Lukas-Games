export type QuestMetric = 'basicOpened' | 'packs' | 'kills' | 'wave' | 'spells' | 'heroes' | 'bosses' | 'rare';
export interface QuestDef { id: string; name: string; metric: QuestMetric; target: number; income: number; gems: number }

/** Quests laufen ueber alle Schlachten. Jede erfuellte Quest erhoeht dauerhaft das Einkommen (Start-Coins im Shop). */
export const QUESTS: QuestDef[] = [
  { id: 'b2', name: 'Öffne 2 Basic-Packs', metric: 'basicOpened', target: 2, income: 1, gems: 0 },
  { id: 'k25', name: 'Besiege 25 Monster', metric: 'kills', target: 25, income: 1, gems: 0 },
  { id: 'w4', name: 'Erreiche Welle 4', metric: 'wave', target: 4, income: 1, gems: 1 },
  { id: 'p10', name: 'Öffne 10 Packs', metric: 'packs', target: 10, income: 1, gems: 0 },
  { id: 's3', name: 'Wirke 3 Zauber', metric: 'spells', target: 3, income: 1, gems: 1 },
  { id: 'h5', name: 'Habe 5 Helden gleichzeitig', metric: 'heroes', target: 5, income: 1, gems: 0 },
  { id: 'k150', name: 'Besiege 150 Monster', metric: 'kills', target: 150, income: 1, gems: 2 },
  { id: 'w8', name: 'Erreiche Welle 8', metric: 'wave', target: 8, income: 1, gems: 2 },
  { id: 'r1', name: 'Ziehe eine epische Karte', metric: 'rare', target: 1, income: 1, gems: 1 },
  { id: 'p40', name: 'Öffne 40 Packs', metric: 'packs', target: 40, income: 2, gems: 2 },
  { id: 'boss1', name: 'Besiege einen Boss', metric: 'bosses', target: 1, income: 2, gems: 5 },
  { id: 'k800', name: 'Besiege 800 Monster', metric: 'kills', target: 800, income: 2, gems: 3 },
  { id: 'h12', name: 'Habe 12 Helden gleichzeitig', metric: 'heroes', target: 12, income: 2, gems: 3 },
  { id: 'boss3', name: 'Besiege 3 Bosse', metric: 'bosses', target: 3, income: 3, gems: 8 }
];
