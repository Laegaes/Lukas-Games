// Feste Layout-Werte. Alles in "logischen Pixeln" (das Spiel wird ganzzahlig hochskaliert).
export const VIEW = { w: 640, h: 360 } as const;
export const TOPBAR_H = 24;
/** Spielfeld links, Seitenleiste (Shop/Zauber) rechts */
export const FIELD = { w: 448, h: 360 } as const;
export const SIDEBAR = { x: 448, w: 192 } as const;

/** Turm in der Mitte des Spielfelds */
export const TOWER = { x: 224, y: 196, radius: 22 } as const;

/** Rund um den Turm ist alles Schlachtfeld: Monster erscheinen an zufaelligen Stellen am Feldrand (Ellipse). */
export const SPAWN_RING = { cx: 224, cy: 192, rx: 212, ry: 156 } as const;
export function spawnPoint(r: () => number): { x: number; y: number } {
  const a = r() * Math.PI * 2;
  return { x: SPAWN_RING.cx + Math.cos(a) * SPAWN_RING.rx, y: SPAWN_RING.cy + Math.sin(a) * SPAWN_RING.ry };
}

/** Dunkle, entsättigte Palette (Schwarz, Dunkelviolett, Dunkelgrün) */
export const PAL = {
  void: '#0b0812',
  panel: '#171226',
  panelHi: '#2a2142',
  line: '#4a3b6e',
  text: '#e8e2ff',
  dim: '#8f84b3',
  grass: ['#16221a', '#1a281e', '#1e2c22', '#142019'],
  grassTuft: '#27402c',
  path: '#2c2433',
  pathHi: '#3a3042',
  plaza: '#2a2733',
  outline: '#0b0812',
  gold: '#ffd24a',
  hp: '#e0364a',
  hpBack: '#33121a'
} as const;

export const RARITY_COLOR = {
  common: '#a8b0bd',
  rare: '#4da3ff',
  epic: '#b86bff',
  legendary: '#ffb830'
} as const;

export const FONT = '"Press Start 2P"';
export const AUTOSAVE_SECONDS = 30;
