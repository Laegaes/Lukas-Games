import { BALANCE, monsterHp } from '../data/balance';
import { ENEMIES } from '../data/enemies';
import { addCoins, stepEnemies, stepProjectiles, targetable, damageEnemy, dist } from './combat';
import { endRun } from './finish';
import { questBonus, stepQuests } from './quests';
import { stepSpells } from './spells';
import type { RunState } from './state';
import { createRun } from './state';
import { addSpellCopy } from './packs';
import { stepUnits } from './units';
import { stepWaves } from './waves';

export { createRun };
export { endRun } from './finish';

/** Zu Beginn: Zauber-Starterpaket aus dem Skill-Tree. */
export function initRun(run: RunState): RunState {
  for (let i = 0; i < run.mods.spellStart; i++) addSpellCopy(run, 'fireball');
  return run;
}

export const incomePerSecond = (run: RunState): number => BALANCE.coinsPerSecondBase * run.mods.income * (1 + questBonus(run));

/** Ein Logik-Schritt eines Runs. dt in Sekunden (bereits mit Spielgeschwindigkeit multipliziert). */
export function stepRun(run: RunState, dt: number): void {
  if (run.ended) return;
  run.time += dt;
  addCoins(run, incomePerSecond(run) * dt);
  if (run.cursorCd > 0) run.cursorCd -= dt;
  stepWaves(run, dt);
  stepUnits(run, dt);
  stepEnemies(run, dt);
  stepProjectiles(run, dt);
  stepSpells(run, dt);
  stepQuests(run);
  if (run.tower.hp <= 0) endRun(run, false);
}

/** Cursor-Angriff (Klick): Flächenschaden um die Maus. Trifft auch unsichtbare Monster. */
export function cursorAttack(run: RunState, x: number, y: number): boolean {
  if (run.ended || run.cursorCd > 0) return false;
  run.cursorCd = BALANCE.cursorCd * run.mods.cursorSpeed;
  const r = BALANCE.cursorRadius * run.mods.cursorRadius;
  const base = monsterHp(ENEMIES.slime, run.wave, 1) * BALANCE.cursorDmgFrac * run.mods.cursorDmg;
  let hits = 0;
  for (const e of run.enemies) if (!e.dead && dist(e.x, e.y, x, y) <= r + e.def.radius) { damageEnemy(run, e, base, { reveal: true, pierce: false }); hits++; }
  run.stats.cursorHits += hits;
  run.events.push({ t: 'cursor', x, y, r, hits });
  return true;
}

export { targetable };
