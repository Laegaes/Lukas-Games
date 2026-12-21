// Wirtshaus-Rauferei – Spielregeln und Physik ohne Grafik. Läuft beim Gastgeber (und in Node für Tests).
const Sim = (() => {
  const HEROES = {
    wirtin: { name: 'Berta', title: 'Die Wirtin', color: '#e0382b', mass: 1.25, speed: 245,
      special: { id: 'stoss', name: 'Nudelholz-Stoß', desc: 'Kurz ausholen, dann ein langer, sehr harter Stoß geradeaus.', cd: 5.5 } },
    moench: { name: 'Ambrosius', title: 'Der Braumönch', color: '#f2b21d', mass: 1.2, speed: 250,
      special: { id: 'krug', name: 'Bierkrug-Wurf', desc: 'Wirft einen Krug. Trifft hart und hinterlässt eine rutschige Bierpfütze.', cd: 5 } },
    gaukler: { name: 'Fips', title: 'Der Gaukler', color: '#49c45e', mass: 1.0, speed: 290,
      special: { id: 'blitz', name: 'Salto-Sprung', desc: 'Springt ein Stück in Zielrichtung. Der nächste Schubser danach ist doppelt so stark.', cd: 4.5 } },
    rattenfaenger: { name: 'Rudi', title: 'Der Rattenfänger', color: '#22cfc0', mass: 1.05, speed: 260,
      special: { id: 'kaefer', name: 'Mausefalle', desc: 'Legt eine Falle. Wer hineintritt, ist kurz gelähmt (höchstens 2 Fallen).', cd: 4 } },
    kanonier: { name: 'Kuno', title: 'Der Kanonier', color: '#f07a2a', mass: 1.15, speed: 250,
      special: { id: 'buechse', name: 'Donnerbüchse', desc: 'Schrotladung im Kegel nach vorn, wirft alle weg – auch dich ein Stück zurück.', cd: 6 } },
  };
  const HERO_IDS = Object.keys(HEROES);
  const PICKUPS = {
    bier: { name: 'Bier', desc: 'Senkt deinen Pegel um 30 %.' },
    brezel: { name: 'Brezel', desc: '5 Sekunden lang schneller.' },
    senf: { name: 'Senf', desc: 'Dein nächster Schubser oder Spezialangriff ist fast doppelt so stark.' },
  };

  const R = 24;                 // Radius einer Figur
  const ARENA = 430;            // Tischradius zu Rundenbeginn
  const ARENA_MIN = 190;
  const SHRINK_AT = 20;         // ab dieser Sekunde schrumpft der Tisch
  const SHRINK = 7;             // px pro Sekunde
  const SHRINK_LATE = 22;       // nach ROUND_LONG Sekunden
  const ROUND_LONG = 75;
  const SHOVE = { range: 74, arc: 0.75, base: 360, pegel: 8, cd: 0.45 };
  const DASH = { speed: 720, time: 0.17, cd: 1.8, base: 330, pegel: 6 };
  const PEGEL_MAX = 999;

  const rnd = (a, b) => a + Math.random() * (b - a);
  const len = (x, y) => Math.hypot(x, y) || 1e-9;

  function newPlayer(info, i) {
    return {
      id: info.id, name: info.name, hero: HEROES[info.hero] ? info.hero : 'wirtin', bot: !!info.bot,
      x: 0, y: 0, vx: 0, vy: 0, ax: 1, ay: 0, pegel: 0, alive: true, falling: 0,
      cdShove: 0, cdDash: 0, cdSpecial: 0, dashT: 0, dashHit: [], stunT: 0, hitT: 0, castT: 0, speedT: 0, powerT: 0, blitzT: 0,
      seen: { shove: 0, dash: 0, special: 0 }, lastHit: null, score: 0, kos: 0, slot: i,
    };
  }

  function newMatch(list, settings = {}) {
    const s = {
      t: 0, phase: 'lobby', timer: 0, round: 0, radius: ARENA, toWin: settings.toWin || 5,
      players: {}, order: [], proj: [], traps: [], puddles: [], pickups: [], events: [], winner: null, roundWinner: null,
      nextPickup: 6, uid: 1, solo: list.length < 2,
    };
    list.forEach((info, i) => { s.players[info.id] = newPlayer(info, i); s.order.push(info.id); });
    startRound(s);
    return s;
  }

  function startRound(s) {
    s.round++;
    s.phase = 'countdown';
    s.timer = 3;
    s.fightT = 0;
    s.radius = ARENA;
    s.proj = []; s.traps = []; s.puddles = []; s.pickups = [];
    s.nextPickup = 6;
    s.roundWinner = null;
    const ids = s.order;
    ids.forEach((id, i) => {
      const p = s.players[id];
      const a = (i / ids.length) * Math.PI * 2 - Math.PI / 2;
      Object.assign(p, { x: Math.cos(a) * ARENA * 0.6, y: Math.sin(a) * ARENA * 0.6, vx: 0, vy: 0, pegel: 0, alive: true, falling: 0,
        cdShove: 0, cdDash: 0, cdSpecial: 1.5, dashT: 0, dashHit: [], stunT: 0, hitT: 0, castT: 0, speedT: 0, powerT: 0, blitzT: 0, lastHit: null });
      p.ax = -Math.cos(a); p.ay = -Math.sin(a);
    });
    s.events.push({ k: 'round', n: s.round });
  }

  function emit(s, ev) { s.events.push(ev); }

  // Wucht auf ein Ziel: Pegel erhöht die Flugweite, Masse verringert sie
  function knock(s, target, dx, dy, base, pegel, byId, kind) {
    if (!target.alive || target.falling) return;
    const d = len(dx, dy);
    let mult = (1 + target.pegel / 100) / HEROES[target.hero].mass;
    const by = s.players[byId];
    if (target.blitzT > 0 && kind !== 'trap') mult *= 0.6; // kurz nach dem Blitzsprung schwer zu erwischen
    target.vx += (dx / d) * base * mult;
    target.vy += (dy / d) * base * mult;
    target.pegel = Math.min(PEGEL_MAX, target.pegel + pegel);
    target.hitT = 0.16 + Math.min(0.25, base * mult / 4000);
    target.dashT = 0; target.castT = 0;
    if (byId) target.lastHit = { by: byId, t: s.t };
    emit(s, { k: 'hit', id: target.id, by: byId, x: Math.round(target.x), y: Math.round(target.y), p: Math.round(base * mult), kind });
    return by;
  }

  function powered(p, base) {
    if (p.powerT > 0) { p.powerT = 0; return base * 1.85; }
    return base;
  }

  function shove(s, p) {
    let base = SHOVE.base * (p.blitzT > 0 ? 2 : 1);
    let hit = false;
    for (const id of s.order) {
      const o = s.players[id];
      if (o === p || !o.alive || o.falling) continue;
      const dx = o.x - p.x, dy = o.y - p.y, d = len(dx, dy);
      if (d > SHOVE.range + R) continue;
      const dot = (dx * p.ax + dy * p.ay) / d;
      if (dot < Math.cos(SHOVE.arc) && d > R * 1.6) continue;
      if (!hit) base = powered(p, base);
      knock(s, o, dx, dy, base, SHOVE.pegel, p.id, 'shove');
      hit = true;
    }
    if (hit) p.blitzT = 0;
    emit(s, { k: 'shove', id: p.id, hit });
    p.cdShove = SHOVE.cd;
  }

  function special(s, p) {
    const h = HEROES[p.hero].special;
    p.cdSpecial = h.cd;
    if (h.id === 'stoss') { p.castT = 0.28; p.castKind = 'stoss'; emit(s, { k: 'cast', id: p.id, what: 'stoss' }); return; }
    if (h.id === 'krug') {
      s.proj.push({ id: s.uid++, by: p.id, x: p.x + p.ax * R, y: p.y + p.ay * R, vx: p.ax * 560, vy: p.ay * 560, life: 0.85, kind: 'krug', power: powered(p, 1) });
      emit(s, { k: 'throw', id: p.id });
      return;
    }
    if (h.id === 'blitz') {
      p.x += p.ax * 165; p.y += p.ay * 165;
      p.vx = p.ax * 120; p.vy = p.ay * 120;
      p.blitzT = 1.6;
      emit(s, { k: 'blitz', id: p.id, x: Math.round(p.x), y: Math.round(p.y) });
      return;
    }
    if (h.id === 'kaefer') {
      const mine = s.traps.filter((t) => t.by === p.id);
      if (mine.length >= 2) s.traps.splice(s.traps.indexOf(mine[0]), 1);
      s.traps.push({ id: s.uid++, by: p.id, x: p.x + p.ax * 70, y: p.y + p.ay * 70, arm: 0.5 });
      emit(s, { k: 'trap', id: p.id });
      return;
    }
    if (h.id === 'buechse') {
      const base = powered(p, 640);
      for (const id of s.order) {
        const o = s.players[id];
        if (o === p || !o.alive || o.falling) continue;
        const dx = o.x - p.x, dy = o.y - p.y, d = len(dx, dy);
        if (d > 200 + R) continue;
        if ((dx * p.ax + dy * p.ay) / d < Math.cos(0.5)) continue;
        knock(s, o, dx, dy, base * (1 - d / 330), 13, p.id, 'buechse');
      }
      p.vx -= p.ax * 320; p.vy -= p.ay * 320;
      emit(s, { k: 'blast', id: p.id, x: Math.round(p.x), y: Math.round(p.y), a: Math.atan2(p.ay, p.ax) });
    }
  }

  function finishCast(s, p) {
    if (p.castKind !== 'stoss') return;
    const base = powered(p, 600);
    for (const id of s.order) {
      const o = s.players[id];
      if (o === p || !o.alive || o.falling) continue;
      const dx = o.x - p.x, dy = o.y - p.y;
      const along = dx * p.ax + dy * p.ay, across = Math.abs(dx * p.ay - dy * p.ax);
      if (along < 0 || along > 175 + R || across > 26 + R) continue;
      knock(s, o, p.ax, p.ay, base, 12, p.id, 'stoss');
    }
    emit(s, { k: 'stoss', id: p.id, x: Math.round(p.x), y: Math.round(p.y), a: Math.atan2(p.ay, p.ax) });
  }

  // Eingabe eines Spielers: mx/my Bewegung (-1..1), ax/ay Zielrichtung, shove/dash/special Zähler (steigen pro Druck)
  function control(s, p, inp, dt) {
    if (!inp) inp = {};
    const ml = Math.hypot(inp.mx || 0, inp.my || 0);
    const mx = ml > 1 ? inp.mx / ml : inp.mx || 0, my = ml > 1 ? inp.my / ml : inp.my || 0;
    if (inp.ax != null && (inp.ax || inp.ay)) { const al = len(inp.ax, inp.ay); p.ax = inp.ax / al; p.ay = inp.ay / al; }
    const fresh = (k) => { const n = inp[k] | 0; const was = p.seen[k]; p.seen[k] = Math.max(was, n); return n > was; };
    const wantShove = fresh('shove'), wantDash = fresh('dash'), wantSpecial = fresh('special');
    if (p.stunT > 0 || p.falling || p.castT > 0) return;
    const free = p.hitT <= 0 && p.dashT <= 0;
    const speed = HEROES[p.hero].speed * (p.speedT > 0 ? 1.4 : 1);
    if (free) { // auf Zielgeschwindigkeit zusteuern
      const k = Math.min(1, dt * 11);
      p.vx += (mx * speed - p.vx) * k;
      p.vy += (my * speed - p.vy) * k;
    } else if (p.hitT > 0) { // im Flug nur wenig Kontrolle
      p.vx += mx * speed * dt * 1.8;
      p.vy += my * speed * dt * 1.8;
    }
    if (wantShove && p.cdShove <= 0) shove(s, p);
    if (wantDash && p.cdDash <= 0 && p.hitT <= 0) {
      const dl = ml > 0.2 ? ml : 0;
      const dx = dl ? mx : p.ax, dy = dl ? my : p.ay, d = len(dx, dy);
      p.vx = (dx / d) * DASH.speed; p.vy = (dy / d) * DASH.speed;
      p.dashT = DASH.time; p.dashHit = []; p.cdDash = DASH.cd;
      emit(s, { k: 'dash', id: p.id });
    }
    if (wantSpecial && p.cdSpecial <= 0) special(s, p);
  }

  function step(s, inputs, dt) {
    s.t += dt;
    if (s.phase === 'countdown') {
      s.timer -= dt;
      for (const id of s.order) { const p = s.players[id]; const inp = inputs[id]; if (inp && (inp.ax || inp.ay)) { const al = len(inp.ax, inp.ay); p.ax = inp.ax / al; p.ay = inp.ay / al; } syncSeen(p, inp); }
      if (s.timer <= 0) { s.phase = 'fight'; emit(s, { k: 'go' }); }
      return;
    }
    if (s.phase === 'roundEnd') {
      s.timer -= dt;
      physics(s, dt);
      if (s.timer <= 0) startRound(s);
      return;
    }
    if (s.phase === 'matchEnd' || s.phase === 'lobby') return;

    // Kampf
    s.fightT += dt;
    if (s.fightT > SHRINK_AT) s.radius = Math.max(ARENA_MIN * (s.fightT > ROUND_LONG ? 0.3 : 1), s.radius - (s.fightT > ROUND_LONG ? SHRINK_LATE : SHRINK) * dt);
    s.nextPickup -= dt;
    if (s.nextPickup <= 0) {
      s.nextPickup = rnd(5, 8);
      if (s.pickups.length < 2) {
        const a = rnd(0, Math.PI * 2), d = rnd(0, s.radius * 0.65);
        const kinds = Object.keys(PICKUPS);
        s.pickups.push({ id: s.uid++, kind: kinds[Math.floor(Math.random() * kinds.length)], x: Math.cos(a) * d, y: Math.sin(a) * d });
      }
    }
    for (const id of s.order) {
      const p = s.players[id];
      if (!p.alive) { syncSeen(p, inputs[id]); continue; }
      for (const k of ['cdShove', 'cdDash', 'cdSpecial', 'stunT', 'hitT', 'speedT', 'powerT', 'blitzT']) p[k] = Math.max(0, p[k] - dt);
      if (p.castT > 0) { p.castT -= dt; if (p.castT <= 0) { p.castT = 0; finishCast(s, p); } }
      if (p.dashT > 0) p.dashT = Math.max(0, p.dashT - dt);
      control(s, p, inputs[id], dt);
    }
    // Würfe
    for (const pr of s.proj) {
      pr.x += pr.vx * dt; pr.y += pr.vy * dt; pr.life -= dt;
      for (const id of s.order) {
        const o = s.players[id];
        if (id === pr.by || !o.alive || o.falling) continue;
        if (Math.hypot(o.x - pr.x, o.y - pr.y) < R + 12) { knock(s, o, pr.vx, pr.vy, 430 * pr.power, 10, pr.by, 'krug'); pr.life = 0; break; }
      }
      if (pr.life <= 0) { s.puddles.push({ id: s.uid++, x: pr.x, y: pr.y, r: 62, life: 4.5 }); emit(s, { k: 'splash', x: Math.round(pr.x), y: Math.round(pr.y) }); }
    }
    s.proj = s.proj.filter((pr) => pr.life > 0);
    for (const pd of s.puddles) pd.life -= dt;
    s.puddles = s.puddles.filter((pd) => pd.life > 0);
    // Fallen
    for (const tr of s.traps) {
      tr.arm -= dt;
      if (tr.arm > 0) continue;
      for (const id of s.order) {
        const o = s.players[id];
        if (id === tr.by || !o.alive || o.falling) continue;
        if (Math.hypot(o.x - tr.x, o.y - tr.y) < R + 18) {
          o.stunT = 1.5; o.vx *= 0.2; o.vy *= 0.2; o.pegel = Math.min(PEGEL_MAX, o.pegel + 12);
          o.lastHit = { by: tr.by, t: s.t };
          tr.gone = true;
          emit(s, { k: 'trapped', id: o.id, by: tr.by, x: Math.round(tr.x), y: Math.round(tr.y) });
          break;
        }
      }
    }
    s.traps = s.traps.filter((tr) => !tr.gone);
    // Aufsammeln
    for (const pk of s.pickups) {
      for (const id of s.order) {
        const o = s.players[id];
        if (!o.alive || o.falling || Math.hypot(o.x - pk.x, o.y - pk.y) > R + 16) continue;
        if (pk.kind === 'bier') o.pegel = Math.max(0, Math.round(o.pegel * 0.7));
        if (pk.kind === 'brezel') o.speedT = 5;
        if (pk.kind === 'senf') o.powerT = 8;
        pk.gone = true;
        emit(s, { k: 'pickup', id: o.id, what: pk.kind, x: Math.round(pk.x), y: Math.round(pk.y) });
        break;
      }
    }
    s.pickups = s.pickups.filter((pk) => !pk.gone && Math.hypot(pk.x, pk.y) < s.radius - 10);
    physics(s, dt);
    checkRoundEnd(s);
  }

  function syncSeen(p, inp) { // gedrückte Tasten ausserhalb des Kampfes zählen nicht nach
    if (!inp) return;
    for (const k of ['shove', 'dash', 'special']) p.seen[k] = Math.max(p.seen[k], inp[k] | 0);
  }

  function physics(s, dt) {
    const ids = s.order;
    for (const id of ids) {
      const p = s.players[id];
      if (!p.alive) continue;
      if (p.falling) { p.falling -= dt; p.x += p.vx * dt * 0.4; p.y += p.vy * dt * 0.4; if (p.falling <= 0) out(s, p); continue; }
      const slick = s.puddles.some((pd) => Math.hypot(p.x - pd.x, p.y - pd.y) < pd.r);
      const fr = p.dashT > 0 ? 0 : p.hitT > 0 ? 2.2 : slick ? 0.6 : 0;
      if (fr) { const k = Math.max(0, 1 - fr * dt); p.vx *= k; p.vy *= k; }
      if (slick && p.hitT <= 0 && p.dashT <= 0) { p.vx *= 1 + dt * 0.5; p.vy *= 1 + dt * 0.5; } // rutschig
      p.x += p.vx * dt; p.y += p.vy * dt;
      // Dash-Rempler
      if (p.dashT > 0) {
        for (const oid of ids) {
          const o = s.players[oid];
          if (o === p || !o.alive || o.falling || p.dashHit.includes(oid)) continue;
          if (Math.hypot(o.x - p.x, o.y - p.y) < R * 2.1) {
            p.dashHit.push(oid);
            knock(s, o, o.x - p.x, o.y - p.y, powered(p, DASH.base), DASH.pegel, p.id, 'dash');
            p.vx *= 0.35; p.vy *= 0.35; p.dashT = 0;
          }
        }
      }
      if (Math.hypot(p.x, p.y) > s.radius + R * 0.4) { // vom Tisch!
        p.falling = 0.65; p.dashT = 0; p.castT = 0;
        emit(s, { k: 'fall', id: p.id, x: Math.round(p.x), y: Math.round(p.y) });
      }
    }
    // Figuren stossen sich gegenseitig ab
    for (let i = 0; i < ids.length; i++) for (let j = i + 1; j < ids.length; j++) {
      const a = s.players[ids[i]], b = s.players[ids[j]];
      if (!a.alive || !b.alive || a.falling || b.falling) continue;
      const dx = b.x - a.x, dy = b.y - a.y, d = len(dx, dy);
      if (d >= R * 2) continue;
      const push = (R * 2 - d) / 2, nx = dx / d, ny = dy / d;
      a.x -= nx * push; a.y -= ny * push; b.x += nx * push; b.y += ny * push;
    }
  }

  function out(s, p) {
    p.alive = false; p.falling = 0;
    const credit = p.lastHit && s.t - p.lastHit.t < 4 && s.players[p.lastHit.by] && p.lastHit.by !== p.id ? p.lastHit.by : null;
    if (credit) s.players[credit].kos++;
    emit(s, { k: 'out', id: p.id, by: credit });
  }

  function checkRoundEnd(s) {
    const alive = s.order.filter((id) => s.players[id].alive);
    if (alive.length > 1 || s.solo) return;
    const w = alive[0] || null;
    s.roundWinner = w;
    if (w) s.players[w].score++;
    s.phase = 'roundEnd';
    s.timer = 3.5;
    emit(s, { k: 'roundEnd', winner: w });
    if (w && s.players[w].score >= s.toWin) {
      s.phase = 'matchEnd';
      s.winner = w;
      emit(s, { k: 'matchEnd', winner: w });
    }
  }

  function removePlayer(s, id) {
    if (!s.players[id]) return;
    delete s.players[id];
    s.order = s.order.filter((x) => x !== id);
    if (s.phase === 'fight') checkRoundEnd(s);
  }

  // ---------- Bots ----------
  function botInput(s, id, mem) {
    const p = s.players[id];
    const inp = mem.inp || (mem.inp = { mx: 0, my: 0, ax: 1, ay: 0, shove: 0, dash: 0, special: 0 });
    if (!p || !p.alive) return inp;
    let best = null, bd = 1e9;
    for (const oid of s.order) {
      const o = s.players[oid];
      if (oid === id || !o.alive || o.falling) continue;
      const d = Math.hypot(o.x - p.x, o.y - p.y);
      if (d < bd) { bd = d; best = o; }
    }
    const dc = Math.hypot(p.x, p.y);
    let mx = 0, my = 0;
    if (best) { mx = best.x - p.x; my = best.y - p.y; inp.ax = mx; inp.ay = my; }
    // nicht zu nah an den Rand
    if (dc > s.radius * 0.72) { mx = mx * 0.3 - p.x * 2; my = my * 0.3 - p.y * 2; }
    // Zögern und Ausweichen machen die Bots schlagbar
    mem.wob = (mem.wob || 0) + rnd(-0.4, 0.4);
    mx += Math.cos(mem.wob) * 60; my += Math.sin(mem.wob) * 60;
    const ml = len(mx, my);
    inp.mx = mx / ml; inp.my = my / ml;
    mem.think = (mem.think || 0) - 1;
    if (best && mem.think <= 0) {
      mem.think = Math.floor(rnd(6, 16));
      if (bd < SHOVE.range + R && p.cdShove <= 0 && Math.random() < 0.75) inp.shove++;
      else if (bd > 130 && bd < 260 && p.cdDash <= 0 && Math.random() < 0.25 && Math.hypot(best.x, best.y) > s.radius * 0.5) { inp.dash++; inp.mx = (best.x - p.x) / bd; inp.my = (best.y - p.y) / bd; }
      const sp = HEROES[p.hero].special.id;
      const inRange = { stoss: bd < 190, krug: bd < 420, blitz: bd < 240 && bd > 120, kaefer: bd < 160, buechse: bd < 190 }[sp];
      if (inRange && p.cdSpecial <= 0 && Math.random() < 0.35) inp.special++;
    }
    return inp;
  }

  // ---------- Übertragung: kompakter Zustand für die Mitspieler ----------
  const r1 = (v) => Math.round(v);
  function snapshot(s) {
    return {
      t: Math.round(s.t * 1000), ph: s.phase, tm: Math.round(s.timer * 10) / 10, r: r1(s.radius), rd: s.round, tw: s.toWin,
      w: s.winner, rw: s.roundWinner,
      p: s.order.map((id) => {
        const p = s.players[id];
        return [id, p.name, p.hero, r1(p.x), r1(p.y), r1(p.vx), r1(p.vy), Math.round(Math.atan2(p.ay, p.ax) * 100) / 100, Math.round(p.pegel),
          (p.alive ? 1 : 0) | (p.falling ? 2 : 0) | (p.stunT > 0 ? 4 : 0) | (p.dashT > 0 ? 8 : 0) | (p.castT > 0 ? 16 : 0) | (p.speedT > 0 ? 32 : 0) | (p.powerT > 0 ? 64 : 0) | (p.blitzT > 0 ? 128 : 0) | (p.bot ? 256 : 0) | (p.hitT > 0 ? 512 : 0),
          p.score, p.kos, Math.round(p.cdShove * 10), Math.round(p.cdDash * 10), Math.round(p.cdSpecial * 10)];
      }),
      pr: s.proj.map((x) => [x.id, r1(x.x), r1(x.y)]),
      tr: s.traps.map((x) => [x.id, r1(x.x), r1(x.y), x.arm > 0 ? 0 : 1, x.by]),
      pd: s.puddles.map((x) => [x.id, r1(x.x), r1(x.y), Math.round(x.life * 10)]),
      pk: s.pickups.map((x) => [x.id, x.kind, r1(x.x), r1(x.y)]),
    };
  }
  // Rückwandlung beim Empfänger
  function unpack(snap) {
    const players = {};
    for (const a of snap.p) {
      players[a[0]] = { id: a[0], name: a[1], hero: a[2], x: a[3], y: a[4], vx: a[5], vy: a[6], aim: a[7], pegel: a[8],
        alive: !!(a[9] & 1), falling: !!(a[9] & 2), stun: !!(a[9] & 4), dash: !!(a[9] & 8), cast: !!(a[9] & 16), fast: !!(a[9] & 32),
        power: !!(a[9] & 64), blitz: !!(a[9] & 128), bot: !!(a[9] & 256), hit: !!(a[9] & 512), score: a[10], kos: a[11], cdShove: a[12] / 10, cdDash: a[13] / 10, cdSpecial: a[14] / 10 };
    }
    return { t: snap.t, phase: snap.ph, timer: snap.tm, radius: snap.r, round: snap.rd, toWin: snap.tw, winner: snap.w, roundWinner: snap.rw,
      order: snap.p.map((a) => a[0]), players, proj: snap.pr, traps: snap.tr, puddles: snap.pd, pickups: snap.pk };
  }

  return { HEROES, HERO_IDS, PICKUPS, R, ARENA, SHOVE, DASH, newMatch, startRound, step, botInput, removePlayer, snapshot, unpack };
})();

if (typeof module !== 'undefined') module.exports = Sim;
