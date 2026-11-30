export type EnemyId = 'slime' | 'goblin' | 'wolf' | 'orc';

export interface EnemyDef {
  id: EnemyId;
  name: string;
  /** Basiswerte der ersten Welle in Kapitel 1; Skalierung steht in balance.ts */
  baseHp: number;
  baseDmg: number;
  /** Pixel pro Sekunde */
  speed: number;
  /** Angriffsreichweite zusätzlich zum Turmradius */
  reach: number;
  attackCd: number;
  radius: number;
  /** Basis-Coins pro Kill */
  coin: number;
  /** ab dieser Welle im Spawn-Pool */
  minWave: number;
  /** Spawn-Gewicht im Pool */
  weight: number;
}

export const ENEMIES: Record<EnemyId, EnemyDef> = {
  slime:  { id: 'slime',  name: 'Schleim', baseHp: 20, baseDmg: 3, speed: 22, reach: 4, attackCd: 1.2, radius: 6, coin: 1, minWave: 1, weight: 5 },
  goblin: { id: 'goblin', name: 'Goblin',  baseHp: 12, baseDmg: 3, speed: 38, reach: 4, attackCd: 0.9, radius: 5, coin: 1, minWave: 3, weight: 3 },
  wolf:   { id: 'wolf',   name: 'Wolf',    baseHp: 10, baseDmg: 4, speed: 54, reach: 5, attackCd: 0.8, radius: 6, coin: 1, minWave: 5, weight: 3 },
  orc:    { id: 'orc',    name: 'Ork',     baseHp: 70, baseDmg: 9, speed: 15, reach: 6, attackCd: 1.6, radius: 9, coin: 3, minWave: 8, weight: 2 }
};
export const ENEMY_IDS = Object.keys(ENEMIES) as EnemyId[];
