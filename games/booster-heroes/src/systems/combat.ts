import { TOWER } from '../data/config';
import type { RunState } from './state';

/** Bewegt alle Monster zum Turm und lässt sie ihn angreifen. */
export function stepEnemies(run: RunState, dt: number): void {
  for (const e of run.enemies) {
    if (e.dead) continue;
    const dx = TOWER.x - e.x, dy = TOWER.y - e.y;
    const dist = Math.hypot(dx, dy);
    const stopAt = TOWER.radius + e.def.reach + e.def.radius * 0.4;
    if (Math.abs(dx) > 0.5) e.facing = dx > 0 ? 1 : -1;
    if (dist > stopAt) {
      const step = Math.min(e.def.speed * dt, dist - stopAt);
      e.x += (dx / dist) * step;
      e.y += (dy / dist) * step;
    } else {
      e.cd -= dt;
      if (e.cd <= 0) {
        e.cd = e.def.attackCd;
        run.tower.hp = Math.max(0, run.tower.hp - e.dmg);
        run.events.push({ t: 'towerHit', enemy: e, dmg: e.dmg });
      }
    }
  }
  separate(run);
  run.enemies = run.enemies.filter(e => !e.dead);
}

/** Einfaches Auseinanderschieben, damit sich Monster nicht stapeln. */
function separate(run: RunState): void {
  const list = run.enemies;
  for (let i = 0; i < list.length; i++) {
    const a = list[i];
    for (let j = i + 1; j < list.length; j++) {
      const b = list[j];
      const dx = b.x - a.x, dy = b.y - a.y, min = a.def.radius + b.def.radius;
      const d2 = dx * dx + dy * dy;
      if (d2 > 0 && d2 < min * min) {
        const d = Math.sqrt(d2), push = (min - d) * 0.25;
        a.x -= (dx / d) * push; a.y -= (dy / d) * push;
        b.x += (dx / d) * push; b.y += (dy / d) * push;
      }
    }
  }
}
