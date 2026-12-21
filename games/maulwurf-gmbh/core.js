// Maulwurf GmbH – Spielregeln ohne Grafik: Werte, Käufe, Welt, eine Grabschicht, Offline-Ertrag, Speichern.
const Core = (() => {
  const D = (typeof Data !== 'undefined') ? Data : require('./data.js');
  const { TILE, COLS, CORE, TILES, LAYERS } = D;
  const ALL = [...D.UPGRADES, ...D.BOARD, ...D.GEMS];
  const BYID = Object.fromEntries(ALL.map((u) => [u.id, u]));
  const SAVE_VERSION = 1;
  const HEART_HP = 4e7;

  function newMeta() {
    return {
      version: SAVE_VERSION, taler: 0, kr: 0, aktien: 0, up: {}, best: 0, total: 0, totalRun: 0, runs: 0,
      bestRate: 0, found: {}, bestChain: 0, ach: {}, heart: HEART_HP, heartMax: HEART_HP, coreDone: 0, prestiges: 0,
      lastSeen: Date.now(), played: 0, seenNodes: {}, settings: { vol: 0.7, music: 0.5, shake: 1, lite: false },
    };
  }

  const lvl = (m, id) => m.up[id] || 0;
  function sum(m, key, list = ALL) {
    let s = 0;
    for (const u of list) { const L = lvl(m, u.id); if (L && u.fx[key]) s += u.fx[key] * L; }
    return s;
  }
  function prod(m, key) { // "xN pro Stufe"
    let p = 1;
    for (const u of ALL) { const L = lvl(m, u.id); if (L && u.fx[key]) p *= Math.pow(1 + u.fx[key], L); }
    return p;
  }
  function achCount(m) { return Object.keys(m.ach).length; }

  function stats(m) {
    const aktienMult = 1 + m.aktien * (0.1 + sum(m, 'aktieBonus'));
    return {
      dmg: (1 + sum(m, 'dmg')) * (1 + sum(m, 'dmgPct')) * prod(m, 'dmgX'),
      rate: 4 * (1 + sum(m, 'rate')),
      radius: TILE * 0.95 * (1 + sum(m, 'radius')),
      puste: 15 + sum(m, 'puste'),
      speed: 170 * (1 + sum(m, 'speed')),
      crit: Math.min(0.6, sum(m, 'crit')), critMult: 3 + sum(m, 'critMult'),
      value: (1 + sum(m, 'value')) * prod(m, 'valueX') * aktienMult * (1 + 0.02 * achCount(m)),
      ore: 1 + sum(m, 'ore'), oreValue: 1 + sum(m, 'oreValue'), double: Math.min(0.5, sum(m, 'double')),
      tnt: sum(m, 'tnt'), blast: 1 + sum(m, 'blast'), blastDmg: 1 + sum(m, 'blastDmg'), chain: sum(m, 'chain'),
      wurm: 0.003 + sum(m, 'wurm'), wurmT: 2 + sum(m, 'wurmT'), hazard: Math.min(0.75, sum(m, 'hazard')),
      lift: Math.min(0.75, sum(m, "lift")), workers: sum(m, 'workers'), workerPct: 1 + sum(m, 'workerPct'),
      offlineH: 8 + sum(m, 'offlineH'), kr: 1 + sum(m, 'kr'), krX: prod(m, 'krX'),
    };
  }

  // ---------- Kaufen ----------
  const curOf = (u) => u.cur || 'taler';
  const GROW_K = 2.4; // alle Preissteigerungen gemeinsam steiler oder flacher
  function cost(m, id) { const u = BYID[id]; const g = u.cur ? u.grow : 1 + (u.grow - 1) * GROW_K; return Math.ceil(u.cost * Math.pow(g, lvl(m, id))); }
  function unlocked(m, id) { const u = BYID[id]; return !u.req.length || u.req.some((r) => lvl(m, r) > 0); }
  function canBuy(m, id) { const u = BYID[id]; return unlocked(m, id) && lvl(m, id) < u.max && m[curOf(u)] >= cost(m, id); }
  function buy(m, id) {
    if (!canBuy(m, id)) return false;
    const u = BYID[id];
    m[curOf(u)] -= cost(m, id);
    m.up[id] = lvl(m, id) + 1;
    return true;
  }

  // ---------- Welt ----------
  function hash(a, b, c) { // schnelles, festes Zufallsmuster
    let h = (a * 374761393 + b * 668265263 + c * 2147483647) | 0;
    h = Math.imul(h ^ (h >>> 13), 1274126177);
    h ^= h >>> 16;
    return (h >>> 0) / 4294967296;
  }
  function layerAt(row) { let l = LAYERS[0]; for (const x of LAYERS) if (row >= x.from) l = x; return l; }
  function pickWeighted(list, r) { const tot = list.reduce((a, x) => a + x[1], 0); let t = r * tot; for (const x of list) { t -= x[1]; if (t <= 0) return x[0]; } return list[0][0]; }
  function genTile(run, row, col) {
    const st = run.st, seed = run.seed;
    if (row >= CORE && row < CORE + 3) return mk('herz', row);
    const L = layerAt(row);
    if (L.caves) { // Höhlen: zusammenhängende Lücken
      const n = hash(seed, Math.floor(row / 3), Math.floor(col / 3)) * 0.6 + hash(seed + 7, row, col) * 0.4;
      if (n < L.caves * 1.6 && row > L.from + 3) return null;
    }
    const r = hash(seed + 1, row, col);
    if (row > 4 && r < st.tnt) return mk('tnt', row);
    if (row > 2 && hash(seed + 2, row, col) < st.wurm) return mk('wurm', row);
    if (L.hazard && hash(seed + 3, row, col) < L.hazard[1]) return mk(L.hazard[0], row);
    const ro = hash(seed + 4, row, col), vein = hash(seed + 5, Math.floor(row / 2), Math.floor(col / 2));
    let acc = 0;
    for (const [id, p] of L.ores) {
      acc += p * st.ore * (vein < 0.5 ? 1.6 : 0.4); // Erze kommen in Adern
      if (ro < acc) return mk(id, row);
    }
    return mk(pickWeighted(L.base, hash(seed + 6, row, col)), row);
  }
  function mk(type, row) {
    const T = TILES[type];
    const hp = T.heart ? Infinity : T.hp * Math.pow(1.026, row);
    return { t: type, hp, max: hp };
  }
  function tile(run, row, col) {
    if (row < 0 || col < 0 || col >= COLS) return null;
    let r = run.rows.get(row);
    if (!r) { r = []; for (let c = 0; c < COLS; c++) r.push(genTile(run, row, c)); run.rows.set(row, r); }
    return r[col];
  }

  // ---------- Eine Schicht (Runde) ----------
  function newRun(m, seed) {
    const st = stats(m);
    const startRow = Math.max(0, Math.floor(m.best * st.lift));
    const run = {
      st, seed: seed == null ? Math.floor(Math.random() * 1e9) : seed, t: 0, puste: st.puste, maxPuste: st.puste,
      x: (COLS * TILE) / 2, y: startRow * TILE - TILE * 0.5, camY: startRow * TILE - TILE * 2, startRow,
      rows: new Map(), earned: 0, kr: 0, depth: startRow, chain: 0, chainT: 0, bestChain: 0, broken: 0, hitT: 0,
      events: [], over: false, found: {}, heartDmg: 0, vx: 0, vy: 0, dir: 1,
    };
    // Einstiegsloch freiräumen
    for (let r = startRow - 3; r < startRow; r++) for (let c = 0; c < COLS; c++) { if (r >= 0) { tile(run, r, c); run.rows.get(r)[c] = null; } }
    return run;
  }
  const VIEW_ROWS = 12;
  function step(m, run, dt, tx, ty) {
    if (run.over) return;
    const st = run.st;
    run.t += dt;
    run.puste -= dt;
    if (run.chainT > 0) { run.chainT -= dt; if (run.chainT <= 0) run.chain = 0; }
    // Bewegung zum Ziel, aber nur durch freie Felder
    const dx = tx - run.x, dy = ty - run.y, d = Math.hypot(dx, dy);
    if (d > 2) {
      const sp = Math.min(d, st.speed * dt);
      const nx = run.x + (dx / d) * sp, ny = run.y + (dy / d) * sp;
      if (dx) run.dir = dx > 0 ? 1 : -1;
      const free = (x, y) => { const t = tile(run, Math.floor(y / TILE), Math.floor(x / TILE)); return !t && x > 10 && x < COLS * TILE - 10 && y > run.camY + 8; };
      if (free(nx, ny)) { run.x = nx; run.y = ny; } else if (free(nx, run.y)) run.x = nx; else if (free(run.x, ny)) run.y = ny;
    }
    run.camY = Math.max(run.camY, run.y - VIEW_ROWS * TILE * 0.4);
    const depth = Math.floor(run.y / TILE);
    if (depth > run.depth) { run.depth = depth; if (depth > m.best) { m.best = depth; run.events.push({ k: 'record', d: depth }); } }
    // Graben
    run.hitT += dt;
    const iv = 1 / st.rate;
    while (run.hitT >= iv) { run.hitT -= iv; dig(m, run); }
    stepPending(m, run);
    if (run.puste <= 0) { run.puste = 0; endRun(m, run); }
  }
  function dig(m, run) {
    const st = run.st, R = st.radius;
    const r0 = Math.floor((run.y - R) / TILE), r1 = Math.floor((run.y + R) / TILE);
    const c0 = Math.max(0, Math.floor((run.x - R) / TILE)), c1 = Math.min(COLS - 1, Math.floor((run.x + R) / TILE));
    const crit = Math.random() < st.crit;
    const dmg = st.dmg * (crit ? st.critMult : 1);
    let any = false;
    for (let r = r0; r <= r1; r++) for (let c = c0; c <= c1; c++) {
      const t = tile(run, r, c);
      if (!t) continue;
      const cx = (c + 0.5) * TILE, cy = (r + 0.5) * TILE;
      if (Math.hypot(cx - run.x, cy - run.y) > R + TILE * 0.2) continue;
      hit(m, run, r, c, t, dmg, crit);
      any = true;
    }
    if (any) run.events.push({ k: 'dig', x: run.x, y: run.y, crit });
  }
  function hit(m, run, r, c, t, dmg, crit) {
    if (TILES[t.t].heart) {
      if (!crit && dmg > run.st.dmg * run.st.critMult) dmg *= 0.1; // Sprengkisten kratzen am Herz nur
      const real = Math.min(dmg, m.heart);
      m.heart -= real; run.heartDmg += real;
      const v = Math.floor(TILES.herz.v * run.st.value * real / 1e5);
      run.earned += v;
      run.events.push({ k: 'heart', r, c, dmg: real, crit });
      if (m.heart <= 0 && !run.coreHit) { run.coreHit = true; m.coreDone++; run.events.push({ k: 'core' }); clearHeart(run); }
      return;
    }
    t.hp -= dmg;
    if (crit) run.events.push({ k: 'crit', r, c });
    if (t.hp <= 0) breakTile(m, run, r, c, t);
  }
  function clearHeart(run) { for (let r = CORE; r < CORE + 3; r++) { const row = run.rows.get(r); if (row) for (let c = 0; c < COLS; c++) row[c] = null; } }
  function breakTile(m, run, r, c, t) {
    const st = run.st, T = TILES[t.t];
    run.rows.get(r)[c] = null;
    run.broken++;
    if (T.tnt) { explode(m, run, r, c); return; }
    if (T.snack) { const s = st.wurmT * Math.pow(0.8, run.snacks = (run.snacks || 0) + 1); run.puste = Math.min(run.maxPuste, run.puste + s); run.events.push({ k: 'snack', r, c, s }); return; }
    if (T.hazard) { const loss = T.hazard * (1 - st.hazard); run.puste -= loss; run.events.push({ k: 'hazard', r, c, s: loss }); return; }
    let v = T.v * Math.pow(1.005, r) * st.value * (T.ore ? st.oreValue : 1) * (1 + Math.min(20, run.chain) * st.chain);
    let n = 1;
    if (T.ore && Math.random() < st.double) n = 2;
    v = Math.floor(v * n);
    run.earned += v;
    let kr = 0;
    if (T.kr) { kr = Math.floor((T.kr + st.kr - 1) * st.krX * n); run.kr += kr; }
    if (T.ore) run.found[t.t] = (run.found[t.t] || 0) + 1;
    run.events.push({ k: 'break', r, c, t: t.t, v, kr, n });
  }
  function explode(m, run, r, c) {
    const st = run.st;
    run.chain = run.chainT > 0 ? run.chain + 1 : 1;
    run.chainT = 1.6;
    run.bestChain = Math.max(run.bestChain, run.chain);
    const R = 2.2 * st.blast, dmg = Math.max(8, st.dmg * 6) * st.blastDmg;
    run.events.push({ k: 'boom', r, c, R, chain: run.chain });
    const span = Math.ceil(R);
    const later = [];
    for (let rr = r - span; rr <= r + span; rr++) for (let cc = c - span; cc <= c + span; cc++) {
      if (Math.hypot(rr - r, cc - c) > R) continue;
      const t = tile(run, rr, cc);
      if (!t) continue;
      if (TILES[t.t].tnt) { later.push([rr, cc, t]); continue; }
      hit(m, run, rr, cc, t, dmg, false);
    }
    run.pending = (run.pending || []).concat(later.map(([rr, cc]) => ({ rr, cc, at: run.t + 0.12 })));
  }
  function stepPending(m, run) { // Kettenexplosionen kurz versetzt, damit man sie sieht
    if (!run.pending || !run.pending.length) return;
    const now = [], rest = [];
    for (const p of run.pending) (p.at <= run.t ? now : rest).push(p);
    run.pending = rest;
    for (const p of now) { const t = tile(run, p.rr, p.cc); if (t && TILES[t.t].tnt) breakTile(m, run, p.rr, p.cc, t); }
  }
  function endRun(m, run) {
    if (run.over) return;
    run.over = true;
    m.taler += run.earned; m.total += run.earned; m.totalRun += run.earned; m.kr += run.kr; m.runs++;
    m.bestChain = Math.max(m.bestChain, run.bestChain);
    for (const k in run.found) m.found[k] = (m.found[k] || 0) + run.found[k];
    if (run.t > 3) m.bestRate = Math.max(m.bestRate, run.earned / run.t);
    run.events.push({ k: 'end' });
  }

  // ---------- Kollegen (läuft immer, auch offline) ----------
  function idleRate(m) { const st = stats(m); return st.workers * st.workerPct * 0.05 * m.bestRate; }
  function idleTick(m, sec) { const v = idleRate(m) * sec; m.taler += v; m.total += v; m.totalRun += v; return v; }
  function offline(m, now = Date.now()) {
    const sec = Math.max(0, (now - (m.lastSeen || now)) / 1000);
    m.lastSeen = now;
    if (sec < 30) return { sec, v: 0 };
    const cap = stats(m).offlineH * 3600;
    const s = Math.min(sec, cap);
    return { sec, v: idleTick(m, s) };
  }

  // ---------- Börsengang (Neustart) ----------
  const PRESTIGE_DEPTH = 160;
  function aktienGain(m) { return m.best >= PRESTIGE_DEPTH ? Math.floor(Math.sqrt(m.totalRun / 2e4)) : 0; }
  function prestige(m) {
    const g = aktienGain(m);
    if (g <= 0) return 0;
    const keep = {};
    for (const u of [...D.BOARD, ...D.GEMS]) if (m.up[u.id]) keep[u.id] = m.up[u.id];
    if (m.up.b_auto) for (const id of ['aufzug', 'grosslift']) if (m.up[id]) keep[id] = m.up[id];
    m.aktien += g; m.up = keep; m.best = 0; m.totalRun = 0; m.bestRate = 0; m.prestiges++;
    m.taler = m.up.b_start ? 500 * Math.pow(10, m.up.b_start - 1) : 0;
    if (m.coreDone && m.heart <= 0) { m.heartMax *= 25; m.heart = m.heartMax; }
    return g;
  }

  function checkAch(m) {
    const fresh = [];
    for (const a of D.ACH) if (!m.ach[a.id] && a.test(m)) { m.ach[a.id] = Date.now(); fresh.push(a); }
    return fresh;
  }

  // ---------- Speichern ----------
  function serialize(m) { return JSON.stringify(m); }
  function deserialize(txt) {
    const d = JSON.parse(txt);
    if (!d || typeof d !== 'object' || typeof d.version !== 'number') throw new Error('Kein Spielstand');
    if (d.version > SAVE_VERSION) throw new Error('Spielstand ist von einer neueren Version');
    const m = Object.assign(newMeta(), d);
    m.settings = Object.assign(newMeta().settings, d.settings || {});
    for (const k of ['taler', 'kr', 'aktien', 'best', 'total', 'totalRun', 'heart']) if (!Number.isFinite(m[k])) m[k] = newMeta()[k];
    return m;
  }

  return { D, ALL, BYID, HEART_HP, PRESTIGE_DEPTH, VIEW_ROWS, newMeta, stats, cost, unlocked, canBuy, buy, lvl, newRun, step, stepPending, endRun, tile, layerAt,
    idleRate, idleTick, offline, aktienGain, prestige, checkAch, serialize, deserialize, hash };
})();
if (typeof module !== 'undefined') module.exports = Core;
