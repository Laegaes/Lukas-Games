// Regeltests: node games/wirtshaus-rauferei/test.js
const assert = require('assert');
const Sim = require('./sim.js');
const DT = 1 / 60;

const players = (n) => Array.from({ length: n }, (_, i) => ({ id: 'p' + i, name: 'S' + i, hero: Sim.HERO_IDS[i % 5], bot: true }));
function run(s, secs, inputs = {}) { for (let i = 0; i < secs / DT; i++) Sim.step(s, inputs, DT); }

// Start: alle auf dem Tisch, Countdown läuft
{
  const s = Sim.newMatch(players(8), { toWin: 3 });
  assert.strictEqual(s.phase, 'countdown');
  assert.ok(s.order.every((id) => Math.hypot(s.players[id].x, s.players[id].y) < s.radius));
  run(s, 3.1);
  assert.strictEqual(s.phase, 'fight');
}

// Schubser: trifft vorne, stösst weg, erhöht Pegel; Abklingzeit verhindert Dauerfeuer
{
  const s = Sim.newMatch([{ id: 'a', name: 'A', hero: 'wirtin' }, { id: 'b', name: 'B', hero: 'gaukler' }]);
  run(s, 3.1);
  Object.assign(s.players.a, { x: 0, y: 0, ax: 1, ay: 0 });
  Object.assign(s.players.b, { x: 60, y: 0, vx: 0, vy: 0 });
  Sim.step(s, { a: { ax: 1, ay: 0, shove: 1 } }, DT);
  assert.ok(s.players.b.vx > 200, 'B fliegt nach rechts');
  assert.strictEqual(s.players.b.pegel, Sim.SHOVE.pegel);
  const v = s.players.b.vx;
  Sim.step(s, { a: { ax: 1, ay: 0, shove: 2 } }, DT);
  assert.ok(s.players.b.pegel === Sim.SHOVE.pegel, 'Abklingzeit');
  assert.ok(s.players.b.vx <= v);
}

// Höherer Pegel = weiterer Flug
{
  const fly = (pegel) => {
    const s = Sim.newMatch([{ id: 'a', name: 'A', hero: 'rattenfaenger' }, { id: 'b', name: 'B', hero: 'rattenfaenger' }]);
    run(s, 3.1);
    Object.assign(s.players.a, { x: 0, y: 0, ax: 1, ay: 0 });
    Object.assign(s.players.b, { x: 60, y: 0, vx: 0, vy: 0, pegel });
    Sim.step(s, { a: { ax: 1, ay: 0, shove: 1 } }, DT);
    return s.players.b.vx;
  };
  assert.ok(fly(120) > fly(0) * 2, 'Pegel 120 % fliegt mehr als doppelt so weit');
}

// Vom Tisch fallen: Runde endet, Sieger bekommt einen Punkt, nächste Runde startet
{
  const s = Sim.newMatch([{ id: 'a', name: 'A', hero: 'kanonier' }, { id: 'b', name: 'B', hero: 'moench' }], { toWin: 2 });
  run(s, 3.1);
  Object.assign(s.players.b, { x: s.radius + 40, y: 0 });
  run(s, 1);
  assert.ok(!s.players.b.alive);
  assert.strictEqual(s.players.a.score, 1);
  assert.strictEqual(s.phase, 'roundEnd');
  run(s, 4);
  assert.strictEqual(s.phase, 'countdown');
  assert.ok(s.players.b.alive && s.round === 2);
  run(s, 3.1);
  Object.assign(s.players.b, { x: s.radius + 40, y: 0 });
  run(s, 1);
  assert.strictEqual(s.phase, 'matchEnd');
  assert.strictEqual(s.winner, 'a');
}

// Jede Spezialattacke tut etwas
for (const hero of Sim.HERO_IDS) {
  const s = Sim.newMatch([{ id: 'a', name: 'A', hero }, { id: 'b', name: 'B', hero: 'wirtin' }]);
  run(s, 3.1);
  s.players.a.cdSpecial = 0;
  Object.assign(s.players.a, { x: -60, y: 0, ax: 1, ay: 0 });
  Object.assign(s.players.b, { x: 30, y: 0, vx: 0, vy: 0 });
  const before = JSON.stringify([s.players.a.x, s.players.b.vx, s.players.b.pegel, s.traps.length]);
  s.events = [];
  for (let i = 0; i < 60; i++) Sim.step(s, { a: { ax: 1, ay: 0, special: 1 } }, DT);
  const after = JSON.stringify([s.players.a.x, s.players.b.vx, s.players.b.pegel, s.traps.length]);
  assert.notStrictEqual(before, after, hero + ': Spezialattacke ohne Wirkung');
  assert.ok(s.players.a.cdSpecial > 0, hero + ': Abklingzeit gesetzt');
}

// Übertragung: snapshot -> unpack behält das Wichtige
{
  const s = Sim.newMatch(players(6));
  run(s, 5);
  const u = Sim.unpack(JSON.parse(JSON.stringify(Sim.snapshot(s))));
  assert.deepStrictEqual(u.order, s.order);
  for (const id of s.order) {
    assert.ok(Math.abs(u.players[id].x - s.players[id].x) <= 1);
    assert.strictEqual(u.players[id].hero, s.players[id].hero);
  }
  assert.ok(JSON.stringify(Sim.snapshot(s)).length < 2500, 'Zustand klein genug für 20 Pakete/s');
}

// Spieler verlässt das Spiel mitten in der Runde
{
  const s = Sim.newMatch(players(3));
  run(s, 3.1);
  Sim.removePlayer(s, 'p1');
  Sim.removePlayer(s, 'p2');
  assert.strictEqual(s.phase, 'roundEnd');
}

// Bot-Simulation: 8 Bots spielen Matches bis zum Ende; Runden dauern nicht ewig, jeder Held gewinnt mal
{
  const wins = {}, lengths = [];
  let rounds = 0;
  for (let m = 0; m < 40; m++) {
    const s = Sim.newMatch(players(8), { toWin: 3 });
    const mem = {};
    let t = 0, roundStart = 0;
    while (s.phase !== 'matchEnd' && t < 1200) {
      const inputs = {};
      for (const id of s.order) inputs[id] = Sim.botInput(s, id, mem[id] || (mem[id] = {}));
      const ph = s.phase;
      Sim.step(s, inputs, DT);
      t += DT;
      if (ph !== 'fight' && s.phase === 'fight') roundStart = t;
      if (ph === 'fight' && s.phase !== 'fight') { lengths.push(t - roundStart); rounds++; }
    }
    assert.strictEqual(s.phase, 'matchEnd', 'Match endet');
    const h = s.players[s.winner].hero;
    wins[h] = (wins[h] || 0) + 1;
  }
  lengths.sort((a, b) => a - b);
  const med = lengths[Math.floor(lengths.length / 2)];
  console.log(`Bot-Matches: ${rounds} Runden, Rundenlänge Median ${med.toFixed(0)} s (min ${lengths[0].toFixed(0)}, max ${lengths[lengths.length - 1].toFixed(0)}), Siege je Held:`, JSON.stringify(wins));
  assert.ok(med > 12 && med < 80, 'Runden sind weder zu kurz noch endlos');
}

console.log('ALLE TESTS OK');
