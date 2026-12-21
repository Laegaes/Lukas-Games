// Maulwurf GmbH – Grafik, Effekte, Ton, Menüs, Upgrade-Baum, Speichern.
(() => {
  'use strict';
  const D = Data, { TILE, COLS, TILES, LAYERS, CORE } = D;
  const $ = (s) => document.querySelector(s);
  const el = (t, c, h) => { const e = document.createElement(t); if (c) e.className = c; if (h != null) e.innerHTML = h; return e; };
  const rnd = (a, b) => a + Math.random() * (b - a);
  const pick = (a) => a[Math.floor(Math.random() * a.length)];
  const clamp = (v, a, b) => Math.max(a, Math.min(b, v));
  const SAVE_KEY = 'maulwurf_gmbh_save';

  // ---------------- Zahlen ----------------
  const UNITS = ['', '', ' Mio.', ' Mrd.', ' Bio.', ' Brd.', ' Trio.', ' Trd.', ' Quad.', ' Quadrd.'];
  function fmt(n) {
    if (!Number.isFinite(n)) return '∞';
    n = Math.floor(n);
    if (Math.abs(n) < 1e6) return n.toLocaleString('de-DE');
    const e = Math.floor(Math.log10(Math.abs(n)) / 3);
    if (e >= UNITS.length) return n.toExponential(2).replace('.', ',').replace('e+', 'e');
    return (n / Math.pow(1000, e)).toFixed(2).replace('.', ',') + UNITS[e];
  }
  const fmtTime = (s) => { s = Math.floor(s); const h = Math.floor(s / 3600), m = Math.floor((s % 3600) / 60); return h ? `${h} Std. ${m} Min.` : m ? `${m} Min. ${s % 60} s` : `${s} s`; };

  // ---------------- Speichern ----------------
  let meta;
  function load() {
    for (const k of [SAVE_KEY, SAVE_KEY + '_bak']) {
      try { const t = localStorage.getItem(k); if (t) return Core.deserialize(t); } catch (e) { /* weiter mit Backup */ }
    }
    return null;
  }
  function save() {
    if (!meta) return;
    meta.lastSeen = Date.now();
    try {
      const old = localStorage.getItem(SAVE_KEY);
      if (old) localStorage.setItem(SAVE_KEY + '_bak', old);
      localStorage.setItem(SAVE_KEY, Core.serialize(meta));
    } catch (e) { /* privater Modus: dann eben nicht */ }
  }
  setInterval(save, 15000);
  addEventListener('beforeunload', save);
  document.addEventListener('visibilitychange', () => { if (document.hidden) save(); });

  // ---------------- Ton ----------------
  const Snd = (() => {
    let ctx = null, master, sfx, mus, nb, musicT = 0, step = 0;
    function init() {
      if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
      try {
        ctx = new (window.AudioContext || window.webkitAudioContext)();
        master = ctx.createGain(); master.connect(ctx.destination);
        sfx = ctx.createGain(); sfx.connect(master);
        mus = ctx.createGain(); mus.connect(master);
        nb = ctx.createBuffer(1, ctx.sampleRate, ctx.sampleRate);
        const d = nb.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
        apply();
      } catch (e) { ctx = null; }
    }
    function apply() { if (!ctx || !meta) return; sfx.gain.value = meta.settings.vol; mus.gain.value = meta.settings.music * 0.35; }
    function tone(f0, f1, dur, g, type = 'sine', delay = 0, out = sfx) {
      const t = ctx.currentTime + delay, o = ctx.createOscillator(), a = ctx.createGain();
      o.type = type; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), t + dur);
      a.gain.setValueAtTime(0.0001, t); a.gain.linearRampToValueAtTime(g, t + 0.008); a.gain.exponentialRampToValueAtTime(0.0001, t + dur);
      o.connect(a); a.connect(out); o.start(t); o.stop(t + dur + 0.05);
    }
    function noise(dur, f0, f1, g, type = 'lowpass', Q = 1, delay = 0) {
      const t = ctx.currentTime + delay, s = ctx.createBufferSource(), f = ctx.createBiquadFilter(), a = ctx.createGain();
      s.buffer = nb; f.type = type; f.Q.value = Q;
      f.frequency.setValueAtTime(f0, t); f.frequency.exponentialRampToValueAtTime(Math.max(30, f1), t + dur);
      a.gain.setValueAtTime(g, t); a.gain.exponentialRampToValueAtTime(0.0001, t + dur);
      s.connect(f); f.connect(a); a.connect(sfx); s.start(t, Math.random() * 0.5); s.stop(t + dur + 0.05);
    }
    let lastDig = 0, lastBreak = 0, lastOre = 0;
    const S = {
      dig(hard) { const n = ctx.currentTime; if (n - lastDig < 0.05) return; lastDig = n; noise(0.07, 900 + hard * 400 + rnd(-200, 200), 200, 0.12, 'lowpass'); },
      brk(hard) { const n = ctx.currentTime; if (n - lastBreak < 0.035) return; lastBreak = n; noise(0.1, 2200 + hard * 600, 300, 0.16, 'bandpass', 1.2); tone(140 + rnd(-20, 20), 60, 0.08, 0.12, 'triangle'); },
      ore(tier) { const n = ctx.currentTime; if (n - lastOre < 0.04) return; lastOre = n; const f = 520 * Math.pow(1.25, tier); tone(f, f, 0.16, 0.13, 'triangle'); tone(f * 1.5, f * 1.5, 0.22, 0.08, 'sine', 0.05); },
      kr() { [1320, 1760, 2093].forEach((f, i) => tone(f, f, 0.18, 0.07, 'sine', i * 0.05)); },
      crit() { tone(900, 1400, 0.06, 0.07, 'square'); },
      boom(chain) { noise(0.6, 3000, 60, 0.55); tone(120, 30, 0.5, 0.45, 'sine'); if (chain > 1) tone(300 + chain * 40, 300 + chain * 40, 0.12, 0.1, 'square', 0.05); },
      snack() { tone(300, 600, 0.08, 0.15, 'square'); tone(500, 900, 0.08, 0.12, 'square', 0.08); },
      hazard() { noise(0.4, 6000, 2000, 0.2, 'highpass'); tone(200, 80, 0.3, 0.15, 'sawtooth'); },
      record() { [523, 659, 784, 1046].forEach((f, i) => tone(f, f, 0.2, 0.14, 'triangle', i * 0.08)); },
      warn() { tone(880, 880, 0.08, 0.1, 'square'); },
      end() { tone(700, 200, 0.6, 0.18, 'triangle'); },
      buy() { tone(880, 880, 0.08, 0.13, 'square'); tone(1320, 1320, 0.16, 0.12, 'square', 0.07); },
      nope() { tone(200, 150, 0.15, 0.12, 'sawtooth'); },
      heart() { tone(70, 50, 0.25, 0.4, 'sine'); },
      core() { noise(2.5, 4000, 40, 0.7); [262, 330, 392, 523, 659, 784].forEach((f, i) => tone(f, f, 0.6, 0.15, 'triangle', 0.4 + i * 0.12)); },
      click() { tone(600, 500, 0.04, 0.08, 'square'); },
    };
    const SCALE = [0, 3, 5, 7, 10, 12, 15, 17];
    function music(dt, intensity) { // ruhige, zufällige Zupfmelodie
      if (!ctx || meta.settings.music <= 0) return;
      musicT -= dt;
      if (musicT > 0) return;
      musicT = 0.32;
      step++;
      const root = 146.8;
      if (step % 8 === 0) tone(root / 2, root / 2, 1.2, 0.22, 'triangle', 0, mus);
      if (step % 8 === 4) tone(root * 0.75, root * 0.75, 1.0, 0.16, 'triangle', 0, mus);
      if (Math.random() < 0.55 + intensity * 0.3) { const n = pick(SCALE); const f = root * 2 * Math.pow(2, n / 12); tone(f, f, 0.45, 0.09, 'sine', 0, mus); }
    }
    return { init, apply, music, play(k, a) { if (ctx && S[k]) try { S[k](a); } catch (e) { /* egal */ } } };
  })();

  // ---------------- Leinwand ----------------
  const cv = $('#cv'), g = cv.getContext('2d');
  let W = 0, H = 0, DPR = 1;
  const cam = { s: 1, ox: 0, y: 0 };
  function resize() {
    DPR = Math.min(2, devicePixelRatio || 1);
    W = innerWidth; H = innerHeight;
    cv.width = Math.round(W * DPR); cv.height = Math.round(H * DPR);
    cam.s = Math.min(W / (COLS * TILE + 40), H / (Core.VIEW_ROWS * TILE));
    cam.ox = (W - COLS * TILE * cam.s) / 2;
    dark.width = Math.ceil(W / 2); dark.height = Math.ceil(H / 2);
  }
  const dark = document.createElement('canvas'), dg = dark.getContext('2d');
  addEventListener('resize', resize);

  // Texturen
  const TEX = {}, BG = {}, CRACK = [];
  function texCanvas() { const c = document.createElement('canvas'); c.width = c.height = TILE; return c; }
  function shade(hex, k) { const n = parseInt(hex.slice(1), 16); let r = n >> 16, gg = (n >> 8) & 255, b = n & 255; r = clamp(Math.round(r * k), 0, 255); gg = clamp(Math.round(gg * k), 0, 255); b = clamp(Math.round(b * k), 0, 255); return `rgb(${r},${gg},${b})`; }
  function buildTextures() {
    for (const id in TILES) for (let vI = 0; vI < 4; vI++) {
      const T = TILES[id], c = texCanvas(), t = c.getContext('2d');
      const over = T.ore || T.snack;
      if (!over) { t.fillStyle = T.c; t.fillRect(0, 0, TILE, TILE); }
      if (!over) for (let i = 0; i < 26; i++) { t.fillStyle = Math.random() < 0.5 ? shade(T.c, rnd(0.75, 0.9)) : shade(T.c, rnd(1.08, 1.2)); const s = rnd(2, 6); t.fillRect(rnd(0, TILE - s), rnd(0, TILE - s), s, s * rnd(0.6, 1)); }
      if (T.c2 && !over) for (let i = 0; i < 5; i++) { t.fillStyle = T.c2; t.beginPath(); t.ellipse(rnd(6, 42), rnd(6, 42), rnd(3, 8), rnd(2, 5), rnd(0, 3), 0, 7); t.fill(); }
      if (T.deco === 'wurzel') { t.strokeStyle = '#c8955a'; t.lineWidth = 3; t.beginPath(); t.moveTo(rnd(0, 20), 0); t.bezierCurveTo(30, 15, 10, 30, rnd(20, 48), 48); t.stroke(); }
      if (T.ore) {
        const n = T.deco === 'fossil' ? 0 : 4;
        for (let i = 0; i < n; i++) {
          const x = rnd(9, 39), y = rnd(9, 39), s = rnd(5, 9);
          t.fillStyle = '#0008'; t.beginPath(); t.moveTo(x, y - s - 1); t.lineTo(x + s + 1, y); t.lineTo(x, y + s + 1); t.lineTo(x - s - 1, y); t.fill();
          t.fillStyle = T.ore; t.beginPath(); t.moveTo(x, y - s); t.lineTo(x + s, y); t.lineTo(x, y + s); t.lineTo(x - s, y); t.fill();
          t.fillStyle = '#ffffffaa'; t.beginPath(); t.moveTo(x - 1, y - s + 2); t.lineTo(x + 2, y - 2); t.lineTo(x - 2, y - 1); t.fill();
        }
        if (T.deco === 'fossil') { t.strokeStyle = T.ore; t.lineWidth = 4; t.lineCap = 'round'; t.beginPath(); t.arc(24, 26, 12, 0.3, 5.2); t.stroke(); for (let a = 0.5; a < 5; a += 0.7) { t.beginPath(); t.moveTo(24 + Math.cos(a) * 12, 26 + Math.sin(a) * 12); t.lineTo(24 + Math.cos(a) * 18, 26 + Math.sin(a) * 18); t.stroke(); } }
      }
      if (T.tnt) {
        t.fillStyle = '#8a5a2c'; t.fillRect(4, 8, 40, 36); t.strokeStyle = '#3a2208'; t.lineWidth = 3; t.strokeRect(4, 8, 40, 36);
        t.fillStyle = '#d62a1a'; t.fillRect(8, 18, 32, 16); t.fillStyle = '#fff'; t.font = 'bold 12px sans-serif'; t.textAlign = 'center'; t.fillText('BUMM', 24, 30);
        t.strokeStyle = '#222'; t.lineWidth = 2; t.beginPath(); t.moveTo(24, 8); t.quadraticCurveTo(30, 0, 36, 4); t.stroke();
      }
      if (T.snack) { t.strokeStyle = '#ff9ab0'; t.lineWidth = 6; t.lineCap = 'round'; t.beginPath(); t.moveTo(10, 30); t.bezierCurveTo(18, 14, 26, 40, 38, 20); t.stroke(); t.fillStyle = '#000'; t.beginPath(); t.arc(37, 19, 1.5, 0, 7); t.fill(); }
      if (T.hazard) { for (let i = 0; i < 6; i++) { t.fillStyle = pick(['#ffd04a', '#ff8a1a', '#fff2a0']); t.beginPath(); t.arc(rnd(6, 42), rnd(6, 42), rnd(3, 8), 0, 7); t.fill(); } }
      (TEX[id] = TEX[id] || []).push(c);
    }
    LAYERS.forEach((L, i) => {
      const c = texCanvas(), t = c.getContext('2d');
      t.fillStyle = L.bg; t.fillRect(0, 0, TILE, TILE);
      for (let k = 0; k < 14; k++) { t.fillStyle = shade(L.bg, rnd(0.7, 1.3)); t.fillRect(rnd(0, 44), rnd(0, 44), rnd(2, 4), rnd(2, 4)); }
      BG[i] = c;
    });
    for (let s = 0; s < 3; s++) {
      const c = texCanvas(), t = c.getContext('2d');
      t.strokeStyle = '#000c'; t.lineWidth = 2; t.lineCap = 'round';
      for (let k = 0; k <= s; k++) {
        let x = rnd(10, 38), y = rnd(10, 38); t.beginPath(); t.moveTo(x, y);
        for (let j = 0; j < 4 + s * 2; j++) { x += rnd(-9, 9); y += rnd(-9, 9); t.lineTo(clamp(x, 1, 47), clamp(y, 1, 47)); }
        t.stroke();
      }
      CRACK.push(c);
    }
  }

  // ---------------- Zustand ----------------
  let screen = 'title';
  let run = null, runEndT = 0;
  const fx = [], pops = [];
  let shake = 0, hitStop = 0, flash = 0, lastWarn = 0;
  const mouse = { x: 0, y: 0, has: false };
  const keys = new Set();
  let renderCam = 0;
  const layerIdx = (row) => { let i = 0; LAYERS.forEach((L, k) => { if (row >= L.from) i = k; }); return i; };

  function show(id) {
    screen = id;
    $('#title').classList.toggle('on', id === 'title');
    $('#shop').classList.toggle('on', id === 'shop');
    $('#hud').classList.toggle('on', id === 'run');
    if (id === 'shop') { renderShop(true); }
  }

  // ---------------- Graben ----------------
  function startRun() {
    Snd.init(); Snd.play('click');
    run = Core.newRun(meta);
    renderCam = run.camY;
    fx.length = 0; pops.length = 0; runEndT = 0;
    show('run');
    mouse.has = false;
    if (meta.runs === 0) hint('Beweg die Maus: Dein Maulwurf gräbt sich dorthin. Sammle Erz, bevor die Puste ausgeht!', 7000);
    else if (run.startRow > 0 && !meta.seenLift) { meta.seenLift = 1; hint(`Der Förderaufzug bringt dich direkt auf ${run.startRow} m!`, 4000); }
  }
  let hintTimer = 0;
  function hint(text, ms) { const h = $('#hint'); h.textContent = text; h.classList.add('on'); clearTimeout(hintTimer); hintTimer = setTimeout(() => h.classList.remove('on'), ms); }
  function endRunNow() { if (run && !run.over) Core.endRun(meta, run); }

  function worldTarget() {
    let mx = 0, my = 0;
    if (keys.has('a') || keys.has('arrowleft')) mx--;
    if (keys.has('d') || keys.has('arrowright')) mx++;
    if (keys.has('w') || keys.has('arrowup')) my--;
    if (keys.has('s') || keys.has('arrowdown')) my++;
    if (mx || my) return [run.x + mx * TILE * 2, run.y + my * TILE * 2];
    if (!mouse.has) return [run.x, run.y + TILE * 1.5];
    return [(mouse.x - cam.ox) / cam.s, renderCam + mouse.y / cam.s];
  }
  const toScreen = (wx, wy) => [cam.ox + wx * cam.s, (wy - renderCam) * cam.s];

  function processEvents() {
    const lite = meta.settings.lite;
    for (const e of run.events) {
      const cx = e.c != null ? (e.c + 0.5) * TILE : e.x, cy = e.r != null ? (e.r + 0.5) * TILE : e.y;
      switch (e.k) {
        case 'dig': { Snd.play('dig', 0); for (let i = 0; i < (lite ? 1 : 3); i++) fx.push({ k: 'dust', x: e.x + rnd(-20, 20), y: e.y + rnd(-10, 20), vx: rnd(-60, 60), vy: rnd(-120, -20), l: 0.5, m: 0.5, c: '#a07a50', s: rnd(2, 4) }); break; }
        case 'crit': if (Math.random() < 0.08) { pops.push({ x: cx, y: cy - 10, t: 'KRIT!', c: '#ff7aff', l: 0.6, m: 0.6, s: 14 }); Snd.play('crit'); } break;
        case 'break': {
          const T = TILES[e.t];
          for (let i = 0; i < (lite ? 3 : 8); i++) fx.push({ k: 'chunk', x: cx + rnd(-14, 14), y: cy + rnd(-14, 14), vx: rnd(-160, 160), vy: rnd(-260, -40), l: rnd(0.4, 0.8), m: 0.8, c: Math.random() < 0.5 ? T.c : shade(T.c, 0.7), s: rnd(3, 7), r: rnd(0, 6) });
          if (T.ore) {
            const tier = Math.min(8, Math.floor(Math.log10(T.v + 1) * 1.8));
            Snd.play('ore', tier);
            for (let i = 0; i < (lite ? 2 : 6); i++) fx.push({ k: 'spark', x: cx, y: cy, vx: rnd(-200, 200), vy: rnd(-200, 200), l: 0.5, m: 0.5, c: T.ore, s: rnd(2, 4) });
            pops.push({ x: cx, y: cy, t: '+' + fmt(e.v) + (e.n > 1 ? ' x2!' : ''), c: e.n > 1 ? '#7ed957' : '#ffcf4a', l: 1, m: 1, s: 14 + tier * 1.5 });
            coins.push({ x: cx, y: cy, l: 0, n: Math.min(5, 1 + tier) });
          } else Snd.play('brk', 0);
          if (e.kr) { pops.push({ x: cx, y: cy - 22, t: '+' + e.kr + ' 💎', c: '#d6a8ff', l: 1.2, m: 1.2, s: 18 }); Snd.play('kr'); }
          break;
        }
        case 'boom': {
          const R = e.R * TILE;
          fx.push({ k: 'ring', x: cx, y: cy, r: R, l: 0.35, m: 0.35 });
          fx.push({ k: 'flash', x: cx, y: cy, r: R * 1.3, l: 0.2, m: 0.2 });
          for (let i = 0; i < (lite ? 8 : 26); i++) { const a = rnd(0, 7), s = rnd(100, 500); fx.push({ k: 'chunk', x: cx, y: cy, vx: Math.cos(a) * s, vy: Math.sin(a) * s - 100, l: rnd(0.5, 1), m: 1, c: pick(['#ffcf4a', '#ff7a1a', '#5a3a22', '#333']), s: rnd(3, 8), r: 0 }); }
          shake = Math.min(1, shake + 0.35 * meta.settings.shake); hitStop = 0.045; flash = Math.max(flash, 0.25);
          Snd.play('boom', e.chain);
          if (e.chain > 1) { const c = $('#chain'); c.textContent = `KETTE x${e.chain}!`; c.classList.remove('pop'); void c.offsetWidth; c.classList.add('pop'); }
          break;
        }
        case 'snack': pops.push({ x: cx, y: cy, t: `+${e.s.toFixed(1)} s Puste`, c: '#8fffd0', l: 1.1, m: 1.1, s: 16 }); Snd.play('snack'); break;
        case 'hazard': pops.push({ x: cx, y: cy, t: `−${e.s.toFixed(1)} s`, c: '#ff6a4a', l: 1.1, m: 1.1, s: 18 }); Snd.play('hazard'); shake = Math.min(1, shake + 0.2 * meta.settings.shake); for (let i = 0; i < 10; i++) fx.push({ k: 'spark', x: cx, y: cy, vx: rnd(-150, 150), vy: rnd(-250, -50), l: 0.6, m: 0.6, c: '#ff8a1a', s: 3 }); break;
        case 'record': if (!run.recShown && e.d > 5 && meta.runs > 0) { run.recShown = true; pops.push({ x: run.x, y: run.y - 40, t: 'NEUER REKORD!', c: '#7ed957', l: 1.6, m: 1.6, s: 26 }); Snd.play('record'); } break;
        case 'heart': if (Math.random() < 0.25) { Snd.play('heart'); pops.push({ x: cx, y: cy, t: '-' + fmt(e.dmg), c: '#ffd04a', l: 0.7, m: 0.7, s: 16 }); } shake = Math.min(0.5, shake + 0.03 * meta.settings.shake); break;
        case 'core': Snd.play('core'); flash = 1; shake = 1; run.coreNow = true; break;
        case 'end': Snd.play('end'); break;
        default: break;
      }
    }
    run.events.length = 0;
  }
  const coins = []; // fliegen zum Geldzähler

  function stepRun(dt) {
    if (!run) return;
    if (hitStop > 0) { hitStop -= dt; return; }
    if (!run.over) {
      const [tx, ty] = worldTarget();
      let left = dt;
      while (left > 0) { const s = Math.min(left, 1 / 60); Core.step(meta, run, s, tx, ty); left -= s; }
      processEvents();
      if (run.puste < 3 && run.puste > 0 && performance.now() - lastWarn > 600) { lastWarn = performance.now(); Snd.play('warn'); }
      if (run.over) runEndT = 0;
    } else {
      processEvents();
      runEndT += dt;
      if (runEndT > 1.0 && !$('#modal').classList.contains('on')) showRunSummary();
    }
    renderCam += (run.camY - renderCam) * Math.min(1, dt * 6);
  }

  function showRunSummary() {
    const ores = Object.entries(run.found).sort((a, b) => TILES[b[0]].v - TILES[a[0]].v).slice(0, 6)
      .map(([k, n]) => `<div class="row"><span>${TILES[k].orename}</span><span>× ${n}</span></div>`).join('');
    const rec = run.depth >= meta.best && run.depth > run.startRow + 2;
    const core = run.coreNow;
    modal(`${core ? '<h2>💥 Das Herz der Erde ist geknackt! 💥</h2><p class="sub">Du hast es geschafft! Die Maulwurf GmbH ist die tiefste Firma der Welt. Bring sie an die Börse und grab nochmal – das neue Herz ist härter.</p>' : '<h2>Feierabend!</h2>'}
      <div class="big-num">+${fmt(run.earned)} Taler</div>
      ${run.kr ? `<div style="color:#d6a8ff;font-weight:800">+${fmt(run.kr)} Kristalle</div>` : ''}
      <div class="row"><span>Tiefe</span><span>${run.depth} m ${rec ? '<span class="rec">Rekord!</span>' : `(Rekord ${meta.best} m)`}</span></div>
      <div class="row"><span>Blöcke zerlegt</span><span>${fmt(run.broken)}</span></div>
      ${run.bestChain > 1 ? `<div class="row"><span>Längste Kette</span><span>${run.bestChain}</span></div>` : ''}
      ${run.heartDmg ? `<div class="row"><span>Schaden am Herz</span><span>${fmt(run.heartDmg)}</span></div>` : ''}
      ${ores}
      <div class="btns"><button class="big" id="mGo">Zur Firma</button><button id="mAgain">Gleich nochmal graben</button></div>`);
    $('#mGo').onclick = () => { closeModal(); afterRun(); show('shop'); };
    $('#mAgain').onclick = () => { closeModal(); afterRun(); startRun(); };
  }
  function afterRun() {
    checkAch();
    save();
    if (meta.runs === 1) setTimeout(() => toast('Tipp', 'Kauf Upgrades im Firmenbaum. Gold leuchtende Felder kannst du dir leisten.'), 600);
    run = null;
  }

  // ---------------- Zeichnen ----------------
  function drawWorld(now, dt) {
    g.setTransform(DPR, 0, 0, DPR, 0, 0);
    g.fillStyle = '#0d0805'; g.fillRect(0, 0, W, H);
    let sx = 0, sy = 0;
    if (shake > 0) { sx = rnd(-1, 1) * shake * 12; sy = rnd(-1, 1) * shake * 12; shake = Math.max(0, shake - dt * 2.5); }
    const s = cam.s;
    g.setTransform(DPR * s, 0, 0, DPR * s, DPR * (cam.ox + sx), DPR * (sy - renderCam * s));
    const top = renderCam, r0 = Math.floor(top / TILE) - 1, r1 = r0 + Math.ceil(H / s / TILE) + 2;
    // Seitenwände
    g.fillStyle = '#100a06'; g.fillRect(-2000, top - 100, 2000, H / s + 200); g.fillRect(COLS * TILE, top - 100, 2000, H / s + 200);
    // Himmel und Wiese
    if (r0 < 0) {
      const gr = g.createLinearGradient(0, -6 * TILE, 0, 0); gr.addColorStop(0, '#6ec3ff'); gr.addColorStop(1, '#cfeeff');
      g.fillStyle = gr; g.fillRect(-2000, -12 * TILE, 4000 + COLS * TILE, 12 * TILE);
      g.fillStyle = '#fff8'; for (let i = 0; i < 4; i++) { const x = ((now / 40 + i * 300) % (COLS * TILE + 300)) - 150; g.beginPath(); g.ellipse(x, -4.5 * TILE + i * 20, 60, 18, 0, 0, 7); g.fill(); }
      drawShed(COLS * TILE * 0.72, 0);
      g.fillStyle = '#4caf3a'; g.fillRect(-2000, -10, 4000 + COLS * TILE, 14);
      g.fillStyle = '#3a8f2c'; for (let x = -10; x < COLS * TILE + 10; x += 9) { g.beginPath(); g.moveTo(x, -8); g.lineTo(x + 4, -18 - (x % 5)); g.lineTo(x + 7, -8); g.fill(); }
    }
    for (let r = Math.max(0, r0); r <= r1; r++) {
      const li = layerIdx(r);
      for (let c = 0; c < COLS; c++) {
        const t = Core.tile(run, r, c), x = c * TILE, y = r * TILE;
        if (!t) { g.drawImage(BG[li], x, y); continue; }
        const T = TILES[t.t];
        if (T.heart) {
          const p = 0.5 + 0.5 * Math.sin(now / 180 + c * 0.4);
          g.fillStyle = `rgb(${200 + p * 55},${70 + p * 60},${20})`; g.fillRect(x, y, TILE, TILE);
          g.strokeStyle = `rgba(255,240,150,${0.3 + p * 0.5})`; g.lineWidth = 3; g.beginPath(); g.moveTo(x, y + 10 + (c % 3) * 9); g.lineTo(x + TILE, y + 30 - (c % 4) * 6); g.stroke();
          continue;
        }
        const vi = (r * 7 + c * 13 + (r >> 2)) & 3;
        if (T.ore || T.snack) g.drawImage(TEX[LAYERS[li].base[0][0]][vi], x, y);
        g.drawImage(TEX[t.t][vi], x, y);
        if (t.hp < t.max) { const k = 1 - t.hp / t.max; g.globalAlpha = 0.4 + k * 0.6; g.drawImage(CRACK[Math.min(2, Math.floor(k * 3))], x, y); g.globalAlpha = 1; }
        const up = r > 0 ? Core.tile(run, r - 1, c) : null;
        if (!up) { g.fillStyle = '#ffffff22'; g.fillRect(x, y, TILE, 4); }
        const dn = Core.tile(run, r + 1, c);
        if (!dn) { g.fillStyle = '#0006'; g.fillRect(x, y + TILE - 5, TILE, 5); }
      }
    }
    // Rekordlinie
    if (meta.best > 3) {
      const ry = meta.best * TILE + TILE;
      if (ry > top - TILE && ry < top + H / s + TILE) {
        g.setLineDash([12, 10]); g.strokeStyle = '#7ed957'; g.lineWidth = 3; g.beginPath(); g.moveTo(0, ry); g.lineTo(COLS * TILE, ry); g.stroke(); g.setLineDash([]);
        g.fillStyle = '#7ed957'; g.font = 'bold 16px sans-serif'; g.fillText(`Rekord ${meta.best} m`, 6, ry - 6);
      }
    }
    // Schichtnamen
    for (const L of LAYERS) {
      const ly = L.from * TILE;
      if (L.from > 0 && ly > top && ly < top + H / s) { g.fillStyle = '#fff6'; g.font = 'bold 18px sans-serif'; g.textAlign = 'right'; g.fillText(`▼ ${L.name} (${L.from} m)`, COLS * TILE - 8, ly + 20); g.textAlign = 'left'; }
    }
    drawMole(run.x, run.y, now, run.dir, !run.over);
    drawFx(dt);
    // Dunkelheit mit Grubenlampe
    const depthM = run.y / TILE;
    const da = clamp(depthM / 140, 0, 0.86);
    g.setTransform(1, 0, 0, 1, 0, 0);
    if (da > 0.02 && !meta.settings.lite) {
      dg.globalCompositeOperation = 'source-over'; dg.clearRect(0, 0, dark.width, dark.height);
      dg.fillStyle = `rgba(0,0,0,${da})`; dg.fillRect(0, 0, dark.width, dark.height);
      dg.globalCompositeOperation = 'destination-out';
      const [mx, my] = toScreen(run.x, run.y);
      const lr = (200 + run.st.radius) * cam.s / 2 * 1.6;
      const gr = dg.createRadialGradient(mx / 2, my / 2, lr * 0.25, mx / 2, my / 2, lr);
      gr.addColorStop(0, 'rgba(0,0,0,1)'); gr.addColorStop(1, 'rgba(0,0,0,0)');
      dg.fillStyle = gr; dg.fillRect(0, 0, dark.width, dark.height);
      g.drawImage(dark, 0, 0, dark.width, dark.height, 0, 0, W * DPR, H * DPR);
    }
    if (flash > 0) { g.fillStyle = `rgba(255,240,200,${flash})`; g.fillRect(0, 0, W * DPR, H * DPR); flash = Math.max(0, flash - dt * 2); }
    drawCoins(dt);
  }
  function drawShed(x, y) {
    g.fillStyle = '#8a5a2c'; g.fillRect(x - 70, y - 90, 140, 90);
    g.fillStyle = '#5a3a1a'; for (let i = 0; i < 7; i++) g.fillRect(x - 70 + i * 20, y - 90, 2, 90);
    g.fillStyle = '#b8402a'; g.beginPath(); g.moveTo(x - 85, y - 88); g.lineTo(x, y - 140); g.lineTo(x + 85, y - 88); g.fill();
    g.fillStyle = '#2a1a0e'; g.fillRect(x - 18, y - 52, 36, 52);
    g.fillStyle = '#ffe9b0'; g.fillRect(x - 64, y - 128, 128, 26); g.strokeStyle = '#5a3a1a'; g.lineWidth = 3; g.strokeRect(x - 64, y - 128, 128, 26);
    g.fillStyle = '#5a3a1a'; g.font = 'bold 15px sans-serif'; g.textAlign = 'center'; g.fillText('MAULWURF GmbH', x, y - 110); g.textAlign = 'left';
  }
  function drawMole(x, y, now, dir, digging) {
    g.save(); g.translate(x, y); g.scale(dir * 1.25, 1.25);
    const b = Math.sin(now / 90) * (digging ? 2 : 0.6);
    // Grabradius andeuten
    g.strokeStyle = 'rgba(255,220,150,0.18)'; g.lineWidth = 2; g.setLineDash([6, 6]); g.beginPath(); g.arc(0, 0, run.st.radius / 1.25, 0, 7); g.stroke(); g.setLineDash([]);
    g.fillStyle = 'rgba(0,0,0,0.3)'; g.beginPath(); g.ellipse(0, 20, 22, 6, 0, 0, 7); g.fill();
    // Körper
    g.fillStyle = '#4a3a3a'; g.beginPath(); g.ellipse(-4, 4 + b * 0.3, 20, 17, 0, 0, 7); g.fill();
    g.fillStyle = '#5a4848'; g.beginPath(); g.ellipse(-8, 0 + b * 0.3, 12, 9, -0.3, 0, 7); g.fill();
    // Krallen
    const cl = digging ? Math.sin(now / 45) * 6 : 0;
    g.fillStyle = '#ffb3a8'; g.strokeStyle = '#7a3a30'; g.lineWidth = 1.5;
    for (const [ox, oy, ph] of [[14, 10, 0], [10, 14, 3]]) {
      const k = digging ? Math.sin(now / 45 + ph) * 6 : 0;
      g.beginPath(); g.ellipse(ox + k * 0.5, oy + k, 7, 5, 0.4, 0, 7); g.fill(); g.stroke();
      g.strokeStyle = '#eee'; g.lineWidth = 2; for (let i = -1; i <= 1; i++) { g.beginPath(); g.moveTo(ox + 5 + k * 0.5, oy + i * 3 + k); g.lineTo(ox + 10 + k * 0.5, oy + i * 3.5 + k + 1); g.stroke(); }
      g.strokeStyle = '#7a3a30'; g.lineWidth = 1.5;
    }
    // Kopf und Nase
    g.fillStyle = '#4a3a3a'; g.beginPath(); g.ellipse(12, -4 + b * 0.2, 12, 10, 0.2, 0, 7); g.fill();
    g.fillStyle = '#ff8aa0'; g.beginPath(); g.arc(23, -1 + b * 0.2, 4.5 + Math.sin(now / 200) * 0.6, 0, 7); g.fill();
    g.strokeStyle = '#222'; g.lineWidth = 1.6; g.beginPath(); g.moveTo(13, -7); g.lineTo(17, -6.5); g.stroke(); // Auge zu
    g.strokeStyle = '#ccc8'; g.lineWidth = 1; for (const a of [-0.3, 0, 0.3]) { g.beginPath(); g.moveTo(22, 0); g.lineTo(31, a * 10); g.stroke(); }
    // Helm mit Lampe
    g.fillStyle = '#ffcc2a'; g.beginPath(); g.ellipse(8, -12, 13, 9, 0.1, Math.PI, 0); g.fill();
    g.fillRect(-6, -13, 28, 3);
    g.fillStyle = '#fff6c0'; g.beginPath(); g.arc(18, -15, 3.5, 0, 7); g.fill();
    g.restore();
    void cl;
  }
  function drawFx(dt) {
    for (let i = fx.length - 1; i >= 0; i--) {
      const f = fx[i];
      f.l -= dt; if (f.l <= 0) { fx.splice(i, 1); continue; }
      const a = f.l / f.m;
      if (f.k === 'chunk' || f.k === 'dust') { f.vy += 700 * dt; f.x += f.vx * dt; f.y += f.vy * dt; g.globalAlpha = Math.min(1, a * 2); g.fillStyle = f.c; g.fillRect(f.x - f.s / 2, f.y - f.s / 2, f.s, f.s); }
      else if (f.k === 'spark') { f.x += f.vx * dt; f.y += f.vy * dt; f.vx *= 0.92; f.vy *= 0.92; g.globalAlpha = a; g.fillStyle = f.c; g.beginPath(); g.arc(f.x, f.y, f.s, 0, 7); g.fill(); }
      else if (f.k === 'ring') { g.globalAlpha = a; g.strokeStyle = '#ffd04a'; g.lineWidth = 8 * a; g.beginPath(); g.arc(f.x, f.y, f.r * (1.2 - a * 0.6), 0, 7); g.stroke(); }
      else if (f.k === 'flash') { g.globalAlpha = a * 0.8; const gr = g.createRadialGradient(f.x, f.y, 0, f.x, f.y, f.r); gr.addColorStop(0, '#fff6c0'); gr.addColorStop(0.5, '#ff9a2a'); gr.addColorStop(1, 'rgba(255,80,0,0)'); g.fillStyle = gr; g.beginPath(); g.arc(f.x, f.y, f.r, 0, 7); g.fill(); }
    }
    g.globalAlpha = 1;
    for (let i = pops.length - 1; i >= 0; i--) {
      const p = pops[i];
      p.l -= dt; if (p.l <= 0) { pops.splice(i, 1); continue; }
      p.y -= 40 * dt;
      const a = Math.min(1, p.l / p.m * 2);
      g.globalAlpha = a; g.font = `900 ${p.s}px "Trebuchet MS", sans-serif`; g.textAlign = 'center';
      g.lineWidth = 4; g.strokeStyle = '#000'; g.strokeText(p.t, p.x, p.y); g.fillStyle = p.c; g.fillText(p.t, p.x, p.y);
    }
    g.globalAlpha = 1; g.textAlign = 'left';
    if (pops.length > 60) pops.splice(0, pops.length - 60);
    if (fx.length > 700) fx.splice(0, fx.length - 700);
  }
  function drawCoins(dt) { // Münzen fliegen zum Zähler oben links
    g.setTransform(DPR, 0, 0, DPR, 0, 0);
    for (let i = coins.length - 1; i >= 0; i--) {
      const c = coins[i];
      c.l += dt * 1.6;
      if (c.l >= 1) { coins.splice(i, 1); bump(); continue; }
      const [sx, sy] = toScreen(c.x, c.y);
      const tx = 60, ty = 30, k = c.l * c.l;
      for (let j = 0; j < c.n; j++) {
        const x = sx + (tx - sx) * k + Math.sin(c.l * 9 + j) * 12 * (1 - c.l), y = sy + (ty - sy) * k - Math.sin(c.l * Math.PI) * 60 + j * 6;
        g.fillStyle = '#ffcf4a'; g.strokeStyle = '#8a5a10'; g.lineWidth = 2; g.beginPath(); g.arc(x, y, 6, 0, 7); g.fill(); g.stroke();
      }
    }
    if (coins.length > 40) coins.splice(0, coins.length - 40);
  }
  let bumpT = 0;
  function bump() { if (performance.now() - bumpT < 60) return; bumpT = performance.now(); const b = $('#hTaler'); b.animate([{ transform: 'scale(1.25)' }, { transform: 'scale(1)' }], { duration: 160 }); }

  function hud() {
    $('#hTaler').textContent = fmt(run.earned);
    $('#hKr').textContent = run.kr ? `+${fmt(run.kr)} 💎` : '';
    const p = clamp(run.puste / run.maxPuste, 0, 1);
    const bar = $('#hPuste'); bar.style.width = (p * 100) + '%'; bar.classList.toggle('low', run.puste < 4);
    $('#hPusteT').textContent = `Puste ${run.puste.toFixed(1)} s`;
    const d = Math.max(0, Math.floor(run.y / TILE));
    $('#hDepth').textContent = d + ' m';
    $('#hLayer').textContent = d >= CORE ? 'Herz der Erde' : Core.layerAt(d).name;
  }

  // ---------------- Firma: Upgrade-Baum ----------------
  const ICONS = { kralle: '🐾', lunge: '🫁', wurmnase: '🪱', fruehstueck: '🥐', zaehigkeit: '🧥', kaffee: '☕', wurmfarm: '🌱', sauerstoff: '🤿', tempo: '💨', stahl: '🔩', wucht: '💪', krit: '🎯', bohrer: '🪛', kritmult: '🔍', hydraulik: '⚙️', diamantbohrer: '💠', presslufthammer: '🔨', laserkralle: '🔦',
    radius: '🧹', flink: '🦡', schaufelrad: '🎡', tunnelblick: '🚇', riesenschaufel: '🏗️', waage: '⚖️', lupe: '🔎', haendler: '🧑‍💼', glueck: '🍀', kristallauge: '👁️', boerse: '🏦', schatzkarte: '🗺️', goldader: '👃',
    tnt: '🧨', bumm: '💥', kette: '⛓️', nitro: '⚗️', kistenregen: '📦', aufzug: '🛗', kollege: '👷', gewerkschaft: '✊', schichtplan: '🌙', grosslift: '🚀',
    b_bonus: '💹', b_start: '💼', b_puste: '🏋️', b_auto: '🤖', b_kraft: '🧬', b_kr: '💎', g_value: '✨', g_dmg: '🗡️', g_puste: '💧' };
  const GRID = 120;
  const view = { x: 0, y: 0, z: 1 };
  let nodesBuilt = false;
  function nodeVisible(u) { return Core.lvl(meta, u.id) > 0 || Core.unlocked(meta, u.id) || u.req.some((r) => Core.unlocked(meta, r)); }
  function buildTree() {
    const box = $('#treeNodes'); box.innerHTML = '';
    for (const u of D.UPGRADES) {
      const n = el('div', 'node', `${ICONS[u.id] || '⭐'}<span class="lv"></span>`);
      n.dataset.id = u.id;
      n.style.left = u.pos[0] * GRID + 'px'; n.style.top = u.pos[1] * GRID + 'px';
      n.onmouseenter = (e) => showTip(u, e); n.onmousemove = (e) => moveTip(e); n.onmouseleave = hideTip;
      n.onclick = (e) => { e.stopPropagation(); tryBuy(u.id, n); showTip(u, e); };
      box.appendChild(n);
    }
    nodesBuilt = true;
    const tr = $('#tree');
    if (!view.init) { view.init = true; view.x = tr.clientWidth / 2; view.y = tr.clientHeight / 2; }
    applyView();
  }
  function applyView() {
    const t = `translate(${view.x}px,${view.y}px) scale(${view.z})`;
    $('#treeNodes').style.transform = t; $('#treeLines').style.transform = t; $('#treeNodes').style.transformOrigin = $('#treeLines').style.transformOrigin = '0 0';
  }
  function renderTree() {
    if (!nodesBuilt) buildTree();
    let lines = '';
    for (const u of D.UPGRADES) {
      const n = $(`.node[data-id="${u.id}"]`);
      const vis = nodeVisible(u), L = Core.lvl(meta, u.id), un = Core.unlocked(meta, u.id);
      n.classList.toggle('hidden', !vis);
      n.classList.toggle('locked', !un);
      n.classList.toggle('max', L >= u.max);
      n.classList.toggle('afford', Core.canBuy(meta, u.id));
      n.querySelector('.lv').textContent = un ? `${L}/${u.max}` : '?';
      if (!vis) continue;
      for (const r of u.req) {
        const p = Core.BYID[r];
        if (!nodeVisible(p)) continue;
        const on = Core.lvl(meta, r) > 0;
        lines += `<line x1="${p.pos[0] * GRID}" y1="${p.pos[1] * GRID}" x2="${u.pos[0] * GRID}" y2="${u.pos[1] * GRID}" stroke="${on ? '#c8955a' : '#4a3424'}" stroke-width="${on ? 6 : 4}" stroke-linecap="round"/>`;
      }
    }
    $('#treeLines').innerHTML = lines;
  }
  function fxText(u, L) {
    const f = u.fx, parts = [];
    const pc = (v) => Math.round(v * 100) + ' %';
    if (f.dmg) parts.push(`+${f.dmg * L} Grabkraft`);
    if (f.dmgPct) parts.push(`+${pc(f.dmgPct * L)} Grabkraft`);
    if (f.dmgX) parts.push(`Grabkraft x${fmtN(Math.pow(1 + f.dmgX, L))}`);
    if (f.puste) parts.push(`+${f.puste * L} s Puste`);
    if (f.rate) parts.push(`+${pc(f.rate * L)} Tempo`);
    if (f.radius) parts.push(`+${pc(f.radius * L)} Radius`);
    if (f.speed) parts.push(`+${pc(f.speed * L)} Laufen`);
    if (f.value) parts.push(`+${pc(f.value * L)} Taler`);
    if (f.valueX) parts.push(`Taler x${fmtN(Math.pow(1 + f.valueX, L))}`);
    if (f.ore) parts.push(`+${pc(f.ore * L)} Erzadern`);
    if (f.oreValue) parts.push(`+${pc(f.oreValue * L)} Erzwert`);
    if (f.double) parts.push(`${pc(f.double * L)} Doppelfund`);
    if (f.crit) parts.push(`${pc(f.crit * L)} Volltreffer`);
    if (f.critMult) parts.push(`Volltreffer x${3 + f.critMult * L}`);
    if (f.tnt) parts.push(`${(f.tnt * L * 100).toFixed(1).replace('.', ',')} % Sprengkisten`);
    if (f.blast) parts.push(`+${pc(f.blast * L)} Explosionsradius`);
    if (f.blastDmg) parts.push(`Explosionen x${1 + f.blastDmg * L}`);
    if (f.chain) parts.push(`+${pc(f.chain * L)} pro Kettenglied`);
    if (f.wurm) parts.push(`+${(f.wurm * L * 100).toFixed(1).replace('.', ',')} % Snacks`);
    if (f.wurmT) parts.push(`+${f.wurmT * L} s pro Snack`);
    if (f.hazard) parts.push(`−${pc(f.hazard * L)} Gefahr`);
    if (f.lift) parts.push(`Start bei ${pc(f.lift * L)} der Bestmarke`);
    if (f.workers) parts.push(`${f.workers * L} Kollegen`);
    if (f.workerPct) parts.push(`+${pc(f.workerPct * L)} Kollegen-Leistung`);
    if (f.offlineH) parts.push(`+${f.offlineH * L} Std. offline`);
    if (f.kr) parts.push(`+${f.kr * L} Kristall pro Fund`);
    if (f.krX) parts.push(`Kristalle x${fmtN(Math.pow(1 + f.krX, L))}`);
    if (f.aktieBonus) parts.push(`+${pc(f.aktieBonus * L)} pro Aktie`);
    if (f.startCash) parts.push(L ? `${fmt(500 * Math.pow(10, L - 1))} Startgeld` : 'kein Startgeld');
    if (f.keepLift) parts.push('Aufzug bleibt');
    return parts.join(', ') || '–';
  }
  const fmtN = (v) => (Math.round(v * 100) / 100).toString().replace('.', ',');
  const CUR = { taler: 'Taler', kr: 'Kristalle', aktien: 'Aktien' };
  function tipHtml(u) {
    const L = Core.lvl(meta, u.id), un = Core.unlocked(meta, u.id);
    if (!un) return `<b>???</b>Kaufe zuerst ein Feld daneben.`;
    const cur = u.cur || 'taler';
    const max = L >= u.max;
    const c = Core.cost(meta, u.id);
    return `<b>${u.name}</b>${u.desc}<br><span style="color:#c4ab86">Stufe ${L}/${u.max}</span><br>Jetzt: ${fxText(u, L)}${max ? '' : `<br><span class="nx">Danach: ${fxText(u, L + 1)}</span>`}`
      + (max ? '<div class="cost yes">Voll ausgebaut!</div>' : `<div class="cost ${meta[cur] >= c ? 'yes' : 'no'}">Preis: ${fmt(c)} ${CUR[cur]}</div>`);
  }
  let tipFor = null;
  function showTip(u, e) { tipFor = u; const t = $('#tip'); t.innerHTML = tipHtml(u); t.style.display = 'block'; moveTip(e); }
  function moveTip(e) { const t = $('#tip'); const x = Math.min(innerWidth - t.offsetWidth - 10, e.clientX + 16), y = Math.min(innerHeight - t.offsetHeight - 10, e.clientY + 16); t.style.left = x + 'px'; t.style.top = y + 'px'; }
  function hideTip() { tipFor = null; $('#tip').style.display = 'none'; }
  function tryBuy(id, node) {
    Snd.init();
    if (Core.buy(meta, id)) {
      Snd.play('buy');
      if (node) { node.classList.remove('bought'); void node.offsetWidth; node.classList.add('bought'); burstDom(node); }
      checkAch();
      renderShop();
      return true;
    }
    Snd.play('nope');
    return false;
  }
  function burstDom(node) {
    const r = node.getBoundingClientRect();
    for (let i = 0; i < 10; i++) {
      const p = el('div', '', '✦'); p.style.cssText = `position:fixed;left:${r.left + r.width / 2}px;top:${r.top + r.height / 2}px;color:#ffcf4a;pointer-events:none;z-index:50;font-size:${rnd(12, 22)}px`;
      document.body.appendChild(p);
      const a = rnd(0, 7), d = rnd(40, 90);
      p.animate([{ transform: 'translate(-50%,-50%)', opacity: 1 }, { transform: `translate(${Math.cos(a) * d - 8}px,${Math.sin(a) * d - 8}px)`, opacity: 0 }], { duration: 600, easing: 'cubic-bezier(.2,.8,.4,1)' }).onfinish = () => p.remove();
    }
  }
  // Ziehen und Zoomen
  (() => {
    const tr = $('#tree'); let drag = null;
    tr.addEventListener('pointerdown', (e) => { if (e.target.closest('.node')) return; drag = { x: e.clientX, y: e.clientY, vx: view.x, vy: view.y }; tr.classList.add('drag'); tr.setPointerCapture(e.pointerId); });
    tr.addEventListener('pointermove', (e) => { if (!drag) return; view.x = drag.vx + e.clientX - drag.x; view.y = drag.vy + e.clientY - drag.y; applyView(); });
    tr.addEventListener('pointerup', () => { drag = null; tr.classList.remove('drag'); });
    tr.addEventListener('wheel', (e) => {
      e.preventDefault();
      const r = tr.getBoundingClientRect(), px = e.clientX - r.left, py = e.clientY - r.top;
      const z = clamp(view.z * (e.deltaY < 0 ? 1.1 : 0.9), 0.4, 1.6);
      view.x = px - (px - view.x) * (z / view.z); view.y = py - (py - view.y) * (z / view.z); view.z = z; applyView();
    }, { passive: false });
  })();

  function cards(list, box) {
    box.innerHTML = '';
    for (const u of list) {
      const L = Core.lvl(meta, u.id), un = Core.unlocked(meta, u.id), cur = u.cur, c = Core.cost(meta, u.id), max = L >= u.max;
      const d = el('div', 'card', `<span class="ic">${ICONS[u.id] || '⭐'}</span><b>${u.name}</b><small>${u.desc}</small><small>Stufe ${L}/${u.max} · ${fxText(u, L)}</small>`);
      const b = el('button', '', max ? 'Voll' : un ? `Kaufen: ${fmt(c)} ${CUR[cur]}` : 'Gesperrt');
      b.disabled = max || !Core.canBuy(meta, u.id);
      b.onclick = () => { if (tryBuy(u.id, b)) renderShop(); };
      d.appendChild(b); box.appendChild(d);
    }
  }
  let tab = 'tree';
  function renderShop(full) {
    if (screen !== 'shop') return;
    $('#sTaler').textContent = fmt(meta.taler);
    $('#sKr').textContent = fmt(meta.kr);
    $('#sKrBox').style.display = meta.kr || Object.keys(meta.found).some((k) => TILES[k].kr) ? '' : 'none';
    $('#sAk').textContent = fmt(meta.aktien);
    $('#sAkBox').style.display = meta.aktien ? '' : 'none';
    const ir = Core.idleRate(meta);
    $('#sIdle').textContent = ir > 0 ? `👷 +${fmt(ir)} Taler/s` : '';
    document.querySelector('[data-tab="gems"]').style.display = meta.kr || meta.best >= 160 || meta.prestiges ? '' : 'none';
    document.querySelector('[data-tab="board"]').style.display = meta.best >= 120 || meta.prestiges ? '' : 'none';
    const st = Core.stats(meta);
    $('#miniStats').innerHTML = `Grabkraft ${fmt(st.dmg)} · Tempo ${st.rate.toFixed(1)}/s<br>Puste ${Math.round(st.puste)} s · Rekord ${meta.best} m<br>Schichten ${meta.runs} · Spielzeit ${fmtTime(meta.played)}`;
    const hb = $('#heartBox');
    if (meta.best >= 400 || meta.coreDone) hb.innerHTML = `❤️‍🔥 Herz der Erde (${CORE} m)<div class="hb"><i style="width:${(100 * meta.heart / meta.heartMax).toFixed(1)}%"></i></div>${fmt(meta.heart)} / ${fmt(meta.heartMax)}`;
    else hb.innerHTML = `<div style="color:#c4ab86">Ziel: Das Herz der Erde<br>in ${CORE} m Tiefe</div>`;
    if (tab === 'tree') renderTree();
    if (tab === 'gems') cards(D.GEMS, $('#gemList'));
    if (tab === 'board' && (full || true)) renderBoard();
    if (tab === 'ach' && full) renderAch();
    if (tab === 'opt' && full) renderOpt();
    if (tipFor) { $('#tip').innerHTML = tipHtml(tipFor); }
  }
  function renderBoard() {
    const gain = Core.aktienGain(meta);
    $('#boardInfo').innerHTML = `<p class="sub">Bring die Firma an die Börse: Du fängst bei 0 m und ohne Firmen-Upgrades neu an, bekommst aber <b>Aktien</b>. Jede Aktie gibt +${Math.round((0.1 + (Core.lvl(meta, 'b_bonus') * 0.02)) * 100)} % Taler für immer. Kristall-Laden und Börsen-Upgrades bleiben.</p>
      <p>Du hast <b>${fmt(meta.aktien)}</b> Aktien. ${meta.best >= Core.PRESTIGE_DEPTH ? `Ein Börsengang jetzt bringt <b style="color:#7ed957">+${fmt(gain)}</b> Aktien.` : `Möglich ab ${Core.PRESTIGE_DEPTH} m Bestmarke.`}</p>`;
    const b = el('button', 'big', `📈 An die Börse (+${fmt(gain)} Aktien)`);
    b.disabled = gain <= 0;
    b.onclick = () => confirmBox(`Wirklich an die Börse? Du bekommst ${fmt(gain)} Aktien, aber Taler, Firmen-Upgrades und Bestmarke werden zurückgesetzt.`, () => {
      const got = Core.prestige(meta); Snd.play('record'); toast('Börsengang!', `+${fmt(got)} Aktien`); checkAch(); save(); nodesBuilt = false; renderShop(true);
    });
    $('#boardInfo').appendChild(b);
    cards(D.BOARD, $('#boardList'));
  }
  function renderAch() {
    $('#achList').innerHTML = D.ACH.map((a) => `<div class="ach ${meta.ach[a.id] ? 'got' : ''}"><b>${meta.ach[a.id] ? '🏆' : '🔒'} ${a.name}</b><small>${a.desc}</small></div>`).join('');
  }
  function renderOpt() {
    const s = meta.settings;
    $('#optPanel').innerHTML = `<h2>Optionen</h2><div class="opt">
      <span>Geräusche</span><input type="range" id="oVol" min="0" max="1" step="0.05" value="${s.vol}">
      <span>Musik</span><input type="range" id="oMus" min="0" max="1" step="0.05" value="${s.music}">
      <span>Wackeln bei Explosionen</span><input type="range" id="oShake" min="0" max="1" step="0.1" value="${s.shake}">
      <span>Sparmodus (weniger Effekte, kein Dunkel)</span><input type="checkbox" id="oLite" ${s.lite ? 'checked' : ''}>
      </div><div class="btns" style="display:flex;gap:10px;flex-wrap:wrap;margin-top:16px">
      <button id="oExport">Spielstand exportieren</button><button id="oImport">Spielstand importieren</button><button id="oReset">Alles löschen</button></div>`;
    $('#oVol').oninput = (e) => { s.vol = +e.target.value; Snd.apply(); };
    $('#oMus').oninput = (e) => { s.music = +e.target.value; Snd.apply(); };
    $('#oShake').oninput = (e) => { s.shake = +e.target.value; };
    $('#oLite').onchange = (e) => { s.lite = e.target.checked; };
    $('#oExport').onclick = () => { save(); modal(`<h2>Spielstand</h2><p class="sub">Kopier den Text und heb ihn gut auf.</p><textarea readonly>${btoa(unescape(encodeURIComponent(Core.serialize(meta))))}</textarea><div class="btns"><button id="mOk">Fertig</button></div>`); $('#modalBox textarea').select(); $('#mOk').onclick = closeModal; };
    $('#oImport').onclick = () => { modal(`<h2>Spielstand laden</h2><textarea id="mIn" placeholder="Text hier einfügen"></textarea><div class="btns"><button class="big" id="mLoad">Laden</button><button id="mNo">Abbrechen</button></div>`); $('#mNo').onclick = closeModal; $('#mLoad').onclick = () => { try { meta = Core.deserialize(decodeURIComponent(escape(atob($('#mIn').value.trim())))); save(); closeModal(); nodesBuilt = false; toast('Geladen', 'Spielstand übernommen.'); renderShop(true); } catch (e) { toast('Fehler', 'Das ist kein gültiger Spielstand.'); } }; };
    $('#oReset').onclick = () => confirmBox('Wirklich ALLES löschen? Das kann man nicht rückgängig machen.', () => { meta = Core.newMeta(); save(); nodesBuilt = false; renderShop(true); });
  }
  for (const b of document.querySelectorAll('.tabs button')) b.onclick = () => {
    tab = b.dataset.tab; Snd.play('click');
    for (const x of document.querySelectorAll('.tabs button')) x.classList.toggle('on', x === b);
    for (const t of document.querySelectorAll('.tab')) t.classList.toggle('on', t.id === 'tab' + tab[0].toUpperCase() + tab.slice(1));
    hideTip(); renderShop(true);
  };

  // ---------------- Fenster und Meldungen ----------------
  function modal(html) { $('#modalBox').innerHTML = html; $('#modal').classList.add('on'); }
  function closeModal() { $('#modal').classList.remove('on'); }
  function confirmBox(text, yes) { modal(`<p>${text}</p><div class="btns"><button class="big" id="mYes">Ja</button><button id="mNo">Nein</button></div>`); $('#mYes').onclick = () => { closeModal(); yes(); }; $('#mNo').onclick = closeModal; }
  function toast(title, text) { const t = el('div', 'toast', `<b>${title}</b>${text}`); $('#toasts').appendChild(t); setTimeout(() => t.remove(), 4600); }
  function checkAch() { for (const a of Core.checkAch(meta)) { toast('🏆 Erfolg: ' + a.name, a.desc + ' · +2 % Taler'); Snd.play('record'); } }

  // ---------------- Eingabe ----------------
  addEventListener('pointermove', (e) => { mouse.x = e.clientX; mouse.y = e.clientY; if (screen === 'run') mouse.has = true; });
  addEventListener('pointerdown', (e) => { if (screen === 'run') { mouse.x = e.clientX; mouse.y = e.clientY; mouse.has = true; Snd.init(); } });
  addEventListener('keydown', (e) => {
    const k = e.key.toLowerCase();
    if ($('#modal').classList.contains('on')) { if (k === 'enter') { const b = $('#modalBox .big'); if (b) b.click(); } if (k === 'escape') { const b = $('#mNo'); if (b) b.click(); } return; }
    if (screen === 'run') { keys.add(k); if (k === 'escape') endRunNow(); if (k.startsWith('arrow')) e.preventDefault(); }
    if (screen === 'shop' && (k === ' ' || k === 'enter') && e.target.tagName !== 'INPUT') { e.preventDefault(); startRun(); }
  });
  addEventListener('keyup', (e) => keys.delete(e.key.toLowerCase()));
  addEventListener('blur', () => keys.clear());
  $('#btnEnd').onclick = endRunNow;
  $('#btnDig').onclick = startRun;
  $('#btnPlay').onclick = () => { Snd.init(); Snd.play('click'); if (meta.runs === 0) startRun(); else show('shop'); };
  $('#btnNew').onclick = () => { if (meta.runs === 0) { startRun(); return; } confirmBox('Neues Spiel? Dein bisheriger Fortschritt wird gelöscht.', () => { meta = Core.newMeta(); nodesBuilt = false; save(); startRun(); }); };
  $('#btnOptT').onclick = () => { show('shop'); document.querySelector('[data-tab="opt"]').click(); };

  // ---------------- Hauptschleife ----------------
  let last = performance.now(), shopT = 0, titleT = 0;
  function frame(now) {
    requestAnimationFrame(frame);
    const dt = Math.min(0.05, (now - last) / 1000); last = now;
    meta.played += dt;
    Core.idleTick(meta, dt);
    Snd.music(dt, screen === 'run' ? 1 : 0);
    if (screen === 'run' && run) { stepRun(dt); if (run) { drawWorld(now, dt); hud(); } }
    else if (screen === 'shop') { shopT += dt; if (shopT > 0.25) { shopT = 0; renderShop(); } }
    else if (screen === 'title') { titleT += dt; drawTitleBg(now, dt); }
  }
  // Titelbild: Querschnitt mit Maulwurf, der von selbst gräbt
  let demo = null;
  function drawTitleBg(now, dt) {
    if (!demo) { const m = Core.newMeta(); m.up = { kralle: 4, tempo: 4, tnt: 3 }; demo = { m, run: Core.newRun(m, 7) }; demo.run.puste = 1e9; }
    const r = demo.run;
    Core.step(demo.m, r, dt, r.x + Math.sin(now / 900) * 160, r.y + TILE * 2);
    r.events.length = 0;
    if (r.y > 140 * TILE) { demo = null; return; }
    const saveRun = run; run = r; renderCam += (r.camY - renderCam) * Math.min(1, dt * 4); drawWorld(now, dt); run = saveRun;
  }

  // ---------------- Start ----------------
  resize();
  buildTextures();
  meta = load() || Core.newMeta();
  window.MG = { get meta() { return meta; }, get run() { return run; }, Core, startRun, show, endRunNow }; // für Tests
  const off = Core.offline(meta);
  if (off.v > 0) setTimeout(() => { modal(`<h2>Willkommen zurück!</h2><p class="sub">Du warst ${fmtTime(off.sec)} weg. Deine Kollegen haben weitergegraben:</p><div class="big-num">+${fmt(off.v)} Taler</div><div class="btns"><button class="big" id="mOk">Super!</button></div>`); $('#mOk').onclick = closeModal; }, 300);
  if (meta.runs > 0) $('#btnPlay').textContent = 'Weiterspielen';
  show('title');
  requestAnimationFrame(frame);
})();
