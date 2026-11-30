// Zentrale Balancing-Formeln. Alles hier anpassen, nirgends sonst Zahlen verstecken.
import type { EnemyDef } from './enemies';

export const BALANCE = {
  /** Monster-HP = baseHp * hpPerWave^welle * chapterMulti^(kapitel-1) */
  hpPerWave: 1.12,
  chapterMulti: 2.5,
  /** zusätzlicher Faktor je Kapitel ab Kapitel 3 (Endgame-Härte) */
  lateChapterExtra: 1.35,
  /** Monster-Schaden = baseDmg * dmgPerWave^welle */
  dmgPerWave: 1.08,
  /** Boss-HP = bossHpMult * Monster-HP der Welle (Boss alle 10 Wellen) */
  bossHpMult: 25,
  bossEvery: 10,
  /** Sekunden pro Welle */
  waveSeconds: 18,
  /** Spawns pro Sekunde = min(spawnMax, spawnBase + spawnPerWave * welle) */
  spawnBase: 0.5,
  spawnPerWave: 0.22,
  spawnMax: 6,
  /** Obergrenze lebender Monster (Performance + Lesbarkeit) */
  maxAlive: 70,
  /** Turm */
  towerBaseHp: 100,
  /** Pack-Preis = basePreis * packGrowth^gekauftePacksImRun (Reset pro Run) */
  packGrowth: 1.15,
  /** Skill-Tree-Kosten = base * skillGrowth^level */
  skillGrowth: 1.6,
  /** Mastery-Ertrag wächst mit der erreichten Welle: welle^masteryExp */
  masteryExp: 1.3,
  /** Foil-Variante: Chance und Stat-Bonus */
  foilChance: 0.02,
  foilStatMult: 1.5,
  /** Coins gibt es nur als Belohnung in Runden: Kill-Skalierung pro Welle, Bonus fuer jede geschaffte Welle */
  killCoinPerWave: 0.12,
  waveClearCoins: 3,
  /** globaler Faktor auf alle Coin-Belohnungen */
  coinScale: 0.4,
  /** Kostenlose Basic-Packs zu Beginn jeder Runde (damit man nie ohne Armee dasteht) */
  freeStartPacks: 3,
  /** Startkasse im allerersten Spiel */
  startWallet: 36,
  /** Held-Upgrade (Coins): Bonus je Stufe auf HP und Schaden, Maximalstufe, Kosten-Basis je Seltenheit */
  heroLevelBonus: 0.15,
  heroMaxLevel: 20,
  /** Cursor: Basisschaden als Anteil der HP eines Schleims der aktuellen Welle, Abklingzeit, Radius (Pixel) */
  cursorDmgFrac: 0.35,
  cursorCd: 0.45,
  cursorRadius: 16,
  /** Held-Position: Gegner, die weiter als so viele Pixel vom Turm weg sind, werden nicht verfolgt */
  heroLeash: 200,
  /** Foil-Heldenwerte */
  /** Dublette einer Zauberkarte: +Stärke, -Abklingzeit */
  spellDupPower: 0.25,
  spellDupCd: 0.08,
  /** Mastery-Bonus fuer Kapitelsieg (Faktor) */
  winMasteryMult: 3,
  masteryPerPack: 0.4,
  masteryPerKill: 0.03,
  masteryPerDiscovery: 6,
  masteryChapterBonus: 2.5,
  /** globaler Faktor auf alle Mastery-Ertraege */
  masteryScale: 1.6
} as const;

export const monsterHp = (d: EnemyDef, wave: number, chapter: number): number =>
  d.baseHp * Math.pow(BALANCE.hpPerWave, wave) * Math.pow(BALANCE.chapterMulti, chapter - 1) * Math.pow(BALANCE.lateChapterExtra, Math.max(0, chapter - 2));

export const monsterDmg = (d: EnemyDef, wave: number): number =>
  d.baseDmg * Math.pow(BALANCE.dmgPerWave, wave);

export const bossHp = (d: EnemyDef, wave: number, chapter: number): number =>
  monsterHp(d, wave, chapter) * BALANCE.bossHpMult;

export const spawnRate = (wave: number): number =>
  Math.min(BALANCE.spawnMax, BALANCE.spawnBase + BALANCE.spawnPerWave * wave);

export const isBossWave = (wave: number): boolean => wave > 0 && wave % BALANCE.bossEvery === 0;

export const packPrice = (basePrice: number, boughtThisRun: number): number =>
  Math.ceil(basePrice * Math.pow(BALANCE.packGrowth, boughtThisRun));

export const skillCost = (base: number, level: number): number =>
  Math.ceil(base * Math.pow(BALANCE.skillGrowth, level));

export const masteryFromWave = (wave: number): number =>
  Math.floor(Math.pow(Math.max(1, wave), BALANCE.masteryExp));

export const HERO_UPGRADE_BASE = { common: 15, rare: 30, epic: 60, legendary: 120 } as const;
export const heroUpgradeCost = (rarity: keyof typeof HERO_UPGRADE_BASE, level: number): number =>
  Math.ceil(HERO_UPGRADE_BASE[rarity] * Math.pow(BALANCE.skillGrowth, level));
