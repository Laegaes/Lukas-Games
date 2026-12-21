// Regeltests: node games/maulwurf-gmbh/test.js
const assert = require('assert');
const Core = require('./core.js');
const { TILE } = Core.D;

// Neues Spiel und erste Schicht
const m = Core.newMeta();
const run = Core.newRun(m, 1);
assert.strictEqual(run.startRow, 0);
let t = 0;
while (!run.over && t < 120) { Core.step(m, run, 1 / 60, run.x, run.y + TILE * 2); t += 1 / 60; }
assert.ok(run.over, 'Schicht endet, wenn die Puste ausgeht');
assert.ok(m.best > 3, 'Maulwurf kommt nach unten');
assert.ok(m.taler > 0 && m.taler === run.earned, 'Ertrag wird gutgeschrieben');

// Kaufen: Preis steigt, Voraussetzungen gelten
const c0 = Core.cost(m, 'kralle');
m.taler = 1e6;
assert.ok(!Core.canBuy(m, 'stahl'), 'Stahlkrallen brauchen Flinke Pfoten');
assert.ok(Core.buy(m, 'kralle'));
assert.ok(Core.cost(m, 'kralle') > c0);
assert.ok(Core.stats(m).dmg > 1);
assert.ok(Core.buy(m, 'tempo') && Core.canBuy(m, 'stahl'));
for (let i = 0; i < 50; i++) Core.buy(m, 'kralle');
assert.strictEqual(m.up.kralle, Core.BYID.kralle.max, 'Höchststufe wird eingehalten');

// Aufzug startet tiefer
m.best = 200; m.up.aufzug = 5;
assert.ok(Core.newRun(m, 2).startRow === Math.floor(200 * 0.4));

// Welt ist pro Startwert gleich
const a = Core.newRun(Core.newMeta(), 99), b = Core.newRun(Core.newMeta(), 99);
for (let r = 0; r < 80; r++) for (let c = 0; c < 17; c++) { const x = Core.tile(a, r, c), y = Core.tile(b, r, c); assert.strictEqual(x && x.t, y && y.t); }

// Speichern und Laden
const txt = Core.serialize(m);
const m2 = Core.deserialize(txt);
assert.deepStrictEqual(m2.up, m.up);
assert.throws(() => Core.deserialize('{"version":99}'));
assert.throws(() => Core.deserialize('kaputt'));

// Offline-Ertrag nur mit Kollegen, mit Obergrenze
const m3 = Core.newMeta(); m3.bestRate = 100; m3.lastSeen = Date.now() - 48 * 3600e3;
assert.strictEqual(Core.offline(m3).v, 0);
m3.up.kollege = 2; m3.lastSeen = Date.now() - 48 * 3600e3;
const off = Core.offline(m3);
assert.ok(Math.abs(off.v - 2 * 0.05 * 100 * 8 * 3600) < 1, 'höchstens 8 Stunden');

// Börsengang
const m4 = Core.newMeta(); m4.best = 200; m4.totalRun = 2e8; m4.up = { kralle: 5, g_value: 2 }; m4.taler = 99;
const gain = Core.aktienGain(m4);
assert.ok(gain > 0);
assert.strictEqual(Core.prestige(m4), gain);
assert.ok(m4.aktien === gain && m4.best === 0 && !m4.up.kralle && m4.up.g_value === 2 && m4.taler === 0);

// Herz der Erde
const m5 = Core.newMeta(); m5.heart = 50; m5.best = 499;
const r5 = Core.newRun(m5, 3);
r5.y = 499.5 * TILE; r5.x = 8.5 * TILE; r5.camY = 490 * TILE;
for (let r = 498; r < 500; r++) for (let c = 0; c < 17; c++) { Core.tile(r5, r, c); r5.rows.get(r)[c] = null; }
for (let i = 0; i < 200 && !m5.coreDone; i++) Core.step(m5, r5, 1 / 30, r5.x, r5.y + TILE);
assert.strictEqual(m5.coreDone, 1, 'Herz wird geknackt');

console.log('ALLE TESTS OK');
