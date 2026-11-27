// Regeltests + Balance-Simulation: node games/stammtisch-legenden/test.js
const assert = require('assert');
const D = require('./data.js');
const E = require('./engine.js');

// --- Daten: jede Startkarte und jeder Gegner existiert, jeder Kartentext lässt sich bauen
for (const ch of Object.values(D.CHARACTERS)) {
  assert.ok(D.RELICS[ch.relic], ch.id);
  ch.deck.forEach((id) => assert.ok(D.CARDS[id], id));
}
for (const act of D.ACTS) [...act.encounters, ...act.elites, act.boss].flat().forEach((id) => assert.ok(D.ENEMIES[id], id));
for (const card of D.CARD_LIST) for (const up of [false, true]) assert.ok(E.describe({ id: card.id, up }).length > 3, card.id);

// --- Mischen ist gleichverteilt (4 Karten, 24 Reihenfolgen, Chi-Quadrat < 41)
{
  const r = E.rngFor('chi', 'x');
  const counts = {};
  for (let i = 0; i < 24000; i++) {
    const k = E.shuffle(r, [1, 2, 3, 4]).join('');
    counts[k] = (counts[k] || 0) + 1;
  }
  const chi = Object.values(counts).reduce((s, n) => s + (n - 1000) ** 2 / 1000, 0);
  assert.strictEqual(Object.keys(counts).length, 24);
  assert.ok(chi < 41, 'Shuffle verzerrt: ' + chi);
}

// --- Bot, der einen ganzen Lauf spielt; prüft nach jeder Aktion die Zonen-Invariante
function incoming(run) {
  const c = run.combat;
  let sum = 0;
  for (const e of E.alive(c)) {
    const m = E.intent(e);
    if (!m.dmg) continue;
    let d = m.dmg + e.st.str;
    if (e.st.weak > 0) d = Math.floor(d * 0.75);
    if (c.st.vuln > 0) d = Math.floor(d * 1.5);
    sum += d * (m.times || 1);
  }
  return Math.max(0, sum - c.block);
}
function score(run, card) {
  const c = run.combat;
  const def = D.CARDS[card.id];
  const cost = Math.max(0.5, E.cardCost(c, card));
  const need = incoming(run);
  let s = 0;
  for (const op of def.ops) {
    const v = E.val(op.v, card.up) || 0;
    if (op.k === 'block') s += Math.min(v, need) * 1.3;
    else if (op.k.startsWith('dmg')) s += (op.k === 'dmgFromBlock' ? c.block : v * (op.n || 1) || 8) + c.st.str + c.st.prom;
    else if (op.k === 'power') s += c.turn <= 3 ? 14 : 2;
    else if (op.k === 'heal') s += run.hp < run.maxHp - v ? v * 1.5 : 0;
    else if (op.k === 'selfDmg') s -= run.hp < 15 ? 99 : v;
    else if (op.k === 'energy') s += v * 6;
    else s += v * 2.5 + 1;
  }
  return s / cost;
}
function checkZones(run, expected) {
  const uids = E.zoneUids(run.combat);
  assert.strictEqual(uids.length, expected, 'Kartenzahl geändert');
  assert.strictEqual(new Set(uids).size, expected, 'Karte in zwei Zonen');
}
function playRun(charId, seed, trace) {
  const run = E.newRun(charId, seed);
  let actions = 0;
  while (run.phase !== 'dead' && run.phase !== 'won') {
    assert.ok(actions++ < 20000, 'Endlosschleife');
    if (run.phase === 'map') {
      const opts = E.mapOptions(run);
      if (trace) trace.push(JSON.stringify(opts));
      const want = run.hp < run.maxHp * 0.45 ? ['rest', 'treasure', 'shop', 'fight']
        : run.hp > run.maxHp * 0.75 ? ['treasure', 'elite', 'fight', 'shop'] : ['treasure', 'shop', 'fight', 'rest'];
      let idx = 0;
      for (const t of want) { const i = opts.findIndex((o) => o.type === t); if (i >= 0) { idx = i; break; } }
      assert.ok(E.chooseNode(run, idx));
    } else if (run.phase === 'combat') {
      const c = run.combat;
      const total = run.deck.length;
      for (let guard = 0; guard < 60 && run.phase === 'combat'; guard++) {
        let best = -1, bestScore = 0;
        c.hand.forEach((card, i) => {
          if (!E.canPlay(run, i)) return;
          const s = score(run, card);
          if (s > bestScore) { bestScore = s; best = i; }
        });
        if (best < 0) break;
        const target = E.alive(c).sort((a, b) => a.hp - b.hp)[0];
        assert.ok(E.playCard(run, best, target.key));
        if (run.phase === 'combat') checkZones(run, total);
      }
      if (run.phase === 'combat') { E.endTurn(run); if (run.phase === 'combat') checkZones(run, total); }
    } else if (run.phase === 'reward') {
      const cards = run.reward.cards;
      const i = cards.findIndex((id) => D.CARDS[id].rarity !== 'common');
      E.takeReward(run, !cards.length || run.deck.length > 22 ? null : Math.max(0, i));
    } else if (run.phase === 'rest') {
      const card = run.deck.find((x) => !x.up && D.CARDS[x.id].rarity !== 'start') || run.deck.find((x) => !x.up);
      if (run.hp < run.maxHp * 0.6 || !card) E.restHeal(run); else E.restUpgrade(run, card.uid);
    } else if (run.phase === 'shop') {
      E.buyRelic(run);
      const hieb = run.deck.find((x) => x.id === 'hieb');
      if (hieb) E.removeCard(run, hieb.uid);
      run.shop.cards.forEach((_, i) => E.buyCard(run, i));
      E.leaveShop(run);
    }
  }
  return run;
}

// --- Gleicher Seed, gleiche Eingaben -> gleicher Verlauf
{
  const a = [], b = [];
  const r1 = playRun('lukas', 'det-1', a), r2 = playRun('lukas', 'det-1', b);
  assert.deepStrictEqual(a, b);
  assert.strictEqual(E.serialize(r1), E.serialize(r2));
  assert.notStrictEqual(JSON.stringify(E.mapOptions(E.newRun('lukas', 'a'))), JSON.stringify(E.mapOptions(E.newRun('lukas', 'zz9'))));
}

// --- Regeln im Detail
{
  const run = E.newRun('felix', 't');
  E.chooseNode(run, 0);
  const c = run.combat;
  assert.strictEqual(c.hand.length, 5);
  assert.strictEqual(E.cardCost(c, c.hand[0]), 0, 'Terminkalender: erste Karte gratis');
  assert.ok(!E.playCard(run, 99), 'ungültiger Index');
  const hpBefore = c.enemies.map((e) => e.hp);
  c.energy = 0; c.freeCard = false;
  const pricey = c.hand.findIndex((x) => E.cardCost(c, x) > 0);
  assert.ok(!E.playCard(run, pricey, c.enemies[0].key), 'ohne Energie nicht spielbar');
  assert.deepStrictEqual(c.enemies.map((e) => e.hp), hpBefore);
  assert.strictEqual(c.hand.length, 5);
}
{
  // Müde/Angeschlagen rechnen wie beschrieben
  const run = E.newRun('lukas', 't2');
  E.chooseNode(run, 0);
  const c = run.combat;
  c.st.weak = 1;
  assert.strictEqual(E.playerDamage(c, 6), 4);
  c.st.weak = 0; c.st.str = 2;
  assert.strictEqual(E.playerDamage(c, 6), 8);
}

// --- Speichern: Round-Trip, Müll wird abgelehnt, Tod hinterlässt keinen ladbaren Lauf
{
  const run = E.newRun('jason', 's1');
  E.chooseNode(run, 0);
  while (run.phase === 'combat') { // Kampf mit geschenkter Stärke gewinnen
    run.combat.st.str = 99;
    const i = run.combat.hand.findIndex((x, k) => D.CARDS[x.id].type === 'atk' && E.canPlay(run, k));
    if (i >= 0) E.playCard(run, i, E.alive(run.combat)[0].key); else E.endTurn(run);
  }
  assert.strictEqual(run.phase, 'reward');
  E.takeReward(run, 0);
  assert.strictEqual(run.phase, 'map');
  const back = E.loadRun(E.serialize(run));
  assert.strictEqual(E.serialize(back), E.serialize(run));
  assert.deepStrictEqual(E.mapOptions(back), E.mapOptions(run));
  assert.throws(() => E.loadRun('{"version":1,"charId":"nobody"}'));
  assert.throws(() => E.loadRun('{"version":7}'));
  assert.throws(() => E.loadRun('{"vers'));
  assert.throws(() => E.loadRun(JSON.stringify({ ...JSON.parse(E.serialize(run)), hp: -3 })));
}

// --- Balance: Bot spielt N Läufe je Charakter
const N = 300;
console.log(`Bot-Simulation, ${N} Läufe je Charakter:`);
for (const id of Object.keys(D.CHARACTERS)) {
  let wins = 0, floors = 0, act1 = 0;
  for (let i = 0; i < N; i++) {
    const run = playRun(id, 'sim-' + i);
    if (run.phase === 'won') { wins++; floors += 21; act1++; } else { floors += E.floorNumber(run); if (run.act > 0) act1++; }
  }
  console.log(`  ${id.padEnd(6)} Siege ${(100 * wins / N).toFixed(0).padStart(3)} %  Akt 1 geschafft ${(100 * act1 / N).toFixed(0).padStart(3)} %  Ø Etappe ${(floors / N).toFixed(1)}`);
  assert.ok(act1 > 0, id + ' kommt nie über Akt 1');
}
console.log('ALLE TESTS OK');
