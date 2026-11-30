import type { CardId } from './cards';

export type Branch = 'units' | 'heroes' | 'cursor' | 'coins' | 'spells';
export const BRANCH_NAME: Record<Branch, string> = { units: 'EINHEITEN', heroes: 'HELDEN', cursor: 'CURSOR', coins: 'COINS', spells: 'ZAUBER+SHOP' };

export interface SkillDef {
  id: string; branch: Branch; name: string; desc: string;
  base: number; max: number;
  /** Freischaltung dieser Karte (max = 1) */
  unlocks?: CardId;
  /** Effekt pro Stufe (siehe mods in systems/meta.ts) */
  stat?: keyof SkillStats; per?: number;
}
export interface SkillStats {
  heroHp: number; heroDmg: number; towerHp: number; cursorDmg: number; cursorSpeed: number; cursorRadius: number;
  income: number; startCoins: number; questBonus: number; killCoins: number; spellPower: number; spellCd: number;
  packDiscount: number; rerolls: number; spellStart: number;
}

const unlock = (card: CardId, name: string, base: number, branch: Branch = 'units'): SkillDef =>
  ({ id: 'u_' + card, branch, name, desc: 'Schaltet die Karte frei', base, max: 1, unlocks: card });

export const SKILLS: SkillDef[] = [
  // Einheiten-Freischaltung (Helden)
  unlock('knight', 'Ritter', 12), unlock('barbarian', 'Berserker', 16), unlock('ranger', 'Jägerin', 30), unlock('frostmage', 'Eismagier', 30),
  unlock('monk', 'Faustmeister', 70), unlock('pyromancer', 'Feuerhexer', 90), unlock('priest', 'Priesterin', 90),
  unlock('necromancer', 'Grabrufer', 130), unlock('stormlord', 'Sturmlord', 300), unlock('banner', 'Bannerherr', 220),
  // Helden-Werte
  { id: 'hhp', branch: 'heroes', name: 'Heldenleben', desc: '+10% Held-HP', base: 6, max: 20, stat: 'heroHp', per: 0.1 },
  { id: 'hdmg', branch: 'heroes', name: 'Heldenschaden', desc: '+10% Held-Schaden', base: 8, max: 20, stat: 'heroDmg', per: 0.1 },
  { id: 'thp', branch: 'heroes', name: 'Turmleben', desc: '+15% Turm-HP', base: 6, max: 20, stat: 'towerHp', per: 0.15 },
  // Cursor
  { id: 'cdm', branch: 'cursor', name: 'Cursor-Schaden', desc: '+25% Cursor-Schaden', base: 5, max: 20, stat: 'cursorDmg', per: 0.25 },
  { id: 'csp', branch: 'cursor', name: 'Cursor-Tempo', desc: '-6% Abklingzeit', base: 8, max: 12, stat: 'cursorSpeed', per: 0.06 },
  { id: 'crd', branch: 'cursor', name: 'Cursor-Radius', desc: '+8% Radius', base: 12, max: 8, stat: 'cursorRadius', per: 0.08 },
  // Coins & Quests
  { id: 'inc', branch: 'coins', name: 'Einkommen', desc: '+12% Coins/Sek.', base: 5, max: 25, stat: 'income', per: 0.12 },
  { id: 'start', branch: 'coins', name: 'Startcoins', desc: '+8 Startcoins', base: 8, max: 20, stat: 'startCoins', per: 8 },
  { id: 'kill', branch: 'coins', name: 'Kopfgeld', desc: '+15% Coins pro Kill', base: 10, max: 20, stat: 'killCoins', per: 0.15 },
  { id: 'qst', branch: 'coins', name: 'Questbonus', desc: '+20% Quest-Wirkung', base: 14, max: 10, stat: 'questBonus', per: 0.2 },
  // Zauber & Shop
  unlock('heal', 'Turmheilung', 12, 'spells'), unlock('frost', 'Frostzone', 30, 'spells'), unlock('shield', 'Schutzschild', 40, 'spells'),
  unlock('stun', 'Stun-Welle', 90, 'spells'), unlock('thunder', 'Blitzsturm', 160, 'spells'),
  { id: 'spw', branch: 'spells', name: 'Zauberkraft', desc: '+15% Zauberstärke', base: 8, max: 15, stat: 'spellPower', per: 0.15 },
  { id: 'scd', branch: 'spells', name: 'Zauber-Tempo', desc: '-5% Abklingzeit', base: 12, max: 10, stat: 'spellCd', per: 0.05 },
  { id: 'disc', branch: 'spells', name: 'Händlerrabatt', desc: '-3% Packpreise', base: 10, max: 10, stat: 'packDiscount', per: 0.03 },
  { id: 'rrl', branch: 'spells', name: 'Shop-Reroll', desc: '+1 Reroll pro Run', base: 15, max: 5, stat: 'rerolls', per: 1 },
  { id: 'kit', branch: 'spells', name: 'Zauber-Starter', desc: 'Start mit +1 Feuerball-Karte', base: 40, max: 1, stat: 'spellStart', per: 1 }
];
export const SKILL_BY_ID: Record<string, SkillDef> = Object.fromEntries(SKILLS.map(s => [s.id, s]));
/** Von Anfang an freigeschaltete Karten */
export const START_UNLOCKED: CardId[] = ['squire', 'archer', 'fireball'];
