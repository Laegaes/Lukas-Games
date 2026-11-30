import { SPELLS, type SpellId } from '../data/cards';
import { BALANCE, monsterHp } from '../data/balance';
import { ENEMIES } from '../data/enemies';
import { TOWER } from '../data/config';
import { damageEnemy, dist, slowEnemy } from './combat';
import type { RunState } from './state';

/** Abklingzeit eines Zaubers in Sekunden (Skill + Dubletten). */
export function spellCooldown(run: RunState, id: SpellId): number {
  const copies = run.spellCopies[id] ?? 1;
  return SPELLS[id].cd * run.mods.spellCd * Math.max(0.4, 1 - BALANCE.spellDupCd * (copies - 1));
}
export function spellPower(run: RunState, id: SpellId): number {
  const copies = run.spellCopies[id] ?? 1;
  return run.mods.spellPower * (1 + BALANCE.spellDupPower * (copies - 1)) * monsterHp(ENEMIES.slime, run.wave, run.chapter) * SPELLS[id].power;
}

export function canCast(run: RunState, id: SpellId): boolean {
  const s = run.spells[id]; return !run.ended && !!s && s.cd <= 0;
}

/** Zauber wirken. x/y nur fuer Flächenzauber. Liefert true, wenn gewirkt. */
export function castSpell(run: RunState, id: SpellId, x: number = TOWER.x, y: number = TOWER.y): boolean {
  if (!canCast(run, id)) return false;
  const def = SPELLS[id], power = spellPower(run, id);
  switch (id) {
    case 'fireball':
      for (const e of run.enemies) if (!e.dead && dist(e.x, e.y, x, y) <= def.radius + e.def.radius) damageEnemy(run, e, power, { pierce: true, reveal: true });
      run.events.push({ t: 'spell', id, x, y, r: def.radius }); break;
    case 'frost':
      for (const e of run.enemies) if (!e.dead && dist(e.x, e.y, x, y) <= def.radius + e.def.radius) { slowEnemy(e, 5, 0.25); damageEnemy(run, e, power * 0.3, { pierce: true, silent: true }); }
      run.events.push({ t: 'spell', id, x, y, r: def.radius }); break;
    case 'heal': {
      const amount = run.tower.max * def.power * (1 + BALANCE.spellDupPower * ((run.spellCopies[id] ?? 1) - 1)) * run.mods.spellPower;
      run.tower.hp = Math.min(run.tower.max, run.tower.hp + amount);
      run.events.push({ t: 'heal', x: TOWER.x, y: TOWER.y - 30, amount }); run.events.push({ t: 'spell', id, x: TOWER.x, y: TOWER.y, r: 40 }); break;
    }
    case 'shield': run.tower.shieldT = def.power * run.mods.spellPower; run.events.push({ t: 'spell', id, x: TOWER.x, y: TOWER.y, r: 36 }); break;
    case 'stun':
      for (const e of run.enemies) if (!e.dead && dist(e.x, e.y, TOWER.x, TOWER.y) <= def.radius + e.def.radius) { e.stunT = Math.max(e.stunT, def.power * run.mods.spellPower); damageEnemy(run, e, power * 0.2, { pierce: true, silent: true }); }
      run.events.push({ t: 'spell', id, x: TOWER.x, y: TOWER.y, r: def.radius }); break;
    case 'thunder': // Blitzsturm wirkt nur begrenzte Zeit; die Schlaege kommen in stepSpells
      run.thunderT = BALANCE.thunderSeconds; run.thunderAcc = 0;
      run.events.push({ t: 'spell', id, x: TOWER.x, y: TOWER.y, r: 0 }); break;
  }
  run.spells[id]!.cd = spellCooldown(run, id);
  run.stats.spells++;
  return true;
}

export function stepSpells(run: RunState, dt: number): void {
  if (run.thunderT > 0) {
    run.thunderT -= dt; run.thunderAcc += dt;
    while (run.thunderAcc >= BALANCE.thunderEvery) {
      run.thunderAcc -= BALANCE.thunderEvery;
      const alive = run.enemies.filter(e => !e.dead); if (!alive.length) break;
      const e = alive[Math.floor(run.rng() * alive.length)];
      run.events.push({ t: 'bolt', pts: [{ x: e.x + (run.rng() - 0.5) * 20, y: e.y - 80 }, { x: e.x, y: e.y - 3 }] });
      damageEnemy(run, e, spellPower(run, 'thunder') / (BALANCE.thunderSeconds / BALANCE.thunderEvery) * 3, { pierce: true, reveal: true });
    }
  }
  for (const k of Object.keys(run.spells) as SpellId[]) { const s = run.spells[k]!; if (s.cd > 0) s.cd -= dt; }
  if (run.tower.shieldT > 0) run.tower.shieldT -= dt;
}
