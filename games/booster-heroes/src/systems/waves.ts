import { PORTALS } from '../data/config';
import { ENEMIES, ENEMY_IDS, type EnemyDef } from '../data/enemies';
import { BALANCE, bossHp, isBossWave, monsterDmg, monsterHp, spawnRate } from '../data/balance';
import type { Enemy, RunState } from './state';

/** Zufälliges Monster aus dem Pool der aktuellen Welle (gewichtet). */
export function pickEnemyDef(run: RunState): EnemyDef {
  const pool = ENEMY_IDS.map(id => ENEMIES[id]).filter(d => d.minWave <= run.wave);
  const total = pool.reduce((a, d) => a + d.weight, 0);
  let r = run.rng() * total;
  for (const d of pool) { r -= d.weight; if (r <= 0) return d; }
  return pool[0];
}

export function spawnEnemy(run: RunState, def: EnemyDef, boss = false, portalIdx?: number): Enemy {
  const portal = portalIdx ?? Math.floor(run.rng() * PORTALS.length);
  const p = PORTALS[portal];
  const hp = boss ? bossHp(def, run.wave, run.chapter) : monsterHp(def, run.wave, run.chapter);
  const e: Enemy = {
    uid: run.nextUid++, def, portal,
    x: p.x + (run.rng() - 0.5) * 14, y: p.y + (run.rng() - 0.5) * 14,
    hp, maxHp: hp, dmg: monsterDmg(def, run.wave) * (boss ? 2 : 1),
    cd: 0, facing: 1, boss, dead: false
  };
  run.enemies.push(e);
  run.events.push({ t: 'spawn', enemy: e });
  return e;
}

/** Wellen-Takt und Spawns. */
export function stepWaves(run: RunState, dt: number): void {
  run.waveT += dt;
  if (run.waveT >= BALANCE.waveSeconds) { run.waveT -= BALANCE.waveSeconds; setWave(run, run.wave + 1); }
  run.spawnAcc += spawnRate(run.wave) * dt;
  while (run.spawnAcc >= 1) {
    run.spawnAcc -= 1;
    if (run.enemies.length >= BALANCE.maxAlive) continue;
    spawnEnemy(run, pickEnemyDef(run));
  }
}

export function setWave(run: RunState, wave: number): void {
  run.wave = Math.max(1, wave);
  run.waveT = 0;
  const boss = isBossWave(run.wave);
  run.events.push({ t: 'wave', wave: run.wave, boss });
  // Bosse folgen in Meilenstein 5 (eigene Boss-Definitionen pro Kapitel)
}
