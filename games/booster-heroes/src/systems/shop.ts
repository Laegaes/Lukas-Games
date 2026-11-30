import { BASE_SHOP_SLOTS, INCOME_PER_SLOT, HERO_OFFER_PRICE, HERO_OFFER_WEIGHT, OFFERS, OFFER_BY_ID, REROLL_GEM_COST } from '../data/shop';
import { HEROES, HERO_IDS, type HeroId, type PackId } from '../data/cards';
import { computeMods, isUnlocked, packUnlocked, shopLevel, type MetaState } from './meta';
import type { Rng } from '../util/rng';

/** Ein Angebot im Shop: Pack(s), Box oder eine einzelne Helden-Karte. */
export interface Offer { kind: 'pack' | 'box' | 'hero'; def: string; pack?: PackId; hero?: HeroId; qty: number; price: number; gems: number; discounted: boolean; sold: boolean }
/** Gekaufte Dinge, die zu Schlachtbeginn aufs Feld kommen. */
export type BagItem = { pack: PackId } | { hero: HeroId };

/** Slots: Basis + 1 je 4 Einkommen ueber 3 + Skill "Mehr Shop-Slots" (max. 12). */
export const slotCount = (m: MetaState): number => Math.min(12, BASE_SHOP_SLOTS + Math.floor(Math.max(0, m.income - 3) / INCOME_PER_SLOT) + Math.round(computeMods(m).shopSlots));
export const slotBreakdown = (m: MetaState): { base: number; income: number; skill: number } => ({ base: BASE_SHOP_SLOTS, income: Math.floor(Math.max(0, m.income - 3) / INCOME_PER_SLOT), skill: Math.round(computeMods(m).shopSlots) });
export const freeRerolls = (m: MetaState): number => Math.max(0, shopLevel(m, 'reroll') - m.rerollsUsed);

/** Zufaelliges Angebot; der erste Slot ist immer ein einzelnes Basic-Pack, damit man nie festsitzt. */
export function generateOffers(m: MetaState, rng: Rng): Offer[] {
  const packs = OFFERS.filter(o => m.cleared >= o.unlockClears && packUnlocked(m, o.pack));
  const heroes = HERO_IDS.filter(id => isUnlocked(m, id));
  const wPacks = packs.reduce((a, o) => a + o.weight, 0), wHeroes = HERO_OFFER_WEIGHT * heroes.length;
  const chance = 0.05 * shopLevel(m, 'discount');
  const disc = (p: number): [number, boolean] => (rng() < chance ? [Math.max(1, Math.ceil(p * 0.7)), true] : [p, false]);
  const mkPack = (o: (typeof OFFERS)[number]): Offer => { const [price, d] = disc(o.price); return { kind: o.qty > 1 ? 'box' : 'pack', def: o.id, pack: o.pack, qty: o.qty, price, gems: o.gems, discounted: d, sold: false }; };
  const mkHero = (id: HeroId): Offer => { const [price, d] = disc(HERO_OFFER_PRICE[HEROES[id].rarity]); return { kind: 'hero', def: 'hero_' + id, hero: id, qty: 1, price, gems: 0, discounted: d, sold: false }; };
  const pickPack = () => { let r = rng() * wPacks; for (const o of packs) { r -= o.weight; if (r <= 0) return o; } return packs[0]; };
  const out: Offer[] = [mkPack(OFFER_BY_ID.basic1)];
  while (out.length < slotCount(m)) {
    if (heroes.length && rng() * (wPacks + wHeroes) < wHeroes) out.push(mkHero(heroes[Math.floor(rng() * heroes.length)]));
    else out.push(mkPack(pickPack()));
  }
  return out;
}

/** Beginnt eine neue Vorbereitung: volles Einkommen, frische Angebote, leere Tasche. */
/** Fehlende Slots auffuellen (z. B. nach dem Kauf von "Mehr Shop-Slots" mitten in der Vorbereitung). */
export function ensureSlots(m: MetaState, rng: Rng): void {
  if (m.offers.length >= slotCount(m)) return;
  const extra = generateOffers(m, rng);
  while (m.offers.length < slotCount(m)) m.offers.push(extra[m.offers.length] ?? extra[extra.length - 1]);
}

export function startPrep(m: MetaState, rng: Rng): void {
  m.coins = m.income + computeMods(m).startCoins;
  m.offers = generateOffers(m, rng); m.rerollsUsed = 0; m.bag = []; m.prepActive = true;
}

export function buyOffer(m: MetaState, i: number): boolean {
  const o = m.offers[i]; if (!o || o.sold || m.coins < o.price) return false;
  m.coins -= o.price; m.gems += o.gems; o.sold = true;
  if (o.kind === 'hero') m.bag.push({ hero: o.hero! }); else for (let k = 0; k < o.qty; k++) m.bag.push({ pack: o.pack! });
  return true;
}

/** Alle Einkaeufe dieser Vorbereitung zuruecknehmen (Coins zurueck; Gems aus Boxen werden wieder abgezogen). */
export function resetPurchases(m: MetaState): void {
  for (const o of m.offers) if (o.sold) { m.coins += o.price; m.gems = Math.max(0, m.gems - o.gems); o.sold = false; }
  m.bag = [];
}

export function rerollOffers(m: MetaState, rng: Rng): boolean {
  if (freeRerolls(m) > 0) m.rerollsUsed++;
  else if (m.gems >= REROLL_GEM_COST) m.gems -= REROLL_GEM_COST;
  else return false;
  resetPurchases(m);
  m.offers = generateOffers(m, rng);
  return true;
}
