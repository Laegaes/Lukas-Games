import { TOWER } from '../data/config';
import { BALANCE } from '../data/balance';
import { ENEMIES } from '../data/enemies';
import { HEROES } from '../data/cards';
import { endRun } from './finish';
import { markEnemy } from './meta';
import type { Enemy, Proj, RunState, Unit } from './state';
import { spawnEnemy } from './waves';

export const dist = (ax: number, ay: number, bx: number, by: number): number => Math.hypot(ax - bx, ay - by);

/** Kann ein Held/Projektil das Monster anvisieren? Geister sind erst nah am Turm oder nach einem Treffer sichtbar. */
export function targetable(e: Enemy): boolean {
  if (e.dead) return false;
  if (!e.def.invisible) return true;
  return e.revealT > 0 || dist(e.x, e.y, TOWER.x, TOWER.y) < 105;
}

export function nearestEnemy(run: RunState, x: number, y: number, maxD: number): Enemy | null {
  let best: Enemy | null = null, bd = maxD;
  for (const e of run.enemies) {
    if (!targetable(e)) continue;
    const d = dist(x, y, e.x, e.y) - e.def.radius;
    if (d < bd) { bd = d; best = e; }
  }
  return best;
}

export function addCoins(run: RunState, amount: number, x?: number, y?: number): void {
  run.coins += amount; run.stats.coinsEarned += amount;
  if (x !== undefined && y !== undefined) run.events.push({ t: 'coin', x, y, amount });
}

/** Schaden auf ein Monster; Ruestung wirkt gegen alles ausser `pierce`. */
export function damageEnemy(run: RunState, e: Enemy, dmg: number, opts: { crit?: boolean; pierce?: boolean; reveal?: boolean; silent?: boolean } = {}): void {
  if (e.dead) return;
  const final = dmg * (opts.pierce ? 1 : 1 - (e.def.armor ?? 0));
  e.hp -= final;
  if (opts.reveal || e.def.invisible) e.revealT = Math.max(e.revealT, 1.2);
  if (!opts.silent) run.events.push({ t: 'hit', x: e.x, y: e.y, dmg: final, crit: !!opts.crit, uid: e.uid, boss: e.boss });
  if (e.hp <= 0) killEnemy(run, e);
}

export function killEnemy(run: RunState, e: Enemy): void {
  if (e.dead) return;
  e.dead = true; run.stats.kills++;
  markEnemy(run.meta, e.def.id, true);
  const coins = e.def.coin * (1 + run.wave * BALANCE.killCoinPerWave) * run.mods.killCoins;
  addCoins(run, coins, e.x, e.y);
  run.events.push({ t: 'enemyDie', enemy: e });
  if (e.def.splitsInto) {
    for (let i = 0; i < 2; i++) spawnEnemy(run, ENEMIES[e.def.splitsInto], { x: e.x + (i ? 6 : -6), y: e.y + 2, hpMul: 1 });
  }
  if (e.boss) { run.bossAlive = false; if (run.wave >= BALANCE.bossEvery) win(run); }
}

function win(run: RunState): void { endRun(run, true); }

export function damageUnit(run: RunState, u: Unit, dmg: number): void {
  if (u.dead) return;
  const arm = u.minion ? 0 : HEROES[u.id].armor ?? 0;
  u.hp -= dmg * (1 - arm);
  if (u.hp <= 0) { u.dead = true; run.events.push({ t: 'unitDie', unit: u }); }
}

export function damageTower(run: RunState, dmg: number): void {
  if (run.tower.shieldT > 0) { run.events.push({ t: 'towerHit', dmg: 0, blocked: true }); return; }
  run.tower.hp = Math.max(0, run.tower.hp - dmg);
  run.events.push({ t: 'towerHit', dmg, blocked: false });
  if (run.tower.hp <= 0) endRun(run, false);
}

/** Monster: bewegen, Ziel (Held oder Turm) waehlen, angreifen. */
export function stepEnemies(run: RunState, dt: number): void {
  for (const e of run.enemies) {
    if (e.dead) continue;
    if (e.slowT > 0) { e.slowT -= dt; if (e.slowT <= 0) e.slowMul = 1; }
    if (e.revealT > 0) e.revealT -= dt;
    if (e.stunT > 0) { e.stunT -= dt; continue; }
    // Ziel: nächster Held in Aggro-Nähe, sonst der Turm
    let tu: Unit | null = null, bd = 30 + e.def.radius;
    for (const u of run.units) {
      if (u.dead) continue;
      const d = dist(e.x, e.y, u.x, u.y) - (u.minion ? 0 : (HEROES[u.id].armor ? 18 : 0));
      if (d < bd) { bd = d; tu = u; }
    }
    const tx = tu ? tu.x : TOWER.x, ty = tu ? tu.y : TOWER.y;
    const d = dist(e.x, e.y, tx, ty);
    const stopAt = (tu ? 6 : TOWER.radius) + e.def.reach + e.def.radius * 0.4;
    if (Math.abs(tx - e.x) > 0.5) e.facing = tx > e.x ? 1 : -1;
    if (d > stopAt) {
      const step = Math.min(e.def.speed * e.slowMul * dt, d - stopAt);
      e.x += ((tx - e.x) / d) * step; e.y += ((ty - e.y) / d) * step;
    } else {
      e.cd -= dt;
      if (e.cd <= 0) {
        e.cd = e.def.attackCd;
        if (tu) damageUnit(run, tu, e.dmg); else { damageTower(run, e.dmg); e.revealT = Math.max(e.revealT, 0.6); }
      }
    }
  }
  separate(run);
  run.enemies = run.enemies.filter(e => !e.dead);
}

function separate(run: RunState): void {
  const list = run.enemies;
  for (let i = 0; i < list.length; i++) {
    const a = list[i];
    for (let j = i + 1; j < list.length; j++) {
      const b = list[j];
      const dx = b.x - a.x, dy = b.y - a.y, min = (a.def.radius + b.def.radius) * 0.8;
      const d2 = dx * dx + dy * dy;
      if (d2 > 0 && d2 < min * min) {
        const d = Math.sqrt(d2), push = (min - d) * 0.25;
        a.x -= (dx / d) * push; a.y -= (dy / d) * push; b.x += (dx / d) * push; b.y += (dy / d) * push;
      }
    }
  }
}

/** Projektile fliegen, treffen, machen Flächenschaden. */
export function stepProjectiles(run: RunState, dt: number): void {
  for (const p of run.projs) {
    if (p.dead) continue;
    if (p.target && !p.target.dead) { p.tx = p.target.x; p.ty = p.target.y - 3; }
    else if (p.targetUnit && !p.targetUnit.dead) { p.tx = p.targetUnit.x; p.ty = p.targetUnit.y - 3; }
    const d = dist(p.x, p.y, p.tx, p.ty), step = p.speed * dt;
    if (d <= step) { p.dead = true; hitProj(run, p); }
    else { p.x += ((p.tx - p.x) / d) * step; p.y += ((p.ty - p.y) / d) * step; }
  }
  run.projs = run.projs.filter(p => !p.dead);
}

function hitProj(run: RunState, p: Proj): void {
  if (p.fromEnemy) { if (p.targetUnit && !p.targetUnit.dead) damageUnit(run, p.targetUnit, p.dmg); return; }
  if (p.splash > 0) {
    for (const e of run.enemies) if (!e.dead && dist(e.x, e.y, p.tx, p.ty) <= p.splash + e.def.radius) { damageEnemy(run, e, p.dmg, { silent: e !== p.target }); if (p.slow) slowEnemy(e, 1.8, 0.5); }
    run.events.push({ t: 'spell', id: 'fireball', x: p.tx, y: p.ty, r: p.splash * 0.7 });
  } else if (p.target && !p.target.dead) {
    damageEnemy(run, p.target, p.dmg, { crit: p.crit });
    if (p.slow) slowEnemy(p.target, 1.8, 0.5);
  }
}

export function slowEnemy(e: Enemy, secs: number, mul: number): void { e.slowT = Math.max(e.slowT, secs); e.slowMul = Math.min(e.slowMul, mul); }
