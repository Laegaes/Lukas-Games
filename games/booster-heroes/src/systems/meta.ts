import { CARD_IDS, PACKS, type CardId, type PackId } from '../data/cards';
import { AUTOSAVE_SECONDS } from '../data/config';
import { BALANCE, skillCost } from '../data/balance';
import { ENEMY_IDS, type EnemyId } from '../data/enemies';
import { SKILLS, SKILL_BY_ID, START_UNLOCKED, type SkillStats } from '../data/skills';

export interface CardRecord { found: boolean; foil: boolean; pulls: number }

/** Dauerhafter Fortschritt über Runs hinweg. */
export interface MetaState {
  v: 1;
  mastery: number;
  totalMastery: number;
  skills: Record<string, number>;
  cards: Record<string, CardRecord>;
  bestiary: Record<string, { seen: boolean; kills: number }>;
  /** Anzahl besiegter Kapitel-Bosse (hoechstes geschlagenes Kapitel) */
  cleared: number;
  chapter: number;
  bestWave: Record<number, number>;
  runs: number;
  settings: { sound: boolean; autoCommons: boolean };
  savedAt: number;
}

export const SAVE_KEY = 'pack-legends-save-v1';

export function createMeta(): MetaState {
  const cards: Record<string, CardRecord> = {};
  CARD_IDS.forEach(id => { cards[id] = { found: false, foil: false, pulls: 0 }; });
  const bestiary: Record<string, { seen: boolean; kills: number }> = {};
  ENEMY_IDS.forEach(id => { bestiary[id] = { seen: false, kills: 0 }; });
  return { v: 1, mastery: 0, totalMastery: 0, skills: {}, cards, bestiary, cleared: 0, chapter: 1, bestWave: {}, runs: 0, settings: { sound: true, autoCommons: false }, savedAt: Date.now() };
}

export const skillLevel = (m: MetaState, id: string): number => m.skills[id] ?? 0;

/** Ist die Karte fuer Packs freigeschaltet (Startkarte oder per Skill-Tree)? */
export function isUnlocked(m: MetaState, card: CardId): boolean {
  if (START_UNLOCKED.includes(card)) return true;
  const sk = SKILLS.find(s => s.unlocks === card);
  return !!sk && skillLevel(m, sk.id) > 0;
}
export const packUnlocked = (m: MetaState, id: PackId): boolean => m.cleared >= PACKS[id].unlockClears;

export const nextSkillCost = (m: MetaState, id: string): number => skillCost(SKILL_BY_ID[id].base, skillLevel(m, id));

export function buySkill(m: MetaState, id: string): boolean {
  const def = SKILL_BY_ID[id]; if (!def) return false;
  const lvl = skillLevel(m, id);
  if (lvl >= def.max) return false;
  const cost = nextSkillCost(m, id);
  if (m.mastery < cost) return false;
  m.mastery -= cost; m.skills[id] = lvl + 1;
  return true;
}

/** Aus Skill-Stufen abgeleitete Werte, die ein Run beim Start einfriert. */
export interface Mods extends SkillStats { }
export function computeMods(m: MetaState): Mods {
  const mods: Mods = { heroHp: 1, heroDmg: 1, towerHp: 1, cursorDmg: 1, cursorSpeed: 1, cursorRadius: 1, income: 1, startCoins: 0, questBonus: 1, killCoins: 1, spellPower: 1, spellCd: 1, packDiscount: 0, rerolls: 0, spellStart: 0 };
  for (const s of SKILLS) {
    if (!s.stat || !s.per) continue;
    const lvl = skillLevel(m, s.id); if (!lvl) continue;
    const add = lvl * s.per;
    switch (s.stat) {
      case 'cursorSpeed': mods.cursorSpeed = Math.pow(1 - s.per, lvl); break;   // Abklingzeit-Faktor
      case 'spellCd': mods.spellCd = Math.pow(1 - s.per, lvl); break;
      case 'startCoins': case 'rerolls': case 'spellStart': case 'packDiscount': mods[s.stat] = add; break;
      default: mods[s.stat] = 1 + add;
    }
  }
  mods.packDiscount = Math.min(0.6, mods.packDiscount);
  return mods;
}
export const startCoins = (mods: Mods): number => BALANCE.startCoins + mods.startCoins;

export function markCard(m: MetaState, id: CardId, foil: boolean): boolean {
  const r = m.cards[id]; const isNew = !r.found;
  r.found = true; r.pulls++; if (foil) r.foil = true;
  return isNew;
}
export function markEnemy(m: MetaState, id: EnemyId, kill = false): void {
  const b = m.bestiary[id]; if (!b) return; b.seen = true; if (kill) b.kills++;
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
    if (d.v !== 1) return base;
    return {
      ...base, ...d,
      cards: { ...base.cards, ...(d.cards ?? {}) },
      bestiary: { ...base.bestiary, ...(d.bestiary ?? {}) },
      skills: { ...(d.skills ?? {}) }, bestWave: { ...(d.bestWave ?? {}) },
      settings: { ...base.settings, ...(d.settings ?? {}) }
    };
  } catch { return base; }
}
export { AUTOSAVE_SECONDS };
