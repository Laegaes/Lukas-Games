import type { CardId } from './cards';

export type Branch = 'units' | 'heroes' | 'cursor' | 'coins' | 'spells';
export const BRANCH_NAME: Record<Branch, string> = { units: 'EINHEITEN', heroes: 'HELDEN+TURM', cursor: 'CURSOR', coins: 'COINS+QUESTS', spells: 'ZAUBER+SHOP' };

/** Werte, die der Skill-Baum beeinflusst (Details und Anwendung in systems/meta.ts). */
export interface SkillStats {
  // Helden und Turm
  heroHp: number; heroDmg: number; heroSpeed: number; heroRange: number; towerHp: number; towerResist: number; towerBlock: number; aegis: number;
  // heldenspezifisch (veraendert das Verhalten)
  cloneChance: number; coneBonus: number; leech: number; skelDeath: number; archerRange: number; bounce: number;
  monkReset: number; knightBlock: number; knightStun: number; pyroDmg: number;
  // Cursor
  cursorDmg: number; cursorSpeed: number; cursorRadius: number; frenzy: number;
  // Coins und Quests
  waveCoins: number; killCoins: number; questBonus: number; masteryGain: number; freePack: number;
  // Zauber und Shop
  spellPower: number; spellCd: number; packDiscount: number; rerolls: number; spellStart: number;
}

export interface SkillDef {
  id: string; branch: Branch; name: string; desc: string;
  /** Kosten der ersten Stufe in Mastery; jede weitere Stufe x1.6 */
  base: number; max: number;
  /** Alle hier genannten Skills muessen mindestens Stufe 1 haben, bevor dieser kaufbar wird (verzweigter Baum). */
  requires?: string[];
  /** Heldenspezifischer Ast (nur Anzeige) */
  hero?: string;
  unlocks?: CardId;
  stat?: keyof SkillStats; per?: number;
}

const unlock = (card: CardId, name: string, base: number, requires: string[] | undefined, branch: Branch = 'units'): SkillDef =>
  ({ id: 'u_' + card, branch, name, desc: 'Schaltet die Karte frei', base, max: 1, requires, unlocks: card });

export const SKILLS: SkillDef[] = [
  // ---- 1. Einheiten-Freischaltung (Helden) ----
  unlock('knight', 'Ritter', 12, undefined),
  unlock('barbarian', 'Berserker', 16, undefined),
  unlock('frostmage', 'Eismagier', 30, ['u_knight']),
  unlock('ranger', 'Jägerin', 30, ['u_barbarian']),
  unlock('monk', 'Faustmeister', 70, ['u_ranger']),
  unlock('pyromancer', 'Feuerhexer', 90, ['u_frostmage']),
  unlock('priest', 'Priesterin', 90, ['u_frostmage']),
  unlock('necromancer', 'Grabrufer', 130, ['u_priest']),
  unlock('banner', 'Bannerherr', 220, ['u_monk', 'u_priest']),
  unlock('stormlord', 'Sturmlord', 300, ['u_pyromancer', 'u_banner']),

  // ---- 2. Helden-Werte, Turm, heldenspezifische Äste ----
  { id: 'hhp', branch: 'heroes', name: 'Heldenleben', desc: '+10% Held-HP', base: 6, max: 20, stat: 'heroHp', per: 0.1 },
  { id: 'hdmg', branch: 'heroes', name: 'Heldenschaden', desc: '+10% Held-Schaden', base: 8, max: 20, stat: 'heroDmg', per: 0.1 },
  { id: 'hspd', branch: 'heroes', name: 'Angriffstempo', desc: '+6% Angriffstempo', base: 14, max: 12, requires: ['hdmg'], stat: 'heroSpeed', per: 0.06 },
  { id: 'hrng', branch: 'heroes', name: 'Reichweite', desc: '+6% Fernkampf-Reichweite', base: 14, max: 10, requires: ['hspd'], stat: 'heroRange', per: 0.06 },
  { id: 'thp', branch: 'heroes', name: 'Turmleben', desc: '+15% Turm-HP', base: 6, max: 20, stat: 'towerHp', per: 0.15 },
  { id: 'tres', branch: 'heroes', name: 'Turm-Resistenz', desc: '-3% Schaden auf den Turm', base: 14, max: 12, requires: ['thp'], stat: 'towerResist', per: 0.03 },
  { id: 'tblk', branch: 'heroes', name: 'Turm-Block', desc: '+3% Chance, einen Treffer zu blocken', base: 20, max: 10, requires: ['tres'], stat: 'towerBlock', per: 0.03 },
  { id: 'aegis', branch: 'heroes', name: 'Aegis-Schild', desc: 'Schild mit 50% Turm-HP zu Beginn; beim Brechen Schockwelle (Schaden + Stun)', base: 400, max: 1, requires: ['tblk', 'tres'], stat: 'aegis', per: 1 },
  // Knappe
  { id: 'sq_copy', branch: 'heroes', hero: 'Knappe', name: 'Knappen-Kopie', desc: '+8% Chance pro Kill, dass sich ein Knappe kurz kopiert', base: 20, max: 5, requires: ['hhp'], stat: 'cloneChance', per: 0.08 },
  // Berserker
  { id: 'bb_cone', branch: 'heroes', hero: 'Berserker', name: 'Großer Kegel', desc: '+25% Kegel-Reichweite', base: 24, max: 4, requires: ['u_barbarian'], stat: 'coneBonus', per: 0.25 },
  { id: 'bb_leech', branch: 'heroes', hero: 'Berserker', name: 'Blutdurst', desc: 'Heilt bei Kills +6% Max-HP je Stufe', base: 40, max: 4, requires: ['bb_cone'], stat: 'leech', per: 0.06 },
  { id: 'bb_skel', branch: 'heroes', hero: 'Berserker', name: 'Knochenerbe', desc: 'Beschwört beim Tod ein Skelett', base: 80, max: 1, requires: ['bb_leech'], stat: 'skelDeath', per: 1 },
  // Bogner / Jägerin
  { id: 'ar_range', branch: 'heroes', hero: 'Bogner', name: 'Weitschuss', desc: '+12% Reichweite für Bogner und Jägerin', base: 20, max: 4, requires: ['hrng'], stat: 'archerRange', per: 0.12 },
  { id: 'ar_bounce', branch: 'heroes', hero: 'Bogner', name: 'Prallpfeile', desc: 'Pfeile prallen zum nächsten Gegner ab', base: 60, max: 3, requires: ['ar_range'], stat: 'bounce', per: 1 },
  // Faustmeister
  { id: 'mk_dash', branch: 'heroes', hero: 'Faustmeister', name: 'Doppelsprung', desc: 'Kill setzt den Sprung zurück', base: 70, max: 1, requires: ['u_monk'], stat: 'monkReset', per: 1 },
  // Ritter (Paladin-Rolle)
  { id: 'kn_block', branch: 'heroes', hero: 'Ritter', name: 'Schildwall', desc: '+10% Block-Chance für Ritter', base: 25, max: 5, requires: ['u_knight'], stat: 'knightBlock', per: 0.1 },
  { id: 'kn_stun', branch: 'heroes', hero: 'Ritter', name: 'Schildstoß', desc: 'Ein Block betäubt den nächsten Gegner', base: 70, max: 1, requires: ['kn_block'], stat: 'knightStun', per: 1 },
  // Feuerhexer
  { id: 'py_dmg', branch: 'heroes', hero: 'Feuerhexer', name: 'Glutkern', desc: '+30% Schaden des Feuerhexers (teuer)', base: 90, max: 4, requires: ['u_pyromancer'], stat: 'pyroDmg', per: 0.3 },

  // ---- 3. Cursor ----
  { id: 'cdm', branch: 'cursor', name: 'Cursor-Schaden', desc: '+25% Cursor-Schaden', base: 5, max: 20, stat: 'cursorDmg', per: 0.25 },
  { id: 'csp', branch: 'cursor', name: 'Cursor-Tempo', desc: '-6% Abklingzeit', base: 8, max: 12, requires: ['cdm'], stat: 'cursorSpeed', per: 0.06 },
  { id: 'crd', branch: 'cursor', name: 'Cursor-Radius', desc: '+8% Radius', base: 12, max: 8, requires: ['cdm'], stat: 'cursorRadius', per: 0.08 },
  { id: 'frenzy', branch: 'cursor', name: 'Clicking Frenzy', desc: 'Jeder 8. Treffer: dreifacher Schaden, größerer Radius', base: 60, max: 1, requires: ['csp', 'crd'], stat: 'frenzy', per: 1 },

  // ---- 4. Coins und Quests ----
  { id: 'kill', branch: 'coins', name: 'Kopfgeld', desc: '+15% Coins pro Kill', base: 6, max: 20, stat: 'killCoins', per: 0.15 },
  { id: 'inc', branch: 'coins', name: 'Wellenbonus', desc: '+15% Coins pro Welle', base: 8, max: 25, requires: ['kill'], stat: 'waveCoins', per: 0.15 },
  { id: 'qst', branch: 'coins', name: 'Questbonus', desc: '+20% Quest-Bonus', base: 14, max: 10, requires: ['kill'], stat: 'questBonus', per: 0.2 },
  { id: 'start', branch: 'coins', name: 'Meisterschaft', desc: '+10% Mastery', base: 12, max: 20, requires: ['inc'], stat: 'masteryGain', per: 0.1 },
  { id: 'freep', branch: 'coins', name: 'Gratis-Packs', desc: '+4% Chance je gekauftem Pack auf ein Gratis-Pack', base: 40, max: 10, requires: ['qst', 'inc'], stat: 'freePack', per: 0.04 },

  // ---- 5. Zauber und Shop ----
  { id: 'disc', branch: 'spells', name: 'Händlerrabatt', desc: '-3% Packpreise', base: 10, max: 10, stat: 'packDiscount', per: 0.03 },
  { id: 'rrl', branch: 'spells', name: 'Shop-Reroll', desc: '+1 Reroll pro Runde', base: 15, max: 5, requires: ['disc'], stat: 'rerolls', per: 1 },
  unlock('heal', 'Turmheilung', 12, undefined, 'spells'),
  unlock('frost', 'Frostzone', 30, ['u_heal'], 'spells'),
  unlock('shield', 'Schutzschild', 40, ['u_heal'], 'spells'),
  unlock('stun', 'Stun-Welle', 90, ['u_shield'], 'spells'),
  unlock('thunder', 'Blitzsturm', 160, ['u_frost', 'u_stun'], 'spells'),
  { id: 'spw', branch: 'spells', name: 'Zauberkraft', desc: '+15% Zauberstärke', base: 8, max: 15, stat: 'spellPower', per: 0.15 },
  { id: 'scd', branch: 'spells', name: 'Zauber-Tempo', desc: '-5% Abklingzeit', base: 12, max: 10, requires: ['spw'], stat: 'spellCd', per: 0.05 },
  { id: 'kit', branch: 'spells', name: 'Zauber-Starter', desc: 'Start mit +1 Feuerball-Karte', base: 40, max: 1, requires: ['spw'], stat: 'spellStart', per: 1 }
];
export const SKILL_BY_ID: Record<string, SkillDef> = Object.fromEntries(SKILLS.map(s => [s.id, s]));
/** Von Anfang an freigeschaltete Karten */
export const START_UNLOCKED: CardId[] = ['squire', 'archer', 'fireball'];
