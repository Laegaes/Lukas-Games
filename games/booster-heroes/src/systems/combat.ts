import { TOWER } from '../data/config';
import { BALANCE, monsterHp } from '../data/balance';
import { ENEMIES } from '../data/enemies';
import { HEROES } from '../data/cards';
import { endRun } from './finish';
import { markEnemy } from './meta';
import { addUnit } from './units';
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
  run.events.push({ t: 'enemyDie', enemy: e });
  if (e.def.splitsInto) {
    for (let i = 0; i < 2; i++) spawnEnemy(run, ENEMIES[e.def.splitsInto], { x: e.x + (i ? 6 : -6), y: e.y + 2, hpMul: 1 });
  }
  onKillPerks(run, e);
  if (e.boss) { run.bossAlive = false; run.stats.bosses++; if (run.wave >= BALANCE.bossEvery) win(run); }
}

/** Heldenspezifische Skill-Effekte bei einem Kill: Knappen-Kopie, Berserker-Blutdurst, Faustmeister-Sprung. */
function onKillPerks(run: RunState, e: Enemy): void {
  const m = run.mods;
  for (const u of run.units) {
    if (u.dead || u.minion) continue;
    if (m.leech > 0 && u.id === 'barbarian' && dist(u.x, u.y, e.x, e.y) < 50) u.hp = Math.min(u.maxHp, u.hp + u.maxHp * m.leech);
    if (m.monkReset > 0 && u.id === 'monk') u.ability = 0;
  }
  if (m.cloneChance > 0 && run.rng() < m.cloneChance) {
    const sq = run.units.find(u => !u.dead && !u.minion && u.id === 'squire');
    if (sq && run.units.length < 60) addUnit(run, 'squire', sq.foil, { minion: true, owner: sq.uid, x: sq.x + 6, y: sq.y + 3 });
  }
}

function win(run: RunState): void { endRun(run, true); }

export function damageUnit(run: RunState, u: Unit, dmg: number): void {
  if (u.dead) return;
  const arm = u.minion ? 0 : HEROES[u.id].armor ?? 0;
  if (!u.minion && u.id === 'knight' && run.mods.knightBlock > 0 && run.rng() < run.mods.knightBlock) {
    run.events.push({ t: 'hit', x: u.x, y: u.y - 8, dmg: 0, crit: false, uid: -1, boss: false });
    if (run.mods.knightStun > 0) { const near = nearestEnemy(run, u.x, u.y, 30); if (near) near.stunT = Math.max(near.stunT, 1.2); }
    return;
  }
  u.hp -= dmg * (1 - arm);
  if (u.hp <= 0) {
    u.dead = true; run.events.push({ t: 'unitDie', unit: u });
    if (!u.minion && u.id === 'barbarian' && run.mods.skelDeath > 0) addUnit(run, 'barbarian', false, { minion: true, owner: u.uid, x: u.x, y: u.y });
  }
}

export function damageTower(run: RunState, rawDmg: number): void {
  if (run.tower.shieldT > 0 || run.rng() < run.mods.towerBlock) { run.events.push({ t: 'towerHit', dmg: 0, blocked: true }); return; }
  const dmg = rawDmg * (1 - run.mods.towerResist);
  if (run.tower.aegis > 0) {
    run.tower.aegis -= dmg; run.events.push({ t: 'towerHit', dmg: 0, blocked: true });
    if (run.tower.aegis <= 0) { // Schild gebrochen: Schockwelle beschaedigt und betaeubt alle Gegner
      run.tower.aegis = 0;
      const power = monsterHp(ENEMIES.slime, run.wave, run.chapter) * 3;
      for (const en of run.enemies) if (!en.dead) { en.stunT = Math.max(en.stunT, 2.5); damageEnemy(run, en, power, { pierce: true, silent: true }); }
      run.events.push({ t: 'spell', id: 'stun', x: TOWER.x, y: TOWER.y, r: 260 });
    }
    return;
  }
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
    if (e.boss && bossSlam(run, e, dt)) continue;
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

/** Boss-Flaechenangriff: zielt auf die dichteste Heldengruppe, warnt kurz vorher, dann Schaden an allen im Radius. Liefert true, solange der Boss stampft. */
function bossSlam(run: RunState, e: Enemy, dt: number): boolean {
  const R = BALANCE.bossSlamRadius;
  if (e.slamWind > 0) {
    e.slamWind -= dt;
    if (e.slamWind <= 0) {
      for (const u of run.units) if (!u.dead && dist(u.x, u.y, e.slamX, e.slamY) <= R) damageUnit(run, u, e.dmg * BALANCE.bossSlamMult);
      run.events.push({ t: 'slam', x: e.slamX, y: e.slamY, r: R, warn: false });
      e.slamT = BALANCE.bossSlamEvery;
    }
    return true;
  }
  e.slamT -= dt;
  if (e.slamT > 0) return false;
  // Ziel: die Position mit den meisten Helden in Reichweite
  let best: Unit | null = null, bc = 0;
  for (const u of run.units) {
    if (u.dead || dist(u.x, u.y, e.x, e.y) > 170) continue;
    const n = run.units.filter(o => !o.dead && dist(o.x, o.y, u.x, u.y) <= R).length;
    if (n > bc) { bc = n; best = u; }
  }
  if (!best) { e.slamT = 1; return false; }
  e.slamX = best.x; e.slamY = best.y; e.slamWind = BALANCE.bossSlamWarn;
  run.events.push({ t: 'slam', x: e.slamX, y: e.slamY, r: R, warn: true });
  return true;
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
    if (p.bounces > 0) { // Prallpfeil: springt zum naechsten Gegner
      let nx: Enemy | null = null, nd = 60;
      for (const e of run.enemies) { if (e.dead || e === p.target || !targetable(e)) continue; const d = dist(e.x, e.y, p.tx, p.ty); if (d < nd) { nd = d; nx = e; } }
      if (nx) run.projs.push({ ...p, uid: run.nextUid++, x: p.tx, y: p.ty, tx: nx.x, ty: nx.y, target: nx, dmg: p.dmg * 0.75, bounces: p.bounces - 1, dead: false });
    }
  }
}

export function slowEnemy(e: Enemy, secs: number, mul: number): void { e.slowT = Math.max(e.slowT, secs); e.slowMul = Math.min(e.slowMul, mul); }
