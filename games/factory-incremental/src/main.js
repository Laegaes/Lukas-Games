import * as THREE from 'three';
import { EffectComposer } from 'three/addons/postprocessing/EffectComposer.js';
import { RenderPass } from 'three/addons/postprocessing/RenderPass.js';
import { UnrealBloomPass } from 'three/addons/postprocessing/UnrealBloomPass.js';
import { OutputPass } from 'three/addons/postprocessing/OutputPass.js';
import { RoomEnvironment } from 'three/addons/environments/RoomEnvironment.js';

/* =====================================================================
   SPIEL-LOGIK (unabhängig von der Grafik)
   ===================================================================== */
const SUF = ['', 'K', 'M', 'B', 'T', 'Qa', 'Qi', 'Sx', 'Sp', 'Oc', 'No', 'Dc'];
function fmt(n) {
  if (!isFinite(n)) return '∞';
  if (n < 1000) return n < 10 && n % 1 ? n.toFixed(2) : n < 100 && n % 1 ? n.toFixed(1) : Math.floor(n).toString();
  const e = Math.min(Math.floor(Math.log10(n) / 3), SUF.length - 1);
  return (n / Math.pow(1000, e)).toFixed(2) + SUF[e];
}
function fmtTime(s) { s = Math.floor(s); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); return h ? h + 'h ' + m + 'm' : m ? m + 'm ' + (s % 60) + 's' : s + 's'; }

const BUILDINGS = [
  { id: 'bohrer', name: 'Handbohrer', type: 'ore', tier: 0, base: 15, rate: 0.5, desc: 'Fördert Erz' },
  { id: 'mine', name: 'Kleine Mine', type: 'ore', tier: 1, base: 150, rate: 4, desc: 'Fördert Erz' },
  { id: 'bagger', name: 'Bagger', type: 'ore', tier: 2, base: 2000, rate: 30, desc: 'Fördert Erz' },
  { id: 'insel', name: 'Bohrinsel', type: 'ore', tier: 3, base: 30000, rate: 250, desc: 'Fördert Erz' },
  { id: 'quant', name: 'Quantenbohrer', type: 'ore', tier: 4, base: 600000, rate: 2500, desc: 'Fördert Erz' },
  { id: 'ofen', name: 'Schmelzofen', type: 'smelt', tier: 0, base: 100, rate: 2, desc: 'Schmilzt Erz zu Barren' },
  { id: 'hoch', name: 'Hochofen', type: 'smelt', tier: 1, base: 1500, rate: 20, desc: 'Schmilzt Erz zu Barren' },
  { id: 'konv', name: 'Konverter', type: 'smelt', tier: 2, base: 25000, rate: 200, desc: 'Schmilzt Erz zu Barren' },
  { id: 'fusion', name: 'Fusionsschmelze', type: 'smelt', tier: 3, base: 450000, rate: 2000, desc: 'Schmilzt Erz zu Barren' }
];
const GROWTH = 1.15;
const UPGRADES = [
  { id: 'u_click1', name: 'Stahlspitzhacke', desc: 'Klick-Kraft x2', cost: 100, eff: ['click', 0, 2] },
  { id: 'u_auto', name: 'Automatischer Verkauf', desc: 'Verkauft Barren & Resterz automatisch', cost: 250, eff: ['auto', 0, 1] },
  { id: 'u_b1', name: 'Diamantbohrer', desc: 'Handbohrer x2', cost: 400, eff: ['mult', 'bohrer', 2], req: ['bohrer', 5] },
  { id: 'u_o1', name: 'Isolierte Öfen', desc: 'Schmelzöfen x2', cost: 800, eff: ['mult', 'ofen', 2], req: ['ofen', 5] },
  { id: 'u_price1', name: 'Gute Verträge', desc: 'Barren-Wert x1.5', cost: 1500, eff: ['price', 0, 1.5] },
  { id: 'u_m1', name: 'Stützbalken', desc: 'Kleine Mine x2', cost: 4000, eff: ['mult', 'mine', 2], req: ['mine', 5] },
  { id: 'u_click2', name: 'Presslufthammer', desc: 'Klick-Kraft x5', cost: 6000, eff: ['click', 0, 5] },
  { id: 'u_h1', name: 'Kohlenstoff-Injektion', desc: 'Hochofen x2', cost: 15000, eff: ['mult', 'hoch', 2], req: ['hoch', 5] },
  { id: 'u_bag', name: 'Raupenketten', desc: 'Bagger x2', cost: 40000, eff: ['mult', 'bagger', 2], req: ['bagger', 5] },
  { id: 'u_price2', name: 'Exportlizenz', desc: 'Barren-Wert x2', cost: 80000, eff: ['price', 0, 2] },
  { id: 'u_k1', name: 'Plasma-Brenner', desc: 'Konverter x2', cost: 300000, eff: ['mult', 'konv', 2], req: ['konv', 5] },
  { id: 'u_ins', name: 'Offshore-Fundament', desc: 'Bohrinsel x2', cost: 500000, eff: ['mult', 'insel', 2], req: ['insel', 5] },
  { id: 'u_all1', name: 'Fließband-Optimierung', desc: 'Alle Gebäude x1.5', cost: 2e6, eff: ['all', 0, 1.5] },
  { id: 'u_price3', name: 'Weltmarkt-Monopol', desc: 'Barren-Wert x3', cost: 5e6, eff: ['price', 0, 3] },
  { id: 'u_q', name: 'Dunkle Materie', desc: 'Quantenbohrer x2', cost: 8e6, eff: ['mult', 'quant', 2], req: ['quant', 5] },
  { id: 'u_f', name: 'Sonnenkern-Kopplung', desc: 'Fusionsschmelze x2', cost: 1e7, eff: ['mult', 'fusion', 2], req: ['fusion', 5] },
  { id: 'u_all2', name: 'KI-Fabrikleitung', desc: 'Alle Gebäude x2', cost: 1e8, eff: ['all', 0, 2] },
  { id: 'u_all3', name: 'Dyson-Netzwerk', desc: 'Alle Gebäude x3', cost: 5e9, eff: ['all', 0, 3] }
];

function fresh() { return { ore: 0, bar: 0, money: 0, total: 0, runTotal: 0, counts: {}, ups: {}, patents: 0, playtime: 0, last: Date.now(), v: 1 }; }
let S = fresh();
const KEY = 'fabrik-imperium-v1';
let buyAmt = 1;
let smeltFlow = 0; // geglätteter Barren-Durchsatz pro Sekunde

const patMult = () => 1 + 0.1 * S.patents;
function upMult(id) { let m = 1; for (const u of UPGRADES) if (S.ups[u.id]) { const [t, z, f] = u.eff; if (t === 'mult' && z === id) m *= f; if (t === 'all') m *= f; } return m; }
function clickPower() { let c = 1 + rate('ore') * 0.05; for (const u of UPGRADES) if (S.ups[u.id] && u.eff[0] === 'click') c *= u.eff[2]; return c * patMult(); }
function barPrice() { let p = 4; for (const u of UPGRADES) if (S.ups[u.id] && u.eff[0] === 'price') p *= u.eff[2]; return p * patMult(); }
const hasAuto = () => !!S.ups.u_auto;
function rate(type) { let r = 0; for (const b of BUILDINGS) if (b.type === type) r += (S.counts[b.id] || 0) * b.rate * upMult(b.id); return type === 'ore' ? r * patMult() : r; }
function cost(b, n) { const c = S.counts[b.id] || 0; return b.base * Math.pow(GROWTH, c) * (Math.pow(GROWTH, n) - 1) / (GROWTH - 1); }
function maxAffordable(b) { const c = S.counts[b.id] || 0; const x = S.money * (GROWTH - 1) / (b.base * Math.pow(GROWTH, c)) + 1; return Math.max(0, Math.floor(Math.log(x) / Math.log(GROWTH))); }
const patentsAvailable = () => Math.max(0, Math.floor(Math.sqrt(S.runTotal / 1e6)) - S.patents);

function earn(x) { S.money += x; S.total += x; S.runTotal += x; }
function sellOre() { if (S.ore >= 1) { const n = Math.floor(S.ore); S.ore -= n; earn(n); } }
function sellBar() { if (S.bar > 0) { earn(S.bar * barPrice()); S.bar = 0; } }
function sellAll() { const before = S.money; sellBar(); sellOre(); if (S.money > before) { sfx('sell'); showPop('+' + fmt(S.money - before) + ' $', '#6fdc8c'); } }
function buy(b) {
  const n = buyAmt === 'max' ? maxAffordable(b) : buyAmt;
  if (n < 1) return; const c = cost(b, n); if (S.money < c) return;
  S.money -= c; S.counts[b.id] = (S.counts[b.id] || 0) + n; sfx('buy'); syncMachines();
}
function buyUp(u) { if (S.ups[u.id] || S.money < u.cost) return; S.money -= u.cost; S.ups[u.id] = 1; sfx('buy'); toast('Upgrade: ' + u.name); upKey = ''; }
function doPrestige() {
  const g = patentsAvailable(); if (g < 1) return;
  if (!confirm('Neustart? Du verlierst Erz, Geld, Gebäude und Upgrades, erhältst aber ' + g + ' Patent(e) (+' + g * 10 + '% auf alles).')) return;
  const p = S.patents + g, t = S.total, pt = S.playtime;
  S = fresh(); S.patents = p; S.total = t; S.playtime = pt; save(); syncMachines(); upKey = ''; toast('Neustart! Patente: ' + p);
}
function tick(dt) {
  S.playtime += dt;
  S.ore += rate('ore') * dt;
  const sm = Math.min(S.ore, rate('smelt') * dt);
  S.ore -= sm; S.bar += sm;
  if (dt > 0 && dt < 5) smeltFlow += (sm / dt - smeltFlow) * Math.min(1, dt * 2);
  if (hasAuto()) { sellBar(); sellOre(); }
}
function save() { try { S.last = Date.now(); localStorage.setItem(KEY, JSON.stringify(S)); } catch (e) { } }
let offlineMsg = '';
function load() {
  try {
    const raw = localStorage.getItem(KEY); if (!raw) return;
    S = Object.assign(fresh(), JSON.parse(raw));
    const off = Math.min((Date.now() - S.last) / 1000, 8 * 3600);
    if (off > 30) { const before = S.money + S.ore + S.bar; tick(off); S.playtime -= off; offlineMsg = 'Offline ' + fmtTime(off) + ': +' + fmt(S.money + S.ore + S.bar - before) + ' Ressourcen'; }
  } catch (e) { S = fresh(); }
}

/* =====================================================================
   DOM / HUD / MENÜ
   ===================================================================== */
const $ = id => document.getElementById(id);
let toastT; function toast(t) { const el = $('toast'); el.textContent = t; el.classList.add('on'); clearTimeout(toastT); toastT = setTimeout(() => el.classList.remove('on'), 2400); }
function showPop(text, color) {
  const f = document.createElement('div'); f.className = 'pop'; f.textContent = text; f.style.color = color || '#ffb43a';
  f.style.left = (50 + (Math.random() - .5) * 8) + '%'; f.style.top = '46%'; $('hud').appendChild(f); setTimeout(() => f.remove(), 900);
}
const els = {};
function buildMenu() {
  const buy$ = $('buy');
  for (const a of [1, 10, 100, 'max']) {
    const b = document.createElement('button'); b.textContent = a === 'max' ? 'Max' : 'x' + a;
    b.onclick = () => { buyAmt = a;[...buy$.children].forEach(c => c.classList.toggle('on', c === b)); };
    if (a === 1) b.classList.add('on'); buy$.appendChild(b);
  }
  for (const b of BUILDINGS) {
    const el = document.createElement('button'); el.className = 'item';
    el.innerHTML = '<span class="n"></span><span class="c"></span><span class="d"></span><span class="k"></span>';
    el.onclick = () => buy(b); $('buildings').appendChild(el);
    els[b.id] = { el, n: el.children[0], c: el.children[1], d: el.children[2], k: el.children[3] };
  }
}
let upKey = '';
function renderUps() {
  const vis = UPGRADES.filter(u => !S.ups[u.id] && !(u.req && (S.counts[u.req[0]] || 0) < u.req[1]) && !(u.cost > S.money * 20 && u.cost > S.total));
  const key = vis.map(u => u.id).join(); if (key === upKey) return; upKey = key;
  const host = $('ups'); host.innerHTML = '';
  for (const u of vis) {
    const el = document.createElement('button'); el.className = 'item up'; el.dataset.id = u.id;
    el.innerHTML = '<span class="n">' + u.name + '</span><span class="c">' + fmt(u.cost) + ' $</span><span class="d">' + u.desc + '</span><span></span>';
    el.onclick = () => buyUp(u); host.appendChild(el);
  }
  $('upsEmpty').style.display = vis.length ? 'none' : 'block';
}
function updateHud() {
  const orr = rate('ore'), sr = rate('smelt');
  $('rOre').textContent = fmt(S.ore); $('rOreS').textContent = '+' + fmt(orr) + '/s';
  $('rBar').textContent = fmt(S.bar); $('rBarS').textContent = fmt(smeltFlow) + '/s';
  $('rMoney').textContent = fmt(S.money) + ' $';
  $('rMoneyS').textContent = 'Wert/Barren ' + fmt(barPrice()) + ' $';
  $('rPat').textContent = S.patents ? '★ ' + S.patents + ' Patente  x' + patMult().toFixed(1) : '';
  if (!menuOpen) return;
  $('sOre').textContent = fmt(orr) + '/s'; $('sSmelt').textContent = fmt(sr) + '/s';
  $('sTotal').textContent = fmt(S.total) + ' $'; $('sTime').textContent = fmtTime(S.playtime);
  $('clickInfo').textContent = '+' + fmt(clickPower()) + ' Erz pro Schlag';
  const g = patentsAvailable();
  $('pInfo').textContent = g > 0 ? 'Jetzt Neustart: +' + g + ' Patent(e) = +' + g * 10 + '% auf alles.' : 'Nächstes Patent ab ' + fmt(Math.pow(S.patents + 1, 2) * 1e6) + ' $ Gesamteinnahmen (dieser Lauf: ' + fmt(S.runTotal) + ' $).';
  $('prestige').disabled = g < 1;
  for (const b of BUILDINGS) {
    const e = els[b.id], cnt = S.counts[b.id] || 0;
    const n = buyAmt === 'max' ? Math.max(1, maxAffordable(b)) : buyAmt;
    const c = cost(b, n), mult = upMult(b.id) * (b.type === 'ore' ? patMult() : 1);
    e.n.textContent = b.name + '  ×' + cnt;
    e.c.textContent = fmt(c) + ' $' + (n > 1 ? ' (×' + n + ')' : '');
    e.d.textContent = b.desc + ' · ' + fmt(b.rate * mult) + '/s je';
    e.k.textContent = cnt ? 'gesamt ' + fmt(cnt * b.rate * mult) + '/s' : '';
    e.el.disabled = S.money < c;
  }
  for (const el of $('ups').children) { const u = UPGRADES.find(x => x.id === el.dataset.id); el.disabled = S.money < u.cost; }
}

/* =====================================================================
   AUDIO (winzige Synth-Effekte, kein Asset nötig)
   ===================================================================== */
let AC = null;
function sfx(kind) {
  try {
    AC = AC || new (window.AudioContext || window.webkitAudioContext)();
    const t = AC.currentTime, g = AC.createGain(); g.connect(AC.destination);
    if (kind === 'mine') {
      const len = AC.sampleRate * 0.12, buf = AC.createBuffer(1, len, AC.sampleRate), d = buf.getChannelData(0);
      for (let i = 0; i < len; i++) d[i] = (Math.random() * 2 - 1) * Math.pow(1 - i / len, 3);
      const n = AC.createBufferSource(); n.buffer = buf; const f = AC.createBiquadFilter(); f.type = 'bandpass'; f.frequency.value = 1400 + Math.random() * 800; f.Q.value = 1.2;
      g.gain.value = 0.5; n.connect(f); f.connect(g); n.start(t);
      const o = AC.createOscillator(); o.frequency.setValueAtTime(140, t); o.frequency.exponentialRampToValueAtTime(50, t + 0.12);
      const g2 = AC.createGain(); g2.gain.setValueAtTime(0.5, t); g2.gain.exponentialRampToValueAtTime(0.001, t + 0.14); o.connect(g2); g2.connect(AC.destination); o.start(t); o.stop(t + 0.15);
    } else {
      const notes = kind === 'sell' ? [660, 880, 1100] : [330, 495, 660];
      notes.forEach((fq, i) => {
        const o = AC.createOscillator(), gg = AC.createGain(); o.type = 'triangle'; o.frequency.value = fq;
        gg.gain.setValueAtTime(0.0001, t + i * 0.06); gg.gain.exponentialRampToValueAtTime(0.18, t + i * 0.06 + 0.01); gg.gain.exponentialRampToValueAtTime(0.0001, t + i * 0.06 + 0.2);
        o.connect(gg); gg.connect(AC.destination); o.start(t + i * 0.06); o.stop(t + i * 0.06 + 0.22);
      });
    }
  } catch (e) { }
}

/* =====================================================================
   3D-SZENE
   ===================================================================== */
const canvas = $('c');
const renderer = new THREE.WebGLRenderer({ canvas, antialias: false, powerPreference: 'high-performance' });
renderer.setPixelRatio(Math.min(window.devicePixelRatio, 1.5));
renderer.setSize(innerWidth, innerHeight);
renderer.shadowMap.enabled = true; renderer.shadowMap.type = THREE.PCFShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping; renderer.toneMappingExposure = 1.05;

const scene = new THREE.Scene();
scene.background = new THREE.Color(0x0a0c12);
scene.fog = new THREE.FogExp2(0x0b0e16, 0.016);
const pmrem = new THREE.PMREMGenerator(renderer);
scene.environment = pmrem.fromScene(new RoomEnvironment(), 0.04).texture;
scene.environmentIntensity = 0.35;

const camera = new THREE.PerspectiveCamera(72, innerWidth / innerHeight, 0.05, 120);
camera.rotation.order = 'YXZ'; scene.add(camera);

const rt = new THREE.WebGLRenderTarget(innerWidth, innerHeight, { type: THREE.HalfFloatType, samples: 4 });
const composer = new EffectComposer(renderer, rt);
composer.addPass(new RenderPass(scene, camera));
const bloom = new UnrealBloomPass(new THREE.Vector2(innerWidth, innerHeight), 0.4, 0.5, 1.0);
composer.addPass(bloom);
composer.addPass(new OutputPass());

addEventListener('resize', () => {
  camera.aspect = innerWidth / innerHeight; camera.updateProjectionMatrix();
  renderer.setSize(innerWidth, innerHeight); composer.setSize(innerWidth, innerHeight);
});

/* ---------- Prozedurale Texturen ---------- */
function canvasTex(w, h, draw, repeat, srgb = true) {
  const c = document.createElement('canvas'); c.width = w; c.height = h; draw(c.getContext('2d'), w, h);
  const t = new THREE.CanvasTexture(c); t.wrapS = t.wrapT = THREE.RepeatWrapping; if (repeat) t.repeat.set(repeat[0], repeat[1]);
  if (srgb) t.colorSpace = THREE.SRGBColorSpace; t.anisotropy = 8; return t;
}
function noise(ctx, w, h, a) { const id = ctx.getImageData(0, 0, w, h), d = id.data; for (let i = 0; i < d.length; i += 4) { const n = (Math.random() - .5) * a; d[i] += n; d[i + 1] += n; d[i + 2] += n; } ctx.putImageData(id, 0, 0); }
const floorTex = canvasTex(512, 512, (x, w, h) => {
  x.fillStyle = '#2a2e38'; x.fillRect(0, 0, w, h);
  for (let i = 0; i < 2; i++) for (let j = 0; j < 2; j++) {
    const g = x.createLinearGradient(i * 256, j * 256, i * 256 + 256, j * 256 + 256); g.addColorStop(0, '#343946'); g.addColorStop(1, '#262a34');
    x.fillStyle = g; x.fillRect(i * 256 + 4, j * 256 + 4, 248, 248);
    x.fillStyle = '#4a505e'; for (const [dx, dy] of [[14, 14], [242, 14], [14, 242], [242, 242]]) { x.beginPath(); x.arc(i * 256 + dx, j * 256 + dy, 4, 0, 7); x.fill(); }
  }
  x.strokeStyle = '#14161c'; x.lineWidth = 4; x.strokeRect(0, 0, w, h); x.beginPath(); x.moveTo(256, 0); x.lineTo(256, h); x.moveTo(0, 256); x.lineTo(w, 256); x.stroke();
  noise(x, w, h, 22);
}, [16, 26]);
const wallTex = canvasTex(256, 256, (x, w, h) => {
  x.fillStyle = '#2b3140'; x.fillRect(0, 0, w, h);
  for (let i = 0; i < 4; i++) { x.fillStyle = i % 2 ? '#2f3646' : '#272d3b'; x.fillRect(i * 64, 0, 64, h); x.fillStyle = '#1a1e28'; x.fillRect(i * 64, 0, 3, h); }
  x.fillStyle = '#3d465a'; for (let j = 0; j < 8; j++) for (let i = 0; i < 4; i++) { x.beginPath(); x.arc(i * 64 + 8, j * 32 + 8, 2, 0, 7); x.fill(); }
  noise(x, w, h, 18);
}, [14, 4]);
const beltTex = canvasTex(64, 64, (x, w, h) => {
  x.fillStyle = '#15171c'; x.fillRect(0, 0, w, h); x.strokeStyle = '#3b414d'; x.lineWidth = 6;
  x.beginPath(); x.moveTo(6, h); x.lineTo(w / 2, h - 22); x.lineTo(w - 6, h); x.stroke();
  x.beginPath(); x.moveTo(6, h / 2); x.lineTo(w / 2, h / 2 - 22); x.lineTo(w - 6, h / 2); x.stroke();
}, [1, 50]);
const glowTex = canvasTex(64, 64, (x, w, h) => { const g = x.createRadialGradient(32, 32, 0, 32, 32, 32); g.addColorStop(0, 'rgba(255,255,255,1)'); g.addColorStop(1, 'rgba(255,255,255,0)'); x.fillStyle = g; x.fillRect(0, 0, 64, 64); });

/* ---------- Materialien ---------- */
const M = {
  floor: new THREE.MeshStandardMaterial({ map: floorTex, roughness: 0.55, metalness: 0.5, bumpMap: floorTex, bumpScale: 1.5 }),
  wall: new THREE.MeshStandardMaterial({ map: wallTex, roughness: 0.6, metalness: 0.6 }),
  steel: new THREE.MeshStandardMaterial({ color: 0x59606f, roughness: 0.38, metalness: 0.9 }),
  dark: new THREE.MeshStandardMaterial({ color: 0x1f232c, roughness: 0.55, metalness: 0.8 }),
  rail: new THREE.MeshStandardMaterial({ color: 0xe0a421, roughness: 0.5, metalness: 0.5 }),
  belt: new THREE.MeshStandardMaterial({ map: beltTex, roughness: 0.8, metalness: 0.2 }),
  copper: new THREE.MeshStandardMaterial({ color: 0xc27a43, roughness: 0.35, metalness: 1 }),
  ingot: new THREE.MeshStandardMaterial({ color: 0xaed6ff, roughness: 0.22, metalness: 1 }),
  gold: new THREE.MeshStandardMaterial({ color: 0xffc83d, roughness: 0.25, metalness: 1, emissive: 0x553300, emissiveIntensity: 0.4 }),
  rock: new THREE.MeshStandardMaterial({ color: 0x4b4239, roughness: 0.95, metalness: 0.05, flatShading: true }),
  crystal: new THREE.MeshStandardMaterial({ color: 0xff9a3c, emissive: 0xff7a1a, emissiveIntensity: 1.5, roughness: 0.2, metalness: 0.3, flatShading: true }),
  fire: new THREE.MeshStandardMaterial({ color: 0x331100, emissive: 0xff5a10, emissiveIntensity: 3.2 }),
  lampOn: new THREE.MeshStandardMaterial({ color: 0x111111, emissive: 0xfff0d0, emissiveIntensity: 3 }),
  led: new THREE.MeshStandardMaterial({ color: 0x111111, emissive: 0x44ff88, emissiveIntensity: 3 }),
  wood: new THREE.MeshStandardMaterial({ color: 0x7a5530, roughness: 0.8, metalness: 0 })
};
const TIER_COL = [0x8a9bb0, 0x6fa8dc, 0xe0a421, 0xd94f4f, 0xa66bff];
const SMELT_COL = [0xb5651d, 0xd86a2a, 0xe0a421, 0x6ff0ff];

/* ---------- Halle ---------- */
const HALL = { x0: -24, x1: 24, z0: -52, z1: 11, h: 11 };
const hallW = HALL.x1 - HALL.x0, hallD = HALL.z1 - HALL.z0;
const floor = new THREE.Mesh(new THREE.PlaneGeometry(hallW, hallD), M.floor);
floor.rotation.x = -Math.PI / 2; floor.position.set(0, 0, (HALL.z0 + HALL.z1) / 2); floor.receiveShadow = true; scene.add(floor);
const ceil = new THREE.Mesh(new THREE.PlaneGeometry(hallW, hallD), M.dark);
ceil.rotation.x = Math.PI / 2; ceil.position.set(0, HALL.h, (HALL.z0 + HALL.z1) / 2); scene.add(ceil);
function wall(w, x, y, z, ry) { const m = new THREE.Mesh(new THREE.PlaneGeometry(w, HALL.h), M.wall); m.position.set(x, y, z); m.rotation.y = ry; m.receiveShadow = true; scene.add(m); return m; }
wall(hallD, HALL.x0, HALL.h / 2, (HALL.z0 + HALL.z1) / 2, Math.PI / 2);
wall(hallD, HALL.x1, HALL.h / 2, (HALL.z0 + HALL.z1) / 2, -Math.PI / 2);
wall(hallW, 0, HALL.h / 2, HALL.z0, 0);
wall(hallW, 0, HALL.h / 2, HALL.z1, Math.PI);
// Balken, Lampen, Rohre
const beamGeo = new THREE.BoxGeometry(hallW, 0.5, 0.6);
const lampGeo = new THREE.BoxGeometry(2.4, 0.12, 0.7);
const ceilLights = [];
for (let z = HALL.z1 - 3; z > HALL.z0; z -= 6) {
  const b = new THREE.Mesh(beamGeo, M.steel); b.position.set(0, HALL.h - 0.25, z); b.castShadow = false; scene.add(b);
  for (const x of [-14, -5, 5, 14]) { const l = new THREE.Mesh(lampGeo, M.lampOn); l.position.set(x, HALL.h - 0.6, z); scene.add(l); }
  const pl = new THREE.PointLight(0xffe6c0, 70, 22, 2); pl.position.set(0, HALL.h - 1.5, z); scene.add(pl); ceilLights.push(pl);
}
for (const sx of [-1, 1]) {
  const pipe = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.35, hallD, 12), M.steel);
  pipe.rotation.x = Math.PI / 2; pipe.position.set(sx * 23.2, 8.5, (HALL.z0 + HALL.z1) / 2); scene.add(pipe);
  const pipe2 = pipe.clone(); pipe2.scale.set(0.6, 1, 0.6); pipe2.position.set(sx * 23.2, 6.8, pipe.position.z); scene.add(pipe2);
  const strip = new THREE.Mesh(new THREE.BoxGeometry(0.1, 0.18, hallD - 2), M.lampOn); strip.position.set(sx * 23.9, 4.2, pipe.position.z); strip.material = M.lampOn; scene.add(strip);
}
// Hazard-Streifen am Boden
const hazTex = canvasTex(64, 64, (x, w, h) => { x.fillStyle = '#e0a421'; x.fillRect(0, 0, w, h); x.fillStyle = '#15171c'; for (let i = -2; i < 6; i++) { x.beginPath(); x.moveTo(i * 24, 0); x.lineTo(i * 24 + 12, 0); x.lineTo(i * 24 + 12 + 64, 64); x.lineTo(i * 24 + 64, 64); x.fill(); } }, [1, 60]);
for (const sx of [-1, 1]) { const h = new THREE.Mesh(new THREE.PlaneGeometry(0.3, hallD), new THREE.MeshStandardMaterial({ map: hazTex, roughness: 0.7 })); h.material.map.repeat.set(1, hallD / 0.6); h.rotation.x = -Math.PI / 2; h.position.set(sx * 4.9, 0.01, (HALL.z0 + HALL.z1) / 2); scene.add(h); }

// Sonnenlicht durch Oberlicht (Schatten)
const sun = new THREE.DirectionalLight(0xbcd2ff, 1.6);
sun.position.set(14, 40, 10); sun.target.position.set(0, 0, -20); scene.add(sun.target);
sun.castShadow = true; sun.shadow.mapSize.set(2048, 2048);
Object.assign(sun.shadow.camera, { left: -30, right: 30, top: 42, bottom: -42, near: 5, far: 90 }); sun.shadow.bias = -0.0004; sun.shadow.normalBias = 0.04;
scene.add(sun); scene.add(new THREE.HemisphereLight(0x8aa6d6, 0x2a2018, 0.55));

/* ---------- Förderbänder ---------- */
const BELT_L = 56, BELT_Z0 = 6; // von z=6 bis -50
const beltItems = [];
function makeBelt(x) {
  const g = new THREE.Group(); g.position.set(x, 0, BELT_Z0 - BELT_L / 2);
  const base = new THREE.Mesh(new THREE.BoxGeometry(1.2, 0.3, BELT_L), M.dark); base.position.y = 0.15; base.castShadow = base.receiveShadow = true; g.add(base);
  const top = new THREE.Mesh(new THREE.PlaneGeometry(0.95, BELT_L), M.belt.clone()); top.material.map = beltTex.clone(); top.material.map.needsUpdate = true;
  top.material.map.repeat.set(1, BELT_L / 1.1); top.rotation.x = -Math.PI / 2; top.position.y = 0.31; g.add(top);
  for (const s of [-1, 1]) { const r = new THREE.Mesh(new THREE.BoxGeometry(0.08, 0.2, BELT_L), M.rail); r.position.set(s * 0.58, 0.38, 0); g.add(r); }
  for (let z = -BELT_L / 2 + 2; z < BELT_L / 2; z += 4) for (const s of [-1, 1]) { const leg = new THREE.Mesh(new THREE.BoxGeometry(0.12, 0.3, 0.12), M.steel); leg.position.set(s * 0.5, 0.0, z); g.add(leg); }
  scene.add(g); return top.material.map;
}
const beltMapL = makeBelt(-3.6), beltMapR = makeBelt(3.6);
function makeItems(geo, mat, x, n) {
  const im = new THREE.InstancedMesh(geo, mat, n); im.castShadow = true; im.frustumCulled = false; scene.add(im);
  return { im, x, n, seed: Math.random() * 100 };
}
const oreItems = makeItems(new THREE.DodecahedronGeometry(0.2, 0), M.copper, -3.6, 70);
const barItems = makeItems(new THREE.BoxGeometry(0.28, 0.14, 0.5), M.ingot, 3.6, 70);
const _m = new THREE.Matrix4(), _p = new THREE.Vector3(), _q = new THREE.Quaternion(), _s = new THREE.Vector3(), _e = new THREE.Euler();
function updateItems(it, count, t, speed) {
  for (let i = 0; i < it.n; i++) {
    if (i >= count) { _s.set(0, 0, 0); _m.compose(_p.set(0, -5, 0), _q.identity(), _s); }
    else {
      const sp = BELT_L / count, z = BELT_Z0 - ((t * speed + i * sp) % BELT_L);
      _e.set(0, i * 1.7, 0); _q.setFromEuler(_e); _s.set(1, 1, 1);
      _m.compose(_p.set(it.x + Math.sin(i * 12.9) * 0.18, 0.5, z), _q, _s);
    }
    it.im.setMatrixAt(i, _m);
  }
  it.im.instanceMatrix.needsUpdate = true;
}

/* ---------- Erzader (zum Anschlagen) ---------- */
const vein = new THREE.Group(); vein.position.set(0, 0, -1.5); scene.add(vein);
const veinHit = [];
{
  const rockGeo = new THREE.IcosahedronGeometry(1, 1);
  const pos = rockGeo.attributes.position; for (let i = 0; i < pos.count; i++) { const k = 0.85 + Math.random() * 0.3; pos.setXYZ(i, pos.getX(i) * k, pos.getY(i) * k, pos.getZ(i) * k); } rockGeo.computeVertexNormals();
  const cfg = [[0, 0.8, 0, 1.5, 1.3], [1.1, 0.5, 0.5, 0.9, 1], [-1.0, 0.45, 0.4, 0.8, 1], [0.3, 0.4, -1.0, 0.9, 1], [-0.5, 0.3, -0.8, 0.6, 1]];
  for (const [x, y, z, s] of cfg) { const r = new THREE.Mesh(rockGeo, M.rock); r.position.set(x, y, z); r.scale.set(s, s * 0.9, s); r.rotation.set(Math.random() * 3, Math.random() * 3, 0); r.castShadow = r.receiveShadow = true; vein.add(r); veinHit.push(r); }
  const cGeo = new THREE.OctahedronGeometry(0.28, 0);
  for (let i = 0; i < 16; i++) {
    const a = Math.random() * 6.28, rr = 0.5 + Math.random() * 1.2, c = new THREE.Mesh(cGeo, M.crystal);
    c.position.set(Math.cos(a) * rr, 0.6 + Math.random() * 1.2, Math.sin(a) * rr); c.scale.set(0.8 + Math.random() * 0.6, 1.5 + Math.random() * 1.8, 0.8 + Math.random() * 0.6);
    c.rotation.set((Math.random() - .5) * 0.7, Math.random() * 6, (Math.random() - .5) * 0.7); vein.add(c); veinHit.push(c);
  }
  const vl = new THREE.PointLight(0xff8a2a, 22, 9, 2); vl.position.set(0, 1.8, 0.8); vein.add(vl); vein.userData.light = vl;
}
const VEIN_R = 2.0;
const ray = new THREE.Raycaster(); ray.far = 7;

/* ---------- Maschinen ---------- */
const MAX_VIS = 10;
const machines = { ore: {}, smelt: {} };
const colliders = [{ x: 0, z: -1.5, r: VEIN_R }];
const ORE_X = i => -7.5 - i * 3.6, SMELT_X = j => 7.5 + j * 4.0, MZ = k => -6 - k * 3.6;
const spinners = [], blinkers = [], chimneys = [];
function makeOreMachine(tier) {
  const g = new THREE.Group(), s = 0.85 + tier * 0.14, col = new THREE.MeshStandardMaterial({ color: TIER_COL[tier], roughness: 0.4, metalness: 0.85 });
  const base = new THREE.Mesh(new THREE.BoxGeometry(1.7, 0.35, 1.7), M.dark); base.position.y = 0.175; g.add(base);
  const body = new THREE.Mesh(new THREE.BoxGeometry(1.1, 1.2 + tier * 0.35, 1.1), col); body.position.y = 0.95 + tier * 0.17; g.add(body);
  const h = 1.55 + tier * 0.35;
  const cap = new THREE.Mesh(new THREE.CylinderGeometry(0.35, 0.5, 0.3, tier > 1 ? 8 : 6), M.steel); cap.position.y = h + 0.15; g.add(cap);
  const drill = new THREE.Mesh(new THREE.ConeGeometry(0.28, 1.1 + tier * 0.2, 6), M.copper); drill.position.y = h + 0.85 + tier * 0.1; g.add(drill); spinners.push({ m: drill, sp: 4 + tier * 2 });
  if (tier >= 2) for (const sx of [-1, 1]) { const arm = new THREE.Mesh(new THREE.BoxGeometry(0.15, 1.4, 0.15), M.steel); arm.position.set(sx * 0.75, 1.0, 0); g.add(arm); }
  if (tier >= 3) { const ring = new THREE.Mesh(new THREE.TorusGeometry(0.75, 0.07, 8, 24), M.crystal); ring.rotation.x = Math.PI / 2; ring.position.y = 1.3; g.add(ring); spinners.push({ m: ring, sp: 1.5, axis: 'z' }); }
  if (tier >= 4) { const orb = new THREE.Mesh(new THREE.IcosahedronGeometry(0.3, 1), M.crystal); orb.position.y = h + 1.9; g.add(orb); spinners.push({ m: orb, sp: 2, axis: 'y' }); }
  const led = new THREE.Mesh(new THREE.BoxGeometry(0.22, 0.12, 0.05), M.led); led.position.set(0, 0.7, 0.56); g.add(led);
  g.traverse(o => { if (o.isMesh) o.castShadow = o.receiveShadow = true; });
  g.userData.s = s; return g;
}
function makeSmelter(tier) {
  const g = new THREE.Group(), col = new THREE.MeshStandardMaterial({ color: SMELT_COL[tier], roughness: 0.45, metalness: 0.7 });
  const base = new THREE.Mesh(new THREE.BoxGeometry(2.0, 0.35, 2.0), M.dark); base.position.y = 0.175; g.add(base);
  const body = new THREE.Mesh(new THREE.BoxGeometry(1.5, 1.5 + tier * 0.4, 1.5), M.steel); body.position.y = 1.1 + tier * 0.2; g.add(body);
  const top = new THREE.Mesh(new THREE.BoxGeometry(1.6, 0.18, 1.6), col); top.position.y = 1.95 + tier * 0.4; g.add(top);
  const door = new THREE.Mesh(new THREE.BoxGeometry(0.9, 0.6, 0.1), M.fire); door.position.set(0, 0.85, 0.76); g.add(door);
  const frame = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.8, 0.06), col); frame.position.set(0, 0.85, 0.73); g.add(frame);
  const ch = new THREE.Mesh(new THREE.CylinderGeometry(0.2 + tier * 0.03, 0.28 + tier * 0.03, 2.0 + tier * 0.6, 10), M.dark); ch.position.set(0.4, 3.0 + tier * 0.5, -0.3); g.add(ch);
  const rim = new THREE.Mesh(new THREE.TorusGeometry(0.22 + tier * 0.03, 0.04, 6, 12), col); rim.rotation.x = Math.PI / 2; rim.position.set(0.4, 4.0 + tier * 0.8, -0.3); g.add(rim);
  const hl = new THREE.Mesh(new THREE.PlaneGeometry(2.2, 2.2), new THREE.MeshBasicMaterial({ map: glowTex, color: 0xff6a20, transparent: true, opacity: 0.35, blending: THREE.AdditiveBlending, depthWrite: false })); hl.position.set(0, 0.85, 1.1); g.add(hl);
  g.traverse(o => { if (o.isMesh && o !== hl && o !== door) o.castShadow = o.receiveShadow = true; });
  g.userData.chimneyTop = new THREE.Vector3(0.4, 4.2 + tier * 0.8, -0.3); g.userData.fire = door; g.userData.glow = hl;
  return g;
}
function addMachine(type, idx, tier, k) {
  const g = type === 'ore' ? makeOreMachine(tier) : makeSmelter(tier);
  const x = type === 'ore' ? ORE_X(idx) : SMELT_X(idx), z = MZ(k);
  g.position.set(x, 0, z); g.rotation.y = type === 'ore' ? Math.PI / 2 : -Math.PI / 2; g.scale.setScalar(0.001); g.userData.t = 0;
  scene.add(g); colliders.push({ x, z, r: 1.15, g });
  if (type === 'smelt') chimneys.push(g);
  return g;
}
function removeAllMachines() {
  for (const t of ['ore', 'smelt']) for (const k in machines[t]) for (const g of machines[t][k]) { scene.remove(g); }
  machines.ore = {}; machines.smelt = {}; chimneys.length = 0; spinners.length = 0;
  colliders.length = 1;
}
let lastCounts = '';
function syncMachines() {
  const key = BUILDINGS.map(b => S.counts[b.id] || 0).join();
  if (key === lastCounts) return;
  // Erst alles prüfen, ob nur hinzugefügt wird
  const need = {};
  for (const b of BUILDINGS) need[b.id] = Math.min(MAX_VIS, S.counts[b.id] || 0);
  let shrink = false;
  for (const b of BUILDINGS) { const have = (machines[b.type][b.tier] || []).length; if (have > need[b.id]) shrink = true; }
  if (shrink) removeAllMachines();
  for (const b of BUILDINGS) {
    const list = machines[b.type][b.tier] = machines[b.type][b.tier] || [];
    while (list.length < need[b.id]) list.push(addMachine(b.type, b.tier, b.tier, list.length));
  }
  lastCounts = key;
}

/* ---------- Tresor mit Goldbarren (wächst mit Gesamtverdienst) ---------- */
const VAULT_Z = -46;
const ingotGeo = new THREE.BoxGeometry(0.9, 0.32, 0.45);
const vaultSlots = [];
for (const [nx, nz, y] of [[11, 6, 0], [10, 5, 1], [9, 4, 2], [8, 3, 3], [7, 2, 4], [6, 1, 5]]) {
  for (let i = 0; i < nx; i++) for (let j = 0; j < nz; j++) vaultSlots.push([(i - (nx - 1) / 2) * 1.0, 0.16 + y * 0.34, (j - (nz - 1) / 2) * 0.55]);
}
const vault = new THREE.InstancedMesh(ingotGeo, M.gold, vaultSlots.length); vault.castShadow = vault.receiveShadow = true; vault.position.set(0, 0.25, VAULT_Z); scene.add(vault);
const vaultBase = new THREE.Mesh(new THREE.BoxGeometry(12.5, 0.25, 4), M.steel); vaultBase.position.set(0, 0.125, VAULT_Z); vaultBase.receiveShadow = true; scene.add(vaultBase);
const vl2 = new THREE.PointLight(0xffc060, 60, 16, 2); vl2.position.set(0, 3, VAULT_Z + 2); scene.add(vl2);
let vaultShown = -1;
function updateVault() {
  const n = Math.min(vaultSlots.length, Math.floor(Math.pow(S.total, 0.33)));
  if (n === vaultShown) return; vaultShown = n;
  for (let i = 0; i < vaultSlots.length; i++) { const [x, y, z] = vaultSlots[i]; _s.setScalar(i < n ? 1 : 0); _m.compose(_p.set(x, y, z), _q.identity(), _s); vault.setMatrixAt(i, _m); }
  vault.instanceMatrix.needsUpdate = true;
}

/* ---------- Große Anzeigetafel ---------- */
const scrC = document.createElement('canvas'); scrC.width = 1024; scrC.height = 512; const sx = scrC.getContext('2d');
const scrTex = new THREE.CanvasTexture(scrC); scrTex.colorSpace = THREE.SRGBColorSpace;
const screen = new THREE.Mesh(new THREE.PlaneGeometry(18, 9), new THREE.MeshBasicMaterial({ map: scrTex, toneMapped: false })); screen.position.set(0, 6.2, HALL.z0 + 0.1); scene.add(screen);
const frameM = new THREE.Mesh(new THREE.BoxGeometry(18.6, 9.6, 0.3), M.steel); frameM.position.set(0, 6.2, HALL.z0 + 0.0); scene.add(frameM); frameM.position.z = HALL.z0 - 0.12;
function drawScreen() {
  sx.fillStyle = '#05080d'; sx.fillRect(0, 0, 1024, 512);
  sx.strokeStyle = '#1f3b52'; sx.lineWidth = 2; for (let i = 0; i < 1024; i += 32) { sx.beginPath(); sx.moveTo(i, 0); sx.lineTo(i, 512); sx.stroke(); } for (let i = 0; i < 512; i += 32) { sx.beginPath(); sx.moveTo(0, i); sx.lineTo(1024, i); sx.stroke(); }
  sx.fillStyle = '#ffb43a'; sx.font = 'bold 54px system-ui'; sx.fillText('FABRIK-IMPERIUM', 40, 80);
  sx.fillStyle = '#6fdc8c'; sx.font = 'bold 110px system-ui'; sx.fillText(fmt(S.money) + ' $', 40, 220);
  sx.fillStyle = '#c98b4a'; sx.font = '46px system-ui'; sx.fillText('Erz  ' + fmt(S.ore) + '   +' + fmt(rate('ore')) + '/s', 40, 320);
  sx.fillStyle = '#7fb7e6'; sx.fillText('Barren  ' + fmt(S.bar) + '   +' + fmt(smeltFlow) + '/s', 40, 390);
  sx.fillStyle = '#a98cff'; sx.fillText('Patente  ' + S.patents + '   (x' + patMult().toFixed(1) + ')', 40, 460);
  scrTex.needsUpdate = true;
}

/* ---------- Partikel: Staub, Rauch, Brocken ---------- */
const dust = (() => {
  const n = 500, pos = new Float32Array(n * 3); for (let i = 0; i < n; i++) { pos[i * 3] = HALL.x0 + Math.random() * hallW; pos[i * 3 + 1] = Math.random() * HALL.h; pos[i * 3 + 2] = HALL.z0 + Math.random() * hallD; }
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  const p = new THREE.Points(g, new THREE.PointsMaterial({ map: glowTex, size: 0.09, transparent: true, opacity: 0.35, depthWrite: false, blending: THREE.AdditiveBlending, color: 0xffeacc }));
  p.frustumCulled = false; scene.add(p); return { p, pos, n };
})();
const smoke = (() => {
  const n = 220, pos = new Float32Array(n * 3), life = new Float32Array(n).fill(0), vel = new Float32Array(n * 3);
  const g = new THREE.BufferGeometry(); g.setAttribute('position', new THREE.BufferAttribute(pos, 3));
  const p = new THREE.Points(g, new THREE.PointsMaterial({ map: glowTex, size: 1.1, transparent: true, opacity: 0.16, depthWrite: false, color: 0x9aa3b5, sizeAttenuation: true }));
  p.frustumCulled = false; scene.add(p); return { p, pos, life, vel, n, i: 0, acc: 0 };
})();
const chunks = (() => {
  const n = 80, im = new THREE.InstancedMesh(new THREE.DodecahedronGeometry(0.09, 0), M.copper, n), d = [];
  for (let i = 0; i < n; i++) d.push({ p: new THREE.Vector3(), v: new THREE.Vector3(), life: 0 }); im.frustumCulled = false; im.castShadow = true; scene.add(im); return { im, d, n, i: 0 };
})();
function spawnChunks(point, count) {
  for (let k = 0; k < count; k++) {
    const c = chunks.d[chunks.i++ % chunks.n]; c.p.copy(point);
    c.v.set((Math.random() - .5) * 5, 2 + Math.random() * 4, (Math.random() - .5) * 5).add(_p.copy(camera.position).sub(point).normalize().multiplyScalar(2)); c.life = 0.9 + Math.random() * 0.5;
  }
}
function updateParticles(dt, t) {
  const dp = dust.pos; for (let i = 0; i < dust.n; i++) { dp[i * 3 + 1] += dt * 0.08 + Math.sin(t * 0.3 + i) * dt * 0.05; dp[i * 3] += Math.sin(t * 0.2 + i * 3.1) * dt * 0.08; if (dp[i * 3 + 1] > HALL.h) dp[i * 3 + 1] = 0; }
  dust.p.geometry.attributes.position.needsUpdate = true;
  // Rauch
  const active = chimneys.length ? Math.min(1, smeltFlow / 0.5) : 0, S2 = smoke;
  S2.acc += dt * Math.min(60, chimneys.length * 4) * active;
  while (S2.acc >= 1 && chimneys.length) {
    S2.acc -= 1; const ch = chimneys[(Math.random() * chimneys.length) | 0], i = S2.i++ % S2.n, tp = ch.userData.chimneyTop.clone();
    tp.applyMatrix4(ch.matrixWorld); S2.pos[i * 3] = tp.x; S2.pos[i * 3 + 1] = tp.y; S2.pos[i * 3 + 2] = tp.z;
    S2.vel[i * 3] = (Math.random() - .5) * 0.2; S2.vel[i * 3 + 1] = 1.0 + Math.random() * 0.8; S2.vel[i * 3 + 2] = (Math.random() - .5) * 0.2; S2.life[i] = 3.5;
  }
  for (let i = 0; i < S2.n; i++) { if (S2.life[i] > 0) { S2.life[i] -= dt; S2.pos[i * 3] += S2.vel[i * 3] * dt + 0.15 * dt; S2.pos[i * 3 + 1] += S2.vel[i * 3 + 1] * dt; S2.pos[i * 3 + 2] += S2.vel[i * 3 + 2] * dt; } else S2.pos[i * 3 + 1] = -50; }
  smoke.p.geometry.attributes.position.needsUpdate = true;
  // Brocken
  for (let i = 0; i < chunks.n; i++) {
    const c = chunks.d[i];
    if (c.life > 0) { c.life -= dt; c.v.y -= 14 * dt; c.p.addScaledVector(c.v, dt); if (c.p.y < 0.08) { c.p.y = 0.08; c.v.multiplyScalar(0.3); c.v.y = Math.abs(c.v.y) * 0.4; } _s.setScalar(Math.min(1, c.life * 3)); }
    else _s.setScalar(0);
    _m.compose(c.p, _q.identity(), _s); chunks.im.setMatrixAt(i, _m);
  }
  chunks.im.instanceMatrix.needsUpdate = true;
}

/* ---------- Spitzhacke (Viewmodel) ---------- */
const pick = new THREE.Group(); camera.add(pick);
const pivot = new THREE.Group(); pick.add(pivot); pick.position.set(0.4, -0.55, -0.85);
{
  const handle = new THREE.Mesh(new THREE.CylinderGeometry(0.022, 0.03, 0.85, 10), M.wood); handle.position.y = 0.38; pivot.add(handle);
  const head = new THREE.Mesh(new THREE.TorusGeometry(0.24, 0.032, 8, 20, Math.PI), M.steel); head.position.y = 0.76; head.rotation.z = 0; pivot.add(head);
  for (const s of [-1, 1]) { const tip = new THREE.Mesh(new THREE.ConeGeometry(0.032, 0.14, 8), M.steel); tip.position.set(s * 0.24, 0.66, 0); tip.rotation.z = s * 0.2 * -1; pivot.add(tip); }
  const grip = new THREE.Mesh(new THREE.CylinderGeometry(0.034, 0.034, 0.22, 10), M.dark); grip.position.y = 0.05; pivot.add(grip);
  pivot.rotation.set(-0.35, 0, -0.2);
}
let swingT = 1;

/* =====================================================================
   SPIELER, STEUERUNG
   ===================================================================== */
const player = { x: 0, z: 7, yaw: 0, pitch: -0.05, vx: 0, vz: 0, bob: 0, kick: 0 };
const keys = {};
let menuOpen = true, mining = false, mineCd = 0, aimingAtVein = false, punch = 0, flash = 0;
function setMenu(open) {
  menuOpen = open; $('menu').classList.toggle('on', open); $('hud').classList.toggle('dim', open);
  if (open) { upKey = ''; renderUps(); }
  if (open) mining = false;
}
function lock() { try { const p = canvas.requestPointerLock(); if (p && p.catch) p.catch(() => { }); } catch (e) { } setMenu(false); }
$('play').onclick = lock;
canvas.addEventListener('click', () => { if (!menuOpen && document.pointerLockElement !== canvas) lock(); });
document.addEventListener('pointerlockchange', () => { if (document.pointerLockElement !== canvas && !menuOpen) setMenu(true); });
addEventListener('mousemove', e => {
  if (menuOpen || document.pointerLockElement !== canvas) return;
  player.yaw -= e.movementX * 0.0022; player.pitch = Math.max(-1.45, Math.min(1.45, player.pitch - e.movementY * 0.0022));
});
addEventListener('mousedown', e => { if (e.button === 0 && !menuOpen) mining = true; });
addEventListener('mouseup', e => { if (e.button === 0) mining = false; });
addEventListener('keydown', e => {
  if (e.code === 'Tab' || e.code === 'KeyB') { e.preventDefault(); if (!menuOpen) { document.exitPointerLock(); setMenu(true); } else lock(); return; }
  keys[e.code] = true;
  if (menuOpen) return;
  if (e.code === 'KeyF') sellAll();
});
addEventListener('keyup', e => { keys[e.code] = false; });
addEventListener('blur', () => { for (const k in keys) keys[k] = false; mining = false; });
$('sellAllBtn').onclick = sellAll;
$('prestige').onclick = doPrestige;
$('save').onclick = () => { save(); toast('Gespeichert'); };
$('reset').onclick = () => { if (confirm('Wirklich ALLES löschen?')) { localStorage.removeItem(KEY); S = fresh(); syncMachines(); upKey = ''; toast('Zurückgesetzt'); } };

function swing() {
  swingT = 0; sfx('mine');
  if (!aimingAtVein) return;
  const p = clickPower(); S.ore += p; showPop('+' + fmt(p));
  punch = 1; flash = 1; player.kick = 0.03;
  ray.setFromCamera(_v2.set(0, 0), camera); const h = ray.intersectObjects(veinHit, false)[0]; if (h) spawnChunks(h.point, 6);
}
const _v2 = new THREE.Vector2();
function updatePlayer(dt) {
  const f = (keys.KeyW || keys.ArrowUp ? 1 : 0) - (keys.KeyS || keys.ArrowDown ? 1 : 0), r = (keys.KeyD || keys.ArrowRight ? 1 : 0) - (keys.KeyA || keys.ArrowLeft ? 1 : 0);
  const sp = (keys.ShiftLeft ? 9 : 5.2) * (menuOpen ? 0 : 1);
  const sin = Math.sin(player.yaw), cos = Math.cos(player.yaw);
  const tx = (-sin * f + cos * r), tz = (-cos * f - sin * r), l = Math.hypot(tx, tz) || 1;
  const ax = tx / l * sp * (f || r ? 1 : 0), az = tz / l * sp * (f || r ? 1 : 0), k = 1 - Math.exp(-dt * 12);
  player.vx += (ax - player.vx) * k; player.vz += (az - player.vz) * k;
  player.x += player.vx * dt; player.z += player.vz * dt;
  player.x = Math.max(HALL.x0 + 0.8, Math.min(HALL.x1 - 0.8, player.x)); player.z = Math.max(HALL.z0 + 2, Math.min(HALL.z1 - 0.8, player.z));
  for (const c of colliders) { const dx = player.x - c.x, dz = player.z - c.z, d = Math.hypot(dx, dz), m = c.r + 0.35; if (d < m && d > 0.0001) { player.x = c.x + dx / d * m; player.z = c.z + dz / d * m; } }
  const speed = Math.hypot(player.vx, player.vz); player.bob += dt * speed * 1.9;
  player.kick *= Math.exp(-dt * 14);
  camera.position.set(player.x, 1.7 + Math.sin(player.bob) * 0.045 * Math.min(1, speed / 5), player.z);
  camera.rotation.set(player.pitch + player.kick, player.yaw, Math.sin(player.bob * 0.5) * 0.004 * Math.min(1, speed / 5));
}

/* =====================================================================
   HAUPTSCHLEIFE
   ===================================================================== */
const timer = new THREE.Timer(); timer.connect(document);
let hudAcc = 0, saveAcc = 0, screenAcc = 0, time = 0;
function frame() {
  timer.update(); const dt = Math.min(Math.max(timer.getDelta(), 0), 0.1); time += dt;
  tick(dt);
  updatePlayer(dt);
  // Zielen
  ray.setFromCamera(_v2.set(0, 0), camera); aimingAtVein = !menuOpen && ray.intersectObjects(veinHit, false).length > 0;
  $('cross').classList.toggle('hot', aimingAtVein); $('hint').textContent = aimingAtVein ? 'Linksklick (halten): Erz schürfen' : '';
  mineCd -= dt; if (mining && mineCd <= 0 && !menuOpen) { mineCd = 0.17; swing(); }
  // Spitzhacke
  if (swingT < 1) swingT += dt / 0.22; const st = Math.min(swingT, 1);
  const ang = st < 0.4 ? -1.1 * (st / 0.4) * 0 + (st / 0.4) * 1.5 - 0.0 : 1.5 * (1 - (st - 0.4) / 0.6);
  pivot.rotation.x = -0.35 + ang * (st < 1 ? 1 : 0); pick.position.z = -0.85 - Math.sin(st * Math.PI) * 0.12;
  pick.position.y = -0.55 + Math.sin(player.bob) * 0.012;
  // Erzader-Reaktion
  punch *= Math.exp(-dt * 9); flash *= Math.exp(-dt * 6);
  vein.scale.setScalar(1 + punch * 0.06); M.crystal.emissiveIntensity = 1.5 + flash * 3; vein.userData.light.intensity = 22 + flash * 40;
  // Maschinen
  for (const t of ['ore', 'smelt']) for (const k in machines[t]) for (const g of machines[t][k]) {
    if (g.userData.t < 1) { g.userData.t = Math.min(1, g.userData.t + dt * 1.8); const x = g.userData.t, c1 = 1.70158, c3 = c1 + 1, e = 1 + c3 * Math.pow(x - 1, 3) + c1 * Math.pow(x - 1, 2); g.scale.setScalar(Math.max(0.001, e)); }
    if (t === 'smelt') { const fl = 2.4 + Math.sin(time * 9 + g.position.z) * 0.8 + Math.sin(time * 23 + g.position.x) * 0.4; g.userData.fire.material = M.fire; }
  }
  M.fire.emissiveIntensity = 2.8 + Math.sin(time * 11) * 0.5 + Math.sin(time * 27) * 0.3;
  for (const s of spinners) { const ax = s.axis || 'y'; s.m.rotation[ax] += dt * s.sp; }
  M.led.emissiveIntensity = 2 + Math.sin(time * 4) * 1.5;
  // Förderbänder
  beltMapL.offset.y = -(time * 1.6 / 1.1) % 1; beltMapR.offset.y = beltMapL.offset.y;
  const oreCount = Math.min(70, Math.floor(Math.log10(1 + rate('ore')) * 18)), barCount = Math.min(70, Math.floor(Math.log10(1 + smeltFlow) * 18));
  updateItems(oreItems, oreCount, time, 1.6); updateItems(barItems, barCount, time, 1.6);
  updateParticles(dt, time);
  // UI
  hudAcc += dt; if (hudAcc > 0.1) { hudAcc = 0; updateHud(); if (menuOpen) renderUps(); updateVault(); }
  screenAcc += dt; if (screenAcc > 0.25) { screenAcc = 0; drawScreen(); }
  saveAcc += dt; if (saveAcc > 15) { saveAcc = 0; save(); }
  composer.render();
}

/* ---------- Start ---------- */
buildMenu(); load(); syncMachines(); renderUps(); updateVault(); drawScreen(); updateHud();
if (offlineMsg) toast(offlineMsg);
for (const g of [].concat(...Object.values(machines.ore), ...Object.values(machines.smelt))) { g.userData.t = 0; }
renderer.setAnimationLoop(frame);
addEventListener('beforeunload', save);
document.addEventListener('visibilitychange', () => { if (document.hidden) save(); });
window.__game = { get S() { return S; }, tick, buy, BUILDINGS, player, setMenu, camera, scene, renderer, swing, syncMachines, get vein() { return vein; } };
