import { stepEnemies } from './combat';
import type { RunState } from './state';
import { stepWaves } from './waves';

/** Ein Logik-Schritt eines Runs. dt in Sekunden (bereits mit Spielgeschwindigkeit multipliziert). */
export function stepRun(run: RunState, dt: number): void {
  if (run.ended) return;
  run.time += dt;
  stepWaves(run, dt);
  stepEnemies(run, dt);
  if (run.tower.hp <= 0) { run.ended = true; run.events.push({ t: 'towerDown' }); }
}
