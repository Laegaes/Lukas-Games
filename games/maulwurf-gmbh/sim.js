// Balance-Simulation: ein Bot spielt Maulwurf GmbH, misst wie lange es bis zu den Schichten und zum Erdkern dauert.
// node sim.js [prestige]
const Core = require('./core.js');
const { TILE, COLS, TILES } = Core.D;
const usePrestige = process.argv.includes('prestige');
function botTarget(run) {
  // nächstes wertvolles Erz in Sichtweite unterhalb, sonst gerade nach unten
  const r0 = Math.floor(run.y / TILE), c0 = Math.floor(run.x / TILE);
  let best = null, bv = 0;
  for (let r = r0; r < r0 + 5; r++) for (let c = 0; c < COLS; c++) {
    const t = Core.tile(run, r, c); if (!t) continue;
    const T = TILES[t.t];
    const v = (T.ore ? T.v : T.tnt ? 30 : T.snack ? 40 : 0) / (1 + Math.abs(c - c0) + (r - r0) * 0.5);
    if (v > bv) { bv = v; best = [r, c]; }
  }
  if (best && bv > 2) return [(best[1] + 0.5) * TILE, (best[0] + 0.5) * TILE];
  return [run.x + Math.sin(run.t) * 30, run.y + TILE * 2];
}
const m = Core.newMeta();
let time = 0; const marks = {}; const dt = 1 / 30;
const mark = (k) => { if (!marks[k]) marks[k] = (time / 60).toFixed(1) + ' min (Schicht ' + m.runs + ')'; };
while (time < 8 * 3600 && !m.coreDone) {
  const run = Core.newRun(m);
  while (!run.over) { const [tx, ty] = botTarget(run); Core.step(m, run, dt, tx, ty); run.events.length = 0; }
  if (process.argv.includes("v") && m.runs <= 8) console.log("run", m.runs, "t", run.t.toFixed(1), "depth", run.startRow, "->", run.depth, "earned", Math.round(run.earned), "broken", run.broken, "chain", run.bestChain, "dmg", run.st.dmg.toFixed(1), "puste", run.maxPuste);
  time += run.t + 5;
  Core.idleTick(m, run.t + 5);
  // kaufen: immer das billigste verfügbare Upgrade
  for (let k = 0; k < 200; k++) {
    let best = null, bc = Infinity;
    for (const u of Core.ALL) { if ((u.cur || 'taler') === 'aktien') continue; if (!Core.canBuy(m, u.id)) continue; const cst = Core.cost(m, u.id) / (u.cur === 'kr' ? 1 : 1); if (cst < bc) { bc = cst; best = u.id; } }
    if (!best) break; Core.buy(m, best);
  }
  for (const d of [25, 60, 160, 300, 450, 500]) if (m.best >= d) mark(d + ' m');
  if (usePrestige && m.best >= 160 && Core.aktienGain(m) >= Math.max(5, m.aktien * 1.5)) {
    const g = Core.prestige(m); console.log(`Börsengang nach ${(time / 60).toFixed(1)} min: +${g} Aktien (jetzt ${m.aktien})`);
    for (let k = 0; k < 50; k++) { let b = null, bc = Infinity; for (const u of Core.D.BOARD) if (Core.canBuy(m, u.id) && Core.cost(m, u.id) < bc) { bc = Core.cost(m, u.id); b = u.id; } if (!b) break; Core.buy(m, b); }
  }
  if (m.runs % 25 === 0) console.log(`Schicht ${m.runs}: ${(time / 60).toFixed(0)} min, Bestmarke ${m.best} m, Schicht-Ertrag ${Math.round(run.earned)}, Taler ${Math.round(m.taler)}, Kristalle ${m.kr}, Herz ${(100 * m.heart / m.heartMax).toFixed(0)} %, Upgrades ${Object.values(m.up).reduce((a, b) => a + b, 0)}`);
}
console.log('Meilensteine:', marks, 'Kern geknackt:', !!m.coreDone, 'nach', (time / 60).toFixed(0), 'min');
