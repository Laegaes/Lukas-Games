export type Rarity = 'common' | 'rare' | 'epic' | 'legendary';
export const RARITIES: Rarity[] = ['common', 'rare', 'epic', 'legendary'];
export const RARITY_NAME: Record<Rarity, string> = { common: 'Gewöhnlich', rare: 'Selten', epic: 'Episch', legendary: 'Legendär' };

export type HeroId = 'squire' | 'archer' | 'knight' | 'barbarian' | 'ranger' | 'frostmage' | 'pyromancer' | 'monk' | 'priest' | 'necromancer' | 'stormlord' | 'banner';
export type SpellId = 'thunder' | 'fireball' | 'frost' | 'heal' | 'shield' | 'stun';
export type CardId = HeroId | SpellId;
export type Role = 'Tank' | 'Fernkampf' | 'Fläche' | 'Assassine' | 'Support' | 'Beschwörer';
export type Behavior = 'melee' | 'ranged' | 'cone' | 'leap' | 'heal' | 'aura' | 'summon' | 'chain';

export interface HeroDef {
  id: HeroId; name: string; rarity: Rarity; role: Role; behavior: Behavior;
  hp: number; dmg: number; speed: number;
  /** Nahkampf: Reichweite, Fernkampf: Schussweite (Pixel) */
  reach: number; cd: number;
  splash?: number; slow?: boolean; crit?: number; armor?: number;
  desc: string;
}
export interface SpellDef {
  id: SpellId; name: string; rarity: Rarity; cd: number; target: 'area' | 'instant'; radius: number;
  /** Stärke relativ zur HP eines Standardmonsters der aktuellen Welle */
  power: number; desc: string;
}

export const HEROES: Record<HeroId, HeroDef> = {
  squire:      { id: 'squire', name: 'Knappe', rarity: 'common', role: 'Tank', behavior: 'melee', hp: 80, dmg: 5, speed: 40, reach: 12, cd: 0.9, desc: 'Hält die Front.' },
  archer:      { id: 'archer', name: 'Bogner', rarity: 'common', role: 'Fernkampf', behavior: 'ranged', hp: 40, dmg: 4, speed: 36, reach: 90, cd: 0.7, desc: 'Schießt aus der Distanz.' },
  knight:      { id: 'knight', name: 'Ritter', rarity: 'rare', role: 'Tank', behavior: 'melee', hp: 200, dmg: 7, speed: 34, reach: 13, cd: 1.2, armor: 0.35, desc: 'Gepanzert, zieht Gegner an.' },
  barbarian:   { id: 'barbarian', name: 'Berserker', rarity: 'rare', role: 'Fläche', behavior: 'cone', hp: 110, dmg: 8, speed: 44, reach: 17, cd: 1.0, desc: 'Trifft alle im Kegel.' },
  ranger:      { id: 'ranger', name: 'Jägerin', rarity: 'rare', role: 'Fernkampf', behavior: 'ranged', hp: 45, dmg: 14, speed: 36, reach: 140, cd: 1.6, crit: 0.25, desc: 'Weit und mit Krit-Chance.' },
  frostmage:   { id: 'frostmage', name: 'Eismagier', rarity: 'rare', role: 'Fernkampf', behavior: 'ranged', hp: 40, dmg: 3, speed: 34, reach: 80, cd: 1.0, slow: true, desc: 'Verlangsamt Gegner.' },
  pyromancer:  { id: 'pyromancer', name: 'Feuerhexer', rarity: 'epic', role: 'Fläche', behavior: 'ranged', hp: 45, dmg: 9, speed: 34, reach: 85, cd: 1.3, splash: 24, desc: 'Feuerbälle mit Flächenschaden.' },
  monk:        { id: 'monk', name: 'Faustmeister', rarity: 'epic', role: 'Assassine', behavior: 'leap', hp: 90, dmg: 10, speed: 50, reach: 12, cd: 0.6, desc: 'Springt auf geschwächte Ziele.' },
  priest:      { id: 'priest', name: 'Priesterin', rarity: 'epic', role: 'Support', behavior: 'heal', hp: 60, dmg: 10, speed: 36, reach: 80, cd: 1.6, desc: 'Heilt Helden und Turm.' },
  necromancer: { id: 'necromancer', name: 'Grabrufer', rarity: 'epic', role: 'Beschwörer', behavior: 'summon', hp: 50, dmg: 5, speed: 34, reach: 80, cd: 1.4, desc: 'Ruft Skelett-Diener.' },
  stormlord:   { id: 'stormlord', name: 'Sturmlord', rarity: 'legendary', role: 'Fläche', behavior: 'chain', hp: 55, dmg: 12, speed: 34, reach: 95, cd: 1.1, desc: 'Kettenblitz auf 4 Ziele.' },
  banner:      { id: 'banner', name: 'Bannerherr', rarity: 'legendary', role: 'Support', behavior: 'aura', hp: 100, dmg: 0, speed: 34, reach: 110, cd: 0, desc: '+25% Schaden fuer Helden in der Nähe.' }
};
export const MINION: HeroDef = { id: 'squire', name: 'Skelett', rarity: 'common', role: 'Tank', behavior: 'melee', hp: 30, dmg: 4, speed: 46, reach: 11, cd: 0.9, desc: '' };

export const SPELLS: Record<SpellId, SpellDef> = {
  fireball: { id: 'fireball', name: 'Feuerball', rarity: 'common', cd: 14, target: 'area', radius: 34, power: 3, desc: 'Explosion im Zielgebiet.' },
  heal:     { id: 'heal', name: 'Turmheilung', rarity: 'common', cd: 30, target: 'instant', radius: 0, power: 0.4, desc: 'Heilt 40% Turm-HP.' },
  frost:    { id: 'frost', name: 'Frostzone', rarity: 'rare', cd: 22, target: 'area', radius: 48, power: 0.6, desc: 'Verlangsamt stark im Gebiet.' },
  shield:   { id: 'shield', name: 'Schutzschild', rarity: 'rare', cd: 40, target: 'instant', radius: 0, power: 5, desc: 'Turm 5 Sek. unverwundbar.' },
  stun:     { id: 'stun', name: 'Stun-Welle', rarity: 'epic', cd: 34, target: 'instant', radius: 120, power: 2.5, desc: 'Betäubt Gegner rund um den Turm.' },
  thunder:  { id: 'thunder', name: 'Blitzsturm', rarity: 'epic', cd: 40, target: 'instant', radius: 0, power: 4, desc: 'Blitze auf viele Gegner, nur 8 Sekunden lang.' }
};

export const HERO_IDS = Object.keys(HEROES) as HeroId[];
export const SPELL_IDS = Object.keys(SPELLS) as SpellId[];
export const CARD_IDS: CardId[] = [...HERO_IDS, ...SPELL_IDS];
export const isHero = (id: CardId): id is HeroId => id in HEROES;
export const cardName = (id: CardId): string => (isHero(id) ? HEROES[id].name : SPELLS[id as SpellId].name);
export const cardRarity = (id: CardId): Rarity => (isHero(id) ? HEROES[id].rarity : SPELLS[id as SpellId].rarity);

export type PackId = 'basic' | 'advanced' | 'magic' | 'royal';
export interface PackDef {
  id: PackId; name: string;
  /** So viele Klicks braucht ein Pack auf dem Feld, bis es aufgeht (Skill-Baum reduziert das) */
  hits: number;
  weights: Record<Rarity, number>;
  /** Eigener Karten-Pool */
  pool: CardId[];
  /** Freischaltung: so viele Kapitel-Bosse muessen besiegt sein */
  unlockClears: number;
  color: number;
  /** Ketten-Chance: ein geoeffnetes Pack dieser Art erzeugt ein Pack der naechstniedrigeren Stufe */
  chain?: PackId;
}
export const PACKS: Record<PackId, PackDef> = {
  basic:    { id: 'basic', name: 'BASIC', hits: 3, weights: { common: 70, rare: 25, epic: 5, legendary: 0 }, pool: ['squire', 'archer', 'knight', 'barbarian', 'fireball', 'heal'], unlockClears: 0, color: 0x8a8f9c },
  advanced: { id: 'advanced', name: 'ADVANCED', hits: 4, weights: { common: 35, rare: 45, epic: 18, legendary: 2 }, pool: ['archer', 'knight', 'barbarian', 'ranger', 'frostmage', 'monk', 'fireball', 'frost', 'heal', 'shield'], unlockClears: 1, color: 0x4da3ff, chain: 'basic' },
  magic:    { id: 'magic', name: 'MAGIC', hits: 5, weights: { common: 10, rare: 40, epic: 38, legendary: 12 }, pool: ['ranger', 'frostmage', 'pyromancer', 'priest', 'necromancer', 'monk', 'thunder', 'frost', 'shield', 'stun', 'fireball'], unlockClears: 2, color: 0xb86bff, chain: 'advanced' },
  royal:    { id: 'royal', name: 'ROYAL', hits: 6, weights: { common: 0, rare: 30, epic: 45, legendary: 25 }, pool: ['priest', 'necromancer', 'pyromancer', 'monk', 'stormlord', 'banner', 'thunder', 'stun', 'shield'], unlockClears: 3, color: 0xffb830 }
};
export const PACK_IDS = Object.keys(PACKS) as PackId[];
