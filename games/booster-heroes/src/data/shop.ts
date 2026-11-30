import type { PackId } from './cards';

/** Angebote im Shop vor der Schlacht. Preise in Coins (dein Einkommen). */
export interface OfferDef { id: string; pack: PackId; qty: number; price: number; gems: number; unlockClears: number; weight: number }
/** Einzelne Helden-Karten im Shop (gehen ohne Oeffnen sofort aufs Feld). Preis nach Seltenheit. */
export const HERO_OFFER_PRICE = { common: 2, rare: 4, epic: 8, legendary: 16 } as const;
export const HERO_OFFER_WEIGHT = 5;
export const OFFERS: OfferDef[] = [
  { id: 'basic1', pack: 'basic', qty: 1, price: 2, gems: 0, unlockClears: 0, weight: 6 },
  { id: 'basic3', pack: 'basic', qty: 3, price: 5, gems: 3, unlockClears: 0, weight: 4 },
  { id: 'adv1', pack: 'advanced', qty: 1, price: 4, gems: 0, unlockClears: 1, weight: 5 },
  { id: 'adv3', pack: 'advanced', qty: 3, price: 10, gems: 4, unlockClears: 1, weight: 3 },
  { id: 'magic1', pack: 'magic', qty: 1, price: 8, gems: 0, unlockClears: 2, weight: 4 },
  { id: 'magic3', pack: 'magic', qty: 3, price: 20, gems: 5, unlockClears: 2, weight: 2 },
  { id: 'royal1', pack: 'royal', qty: 1, price: 16, gems: 0, unlockClears: 3, weight: 3 },
  { id: 'royal3', pack: 'royal', qty: 3, price: 40, gems: 6, unlockClears: 3, weight: 1 }
];
export const OFFER_BY_ID: Record<string, OfferDef> = Object.fromEntries(OFFERS.map(o => [o.id, o]));

/** Shop-Upgrades, bezahlt mit Gems (dauerhaft). */
export interface ShopUpgradeDef { id: 'reroll' | 'discount'; name: string; desc: string; base: number; grow: number; max: number }
export const SHOP_UPGRADES: ShopUpgradeDef[] = [
  { id: 'reroll', name: 'Gratis-Reroll', desc: '+1 kostenloser Reroll pro Vorbereitung', base: 4, grow: 2, max: 4 },
  { id: 'discount', name: 'Rabatt-Chance', desc: '+5% Chance auf 30% Rabatt je Angebot', base: 5, grow: 1.7, max: 8 }
];
export const BASE_SHOP_SLOTS = 3;
/** Je so viele Einkommens-Coins ueber dem Start gibt es automatisch einen Shop-Slot mehr (zusaetzlich zum Skill) */
export const INCOME_PER_SLOT = 4;
export const REROLL_GEM_COST = 1;
