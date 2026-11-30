export type EnemyId =
  | 'slime' | 'goblin' | 'wolf' | 'orc' | 'armored' | 'ghost' | 'splitter' | 'splitling'
  | 'boss_slime' | 'boss_orc' | 'boss_skel' | 'boss_golem' | 'boss_void';

export interface EnemyDef {
  id: EnemyId; name: string;
  /** Basiswerte (Welle 0, Kapitel 1); Skalierung steht in balance.ts */
  baseHp: number; baseDmg: number;
  speed: number; reach: number; attackCd: number; radius: number;
  coin: number; minWave: number; weight: number;
  armor?: number;        // Schadensreduktion 0..1
  invisible?: boolean;   // unsichtbar, bis er nah am Turm ist (Cursor trifft ihn immer)
  splitsInto?: EnemyId;  // zerfällt beim Tod in 2 Splitter
  boss?: boolean;
  scale?: number;
}

export const ENEMIES: Record<EnemyId, EnemyDef> = {
  slime:     { id: 'slime', name: 'Schleim', baseHp: 20, baseDmg: 3, speed: 22, reach: 4, attackCd: 1.2, radius: 6, coin: 1, minWave: 1, weight: 5 },
  goblin:    { id: 'goblin', name: 'Goblin', baseHp: 12, baseDmg: 3, speed: 38, reach: 4, attackCd: 0.9, radius: 5, coin: 1, minWave: 3, weight: 3 },
  wolf:      { id: 'wolf', name: 'Wolf', baseHp: 10, baseDmg: 4, speed: 54, reach: 5, attackCd: 0.8, radius: 6, coin: 1, minWave: 5, weight: 3 },
  orc:       { id: 'orc', name: 'Ork', baseHp: 70, baseDmg: 9, speed: 15, reach: 6, attackCd: 1.6, radius: 9, coin: 3, minWave: 6, weight: 2 },
  armored:   { id: 'armored', name: 'Panzerkäfer', baseHp: 90, baseDmg: 8, speed: 14, reach: 5, attackCd: 1.5, radius: 8, coin: 4, minWave: 4, weight: 2, armor: 0.3 },
  ghost:     { id: 'ghost', name: 'Geist', baseHp: 25, baseDmg: 6, speed: 30, reach: 5, attackCd: 1.1, radius: 6, coin: 3, minWave: 3, weight: 3, invisible: true },
  splitter:  { id: 'splitter', name: 'Spalter', baseHp: 45, baseDmg: 5, speed: 22, reach: 5, attackCd: 1.2, radius: 8, coin: 3, minWave: 3, weight: 3, splitsInto: 'splitling' },
  splitling: { id: 'splitling', name: 'Splitter', baseHp: 14, baseDmg: 3, speed: 32, reach: 4, attackCd: 1.0, radius: 5, coin: 1, minWave: 99, weight: 0 },
  boss_slime: { id: 'boss_slime', name: 'Schleimkönig', baseHp: 20, baseDmg: 5, speed: 14, reach: 8, attackCd: 1.4, radius: 16, coin: 40, minWave: 99, weight: 0, boss: true, scale: 2 },
  boss_orc:   { id: 'boss_orc', name: 'Ork-Häuptling', baseHp: 20, baseDmg: 6, speed: 14, reach: 9, attackCd: 1.4, radius: 16, coin: 60, minWave: 99, weight: 0, boss: true, scale: 2 },
  boss_skel:  { id: 'boss_skel', name: 'Grabwächter', baseHp: 20, baseDmg: 6, speed: 15, reach: 9, attackCd: 1.3, radius: 16, coin: 80, minWave: 99, weight: 0, boss: true, scale: 2 },
  boss_golem: { id: 'boss_golem', name: 'Frost-Golem', baseHp: 20, baseDmg: 7, speed: 12, reach: 10, attackCd: 1.5, radius: 17, coin: 100, minWave: 99, weight: 0, boss: true, scale: 2, armor: 0.3 },
  boss_void:  { id: 'boss_void', name: 'Null der Leere', baseHp: 20, baseDmg: 8, speed: 13, reach: 10, attackCd: 1.2, radius: 17, coin: 150, minWave: 99, weight: 0, boss: true, scale: 2 }
};
export const ENEMY_IDS = Object.keys(ENEMIES) as EnemyId[];
