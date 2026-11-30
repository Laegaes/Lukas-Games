// Zentrale Balancing-Formeln. Alles hier anpassen, nirgends sonst Zahlen verstecken.
import type { EnemyDef } from './enemies';

export const BALANCE = {
  /** Monster-HP = baseHp * hpPerWave^welle * chapterMulti^(kapitel-1) */
  hpPerWave: 1.12,
  chapterMulti: 2.5,
  /** Monster-Schaden = baseDmg * dmgPerWave^welle */
  dmgPerWave: 1.08,
  /** Boss-HP = bossHpMult * Monster-HP der Welle (Boss alle 10 Wellen) */
  bossHpMult: 25,
  bossEvery: 10,
  /** Sekunden pro Welle */
  waveSeconds: 18,
  /** Spawns pro Sekunde = min(spawnMax, spawnBase + spawnPerWave * welle) */
  spawnBase: 0.45,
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
  /** Passives Einkommen und Bonus pro Kill (Meilenstein 3) */
  coinsPerSecondBase: 2
} as const;

export const monsterHp = (d: EnemyDef, wave: number, chapter: number): number =>
  d.baseHp * Math.pow(BALANCE.hpPerWave, wave) * Math.pow(BALANCE.chapterMulti, chapter - 1);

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
