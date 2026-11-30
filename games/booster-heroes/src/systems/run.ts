import { BALANCE, monsterHp } from '../data/balance';
import { ENEMIES } from '../data/enemies';
import { stepEnemies, stepProjectiles, targetable, damageEnemy, dist } from './combat';
import { endRun } from './finish';
import { stepBuildings } from './buildings';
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

/** Ein Logik-Schritt eines Runs. dt in Sekunden (bereits mit Spielgeschwindigkeit multipliziert). */
export function stepRun(run: RunState, dt: number): void {
  if (run.ended || !run.started) return;
  run.time += dt;
  if (run.cursorCd > 0) run.cursorCd -= dt;
  stepWaves(run, dt);
  stepUnits(run, dt);
  stepEnemies(run, dt);
  stepProjectiles(run, dt);
  stepSpells(run, dt);
  stepBuildings(run, dt);
  const heroes = run.units.reduce((a, u) => a + (u.minion ? 0 : 1), 0); if (heroes > run.stats.maxHeroes) run.stats.maxHeroes = heroes;
  if (run.tower.hp <= 0) endRun(run, false);
}

/** Cursor-Angriff (Klick): Flächenschaden um die Maus. Trifft auch unsichtbare Monster. */
export function cursorAttack(run: RunState, x: number, y: number): boolean {
  if (run.ended || !run.started || run.cursorCd > 0) return false;
  run.cursorCd = BALANCE.cursorCd * run.mods.cursorSpeed;
  run.cursorClicks++;
  const frenzy = run.mods.frenzy > 0 && run.cursorClicks % 8 === 0;
  const r = BALANCE.cursorRadius * run.mods.cursorRadius * (frenzy ? 1.8 : 1);
  const base = monsterHp(ENEMIES.slime, run.wave, 1) * BALANCE.cursorDmgFrac * run.mods.cursorDmg * (frenzy ? 3 : 1);
  let hits = 0;
  for (const e of run.enemies) if (!e.dead && dist(e.x, e.y, x, y) <= r + e.def.radius) { damageEnemy(run, e, base, { reveal: true, pierce: false }); hits++; }
  run.stats.cursorHits += hits;
  run.events.push({ t: 'cursor', x, y, r, hits });
  return true;
}

export { targetable };
