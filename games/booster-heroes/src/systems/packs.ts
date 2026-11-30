import { cardRarity, isHero, PACKS, RARITIES, type CardId, type HeroId, type PackId, type Rarity, type SpellId } from '../data/cards';
import { CHAIN_CHANCE } from '../data/buildings';
import { BALANCE } from '../data/balance';
import { isUnlocked, markCard } from './meta';
import { addUnit } from './units';
import type { FieldPack, RunState } from './state';

export interface Pull { card: CardId; foil: boolean; isNew: boolean; rarity: Rarity }

/* ---------- Pack-Ablage auf dem Spielfeld (unten, links vom Turm bis rechts) ---------- */
const COLS = 16, X0 = 38, DX = 24, Y0 = 336, DY = -20;
export const slotPos = (i: number): { x: number; y: number } => ({ x: X0 + (i % COLS) * DX, y: Y0 + Math.floor(i / COLS) * DY });

export const packHitsNeeded = (run: RunState, id: PackId): number => Math.max(1, PACKS[id].hits - Math.round(run.mods.packHits));

/** Legt ein Pack aufs Feld (Shop-Kauf, Gebaeude, Kettenchance). */
export function dropPack(run: RunState, pack: PackId, opts: { giant?: boolean; foilBonus?: number } = {}): FieldPack {
  const used = new Set(run.fieldPacks.map(p => p.slot));
  let slot = 0; while (used.has(slot)) slot++;
  const max = packHitsNeeded(run, pack), pos = slotPos(slot);
  const fp: FieldPack = { uid: run.nextUid++, pack, hits: max, max, x: pos.x, y: pos.y, slot, giant: !!opts.giant, foilBonus: opts.foilBonus ?? 0 };
  run.fieldPacks.push(fp);
  run.events.push({ t: 'packDrop', fp });
  return fp;
}

/** Zieht eine Karte aus dem Pool des Packs (nur freigeschaltete Karten). Fallback: andere Seltenheit. */
export function rollCard(run: RunState, id: PackId, foilBonus = 0): Pull {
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
  const foil = run.rng() < BALANCE.foilChance + foilBonus;
  return { card, foil, isNew: !run.meta.cards[card].found, rarity: cardRarity(card) };
}

/** Ein Klick auf ein Pack auf dem Feld. Beim letzten noetigen Treffer geht es auf. */
export function clickPack(run: RunState, uid: number): boolean {
  const fp = run.fieldPacks.find(p => p.uid === uid); if (!fp || run.ended) return false;
  fp.hits--;
  if (fp.hits > 0) { run.events.push({ t: 'packHit', fp }); return true; }
  openFieldPack(run, fp);
  return true;
}

function openFieldPack(run: RunState, fp: FieldPack): void {
  run.fieldPacks = run.fieldPacks.filter(p => p.uid !== fp.uid);
  const pull = rollCard(run, fp.pack, fp.foilBonus);
  run.stats.packs++; if (fp.pack === 'basic') run.stats.basicOpened++;
  const wasNew = markCard(run.meta, pull.card, pull.foil);
  if (wasNew) run.stats.discoveries++;
  if (pull.rarity === 'epic' || pull.rarity === 'legendary') run.stats.rareDrops++;
  run.hand.push(pull.card);
  const giant = fp.giant && isHero(pull.card);
  if (isHero(pull.card)) addUnit(run, pull.card, pull.foil, { x: fp.x, y: fp.y - 8, giant });
  else addSpellCopy(run, pull.card as SpellId);
  run.events.push({ t: 'packOpen', fp, card: pull.card, foil: pull.foil, rarity: pull.rarity, isNew: pull.isNew, giant });
  // Ketten-Chance: Advanced gibt 15% ein Basic-Pack, Magic 15% ein Advanced-Pack
  const chain = PACKS[fp.pack].chain;
  if (chain && run.rng() < CHAIN_CHANCE) dropPack(run, chain);
}

export function addSpellCopy(run: RunState, id: SpellId): void {
  run.spellCopies[id] = (run.spellCopies[id] ?? 0) + 1;
  if (!run.spells[id]) run.spells[id] = { count: 1, cd: 0 };
  run.spells[id]!.count = run.spellCopies[id]!;
}

/** Schlacht beginnt: gekaufte Packs liegen auf dem Feld, gekaufte Helden stehen schon da. */
export function beginBattle(run: RunState): void {
  const m = run.meta;
  for (const it of m.bag) {
    if ('pack' in it) dropPack(run, it.pack);
    else addUnit(run, it.hero as HeroId, false);
  }
  m.bag = []; m.prepActive = false; run.started = true;
}
