import { cardRarity, isHero, PACKS, PACK_IDS, RARITIES, type CardId, type PackId, type Rarity, type SpellId } from '../data/cards';
import { BALANCE, packPrice } from '../data/balance';

import { computeMods, isUnlocked, markCard, packUnlocked, type MetaState } from './meta';
import { addUnit } from './units';
import type { RunState } from './state';

export interface Pull { card: CardId; foil: boolean; isNew: boolean; rarity: Rarity }

/* ---------- Einkauf VOR der Runde (Vorbereitung): Packs landen in der Tasche ---------- */
export const bagPrice = (m: MetaState, id: PackId): number => Math.ceil(packPrice(PACKS[id].price, m.bought[id]) * (1 - computeMods(m).packDiscount));
export const packAvailable = (m: MetaState, id: PackId): boolean => packUnlocked(m, id) && (PACKS[id].limit === 0 || m.bought[id] < PACKS[id].limit);
export const canBuyToBag = (m: MetaState, id: PackId): boolean => packAvailable(m, id) && m.coins >= bagPrice(m, id);
export function buyToBag(m: MetaState, id: PackId): boolean {
  if (!canBuyToBag(m, id)) return false;
  m.coins -= bagPrice(m, id); m.bought[id]++; m.bag[id]++;
  return true;
}
export const bagCount = (m: MetaState): number => PACK_IDS.reduce((a, id) => a + m.bag[id], 0);
/** Reihenfolge beim Oeffnen: einfache Packs zuerst, bessere zum Schluss. */
export const bagQueue = (m: MetaState): PackId[] => PACK_IDS.flatMap(id => Array<PackId>(m.bag[id]).fill(id));

/** Pack-Reihenfolge fuer den Rundenbeginn inklusive Gratis-Packs (Skill) fuer jedes gekaufte Pack. */
export function openingQueue(run: RunState): PackId[] {
  const out: PackId[] = Array<PackId>(BALANCE.freeStartPacks).fill('basic');
  for (const id of bagQueue(run.meta)) { out.push(id); if (run.mods.freePack > 0 && run.rng() < run.mods.freePack) out.push(id); }
  return out;
}

/** Zieht eine Karte aus dem Pool des Packs (nur freigeschaltete Karten). Fallback: andere Seltenheit. */
export function rollCard(run: RunState, id: PackId): Pull {
  const def = PACKS[id];
  const pool = def.pool.filter(c => isUnlocked(run.meta, c));
  const usable = pool.length ? pool : (['squire', 'archer', 'fireball'] as CardId[]);
  const total = RARITIES.reduce((a, r) => a + def.weights[r], 0);
  let roll = run.rng() * total, rarity: Rarity = 'common';
  for (const r of RARITIES) { roll -= def.weights[r]; if (roll <= 0) { rarity = r; break; } }
  const idx = RARITIES.indexOf(rarity); let candidates: CardId[] = [];
  for (let i = idx; i >= 0 && !candidates.length; i--) candidates = usable.filter(c => cardRarity(c) === RARITIES[i]);
  for (let i = idx + 1; i < RARITIES.length && !candidates.length; i++) candidates = usable.filter(c => cardRarity(c) === RARITIES[i]);
  const card = candidates[Math.floor(run.rng() * candidates.length)];
  const foil = run.rng() < BALANCE.foilChance;
  return { card, foil, isNew: !run.meta.cards[card].found, rarity: cardRarity(card) };
}

export function reroll(run: RunState, id: PackId): Pull | null {
  if (run.rerollsLeft <= 0) return null;
  run.rerollsLeft--;
  return rollCard(run, id);
}

/** Karte uebernehmen: Held spawnt, Zauber wird (oder bleibt) verfuegbar, Sammlung wird aktualisiert. */
export function applyPull(run: RunState, pull: Pull): void {
  run.stats.packs++;
  const wasNew = markCard(run.meta, pull.card, pull.foil);
  if (wasNew) run.stats.discoveries++;
  if (pull.rarity === 'epic' || pull.rarity === 'legendary') run.stats.rareDrops++;
  run.hand.push(pull.card);
  if (isHero(pull.card)) addUnit(run, pull.card, pull.foil);
  else addSpellCopy(run, pull.card as SpellId);
}

export function addSpellCopy(run: RunState, id: SpellId): void {
  run.spellCopies[id] = (run.spellCopies[id] ?? 0) + 1;
  if (!run.spells[id]) run.spells[id] = { count: 1, cd: 0 };
  run.spells[id]!.count = run.spellCopies[id]!;
}

/** Vorbereitung beendet: Tasche ist geleert, Preise starten neu, die Schlacht beginnt. */
export function beginBattle(run: RunState): void {
  for (const id of PACK_IDS) { run.meta.bag[id] = 0; run.meta.bought[id] = 0; }
  run.started = true;
}
