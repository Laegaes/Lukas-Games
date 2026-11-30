// Feste Layout-Werte. Alles in "logischen Pixeln" (das Spiel wird ganzzahlig hochskaliert).
export const VIEW = { w: 640, h: 360 } as const;
export const TOPBAR_H = 24;
/** Spielfeld links, Seitenleiste (Shop/Zauber) rechts */
export const FIELD = { w: 448, h: 360 } as const;
export const SIDEBAR = { x: 448, w: 192 } as const;

/** Turm in der Mitte des Spielfelds */
export const TOWER = { x: 224, y: 196, radius: 22 } as const;

/** Portale am Rand, aus denen die Monster von allen Seiten kommen */
export const PORTALS = [
  { x: 34, y: 62 },
  { x: 414, y: 62 },
  { x: 34, y: 336 },
  { x: 414, y: 336 }
] as const;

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
