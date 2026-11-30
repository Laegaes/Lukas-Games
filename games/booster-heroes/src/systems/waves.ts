import { spawnPoint } from '../data/config';
import { ENEMIES, type EnemyDef, type EnemyId } from '../data/enemies';
import { BALANCE, bossHp, isBossWave, monsterDmg, monsterHp, spawnRate } from '../data/balance';
import { chapterDef } from '../data/chapters';
import { addCoins, waveReward } from './economy';
import { markEnemy } from './meta';
import type { Enemy, RunState } from './state';

/** Zufaelliges Monster aus dem Pool von Kapitel und Welle (gewichtet). */
export function pickEnemyDef(run: RunState): EnemyDef {
  const pool = chapterDef(run.chapter).pool.map(id => ENEMIES[id]).filter(d => d.minWave <= run.wave && d.weight > 0);
  const list = pool.length ? pool : [ENEMIES.slime];
  const total = list.reduce((a, d) => a + d.weight, 0);
  let r = run.rng() * total;
  for (const d of list) { r -= d.weight; if (r <= 0) return d; }
  return list[0];
}

export function spawnEnemy(run: RunState, def: EnemyDef, opts: { x?: number; y?: number; hpMul?: number } = {}): Enemy {
  const p = spawnPoint(run.rng);
  const boss = !!def.boss;
  const base = boss ? bossHp(def, run.wave, run.chapter) : monsterHp(def, run.wave, run.chapter);
  const hp = base * (opts.hpMul ?? 1);
  const e: Enemy = {
    uid: run.nextUid++, def,
    x: opts.x ?? p.x, y: opts.y ?? p.y,
    hp, maxHp: hp, dmg: monsterDmg(def, run.wave) * (boss ? 1.5 : 1), cd: 0.5,
    facing: 1, boss, dead: false, slowT: 0, slowMul: 1, stunT: 0, revealT: 0, targetUnit: 0
  };
  run.enemies.push(e);
  markEnemy(run.meta, def.id as EnemyId);
  run.events.push({ t: 'spawn', enemy: e });
  return e;
}

/** Wellen-Takt, Spawns, Boss. */
export function stepWaves(run: RunState, dt: number): void {
  run.waveT += dt;
  if (run.waveT >= BALANCE.waveSeconds) { run.waveT -= BALANCE.waveSeconds; addCoins(run, waveReward(run, run.wave)); setWave(run, run.wave + 1); }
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
  if (boss && !run.bossSpawned && run.wave === BALANCE.bossEvery) {
    run.bossSpawned = true; run.bossAlive = true;
    spawnEnemy(run, ENEMIES[chapterDef(run.chapter).boss]);
  }
}
