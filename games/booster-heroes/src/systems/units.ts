import { HEROES, MINION, type HeroDef, type HeroId } from '../data/cards';
import { TOWER } from '../data/config';
import { BALANCE } from '../data/balance';
import { damageEnemy, dist, nearestEnemy, slowEnemy, targetable } from './combat';
import { heroLevelMult } from './meta';
import type { Enemy, RunState, Unit } from './state';

const defOf = (u: Unit): HeroDef => (u.minion ? MINION : HEROES[u.id]);

/** Held auf das Spielfeld setzen (Foil: +50% Werte). */
export function addUnit(run: RunState, id: HeroId, foil: boolean, opts: { minion?: boolean; owner?: number; x?: number; y?: number; giant?: boolean } = {}): Unit {
  const def = opts.minion ? MINION : HEROES[id];
  const a = run.rng() * Math.PI * 2, r = 46 + run.rng() * 40;
  const f = foil ? BALANCE.foilStatMult : 1;
  const lv = opts.minion ? 1 : heroLevelMult(run.meta, id);
  const gHp = opts.giant ? BALANCE.giantHp : 1, gDmg = opts.giant ? BALANCE.giantDmg : 1;
  const hp = def.hp * run.mods.heroHp * f * lv * gHp;
  const u: Unit = {
    uid: run.nextUid++, id, minion: !!opts.minion, owner: opts.owner ?? 0,
    x: opts.x ?? TOWER.x + Math.cos(a) * r, y: opts.y ?? TOWER.y + Math.sin(a) * r * 0.8,
    hp, maxHp: hp, dmg: def.dmg * run.mods.heroDmg * f * lv * gDmg * (!opts.minion && id === 'pyromancer' ? run.mods.pyroDmg : 1), cd: run.rng() * 0.4, ability: 2 + run.rng() * 2,
    facing: 1, foil, buff: 1, atkAnim: 0, dead: false, life: opts.minion ? 16 : 0,
    homeA: a, homeR: 52 + run.rng() * 44, stun: 0, giant: !!opts.giant
  };
  run.units.push(u);
  run.events.push({ t: 'unitSpawn', unit: u });
  return u;
}

function move(u: Unit, tx: number, ty: number, speed: number, dt: number, stop = 0): number {
  const d = dist(u.x, u.y, tx, ty);
  if (d > stop) { const s = Math.min(speed * dt, d - stop); u.x += ((tx - u.x) / d) * s; u.y += ((ty - u.y) / d) * s; }
  if (Math.abs(tx - u.x) > 0.5) u.facing = tx > u.x ? 1 : -1;
  return d;
}
const goHome = (u: Unit, def: HeroDef, dt: number): void => {
  const hx = TOWER.x + Math.cos(u.homeA) * u.homeR, hy = TOWER.y + Math.sin(u.homeA) * u.homeR * 0.8;
  move(u, hx, hy, def.speed * 0.7, dt, 3);
};
function enemyNearTower(run: RunState, u: Unit, maxD: number): Enemy | null {
  let best: Enemy | null = null, bd = maxD;
  for (const e of run.enemies) {
    if (!targetable(e) || dist(e.x, e.y, TOWER.x, TOWER.y) > BALANCE.heroLeash) continue;
    const d = dist(u.x, u.y, e.x, e.y) - e.def.radius;
    if (d < bd) { bd = d; best = e; }
  }
  return best;
}

export function stepUnits(run: RunState, dt: number): void {
  // Banner-Aura vorberechnen
  for (const u of run.units) u.buff = 1;
  for (const b of run.units) if (!b.dead && !b.minion && b.id === 'banner') {
    for (const u of run.units) if (!u.dead && u !== b && dist(u.x, u.y, b.x, b.y) <= HEROES.banner.reach) u.buff = Math.max(u.buff, 1.25);
  }
  for (const u of run.units) {
    if (u.dead) continue;
    const def = defOf(u);
    u.cd -= dt; u.ability -= dt; if (u.atkAnim > 0) u.atkAnim -= dt * 5;
    if (u.life > 0) { u.life -= dt; if (u.life <= 0) { u.dead = true; run.events.push({ t: 'unitDie', unit: u }); continue; } }
    switch (def.behavior) {
      case 'melee': case 'cone': meleeAI(run, u, def, dt); break;
      case 'leap': leapAI(run, u, def, dt); break;
      case 'ranged': case 'chain': case 'summon': rangedAI(run, u, def, dt); break;
      case 'heal': healAI(run, u, def, dt); break;
      case 'aura': goHome(u, def, dt); break;
    }
  }
  run.units = run.units.filter(u => !u.dead);
  separateUnits(run);
}

function meleeAI(run: RunState, u: Unit, def: HeroDef, dt: number): void {
  const tgt = enemyNearTower(run, u, 260);
  if (!tgt) { goHome(u, def, dt); return; }
  const reach = def.reach + tgt.def.radius;
  const d = move(u, tgt.x, tgt.y, def.speed, dt, reach * 0.8);
  if (d <= reach + 2 && u.cd <= 0) {
    u.cd = def.cd / run.mods.heroSpeed; u.atkAnim = 1;
    const dmg = u.dmg * u.buff;
    if (def.behavior === 'cone') {
      const dirx = tgt.x - u.x, diry = tgt.y - u.y, dl = Math.hypot(dirx, diry) || 1;
      for (const e of run.enemies) {
        if (!targetable(e)) continue;
        const ex = e.x - u.x, ey = e.y - u.y, ed = Math.hypot(ex, ey);
        if (ed <= def.reach * 1.8 * run.mods.coneBonus + e.def.radius && (ex * dirx + ey * diry) / (ed * dl || 1) > 0.5) damageEnemy(run, e, dmg);
      }
    } else damageEnemy(run, tgt, dmg);
  }
}

function leapAI(run: RunState, u: Unit, def: HeroDef, dt: number): void {
  if (u.ability <= 0) {
    let weak: Enemy | null = null, bw = 1;
    for (const e of run.enemies) {
      if (!targetable(e) || dist(e.x, e.y, TOWER.x, TOWER.y) > BALANCE.heroLeash + 40) continue;
      const ratio = e.hp / e.maxHp;
      if (ratio < 0.55 && ratio < bw && dist(u.x, u.y, e.x, e.y) < 170) { bw = ratio; weak = e; }
    }
    if (weak) {
      run.events.push({ t: 'leap', x1: u.x, y1: u.y, x2: weak.x, y2: weak.y });
      u.x = weak.x - weak.facing * 8; u.y = weak.y; u.ability = 3.2; u.atkAnim = 1;
      damageEnemy(run, weak, u.dmg * u.buff * 2.5, { crit: true });
      return;
    }
  }
  meleeAI(run, u, def, dt);
}

function rangedAI(run: RunState, u: Unit, def: HeroDef, dt: number): void {
  const R = def.reach * run.mods.heroRange * (def.id === 'archer' || def.id === 'ranger' ? run.mods.archerRange : 1);
  // Beschwörer: Diener rufen
  if (def.behavior === 'summon' && u.ability <= 0 && run.enemies.length) {
    const mine = run.units.filter(m => m.minion && m.owner === u.uid && !m.dead).length;
    if (mine < 3) { addUnit(run, u.id, u.foil, { minion: true, owner: u.uid, x: u.x + 8, y: u.y + 4 }); u.ability = 8; u.atkAnim = 1; }
    else u.ability = 2;
  }
  const tgt = enemyNearTower(run, u, R + 70);
  if (!tgt) { goHome(u, def, dt); return; }
  const d = dist(u.x, u.y, tgt.x, tgt.y);
  if (d < R * 0.38) { // Abstand halten
    const ax = u.x - tgt.x, ay = u.y - tgt.y, l = Math.hypot(ax, ay) || 1;
    move(u, u.x + (ax / l) * 20, u.y + (ay / l) * 20, def.speed, dt);
  } else if (d > R * 0.92) move(u, tgt.x, tgt.y, def.speed, dt, R * 0.85);
  if (Math.abs(tgt.x - u.x) > 0.5) u.facing = tgt.x > u.x ? 1 : -1;
  if (d <= R + tgt.def.radius && u.cd <= 0) {
    u.cd = def.cd / run.mods.heroSpeed; u.atkAnim = 1;
    const dmg = u.dmg * u.buff;
    if (def.behavior === 'chain') chainLightning(run, u, tgt, dmg);
    else {
      const crit = !!def.crit && run.rng() < def.crit;
      const kind = def.id === 'archer' || def.id === 'ranger' ? 'arrow' : def.splash ? 'fire' : 'orb';
      run.projs.push({
        uid: run.nextUid++, kind, x: u.x, y: u.y - 8, tx: tgt.x, ty: tgt.y, target: tgt, targetUnit: null,
        speed: kind === 'arrow' ? 240 : 170, dmg: dmg * (crit ? 2.5 : 1), splash: def.splash ?? 0, slow: !!def.slow, crit,
        color: def.slow ? 0x8fe8ff : kind === 'fire' ? 0xff8a2a : 0xb86bff, dead: false, fromEnemy: false, bounces: kind === 'arrow' ? Math.round(run.mods.bounce) : 0
      });
      run.events.push({ t: 'shot', kind });
    }
  }
}

function chainLightning(run: RunState, u: Unit, first: Enemy, dmg: number): void {
  const hit = new Set<Enemy>(); const pts = [{ x: u.x, y: u.y - 10 }];
  let cur: Enemy | null = first, d = dmg;
  for (let n = 0; n < 4 && cur; n++) {
    hit.add(cur); pts.push({ x: cur.x, y: cur.y - 4 }); damageEnemy(run, cur, d, { pierce: false }); d *= 0.8;
    const from: Enemy = cur; let nx: Enemy | null = null, nd = 60;
    for (const e of run.enemies) { if (!targetable(e) || hit.has(e)) continue; const dd = dist(e.x, e.y, from.x, from.y); if (dd < nd) { nd = dd; nx = e; } }
    cur = nx;
  }
  run.events.push({ t: 'bolt', pts });
}

function healAI(run: RunState, u: Unit, def: HeroDef, dt: number): void {
  // niedrigste HP-Quote unter Verbündeten (Turm zählt mit)
  let tgtU: Unit | null = null, ratio = 0.85;
  for (const a of run.units) { if (a.dead || a === u) continue; const r = a.hp / a.maxHp; if (r < ratio && dist(u.x, u.y, a.x, a.y) < 200) { ratio = r; tgtU = a; } }
  const towerRatio = run.tower.hp / run.tower.max;
  const healTower = !tgtU && towerRatio < 0.85;
  if (!tgtU && !healTower) { goHome(u, def, dt); return; }
  const tx = tgtU ? tgtU.x : TOWER.x, ty = tgtU ? tgtU.y : TOWER.y + 20;
  const d = move(u, tx, ty, def.speed, dt, def.reach * 0.6);
  if (d <= def.reach + (healTower ? TOWER.radius : 4) && u.cd <= 0) {
    u.cd = def.cd / run.mods.heroSpeed; u.atkAnim = 1; const amount = u.dmg * u.buff * (healTower ? run.tower.max * 0.01 : 1.2);
    if (tgtU) tgtU.hp = Math.min(tgtU.maxHp, tgtU.hp + amount); else run.tower.hp = Math.min(run.tower.max, run.tower.hp + amount);
    run.events.push({ t: 'heal', x: tx, y: ty - 8, amount });
  }
}

function separateUnits(run: RunState): void {
  const list = run.units;
  for (let i = 0; i < list.length; i++) {
    const a = list[i];
    const dx0 = a.x - TOWER.x, dy0 = a.y - TOWER.y, d0 = Math.hypot(dx0, dy0), min0 = TOWER.radius + 6;
    if (d0 < min0 && d0 > 0) { a.x = TOWER.x + (dx0 / d0) * min0; a.y = TOWER.y + (dy0 / d0) * min0; }
    for (let j = i + 1; j < list.length; j++) {
      const b = list[j], dx = b.x - a.x, dy = b.y - a.y, d2 = dx * dx + dy * dy, min = 9;
      if (d2 > 0 && d2 < min * min) { const d = Math.sqrt(d2), push = (min - d) * 0.3; a.x -= (dx / d) * push; a.y -= (dy / d) * push; b.x += (dx / d) * push; b.y += (dy / d) * push; }
    }
  }
}

/** Frostmagier-Verlangsamung auch fuer Zauber nutzbar. */
export { slowEnemy, nearestEnemy };
