// Wirtshaus-Rauferei – Menüs, Online-Verbindung (PeerJS/WebRTC), Eingabe, Grafik und Ton.
// Ein Spieler ist Gastgeber: Er rechnet das Spiel (sim.js) und schickt den Zustand 20x pro Sekunde an alle.
(() => {
  'use strict';
  const H = Sim.HEROES, HIDS = Sim.HERO_IDS, R = Sim.R, DT = 1 / 60;
  const PREFIX = 'wirtshaus-rauferei-v1-';
  const MAX_PLAYERS = 8;
  const INTERP = 100; // ms Puffer beim Mitspieler
  const BOT_NAMES = ['Stammgast Ede', 'Kellner Toni', 'Zapf-Gustl', 'Oma Hilde', 'Kutscher Kurt', 'Schorsch', 'Vroni', 'Bierbaron', 'Wastl', 'Resi'];
  const q = new URLSearchParams(location.search);
  const $ = (s) => document.querySelector(s);
  const el = (tag, cls, html) => { const e = document.createElement(tag); if (cls) e.className = cls; if (html != null) e.innerHTML = html; return e; };
  const esc = (t) => String(t).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
  const rnd = (a, b) => a + Math.random() * (b - a);
  const pick = (a) => a[Math.floor(Math.random() * a.length)];
  const store = {
    get(k, d) { try { const v = localStorage.getItem('wr_' + k); return v == null ? d : JSON.parse(v); } catch (e) { return d; } },
    set(k, v) { try { localStorage.setItem('wr_' + k, JSON.stringify(v)); } catch (e) { /* privat */ } },
  };
  const files = window.WR_FILES || {};
  // Ersatzbilder, falls (noch) keine gemalten Figuren in assets/ liegen
  const EMOJI = { wirtin: '👩‍🦰', moench: '👨‍🦲', gaukler: '🤡', rattenfaenger: '🐀', kanonier: '💂' };
  const fallback = {};
  function makeFallback(h, big) {
    const c = document.createElement('canvas'); c.width = 160; c.height = big ? 220 : 160;
    const t = c.getContext('2d');
    t.fillStyle = Sim.HEROES[h].color; t.beginPath(); t.arc(80, 80, 80, 0, 7); t.fill();
    t.fillStyle = 'rgba(0,0,0,0.25)'; t.beginPath(); t.arc(80, 92, 62, 0, 7); t.fill();
    t.font = '96px "Segoe UI Emoji","Apple Color Emoji","Noto Color Emoji",sans-serif'; t.textAlign = 'center'; t.textBaseline = 'middle';
    t.fillText(EMOJI[h] || '🙂', 80, 88);
    return c.toDataURL();
  }
  const src = (n) => {
    if (files[n]) return files[n];
    const m = /^(head|hero)_(\w+)$/.exec(n);
    if (m) return fallback[n] || (fallback[n] = makeFallback(m[2], m[1] === 'hero'));
    return 'assets/' + n + '.webp';
  };
  const HEAD = {};
  for (const h of HIDS) { HEAD[h] = new Image(); HEAD[h].src = src('head_' + h); }

  // ---------------- Ton (klein, ohne Dateien) ----------------
  const Snd = (() => {
    let ctx = null, master = null, nb = null, vol = store.get('vol', 0.7);
    function init() {
      if (ctx) { if (ctx.state === 'suspended') ctx.resume(); return; }
      try {
        ctx = new (window.AudioContext || window.webkitAudioContext)();
        master = ctx.createGain(); master.gain.value = vol; master.connect(ctx.destination);
        nb = ctx.createBuffer(1, ctx.sampleRate * 2, ctx.sampleRate);
        const d = nb.getChannelData(0); for (let i = 0; i < d.length; i++) d[i] = Math.random() * 2 - 1;
      } catch (e) { ctx = null; }
    }
    function noise(dur, f0, f1, g, type = 'lowpass', Q = 1, delay = 0) {
      const t = ctx.currentTime + delay, s = ctx.createBufferSource(), f = ctx.createBiquadFilter(), a = ctx.createGain();
      s.buffer = nb; f.type = type; f.Q.value = Q;
      f.frequency.setValueAtTime(f0, t); f.frequency.exponentialRampToValueAtTime(Math.max(30, f1), t + dur);
      a.gain.setValueAtTime(g, t); a.gain.exponentialRampToValueAtTime(0.001, t + dur);
      s.connect(f); f.connect(a); a.connect(master); s.start(t, Math.random()); s.stop(t + dur + 0.05);
    }
    function tone(f0, f1, dur, g, type = 'sine', delay = 0) {
      const t = ctx.currentTime + delay, o = ctx.createOscillator(), a = ctx.createGain();
      o.type = type; o.frequency.setValueAtTime(f0, t); o.frequency.exponentialRampToValueAtTime(Math.max(20, f1), t + dur);
      a.gain.setValueAtTime(g, t); a.gain.exponentialRampToValueAtTime(0.001, t + dur);
      o.connect(a); a.connect(master); o.start(t); o.stop(t + dur + 0.05);
    }
    const S = {
      hit(p) { const k = Math.min(1, (p || 300) / 900); tone(170, 45, 0.2, 0.45 + 0.4 * k); noise(0.13, 3200, 300, 0.3 + 0.3 * k); },
      whoosh() { noise(0.16, 500, 2200, 0.16, 'bandpass', 2); },
      dash() { noise(0.24, 300, 1800, 0.2, 'bandpass', 1.5); },
      fall() { tone(520, 80, 0.7, 0.22, 'triangle'); },
      out() { noise(0.45, 900, 80, 0.4); tone(90, 35, 0.4, 0.5); },
      splash() { noise(0.4, 2600, 250, 0.3); },
      blast() { noise(0.5, 5000, 150, 0.7); tone(120, 30, 0.45, 0.6, 'sawtooth'); },
      cast() { tone(180, 420, 0.25, 0.12, 'square'); },
      stoss() { noise(0.2, 1500, 5000, 0.25, 'highpass'); tone(300, 110, 0.15, 0.3, 'square'); },
      trap() { tone(900, 600, 0.08, 0.18, 'square'); tone(700, 500, 0.08, 0.14, 'square', 0.09); },
      trapped() { tone(1400, 300, 0.12, 0.25, 'square'); noise(0.3, 2000, 2000, 0.15, 'bandpass', 8); },
      pickup() { [523, 659, 784].forEach((f, i) => tone(f, f, 0.13, 0.18, 'triangle', i * 0.06)); },
      beep() { tone(660, 660, 0.12, 0.22, 'square'); },
      go() { tone(990, 990, 0.32, 0.26, 'square'); },
      cheer() { noise(1.3, 1300, 900, 0.22, 'bandpass', 0.7); noise(1.0, 2500, 2000, 0.1, 'bandpass', 3, 0.2); },
      throw() { noise(0.15, 800, 2000, 0.15, 'bandpass', 2); },
      blitz() { tone(1300, 200, 0.22, 0.18, 'sawtooth'); },
      win() { [523, 659, 784, 1046].forEach((f, i) => tone(f, f, 0.25, 0.2, 'triangle', i * 0.12)); },
      click() { tone(500, 400, 0.05, 0.12, 'square'); },
    };
    return {
      init, play(k, a) { if (ctx && vol > 0 && S[k]) try { S[k](a); } catch (e) { /* egal */ } },
      setVol(v) { vol = v; store.set('vol', v); if (master) master.gain.value = v; }, get vol() { return vol; },
    };
  })();

  // ---------------- Zustand ----------------
  const G = {
    screen: 'menu', mode: null, // 'host' | 'client'
    myId: null, code: null, peer: null, conns: {}, conn: null, lastHeard: 0,
    me: { name: store.get('name', ''), hero: HIDS.includes(store.get('hero')) ? store.get('hero') : pick(HIDS) },
    lobby: { players: [], toWin: 5, phase: 'lobby', code: '', match: 0 },
    sim: null, botMem: {}, inputs: {}, pendingEv: [], sendN: 0, stopTicker: null, acc: 0, lastTick: 0,
    snaps: [], offset: null, matchSeen: -1, view: null,
    inp: { mx: 0, my: 0, ax: 1, ay: 0, shove: 0, dash: 0, special: 0, q: 0 }, myAim: null, lastSend: 0,
    fx: [], shake: 0, fallStart: {}, lastCount: null, paused: false, resultShown: false, lastBanner: '',
  };
  window.WR = { G, Sim }; // für Tests

  // ---------------- Bildschirme ----------------
  function show(id) {
    G.screen = id;
    for (const s of document.querySelectorAll('.screen')) s.classList.toggle('on', s.id === id);
  }
  function status(id, text, err) { const e = $(id); e.textContent = text || ''; e.classList.toggle('err', !!err); }

  function buildMenu() {
    $('#name').value = G.me.name;
    $('#code').value = (q.get('raum') || '').toUpperCase().slice(0, 4);
    const box = $('#heroes'); box.innerHTML = '';
    for (const h of HIDS) {
      const d = el('div', 'hero' + (h === G.me.hero ? ' sel' : ''));
      d.style.setProperty('--c', H[h].color);
      d.innerHTML = `<img src="${src('hero_' + h)}" alt=""><b>${H[h].name}</b><i>${H[h].title}</i><div class="sp"><em>${H[h].special.name}</em>${H[h].special.desc}</div>`;
      d.onclick = () => { setHero(h); for (const x of box.children) x.classList.toggle('sel', x === d); };
      box.appendChild(d);
    }
  }
  function setHero(h) {
    G.me.hero = h; store.set('hero', h); Snd.init(); Snd.play('click');
    if (G.mode === 'host') { const p = G.lobby.players.find((x) => x.id === G.myId); if (p) p.hero = h; hostLobbyChanged(); }
    if (G.mode === 'client') sendHello();
    renderLobby();
  }
  function readName() {
    let n = $('#name').value.trim().replace(/\s+/g, ' ').slice(0, 14);
    if (!n) n = 'Gast ' + Math.floor(rnd(10, 99));
    G.me.name = n; store.set('name', n); return n;
  }

  function peerOptions() {
    const ps = q.get('peer');
    if (!ps) return { debug: 0 };
    const [host, port] = ps.split(':');
    return { host, port: +port || 9000, path: '/', secure: false, debug: 0, config: { iceServers: [] } };
  }
  const netError = (e) => {
    const t = e && e.type;
    if (t === 'peer-unavailable') return 'Diesen Raum gibt es nicht (mehr). Code prüfen!';
    if (t === 'network' || t === 'server-error' || t === 'socket-error' || t === 'socket-closed') return 'Keine Verbindung zum Vermittlungs-Server. Internet prüfen und nochmal versuchen.';
    if (t === 'browser-incompatible') return 'Dein Browser kann kein WebRTC. Nimm Chrome, Edge oder Firefox.';
    return 'Verbindungsfehler: ' + (t || (e && e.message) || e);
  };
  const newCode = () => Array.from({ length: 4 }, () => 'ABCDEFGHJKLMNPQRSTUVWXYZ'[Math.floor(Math.random() * 24)]).join('');

  // ---------------- Gastgeber ----------------
  function startHost(solo) {
    Snd.init();
    readName();
    resetNet();
    G.mode = 'host'; G.myId = 'host';
    G.lobby = { players: [{ id: 'host', name: G.me.name, hero: G.me.hero, bot: false }], toWin: +$('#toWin').value || 5, phase: 'lobby', code: '', match: 0 };
    if (solo) {
      G.code = null;
      for (let i = 0; i < 4; i++) addBot();
      enterLobby();
      return;
    }
    status('#status', 'Raum wird erstellt …');
    const tryOpen = (n) => {
      const code = newCode();
      const peer = new Peer(PREFIX + code, peerOptions());
      G.peer = peer;
      peer.on('open', () => { G.code = code; G.lobby.code = code; status('#status', ''); enterLobby(); });
      peer.on('connection', hostConnection);
      peer.on('error', (e) => {
        if (e.type === 'unavailable-id' && n < 5) { peer.destroy(); tryOpen(n + 1); return; }
        if (G.screen === 'menu') status('#status', netError(e), true);
        else if (e.type !== 'peer-unavailable') status('#lobbyStatus', netError(e), true);
      });
      peer.on('disconnected', () => { if (!peer.destroyed) try { peer.reconnect(); } catch (e) { /* egal */ } });
    };
    tryOpen(0);
  }
  function hostConnection(conn) {
    conn.on('data', (m) => hostData(conn, m));
    conn.on('close', () => dropConn(conn.peer));
    conn.on('error', () => dropConn(conn.peer));
  }
  function hostData(conn, m) {
    if (!m || typeof m !== 'object') return;
    const id = conn.peer;
    const c = G.conns[id];
    if (c) c.seen = performance.now();
    if (m.t === 'hello') {
      const name = String(m.name || 'Gast').slice(0, 14), hero = HIDS.includes(m.hero) ? m.hero : HIDS[0];
      let p = G.lobby.players.find((x) => x.id === id);
      if (!p) {
        const humans = G.lobby.players.filter((x) => !x.bot).length;
        if (G.lobby.players.length >= MAX_PLAYERS) {
          const bot = [...G.lobby.players].reverse().find((x) => x.bot);
          if (bot && G.lobby.phase === 'lobby') removeLobbyPlayer(bot.id);
          else if (humans >= MAX_PLAYERS || G.lobby.phase !== 'lobby') { conn.send({ t: 'full' }); setTimeout(() => conn.close(), 500); return; }
        }
        p = { id, name, hero, bot: false, wait: G.lobby.phase !== 'lobby' };
        G.lobby.players.push(p);
        G.conns[id] = { conn, seen: performance.now(), q: 0 };
        feed(`${esc(name)} ist da.`);
      }
      p.name = name; p.hero = hero;
      if (G.sim && G.sim.players[id]) { G.sim.players[id].name = name; }
      hostLobbyChanged();
      return;
    }
    if (!G.conns[id]) return;
    if (m.t === 'i') {
      if ((m.q | 0) <= G.conns[id].q) return; // altes Paket
      G.conns[id].q = m.q | 0;
      G.inputs[id] = m;
    }
  }
  function dropConn(id) {
    const c = G.conns[id];
    if (!c) return;
    delete G.conns[id]; delete G.inputs[id];
    try { c.conn.close(); } catch (e) { /* egal */ }
    const p = G.lobby.players.find((x) => x.id === id);
    if (p) feed(`${esc(p.name)} ist gegangen.`);
    removeLobbyPlayer(id);
  }
  function removeLobbyPlayer(id) {
    G.lobby.players = G.lobby.players.filter((x) => x.id !== id);
    if (G.sim) Sim.removePlayer(G.sim, id);
    hostLobbyChanged();
  }
  function addBot() {
    if (G.lobby.players.length >= MAX_PLAYERS) return;
    const used = new Set(G.lobby.players.map((p) => p.name));
    const name = BOT_NAMES.find((n) => !used.has(n)) || 'Bot ' + Math.floor(rnd(10, 99));
    G.lobby.players.push({ id: 'bot' + Math.random().toString(36).slice(2, 7), name, hero: pick(HIDS), bot: true, wait: G.lobby.phase !== 'lobby' });
    hostLobbyChanged();
  }
  function broadcast(m) { for (const id in G.conns) { try { G.conns[id].conn.send(m); } catch (e) { /* weg */ } } }
  function lobbyMsg() { return { t: 'lobby', l: G.lobby }; }
  function hostLobbyChanged() { broadcast(lobbyMsg()); renderLobby(); }
  function startMatch() {
    const list = G.lobby.players;
    if (list.length < 2) return;
    for (const p of list) p.wait = false;
    G.lobby.phase = 'game'; G.lobby.match++;
    G.sim = Sim.newMatch(list, { toWin: G.lobby.toWin });
    G.botMem = {}; G.pendingEv = []; G.acc = 0; G.lastTick = performance.now();
    hostLobbyChanged();
    enterGame();
  }
  function backToLobby() {
    G.sim = null; G.lobby.phase = 'lobby';
    hostLobbyChanged(); enterLobby();
  }
  function hostTick() {
    const now = performance.now();
    G.acc += Math.min(0.25, (now - G.lastTick) / 1000); G.lastTick = now;
    if (!G.sim) { G.acc = 0; return; }
    while (G.acc >= DT) { G.acc -= DT; simStep(); }
  }
  function simStep() {
    const s = G.sim;
    const inputs = {};
    for (const id of s.order) {
      const p = s.players[id];
      inputs[id] = p.bot ? Sim.botInput(s, id, G.botMem[id] || (G.botMem[id] = {})) : id === G.myId ? G.inp : G.inputs[id];
    }
    Sim.step(s, inputs, DT);
    const evs = s.events; s.events = [];
    for (const e of evs) { onEvent(e); G.pendingEv.push(e); }
    if (++G.sendN % 3 === 0) {
      if (Object.keys(G.conns).length) broadcast({ t: 's', m: G.lobby.match, s: Sim.snapshot(s), e: G.pendingEv });
      G.pendingEv = [];
    }
  }
  function startTicker() {
    if (G.stopTicker) return;
    let fallback = null;
    const useInterval = () => { if (!fallback) fallback = setInterval(hostTick, 1000 / 60); };
    try { // Worker-Takt läuft auch weiter, wenn das Fenster des Gastgebers im Hintergrund ist
      const w = new Worker(URL.createObjectURL(new Blob(['setInterval(function(){postMessage(0)},1000/60)'], { type: 'text/javascript' })));
      w.onmessage = hostTick; w.onerror = () => { w.terminate(); useInterval(); };
      G.stopTicker = () => { w.terminate(); if (fallback) clearInterval(fallback); };
    } catch (e) { useInterval(); G.stopTicker = () => clearInterval(fallback); }
  }
  setInterval(() => { // Gastgeber: Lobby regelmäßig verteilen und Ausgebliebene entfernen
    if (G.mode !== 'host') return;
    const now = performance.now();
    for (const id in G.conns) if (now - G.conns[id].seen > 10000) dropConn(id);
    if (Object.keys(G.conns).length) broadcast(lobbyMsg());
  }, 1000);

  // ---------------- Mitspieler ----------------
  function startJoin() {
    Snd.init();
    readName();
    const code = $('#code').value.trim().toUpperCase();
    if (!/^[A-Z]{4}$/.test(code)) { status('#status', 'Gib den 4-stelligen Code vom Gastgeber ein.', true); return; }
    resetNet();
    G.mode = 'client'; G.code = code;
    status('#status', 'Verbinde mit Raum ' + code + ' …');
    const peer = new Peer(peerOptions());
    G.peer = peer;
    const fail = setTimeout(() => { if (G.screen === 'menu' && G.mode === 'client') { status('#status', 'Keine Antwort vom Raum ' + code + '. Ist der Gastgeber noch da?', true); resetNet(); } }, 15000);
    peer.on('open', (id) => {
      G.myId = id;
      const conn = peer.connect(PREFIX + code, { serialization: 'json', reliable: false });
      G.conn = conn;
      conn.on('open', () => { clearTimeout(fail); G.lastHeard = performance.now(); sendHello(); });
      conn.on('data', clientData);
      conn.on('close', () => lostHost('Der Gastgeber hat den Raum geschlossen.'));
      conn.on('error', () => lostHost('Verbindung zum Gastgeber verloren.'));
    });
    peer.on('error', (e) => { clearTimeout(fail); if (G.screen === 'menu') { status('#status', netError(e), true); resetNet(); } else if (e.type === 'peer-unavailable') lostHost('Der Raum ist weg.'); });
    peer.on('disconnected', () => { if (!peer.destroyed) try { peer.reconnect(); } catch (e) { /* egal */ } });
  }
  function sendHello() { if (G.conn && G.conn.open) G.conn.send({ t: 'hello', name: G.me.name, hero: G.me.hero }); }
  function lostHost(text) {
    if (G.mode !== 'client') return;
    resetNet(); show('menu'); status('#status', text, true);
  }
  function clientData(m) {
    if (!m || typeof m !== 'object') return;
    G.lastHeard = performance.now();
    if (m.t === 'lobby') {
      const l = m.l;
      const inList = l.players.some((p) => p.id === G.myId);
      if (!inList) { sendHello(); return; }
      const was = G.lobby.phase;
      G.lobby = l;
      if (l.phase === 'game' && G.screen !== 'game') enterGame();
      else if (l.phase === 'lobby' && (G.screen !== 'lobby' || was !== 'lobby')) enterLobby();
      else renderLobby();
      return;
    }
    if (m.t === 's') {
      if (m.m !== G.matchSeen) { G.matchSeen = m.m; G.snaps = []; G.offset = null; G.resultShown = false; }
      const u = Sim.unpack(m.s), now = performance.now();
      const last = G.snaps[G.snaps.length - 1];
      for (const e of m.e || []) onEvent(e, u);
      if (last && u.t <= last.t) return; // verspätetes Paket
      const o = u.t - now;
      if (G.offset == null || o > G.offset) G.offset = o; else G.offset += (o - G.offset) * 0.02;
      G.snaps.push(u);
      if (G.snaps.length > 40) G.snaps.shift();
      if (G.screen !== 'game' && G.lobby.phase === 'game') enterGame();
      return;
    }
    if (m.t === 'full') { lostHost('Der Raum ist voll (höchstens ' + MAX_PLAYERS + ' Spieler).'); return; }
    if (m.t === 'bye') lostHost('Der Gastgeber hat den Raum geschlossen.');
  }
  setInterval(() => { // Mitspieler: Lebenszeichen, wenn gerade keine Eingaben fließen
    if (G.mode !== 'client' || !G.conn || !G.conn.open) return;
    if (G.screen !== 'game') { G.inp.q++; G.conn.send({ t: 'i', ...G.inp }); }
    if (performance.now() - G.lastHeard > 12000) lostHost('Verbindung zum Gastgeber verloren.');
  }, 1000);
  function clientView(now) {
    const b = G.snaps;
    if (!b.length) return null;
    const rt = now + G.offset - INTERP;
    let i = b.length - 1;
    while (i > 0 && b[i - 1].t > rt) i--;
    const nb = b[i], a = b[i - 1];
    if (!a || nb.t <= rt) return nb;
    const k = Math.max(0, Math.min(1, (rt - a.t) / (nb.t - a.t)));
    const v = { ...nb, players: {} };
    for (const id of nb.order) {
      const p = nb.players[id], pa = a.players[id];
      if (!pa || Math.hypot(p.x - pa.x, p.y - pa.y) > 200) { v.players[id] = p; continue; }
      v.players[id] = { ...p, x: pa.x + (p.x - pa.x) * k, y: pa.y + (p.y - pa.y) * k };
    }
    const lerpList = (la, lb) => lb.map((x) => { const o = la.find((y) => y[0] === x[0]); return o ? [x[0], o[1] + (x[1] - o[1]) * k, o[2] + (x[2] - o[2]) * k, ...x.slice(3)] : x; });
    v.proj = lerpList(a.proj, nb.proj);
    v.radius = a.radius + (nb.radius - a.radius) * k;
    return v;
  }

  function resetNet() {
    if (G.mode === 'host') broadcast({ t: 'bye' });
    for (const id in G.conns) { try { G.conns[id].conn.close(); } catch (e) { /* egal */ } }
    if (G.conn) try { G.conn.close(); } catch (e) { /* egal */ }
    if (G.peer) { const p = G.peer; setTimeout(() => { try { p.destroy(); } catch (e) { /* egal */ } }, 300); }
    G.peer = null; G.conn = null; G.conns = {}; G.inputs = {}; G.sim = null; G.mode = null; G.myId = null;
    G.snaps = []; G.offset = null; G.matchSeen = -1; G.view = null; G.fx = []; G.resultShown = false; G.paused = false;
    $('#pause').classList.remove('on'); $('#result').classList.remove('on');
  }
  window.addEventListener('beforeunload', () => { if (G.mode === 'host') broadcast({ t: 'bye' }); });

  // ---------------- Lobby ----------------
  function enterLobby() {
    show('lobby');
    status('#lobbyStatus', '');
    $('#result').classList.remove('on');
    renderLobby();
  }
  function renderLobby() {
    if (G.screen !== 'lobby') return;
    const host = G.mode === 'host', solo = host && !G.code;
    $('#lobbyCode').textContent = solo ? 'Übung' : G.code || '…';
    $('#lobbyCode').style.display = '';
    $('#lobbyHint').textContent = solo ? 'Nur du gegen Bots. Bots dazu oder weg, dann los.'
      : host ? 'Schick deinen Freunden diesen Code. Sie öffnen dieselbe Spieldatei, klicken auf „Beitreten“ und geben den Code ein. Freie Plätze kannst du mit Bots füllen.'
        : 'Warte, bis der Gastgeber das Spiel startet.';
    const list = $('#lobbyList'); list.innerHTML = '';
    for (const p of G.lobby.players) {
      const d = el('div', 'pl');
      d.style.setProperty('--c', H[p.hero].color);
      d.innerHTML = `<img src="${src('head_' + p.hero)}" alt=""><div class="n">${esc(p.name)}<small>${H[p.hero].name}, ${H[p.hero].title}</small></div>`
        + (p.id === 'host' ? '<span class="tag">Gastgeber</span>' : '') + (p.id === G.myId ? '<span class="tag">Du</span>' : '') + (p.bot ? '<span class="tag">Bot</span>' : '');
      if (host && p.bot) { const b = el('button', '', '✕'); b.title = 'Bot entfernen'; b.onclick = () => removeLobbyPlayer(p.id); d.appendChild(b); }
      list.appendChild(d);
    }
    for (let i = G.lobby.players.length; i < Math.max(2, Math.min(MAX_PLAYERS, G.lobby.players.length + 1)); i++) list.appendChild(el('div', 'pl', '<div class="n" style="color:#c9b48f">… freier Platz</div>'));
    $('#hostCtl').style.display = host ? '' : 'none';
    $('#btnBot').disabled = G.lobby.players.length >= MAX_PLAYERS;
    $('#toWin').value = String(G.lobby.toWin);
    $('#btnStart').style.display = host ? '' : 'none';
    $('#btnStart').disabled = G.lobby.players.length < 2;
    const mh = $('#lobbyHeroes'); mh.innerHTML = '';
    for (const h of HIDS) {
      const im = el('img', h === G.me.hero ? 'sel' : '');
      im.src = src('head_' + h); im.title = H[h].name + ', ' + H[h].title + ': ' + H[h].special.name;
      im.onclick = () => setHero(h);
      mh.appendChild(im);
    }
  }

  // ---------------- Eingabe ----------------
  const keys = new Set();
  const mouse = { x: 0, y: 0, moved: false };
  const press = (k) => { if (G.screen !== 'game' || G.paused) return; G.inp[k]++; };
  addEventListener('keydown', (e) => {
    if (e.target.tagName === 'INPUT' || e.target.tagName === 'SELECT') { if (e.key === 'Enter' && e.target.id === 'code') startJoin(); return; }
    if (G.screen !== 'game') return;
    if (e.key === 'Escape') { togglePause(); return; }
    const k = e.key.toLowerCase();
    if (!e.repeat) {
      if (k === ' ') press('shove');
      if (k === 'shift') press('dash');
      if (k === 'e' || k === 'q') press('special');
    }
    keys.add(k);
    if ([' ', 'arrowup', 'arrowdown', 'arrowleft', 'arrowright'].includes(k)) e.preventDefault();
  });
  addEventListener('keyup', (e) => keys.delete(e.key.toLowerCase()));
  addEventListener('blur', () => keys.clear());
  const cv = $('#cv'), g = cv.getContext('2d');
  cv.addEventListener('mousemove', (e) => { mouse.x = e.clientX; mouse.y = e.clientY; mouse.moved = true; });
  cv.addEventListener('mousedown', (e) => { Snd.init(); mouse.x = e.clientX; mouse.y = e.clientY; if (e.button === 0) press('shove'); if (e.button === 2) press('dash'); e.preventDefault(); });
  cv.addEventListener('contextmenu', (e) => e.preventDefault());
  const padWas = {};
  function pollInput() {
    let mx = 0, my = 0;
    if (keys.has('a') || keys.has('arrowleft')) mx--;
    if (keys.has('d') || keys.has('arrowright')) mx++;
    if (keys.has('w') || keys.has('arrowup')) my--;
    if (keys.has('s') || keys.has('arrowdown')) my++;
    let aimX = null, aimY = null;
    const pads = navigator.getGamepads ? navigator.getGamepads() : [];
    for (const pad of pads) {
      if (!pad) continue;
      const dz = (v) => (Math.abs(v) < 0.2 ? 0 : v);
      if (dz(pad.axes[0]) || dz(pad.axes[1])) { mx = dz(pad.axes[0]); my = dz(pad.axes[1]); }
      if (Math.hypot(pad.axes[2] || 0, pad.axes[3] || 0) > 0.4) { aimX = pad.axes[2]; aimY = pad.axes[3]; mouse.moved = false; }
      const btn = (i) => pad.buttons[i] && pad.buttons[i].pressed;
      for (const [i, k] of [[0, 'shove'], [1, 'dash'], [2, 'special'], [5, 'special'], [7, 'shove']]) {
        const id = pad.index + ':' + i;
        if (btn(i) && !padWas[id]) press(k);
        padWas[id] = btn(i);
      }
      if (btn(9) && !padWas[pad.index + ':9']) togglePause();
      padWas[pad.index + ':9'] = btn(9);
      break;
    }
    if (G.paused) { mx = 0; my = 0; }
    G.inp.mx = mx; G.inp.my = my;
    const me = G.view && G.view.players[G.myId];
    if (me && aimX == null && mouse.moved) {
      const [sx, sy] = toScreen(me.x, me.y);
      aimX = mouse.x - sx; aimY = mouse.y - sy;
    }
    if (aimX == null && (mx || my) && !mouse.moved) { aimX = mx; aimY = my; }
    if (aimX != null && (aimX || aimY)) { G.inp.ax = Math.round(aimX * 100) / 100; G.inp.ay = Math.round(aimY * 100) / 100; G.myAim = Math.atan2(aimY, aimX); }
  }
  function togglePause() {
    G.paused = !G.paused;
    $('#pause').classList.toggle('on', G.paused);
    $('#vol').value = Snd.vol;
  }

  // ---------------- Spiel betreten ----------------
  function enterGame() {
    show('game');
    $('#result').classList.remove('on');
    G.resultShown = false; G.fx = []; G.lastCount = null; G.fallStart = {};
    feedClear();
    if (G.mode === 'host') startTicker();
    resize();
  }

  // ---------------- Grafik ----------------
  let W = 0, Hh = 0, DPR = 1;
  const cam = { s: 1, x: 0, y: 0 };
  function resize() {
    DPR = Math.min(2, window.devicePixelRatio || 1);
    W = cv.clientWidth || innerWidth; Hh = cv.clientHeight || innerHeight;
    cv.width = Math.round(W * DPR); cv.height = Math.round(Hh * DPR);
    cam.s = Math.min(W, Hh - 70) / (2 * (Sim.ARENA + 60));
    cam.x = W / 2; cam.y = (Hh - 40) / 2 + 10;
  }
  addEventListener('resize', resize);
  const toScreen = (x, y) => [cam.x + x * cam.s, cam.y + y * cam.s];

  const tableTex = (() => {
    const RR = Sim.ARENA + 30, S = RR * 2, c = document.createElement('canvas');
    c.width = c.height = S;
    const t = c.getContext('2d');
    t.translate(RR, RR);
    t.save();
    t.beginPath(); t.arc(0, 0, Sim.ARENA, 0, Math.PI * 2); t.clip();
    const pw = 48;
    for (let x = -RR; x < RR; x += pw) {
      t.fillStyle = `hsl(${26 + rnd(-4, 4)},${46 + rnd(-8, 8)}%,${33 + rnd(-5, 5)}%)`;
      t.fillRect(x, -RR, pw - 3, S);
      for (let i = 0; i < 9; i++) {
        t.strokeStyle = `rgba(40,20,5,${rnd(0.12, 0.3)})`; t.lineWidth = rnd(1, 2.4);
        t.beginPath();
        const gx = x + rnd(4, pw - 7), ph = rnd(0, 9);
        for (let y = -RR; y <= RR; y += 24) t.lineTo(gx + Math.sin(y * 0.018 + ph) * 3, y);
        t.stroke();
      }
      t.fillStyle = '#1d0f06';
      t.fillRect(x - 3, -RR, 3, S);
      const seam = rnd(-RR, RR);
      t.fillRect(x, seam, pw - 3, 3);
      if (Math.random() < 0.5) { t.fillStyle = 'rgba(30,14,4,0.5)'; t.beginPath(); t.ellipse(x + rnd(10, 36), rnd(-RR, RR), rnd(4, 8), rnd(8, 14), 0, 0, 7); t.fill(); }
    }
    for (let i = 0; i < 12; i++) { // Bierränder
      t.strokeStyle = `rgba(70,35,5,${rnd(0.15, 0.3)})`; t.lineWidth = rnd(3, 6);
      t.beginPath(); t.arc(rnd(-300, 300), rnd(-300, 300), rnd(16, 26), rnd(0, 3), rnd(4, 6.3)); t.stroke();
    }
    const vg = t.createRadialGradient(0, 0, Sim.ARENA * 0.4, 0, 0, Sim.ARENA);
    vg.addColorStop(0, 'rgba(255,200,120,0.12)'); vg.addColorStop(1, 'rgba(0,0,0,0.35)');
    t.fillStyle = vg; t.fillRect(-RR, -RR, S, S);
    t.restore();
    t.lineWidth = 26; t.strokeStyle = '#4a2a14'; t.beginPath(); t.arc(0, 0, Sim.ARENA + 12, 0, 7); t.stroke();
    t.lineWidth = 3; t.strokeStyle = '#1a0d05'; t.beginPath(); t.arc(0, 0, Sim.ARENA, 0, 7); t.stroke();
    t.beginPath(); t.arc(0, 0, Sim.ARENA + 25, 0, 7); t.stroke();
    t.fillStyle = '#8c7a5a';
    for (let i = 0; i < 36; i++) { const a = (i / 36) * Math.PI * 2; t.beginPath(); t.arc(Math.cos(a) * (Sim.ARENA + 12), Math.sin(a) * (Sim.ARENA + 12), 2.5, 0, 7); t.fill(); }
    return c;
  })();
  const floorPat = (() => {
    const c = document.createElement('canvas'); c.width = c.height = 128;
    const t = c.getContext('2d');
    t.fillStyle = '#21150d'; t.fillRect(0, 0, 128, 128);
    for (let y = 0; y < 128; y += 32) for (let x = (y / 32) % 2 ? -32 : 0; x < 128; x += 64) {
      t.fillStyle = `hsl(25,${20 + rnd(-5, 5)}%,${12 + rnd(-3, 3)}%)`; t.fillRect(x + 2, y + 2, 60, 28);
    }
    return g.createPattern(c, 'repeat');
  })();

  function drawPickup(kind, x, y, t) {
    const b = Math.sin(t / 250 + x) * 4;
    g.save(); g.translate(x, y + b);
    g.fillStyle = 'rgba(255,220,120,0.25)'; g.beginPath(); g.arc(0, 0, 22 + Math.sin(t / 200) * 3, 0, 7); g.fill();
    if (kind === 'senf') {
      g.fillStyle = '#e8c21a'; g.strokeStyle = '#3a2a00'; g.lineWidth = 2.5;
      g.beginPath(); g.roundRect(-9, -12, 18, 26, 4); g.fill(); g.stroke();
      g.fillStyle = '#c02a1a'; g.fillRect(-9, -18, 18, 7); g.strokeRect(-9, -18, 18, 7);
      g.fillStyle = '#3a2a00'; g.font = 'bold 12px Kreon, serif'; g.textAlign = 'center'; g.textBaseline = 'middle'; g.fillText('S', 0, 2);
    } else {
      g.font = '28px "Segoe UI Emoji","Apple Color Emoji","Noto Color Emoji",sans-serif'; g.textAlign = 'center'; g.textBaseline = 'middle';
      g.fillText(kind === 'bier' ? '🍺' : '🥨', 0, 0);
    }
    g.restore();
  }
  function drawTrap(x, y, armed, own) {
    g.save(); g.translate(x, y); g.globalAlpha = armed ? 1 : 0.5;
    g.fillStyle = '#8a5a2c'; g.strokeStyle = '#2a1608'; g.lineWidth = 2;
    g.fillRect(-16, -10, 32, 20); g.strokeRect(-16, -10, 32, 20);
    g.strokeStyle = '#ccc'; g.lineWidth = 2.5; g.beginPath(); g.rect(-11, -7, 22, 14); g.stroke();
    g.beginPath(); g.moveTo(-11, 0); g.lineTo(11, 0); g.stroke();
    g.fillStyle = '#f2d34a'; g.beginPath(); g.moveTo(-4, -3); g.lineTo(4, -3); g.lineTo(0, 4); g.fill(); // Käse
    if (own) { g.strokeStyle = 'rgba(34,207,192,0.6)'; g.lineWidth = 2; g.beginPath(); g.arc(0, 0, 24, 0, 7); g.stroke(); }
    g.restore();
  }
  function drawMug(x, y, a) {
    g.save(); g.translate(x, y); g.rotate(a);
    g.fillStyle = '#9b6a3a'; g.strokeStyle = '#2a1608'; g.lineWidth = 2;
    g.fillRect(-9, -11, 18, 22); g.strokeRect(-9, -11, 18, 22);
    g.beginPath(); g.arc(11, 0, 6, -1.2, 1.2); g.stroke();
    g.fillStyle = '#fff6dc'; g.beginPath(); g.ellipse(0, -11, 11, 5, 0, 0, 7); g.fill();
    g.restore();
  }

  function drawPlayer(p, now, isMe) {
    const col = H[p.hero].color;
    let sc = 1, alpha = 1, rot = 0;
    if (p.falling) {
      const st = G.fallStart[p.id] ?? (G.fallStart[p.id] = now);
      const k = Math.min(1, (now - st) / 650);
      sc = 1 - k * 0.7; alpha = 1 - k * 0.5; rot = k * 7;
    } else delete G.fallStart[p.id];
    const aim = isMe && G.myAim != null ? G.myAim : p.aim;
    g.save(); g.translate(p.x, p.y);
    if (!p.falling) { g.fillStyle = 'rgba(0,0,0,0.38)'; g.beginPath(); g.ellipse(5, R * 0.8, R * 1.05, R * 0.45, 0, 0, 7); g.fill(); }
    if (p.cast) { // Ausholen: rote Vorwarnung
      g.save(); g.rotate(p.aim); g.fillStyle = 'rgba(255,60,40,0.22)'; g.fillRect(R, -26, 175, 52);
      g.strokeStyle = 'rgba(255,80,60,0.7)'; g.setLineDash([8, 6]); g.strokeRect(R, -26, 175, 52); g.restore();
    }
    if (p.dash) { g.save(); g.rotate(Math.atan2(p.vy, p.vx)); g.fillStyle = 'rgba(255,255,255,0.25)'; for (let i = 1; i <= 3; i++) { g.beginPath(); g.arc(-i * 14, 0, R - i * 3, 0, 7); g.fill(); } g.restore(); }
    g.globalAlpha = alpha;
    g.scale(sc, sc);
    g.save(); g.rotate(aim); g.fillStyle = isMe ? '#fff' : col; g.strokeStyle = '#000'; g.lineWidth = 2;
    g.beginPath(); g.moveTo(R + 15, 0); g.lineTo(R + 4, -8); g.lineTo(R + 4, 8); g.closePath(); g.fill(); g.stroke(); g.restore();
    if (p.power) { g.shadowColor = '#ffd000'; g.shadowBlur = 22; }
    if (p.blitz && Math.floor(now / 60) % 2) { g.shadowColor = '#fff27a'; g.shadowBlur = 16; }
    g.fillStyle = '#000'; g.beginPath(); g.arc(0, 0, R + 5, 0, 7); g.fill();
    g.shadowBlur = 0;
    g.fillStyle = col; g.beginPath(); g.arc(0, 0, R + 3, 0, 7); g.fill();
    if (isMe) { g.strokeStyle = '#fff'; g.lineWidth = 2.5; g.beginPath(); g.arc(0, 0, R + 6.5, 0, 7); g.stroke(); }
    g.rotate(rot);
    g.save(); g.beginPath(); g.arc(0, 0, R, 0, 7); g.clip();
    g.fillStyle = '#2a1a10'; g.fillRect(-R, -R, R * 2, R * 2);
    if (HEAD[p.hero].complete && HEAD[p.hero].naturalWidth) g.drawImage(HEAD[p.hero], -R, -R, R * 2, R * 2);
    if (p.hit) { g.fillStyle = 'rgba(255,255,255,0.55)'; g.fillRect(-R, -R, R * 2, R * 2); }
    if (p.stun) { g.fillStyle = 'rgba(120,120,255,0.3)'; g.fillRect(-R, -R, R * 2, R * 2); }
    g.restore();
    g.restore();
    if (p.stun && !p.falling) {
      for (let i = 0; i < 3; i++) {
        const a = now / 180 + i * 2.1;
        g.fillStyle = '#ffe14a'; g.font = '16px sans-serif'; g.textAlign = 'center';
        g.fillText('★', p.x + Math.cos(a) * 22, p.y - R - 4 + Math.sin(a) * 6);
      }
    }
    if (p.fast && !p.falling && Math.random() < 0.4) G.fx.push({ k: 'dot', x: p.x + rnd(-10, 10), y: p.y + R * 0.7, vx: -p.vx * 0.2, vy: -p.vy * 0.2, life: 0.35, max: 0.35, c: '#d8c08a', s: 4 });
    if (!p.falling) {
      const fs = 13 / cam.s;
      g.textAlign = 'center'; g.textBaseline = 'alphabetic';
      g.font = `700 ${fs}px Kreon, serif`;
      g.lineWidth = 3 / cam.s; g.strokeStyle = '#000';
      g.strokeText(p.name, p.x, p.y - R - 10 / cam.s); g.fillStyle = isMe ? '#fff' : '#f6ead2'; g.fillText(p.name, p.x, p.y - R - 10 / cam.s);
      const pg = Math.round(p.pegel);
      g.font = `700 ${(14 + Math.min(10, pg / 20)) / cam.s}px Kreon, serif`;
      const pc = pg < 50 ? '#ffffff' : pg < 100 ? '#ffd34a' : pg < 160 ? '#ff8a3a' : '#ff3a2a';
      g.strokeText(pg + ' %', p.x, p.y + R + 22 / cam.s); g.fillStyle = pc; g.fillText(pg + ' %', p.x, p.y + R + 22 / cam.s);
    }
  }

  function draw(v, now, dt) {
    g.setTransform(DPR, 0, 0, DPR, 0, 0);
    g.fillStyle = floorPat; g.fillRect(0, 0, W, Hh);
    let sx = 0, sy = 0;
    if (G.shake > 0) { sx = rnd(-1, 1) * G.shake * 14; sy = rnd(-1, 1) * G.shake * 14; G.shake = Math.max(0, G.shake - dt * 2.2); }
    g.setTransform(DPR * cam.s, 0, 0, DPR * cam.s, DPR * (cam.x + sx), DPR * (cam.y + sy));
    const A = Sim.ARENA;
    g.fillStyle = 'rgba(0,0,0,0.5)'; g.beginPath(); g.ellipse(14, 22, A + 34, A + 30, 0, 0, 7); g.fill();
    g.drawImage(tableTex, -A - 30, -A - 30);
    if (v.radius < A - 1) { // weggebrochener Rand
      g.fillStyle = 'rgba(12,6,2,0.82)';
      g.beginPath(); g.arc(0, 0, A + 1, 0, 7); g.arc(0, 0, v.radius, 0, 7, true); g.fill();
      g.strokeStyle = `rgba(255,${90 + Math.sin(now / 150) * 60},40,0.85)`; g.lineWidth = 4; g.setLineDash([14, 10]);
      g.beginPath(); g.arc(0, 0, v.radius, 0, 7); g.stroke(); g.setLineDash([]);
      if (v.phase === 'fight' && Math.random() < 0.3) { const a = rnd(0, 7); G.fx.push({ k: 'chip', x: Math.cos(a) * v.radius, y: Math.sin(a) * v.radius, vx: Math.cos(a) * 30, vy: Math.sin(a) * 30 + 20, life: 0.8, max: 0.8, c: '#6b4022', s: rnd(3, 7), r: rnd(0, 6) }); }
    }
    for (const pd of v.puddles) {
      const a = Math.min(1, pd[3] / 10);
      g.fillStyle = `rgba(235,170,30,${0.45 * a})`; g.beginPath(); g.ellipse(pd[1], pd[2], 62, 50, 0, 0, 7); g.fill();
      g.fillStyle = `rgba(255,250,220,${0.35 * a})`; g.beginPath(); g.ellipse(pd[1] - 14, pd[2] - 10, 16, 8, 0.3, 0, 7); g.fill();
    }
    for (const tr of v.traps) drawTrap(tr[1], tr[2], tr[3], tr[4] === G.myId);
    for (const pk of v.pickups) drawPickup(pk[1], pk[2], pk[3], now);
    const ps = v.order.map((id) => v.players[id]).filter((p) => p && p.alive).sort((a, b) => (b.falling - a.falling) || a.y - b.y);
    for (const p of ps) drawPlayer(p, now, p.id === G.myId);
    for (const pr of v.proj) drawMug(pr[1], pr[2], now / 70);
    drawFx(dt);
    g.setTransform(DPR, 0, 0, DPR, 0, 0);
  }

  // ---------------- Effekte ----------------
  const WORDS = ['Rumms!', 'Zack!', 'Watsch!', 'Bumm!', 'Klatsch!', 'Peng!', 'Autsch!', 'Wumms!'];
  function burst(x, y, c, n, sp) { for (let i = 0; i < n; i++) { const a = rnd(0, 7), s = rnd(sp * 0.3, sp); G.fx.push({ k: 'dot', x, y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, life: rnd(0.25, 0.55), max: 0.55, c, s: rnd(3, 7) }); } }
  function text(x, y, t, c, size = 26, life = 0.9) { G.fx.push({ k: 'txt', x, y, vx: rnd(-20, 20), vy: -70, life, max: life, c, s: size, t }); }
  function drawFx(dt) {
    const out = [];
    for (const f of G.fx) {
      f.life -= dt;
      if (f.life <= 0) continue;
      out.push(f);
      f.x += (f.vx || 0) * dt; f.y += (f.vy || 0) * dt;
      if (f.k === 'dot' || f.k === 'chip') { f.vx *= 1 - dt * 3; f.vy *= 1 - dt * 3; }
      const a = Math.max(0, f.life / f.max);
      g.globalAlpha = a;
      if (f.k === 'dot') { g.fillStyle = f.c; g.beginPath(); g.arc(f.x, f.y, f.s * a + 1, 0, 7); g.fill(); }
      else if (f.k === 'chip') { g.fillStyle = f.c; g.save(); g.translate(f.x, f.y); g.rotate(f.r += dt * 6); g.fillRect(-f.s / 2, -f.s / 4, f.s, f.s / 2); g.restore(); }
      else if (f.k === 'txt') {
        const sz = f.s / cam.s * (1 + (1 - a) * 0.2);
        g.font = `700 ${sz}px "Grenze Gotisch", serif`; g.textAlign = 'center'; g.textBaseline = 'middle';
        g.lineWidth = 5 / cam.s; g.strokeStyle = '#000'; g.strokeText(f.t, f.x, f.y); g.fillStyle = f.c; g.fillText(f.t, f.x, f.y);
      } else if (f.k === 'ring') {
        g.strokeStyle = f.c; g.lineWidth = 5 * a + 1; g.beginPath(); g.arc(f.x, f.y, f.r0 + (1 - a) * f.grow, 0, 7); g.stroke();
      } else if (f.k === 'arc') {
        g.strokeStyle = f.c; g.lineWidth = 9 * a + 2; g.lineCap = 'round';
        g.beginPath(); g.arc(f.x, f.y, Sim.SHOVE.range * (0.7 + (1 - a) * 0.4), f.a - Sim.SHOVE.arc, f.a + Sim.SHOVE.arc); g.stroke();
      } else if (f.k === 'cone') {
        g.fillStyle = f.c; g.beginPath(); g.moveTo(f.x, f.y); g.arc(f.x, f.y, 220 * (1.1 - a * 0.4), f.a - 0.5, f.a + 0.5); g.closePath(); g.fill();
      } else if (f.k === 'beam') {
        g.save(); g.translate(f.x, f.y); g.rotate(f.a); g.fillStyle = f.c; g.fillRect(R, -22 * a, 190, 44 * a); g.restore();
      }
    }
    g.globalAlpha = 1;
    G.fx = out.length > 400 ? out.slice(-400) : out;
  }
  const nameOf = (id, v) => { const p = (v || G.view || {}).players && (v || G.view).players[id]; return p ? esc(p.name) : '?'; };
  function onEvent(e, v) {
    v = v || G.view || (G.sim ? Sim.unpack(Sim.snapshot(G.sim)) : null);
    if (!v) return;
    const p = v.players[e.id];
    const mine = e.id === G.myId || e.by === G.myId;
    switch (e.k) {
      case 'hit': {
        const c = (e.by && v.players[e.by]) ? H[v.players[e.by].hero].color : '#fff';
        burst(e.x, e.y, c, 10 + Math.min(16, e.p / 50), 260);
        burst(e.x, e.y, '#fff', 5, 160);
        if (e.p > 260 || Math.random() < 0.5) text(e.x + rnd(-10, 10), e.y - 30, pick(WORDS), e.p > 550 ? '#ff5a3a' : '#ffe14a', 22 + Math.min(20, e.p / 40));
        Snd.play('hit', e.p);
        if (mine) G.shake = Math.min(1, G.shake + 0.2 + e.p / 2500); else if (e.p > 600) G.shake = Math.min(1, G.shake + 0.1);
        break;
      }
      case 'shove': if (p) { G.fx.push({ k: 'arc', x: p.x, y: p.y, a: p.aim, life: 0.16, max: 0.16, c: e.hit ? '#fff' : 'rgba(255,255,255,0.6)' }); if (!e.hit) Snd.play('whoosh'); } break;
      case 'dash': if (p) { burst(p.x, p.y + R * 0.6, '#cbb38a', 8, 120); Snd.play('dash'); } break;
      case 'cast': Snd.play('cast'); break;
      case 'stoss': G.fx.push({ k: 'beam', x: e.x, y: e.y, a: e.a, life: 0.25, max: 0.25, c: 'rgba(255,230,180,0.75)' }); Snd.play('stoss'); break;
      case 'throw': Snd.play('throw'); break;
      case 'splash': burst(e.x, e.y, '#f0b42a', 16, 220); burst(e.x, e.y, '#fff8e0', 8, 160); Snd.play('splash'); break;
      case 'blitz': burst(e.x, e.y, '#fff27a', 18, 300); G.fx.push({ k: 'ring', x: e.x, y: e.y, r0: 10, grow: 60, life: 0.3, max: 0.3, c: '#fff27a' }); Snd.play('blitz'); break;
      case 'trap': Snd.play('trap'); break;
      case 'trapped': burst(e.x, e.y, '#ccc', 14, 200); text(e.x, e.y - 30, 'Schnapp!', '#7ef0e4', 26); Snd.play('trapped'); break;
      case 'blast':
        G.fx.push({ k: 'cone', x: e.x, y: e.y, a: e.a, life: 0.22, max: 0.22, c: 'rgba(255,170,60,0.55)' });
        for (let i = 0; i < 26; i++) { const a = e.a + rnd(-0.5, 0.5), s = rnd(250, 700); G.fx.push({ k: 'dot', x: e.x, y: e.y, vx: Math.cos(a) * s, vy: Math.sin(a) * s, life: 0.35, max: 0.35, c: pick(['#ffcf4a', '#ff8a2a', '#555']), s: rnd(3, 6) }); }
        Snd.play('blast'); G.shake = Math.min(1, G.shake + (mine ? 0.45 : 0.2));
        break;
      case 'pickup': text(e.x, e.y - 20, { bier: 'Prost!', brezel: 'Brezel-Power!', senf: 'Senf drauf!' }[e.what], '#ffe9a8', 22); burst(e.x, e.y, '#ffe9a8', 10, 140); Snd.play('pickup'); break;
      case 'fall': text(e.x, e.y - 20, 'Huiii!', '#fff', 24); Snd.play('fall'); break;
      case 'out': {
        const who = nameOf(e.id, v);
        const lines = e.by ? [`<b>${nameOf(e.by, v)}</b> hat <b>${who}</b> vom Tisch gefegt`, `<b>${who}</b> liegt unterm Tisch – danke, <b>${nameOf(e.by, v)}</b>`, `<b>${nameOf(e.by, v)}</b> schickt <b>${who}</b> in die Bierlache`]
          : [`<b>${who}</b> ist ganz allein vom Tisch gefallen`, `<b>${who}</b> hat den Halt verloren`];
        feed(pick(lines));
        Snd.play('out');
        if (e.id === G.myId) G.shake = 0.8;
        break;
      }
      case 'round': banner(`Runde ${e.n}`, '', true); break;
      case 'go': banner('Los!', '', true); Snd.play('go'); setTimeout(() => { if (G.lastBanner === 'Los!') banner(''); }, 700); break;
      case 'roundEnd': banner(e.winner ? `${nameOf(e.winner, v)} gewinnt!` : 'Unentschieden!', e.winner ? 'Einer steht noch.' : 'Alle unterm Tisch.', true); Snd.play('cheer'); break;
      case 'matchEnd': Snd.play('win'); break;
      default: break;
    }
  }
  function banner(t, sub, pop) {
    const b = $('#banner');
    G.lastBanner = t;
    b.innerHTML = t ? `${t}${sub ? `<small>${sub}</small>` : ''}` : '';
    if (pop) { b.classList.remove('pop'); void b.offsetWidth; b.classList.add('pop'); }
  }
  function feed(html) {
    const f = $('#feed');
    if (G.screen === 'lobby') { status('#lobbyStatus', html.replace(/<[^>]+>/g, '')); return; }
    const d = el('div', '', html); f.prepend(d);
    while (f.children.length > 5) f.lastChild.remove();
    setTimeout(() => d.remove(), 5200);
  }
  function feedClear() { $('#feed').innerHTML = ''; banner(''); }

  // ---------------- Anzeige ----------------
  let hudT = 0;
  const htmlCache = {};
  function setHtml(sel, h) { if (htmlCache[sel] !== h) { htmlCache[sel] = h; $(sel).innerHTML = h; } }
  function hud(v, now) {
    if (v.phase === 'countdown') {
      const n = Math.ceil(v.timer);
      if (n !== G.lastCount && n > 0) { G.lastCount = n; banner(String(n), `Runde ${v.round} · ${v.toWin} Siege gewinnen`, true); Snd.play('beep'); }
    } else G.lastCount = null;
    if (now - hudT < 100) return;
    hudT = now;
    const ids = [...v.order].sort((a, b) => v.players[b].score - v.players[a].score || v.players[b].kos - v.players[a].kos);
    setHtml('#score', ids.map((id) => {
      const p = v.players[id];
      const pips = '●'.repeat(p.score) + '○'.repeat(Math.max(0, v.toWin - p.score));
      return `<div class="sc${p.alive ? '' : ' dead'}${id === G.myId ? ' me' : ''}" style="--c:${H[p.hero].color}"><img src="${src('head_' + p.hero)}" alt=""><span class="nm">${esc(p.name)}</span><span class="pips">${pips}</span><span class="pg">${p.alive ? Math.round(p.pegel) + '%' : '✝'}</span></div>`;
    }).join(''));
    const alive = v.order.filter((id) => v.players[id].alive).length;
    $('#top').textContent = `Runde ${v.round} · noch ${alive} auf dem Tisch` + (G.mode === 'client' && now - G.lastHeard > 1500 ? ' · Verbindung hakt …' : '');
    const me = v.players[G.myId];
    $('#spect').textContent = !me ? 'Du schaust zu – beim nächsten Spiel bist du dabei.' : !me.alive && v.phase === 'fight' ? 'Du bist unterm Tisch. Feuer die anderen an!' : '';
    if (!me) { setHtml('#abil', ''); } else {
      const sp = H[me.hero].special;
      const box = (cls, name, keyTxt, cd, max) => `<div class="ab ${cls}${cd <= 0 ? ' ready' : ''}"><b>${name}</b><small>${keyTxt}</small><div class="cd" style="height:${Math.min(100, (cd / max) * 100)}%"></div></div>`;
      setHtml('#abil', box('', 'Schubser', 'Linksklick / Leertaste', me.cdShove, Sim.SHOVE.cd)
        + box('', 'Rempler', 'Rechtsklick / Shift', me.cdDash, Sim.DASH.cd)
        + box('sp', sp.name, 'E / Q', me.cdSpecial, sp.cd)
        + `<div class="pegel"><b style="color:${me.pegel < 50 ? '#fff' : me.pegel < 100 ? '#ffd34a' : me.pegel < 160 ? '#ff8a3a' : '#ff3a2a'}">${Math.round(me.pegel)}%</b><small>Pegel</small></div>`);
    }
    if (v.phase === 'matchEnd' && !G.resultShown) showResult(v);
    if (v.phase !== 'matchEnd' && G.resultShown) { G.resultShown = false; $('#result').classList.remove('on'); }
  }
  function showResult(v) {
    G.resultShown = true;
    const ids = [...v.order].sort((a, b) => v.players[b].score - v.players[a].score || v.players[b].kos - v.players[a].kos);
    const w = v.players[v.winner];
    const host = G.mode === 'host';
    const box = $('#result');
    box.innerHTML = `<div class="panel"><h2>${w ? esc(w.name) + ' ist Wirtshauskönig!' : 'Aus!'}</h2>
      <p class="sub">${w ? `Mit ${H[w.hero].name} (${H[w.hero].title}) ${v.toWin} Runden gewonnen.` : ''}</p>
      <div class="rank">${ids.map((id, i) => { const p = v.players[id]; return `<div class="rk${i === 0 ? ' first' : ''}" style="--c:${H[p.hero].color}"><span class="pl0">${i + 1}</span><img src="${src('head_' + p.hero)}" alt=""><div class="n">${esc(p.name)}${id === G.myId ? ' (du)' : ''}<small>${p.score} Rundensiege · ${p.kos} vom Tisch geschubst</small></div></div>`; }).join('')}</div>
      <div class="actions">${host ? '<button class="big" id="btnAgain">Revanche!</button><button id="btnLobby">Zur Lobby</button>' : '<p class="sub">Der Gastgeber entscheidet, wie es weitergeht …</p>'}<button id="btnOut">Raum verlassen</button></div></div>`;
    box.classList.add('on');
    if (host) { $('#btnAgain').onclick = startMatch; $('#btnLobby').onclick = backToLobby; }
    $('#btnOut').onclick = leave;
  }
  function leave() { resetNet(); show('menu'); status('#status', ''); buildMenu(); }

  // ---------------- Hauptschleife ----------------
  let lastFrame = performance.now();
  function frame(now) {
    requestAnimationFrame(frame);
    const dt = Math.min(0.05, (now - lastFrame) / 1000); lastFrame = now;
    if (G.screen !== 'game') return;
    pollInput();
    if (G.mode === 'client' && G.conn && G.conn.open && now - G.lastSend > 33) {
      G.lastSend = now; G.inp.q++;
      try { G.conn.send({ t: 'i', ...G.inp }); } catch (e) { /* egal */ }
    }
    const v = G.mode === 'host' ? (G.sim ? Sim.unpack(Sim.snapshot(G.sim)) : null) : clientView(now);
    if (!v) return;
    G.view = v;
    draw(v, now, dt);
    hud(v, now);
  }
  requestAnimationFrame(frame);

  // ---------------- Knöpfe ----------------
  $('#btnHost').onclick = () => startHost(false);
  $('#btnSolo').onclick = () => startHost(true);
  $('#btnJoin').onclick = startJoin;
  $('#code').addEventListener('input', (e) => { e.target.value = e.target.value.toUpperCase().replace(/[^A-Z]/g, '').slice(0, 4); });
  $('#btnBot').onclick = () => { addBot(); Snd.play('click'); };
  $('#toWin').onchange = (e) => { G.lobby.toWin = +e.target.value; hostLobbyChanged(); };
  $('#btnStart').onclick = () => { Snd.init(); startMatch(); };
  $('#btnLeave').onclick = leave;
  $('#btnResume').onclick = togglePause;
  $('#btnQuit').onclick = leave;
  $('#vol').oninput = (e) => Snd.setVol(+e.target.value);
  $('#lobbyCode').onclick = () => { if (G.code && navigator.clipboard) navigator.clipboard.writeText(G.code).then(() => status('#lobbyStatus', 'Code kopiert!'), () => {}); };
  $('#lobbyCode').title = 'Klicken zum Kopieren';
  buildMenu();
  show('menu');
})();
