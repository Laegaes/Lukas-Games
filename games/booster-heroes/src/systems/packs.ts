import { CARD_IDS, cardRarity, isHero, PACKS, RARITIES, type CardId, type PackId, type Rarity, type SpellId } from '../data/cards';
import { BALANCE, packPrice } from '../data/balance';
import { isUnlocked, markCard, packUnlocked } from './meta';
import { addUnit } from './units';
import type { RunState } from './state';

export interface Pull { card: CardId; foil: boolean; isNew: boolean; rarity: Rarity }

export function currentPackPrice(run: RunState, id: PackId): number {
  return Math.ceil(packPrice(PACKS[id].price, run.packsBought[id]) * (1 - run.mods.packDiscount));
}
export function packAvailable(run: RunState, id: PackId): boolean {
  const def = PACKS[id];
  return packUnlocked(run.meta, id) && (def.limit === 0 || run.packsBought[id] < def.limit);
}
export function canBuyPack(run: RunState, id: PackId): boolean {
  return !run.ended && packAvailable(run, id) && run.coins >= currentPackPrice(run, id);
}

/** Zieht eine Karte aus dem Pool des Packs (nur freigeschaltete Karten). Fallback: niedrigere Seltenheit. */
export function rollCard(run: RunState, id: PackId): Pull {
  const def = PACKS[id];
  const pool = def.pool.filter(c => isUnlocked(run.meta, c));
  const usable = pool.length ? pool : (['squire', 'archer', 'fireball'] as CardId[]);
  const total = RARITIES.reduce((a, r) => a + def.weights[r], 0);
  let roll = run.rng() * total, rarity: Rarity = 'common';
  for (const r of RARITIES) { roll -= def.weights[r]; if (roll <= 0) { rarity = r; break; } }
  // Karten der Seltenheit; wenn keine vorhanden, nach unten ausweichen, dann nach oben
  let idx = RARITIES.indexOf(rarity), candidates: CardId[] = [];
  for (let i = idx; i >= 0 && !candidates.length; i--) candidates = usable.filter(c => cardRarity(c) === RARITIES[i]);
  for (let i = idx + 1; i < RARITIES.length && !candidates.length; i++) candidates = usable.filter(c => cardRarity(c) === RARITIES[i]);
  const card = candidates[Math.floor(run.rng() * candidates.length)];
  const foil = run.rng() < BALANCE.foilChance;
  return { card, foil, isNew: !run.meta.cards[card].found, rarity: cardRarity(card) };
}

/** Bezahlt ein Pack und zieht die Karte. Die Karte wird erst mit `applyPull` ins Spiel gebracht (nach der Oeffnungs-Animation). */
export function buyPack(run: RunState, id: PackId): Pull | null {
  if (!canBuyPack(run, id)) return null;
  run.coins -= currentPackPrice(run, id);
  run.packsBought[id]++; run.stats.packs++;
  return rollCard(run, id);
}

export function reroll(run: RunState, id: PackId): Pull | null {
  if (run.rerollsLeft <= 0) return null;
  run.rerollsLeft--;
  return rollCard(run, id);
}

/** Karte endgueltig übernehmen: Held spawnt, Zauber wird (oder bleibt) verfuegbar, Sammlung wird aktualisiert. */
export function applyPull(run: RunState, pull: Pull): void {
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
export const _unusedCards = CARD_IDS;
