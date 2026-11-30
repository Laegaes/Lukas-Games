import { CARD_IDS, HERO_IDS, HEROES, PACKS, type CardId, type HeroId, type PackId } from '../data/cards';
import { AUTOSAVE_SECONDS } from '../data/config';
import { BALANCE, heroUpgradeCost, skillCost } from '../data/balance';
import { ENEMY_IDS, type EnemyId } from '../data/enemies';
import { SHOP_UPGRADES } from '../data/shop';
import { SKILLS, SKILL_BY_ID, START_UNLOCKED, type SkillStats } from '../data/skills';
import type { BagItem, Offer } from './shop';

export interface CardRecord { found: boolean; foil: boolean; pulls: number }

/** Dauerhafter Fortschritt ueber Schlachten hinweg. */
export interface MetaState {
  v: 2;
  /** Einkommen: so viele Coins hat man zu Beginn jeder Vorbereitung (waechst ueber Quests) */
  income: number;
  /** Coins in der aktuellen Vorbereitung (uebrige Coins verfallen mit der Schlacht) */
  coins: number;
  /** Gems: aus Boxen, fuer Shop- und Helden-Upgrades */
  gems: number;
  mastery: number;
  totalMastery: number;
  skills: Record<string, number>;
  shopLevels: Record<string, number>;
  heroLevels: Record<string, number>;
  cards: Record<string, CardRecord>;
  bestiary: Record<string, { seen: boolean; kills: number }>;
  /** Anzahl besiegter Kapitel-Bosse (hoechstes geschlagene Kapitel) */
  cleared: number;
  chapter: number;
  bestWave: Record<number, number>;
  /** Quest-Fortschritt ueber alle Schlachten */
  qp: Record<string, number>;
  questsDone: Record<string, boolean>;
  /** aktuelle Vorbereitung */
  prepActive: boolean;
  offers: Offer[];
  rerollsUsed: number;
  /** gekaufte Packs, die zu Schlachtbeginn aufs Feld gelegt werden */
  bag: BagItem[];
  runs: number;
  settings: { sound: boolean };
  savedAt: number;
}

export const SAVE_KEY = 'pack-legends-save-v2';

export function createMeta(): MetaState {
  const cards: Record<string, CardRecord> = {};
  CARD_IDS.forEach(id => { cards[id] = { found: false, foil: false, pulls: 0 }; });
  const bestiary: Record<string, { seen: boolean; kills: number }> = {};
  ENEMY_IDS.forEach(id => { bestiary[id] = { seen: false, kills: 0 }; });
  return {
    v: 2, income: BALANCE.startIncome, coins: BALANCE.startIncome, gems: 0, mastery: 0, totalMastery: 0,
    skills: {}, shopLevels: {}, heroLevels: {}, cards, bestiary, cleared: 0, chapter: 1, bestWave: {}, qp: {}, questsDone: {},
    prepActive: false, offers: [], rerollsUsed: 0, bag: [], runs: 0, settings: { sound: true }, savedAt: Date.now()
  };
}

export const skillLevel = (m: MetaState, id: string): number => m.skills[id] ?? 0;

/** Ist die Karte fuer Packs freigeschaltet (Startkarte oder per Skill-Baum)? */
export function isUnlocked(m: MetaState, card: CardId): boolean {
  if (START_UNLOCKED.includes(card)) return true;
  const sk = SKILLS.find(s => s.unlocks === card);
  return !!sk && skillLevel(m, sk.id) > 0;
}
export const packUnlocked = (m: MetaState, id: PackId): boolean => m.cleared >= PACKS[id].unlockClears;
export const nextSkillCost = (m: MetaState, id: string): number => skillCost(SKILL_BY_ID[id].base, skillLevel(m, id));

export type SkillState = 'bought' | 'available' | 'locked';
export function skillState(m: MetaState, id: string): SkillState {
  const def = SKILL_BY_ID[id];
  if (skillLevel(m, id) >= def.max) return 'bought';
  return (def.requires ?? []).every(r => skillLevel(m, r) > 0) ? 'available' : 'locked';
}
export const missingRequirements = (m: MetaState, id: string): string[] => (SKILL_BY_ID[id].requires ?? []).filter(r => skillLevel(m, r) === 0).map(r => SKILL_BY_ID[r].name);

export function buySkill(m: MetaState, id: string): boolean {
  const def = SKILL_BY_ID[id]; if (!def) return false;
  if (skillState(m, id) !== 'available') return false;
  const cost = nextSkillCost(m, id);
  if (m.mastery < cost) return false;
  m.mastery -= cost; m.skills[id] = skillLevel(m, id) + 1;
  return true;
}

/** Aus Skill-Stufen abgeleitete Werte, die eine Schlacht beim Start einfriert. */
export interface Mods extends SkillStats { }
/** Additiv (Standard 0): Chancen, Anzahlen, Schalter. Alles andere wirkt als Faktor 1+x. */
const ADDITIVE: (keyof SkillStats)[] = ['towerResist', 'towerBlock', 'aegis', 'cloneChance', 'leech', 'skelDeath', 'bounce', 'monkReset', 'knightBlock', 'knightStun', 'frenzy', 'startCoins', 'packHits', 'tavern', 'barracks', 'temple', 'smith', 'spellStart', 'shopSlots'];
const ALL_STATS: (keyof SkillStats)[] = ['heroHp', 'heroDmg', 'heroSpeed', 'heroRange', 'towerHp', 'towerResist', 'towerBlock', 'aegis', 'cloneChance', 'coneBonus', 'leech', 'skelDeath', 'archerRange', 'bounce', 'monkReset', 'knightBlock', 'knightStun', 'pyroDmg', 'cursorDmg', 'cursorSpeed', 'cursorRadius', 'frenzy', 'startCoins', 'masteryGain', 'packHits', 'tavern', 'barracks', 'temple', 'smith', 'spellPower', 'spellCd', 'spellStart', 'shopSlots'];
export function computeMods(m: MetaState): Mods {
  const mods = {} as Mods;
  for (const k of ALL_STATS) mods[k] = ADDITIVE.includes(k) ? 0 : 1;
  for (const s of SKILLS) {
    if (!s.stat || !s.per) continue;
    const lvl = skillLevel(m, s.id); if (!lvl) continue;
    if (s.stat === 'cursorSpeed' || s.stat === 'spellCd') mods[s.stat] = Math.pow(1 - s.per, lvl);
    else if (ADDITIVE.includes(s.stat)) mods[s.stat] = lvl * s.per;
    else mods[s.stat] = 1 + lvl * s.per;
  }
  mods.towerResist = Math.min(0.8, mods.towerResist);
  mods.towerBlock = Math.min(0.6, mods.towerBlock);
  return mods;
}

export function markCard(m: MetaState, id: CardId, foil: boolean): boolean {
  const r = m.cards[id]; const isNew = !r.found;
  r.found = true; r.pulls++; if (foil) r.foil = true;
  return isNew;
}
export function markEnemy(m: MetaState, id: EnemyId, kill = false): void {
  const b = m.bestiary[id]; if (!b) return; b.seen = true; if (kill) b.kills++;
}

/* ---------- Helden-Upgrades (Gems, dauerhaft) ---------- */
export const heroLevel = (m: MetaState, id: HeroId): number => m.heroLevels[id] ?? 0;
export const heroLevelMult = (m: MetaState, id: HeroId): number => 1 + BALANCE.heroLevelBonus * heroLevel(m, id);
export const nextHeroCost = (m: MetaState, id: HeroId): number => heroUpgradeCost(HEROES[id].rarity, heroLevel(m, id));
export function upgradeHero(m: MetaState, id: HeroId): boolean {
  const lvl = heroLevel(m, id);
  if (lvl >= BALANCE.heroMaxLevel || !m.cards[id].found) return false;
  const cost = nextHeroCost(m, id);
  if (m.gems < cost) return false;
  m.gems -= cost; m.heroLevels[id] = lvl + 1;
  return true;
}
export const foundHeroes = (m: MetaState): HeroId[] => HERO_IDS.filter(id => m.cards[id].found);

/* ---------- Shop-Upgrades (Gems) ---------- */
export const shopLevel = (m: MetaState, id: string): number => m.shopLevels[id] ?? 0;
export const shopUpgradeCost = (m: MetaState, id: string): number => { const d = SHOP_UPGRADES.find(u => u.id === id)!; return Math.ceil(d.base * Math.pow(d.grow, shopLevel(m, id))); };
export function upgradeShop(m: MetaState, id: string): boolean {
  const d = SHOP_UPGRADES.find(u => u.id === id); if (!d) return false;
  if (shopLevel(m, id) >= d.max) return false;
  const c = shopUpgradeCost(m, id); if (m.gems < c) return false;
  m.gems -= c; m.shopLevels[id] = shopLevel(m, id) + 1; return true;
}

/* ---------- Speichern / Laden ---------- */
export function saveMeta(m: MetaState, storage: Pick<Storage, 'setItem'> = localStorage): void {
  try { m.savedAt = Date.now(); storage.setItem(SAVE_KEY, JSON.stringify(m)); } catch { /* voller Speicher o.ae. */ }
}
export function loadMeta(storage: Pick<Storage, 'getItem'> = localStorage): MetaState {
  const base = createMeta();
  try {
    const raw = storage.getItem(SAVE_KEY); if (!raw) return base;
    const d = JSON.parse(raw) as Partial<MetaState>;
    if (d.v !== 2) return base;
    return {
      ...base, ...d,
      cards: { ...base.cards, ...(d.cards ?? {}) }, bestiary: { ...base.bestiary, ...(d.bestiary ?? {}) },
      skills: { ...(d.skills ?? {}) }, shopLevels: { ...(d.shopLevels ?? {}) }, heroLevels: { ...(d.heroLevels ?? {}) },
      bestWave: { ...(d.bestWave ?? {}) }, qp: { ...(d.qp ?? {}) }, questsDone: { ...(d.questsDone ?? {}) },
      offers: d.offers ?? [], bag: d.bag ?? [], settings: { ...base.settings, ...(d.settings ?? {}) }
    };
  } catch { return base; }
}
export { AUTOSAVE_SECONDS };
