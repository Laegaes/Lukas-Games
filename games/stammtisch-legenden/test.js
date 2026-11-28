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
    if (m.dmg) sum += E.enemyDamage(run, e, m) * (m.times || 1);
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
function playRun(charId, seed, trace, level = 0) {
  const run = E.newRun(charId, seed, level);
  E.startChoice(run, 'start');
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
      if (run.potions.length && (run.hp < run.maxHp * 0.5 || c.type !== 'fight')) E.usePotion(run, 0);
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
      if (!((run.hp < run.maxHp * 0.6 || !card) && E.restHeal(run)) && !(card && E.restUpgrade(run, card.uid))) E.restLeave(run);
    } else if (run.phase === 'event') {
      const ev = E.eventDef(run);
      let i = ev.choices.findIndex((ch) => E.eventChoiceOk(run, ch) && !(ch.hp && run.hp < 25));
      if (i < 0) i = ev.choices.findIndex((ch) => E.eventChoiceOk(run, ch));
      assert.ok(E.chooseEvent(run, i), 'Ereignis ' + ev.title);
      assert.ok(!E.chooseEvent(run, 0), 'Ereignis nur einmal wählbar');
      assert.ok(run.event.lines.length > 0);
      assert.ok(E.leaveEvent(run));
    } else if (run.phase === 'shop') {
      E.buyRelic(run);
      E.buyPotion(run, 0);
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
  assert.notStrictEqual(JSON.stringify(E.actMap(E.newRun('lukas', 'a'))), JSON.stringify(E.actMap(E.newRun('lukas', 'zz9'))), 'verschiedene Seeds, verschiedene Karten');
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

// --- Gegnerphase in Schritten ergibt dasselbe wie endTurn am Stück
{
  const a = E.newRun('brian', 'step'), b = E.newRun('brian', 'step');
  E.chooseNode(a, 0); E.chooseNode(b, 0);
  E.endTurn(a);
  assert.ok(E.beginEnemyPhase(b));
  assert.ok(!E.canPlay(b, 0), 'in der Gegnerphase keine Karten');
  assert.ok(!E.beginEnemyPhase(b));
  let steps = 0;
  while (E.stepEnemy(b)) steps++;
  assert.ok(steps < 5);
  assert.deepStrictEqual([b.hp, b.combat.turn, b.combat.hand.map((x) => x.uid)], [a.hp, a.combat.turn, a.combat.hand.map((x) => x.uid)]);
}
// --- Fluchstufe macht Gegner zäher; Phönixfeder rettet genau einmal
{
  const a = E.newRun('lukas', 'lvl', 0), b = E.newRun('lukas', 'lvl', 5);
  E.chooseNode(a, 0); E.chooseNode(b, 0);
  assert.ok(b.combat.enemies[0].maxHp > a.combat.enemies[0].maxHp);
  const run = E.newRun('lukas', 'phx');
  run.relics.push('phoenix');
  E.chooseNode(run, 0);
  run.hp = 1; run.combat.block = 0;
  for (let i = 0; i < 12 && !run.phoenix && run.phase === 'combat'; i++) E.endTurn(run);
  assert.ok(run.phoenix && run.hp > 0 && run.phase === 'combat', 'Phönix hat nicht gerettet');
  run.hp = 1;
  for (let i = 0; i < 12 && run.phase === 'combat'; i++) { run.combat.block = 0; E.endTurn(run); }
  assert.strictEqual(run.phase, 'dead');
}
// --- Jede Karte lässt sich spielen, ohne die Regeln zu sprengen
for (const def of D.CARD_LIST) for (const up of [false, true]) {
  const run = E.newRun(def.owner === 'neutral' ? 'lukas' : def.owner, 'card-' + def.id);
  run.deck = [{ uid: 1, id: def.id, up }, ...[2, 3, 4, 5].map((uid) => ({ uid, id: 'deckung', up: false }))];
  E.chooseNode(run, 0);
  const c = run.combat;
  c.energy = 9;
  const i = c.hand.findIndex((x) => x.id === def.id);
  assert.ok(i >= 0);
  assert.ok(E.describe(c.hand[i], c).length > 3);
  assert.ok(E.playCard(run, i, E.alive(c)[0].key), def.id);
  if (run.phase === 'combat') assert.strictEqual(new Set(E.zoneUids(run.combat)).size, 5, def.id);
}

// --- Wegenetz: jede Station erreichbar, jede führt weiter, Boss am Ende, Pfad überlebt das Speichern
for (let i = 0; i < 300; i++) {
  const run = E.newRun('lukas', 'map-' + i);
  for (run.act = 0; run.act < D.ACTS.length; run.act++) {
    const rows = E.actMap(run).rows;
    assert.strictEqual(rows.length, D.FLOORS_PER_ACT);
    const LAST = D.FLOORS_PER_ACT - 1;
    assert.deepStrictEqual(rows[LAST].map((n) => n.type), ['boss']);
    assert.ok(rows[8].every((n) => n.type === 'treasure'));
    assert.ok(rows[0].every((n) => n.type === 'fight'));
    assert.ok(rows[LAST - 1].every((n) => n.type === 'rest'));
    rows.forEach((row, f) => {
      row.forEach((node) => { if (f < LAST) { assert.ok(node.next.length > 0); node.next.forEach((j) => assert.ok(rows[f + 1][j])); } });
      if (f > 0) row.forEach((_, j) => assert.ok(rows[f - 1].some((n) => n.next.includes(j)), 'unerreichbare Station'));
      // keine Kreuzungen: Ziele wachsen von links nach rechts
      for (let a = 0; a + 1 < row.length && f < LAST; a++) assert.ok(Math.max(...row[a].next) <= Math.min(...row[a + 1].next) + 0, 'Wege kreuzen sich');
    });
  }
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
const N = Number(process.env.SL_N || 300);
console.log(`Bot-Simulation, ${N} Läufe je Charakter:`);
for (const id of Object.keys(D.CHARACTERS)) {
  let wins = 0, floors = 0, act1 = 0;
  for (let i = 0; i < N; i++) {
    const run = playRun(id, 'sim-' + i);
    if (run.phase === 'won') { wins++; floors += 48; act1++; } else { floors += E.floorNumber(run); if (run.act > 0) act1++; }
  }
  console.log(`  ${id.padEnd(6)} Siege ${(100 * wins / N).toFixed(0).padStart(3)} %  Akt 1 geschafft ${(100 * act1 / N).toFixed(0).padStart(3)} %  Ø Etappe ${(floors / N).toFixed(1)}`);
  assert.ok(act1 > 0, id + ' kommt nie über Akt 1');
}
{
  let wins = 0;
  for (let i = 0; i < 100; i++) if (playRun('felix', 'hard-' + i, null, 5).phase === 'won') wins++;
  console.log('  felix auf Fluchstufe 5: Siege ' + wins + ' %');
}
console.log('ALLE TESTS OK');

// --- Auswahl zum Start und zu Aktbeginn, Tränke
{
  const run = E.newRun('jan', 'boon');
  assert.ok(E.startChoice(run, 'start'));
  assert.strictEqual(run.phase, 'event');
  assert.strictEqual(E.eventDef(run).choices.length, 3);
  const back = E.loadRun(E.serialize(run));
  assert.strictEqual(back.phase, 'event', 'offene Auswahl überlebt das Speichern');
  assert.deepStrictEqual(E.eventDef(back).choices.map((x) => x.label), E.eventDef(run).choices.map((x) => x.label));
  const i = E.eventDef(run).choices.findIndex((ch) => E.eventChoiceOk(run, ch));
  assert.ok(E.chooseEvent(run, i));
  const after = E.loadRun(E.serialize(run));
  assert.ok(after.phase === 'event' && after.event.done, 'getroffene Wahl wird nicht erneut angeboten');
  assert.ok(E.leaveEvent(after) && after.phase === 'map');
  assert.ok(E.leaveEvent(run));
  assert.deepStrictEqual([run.phase, run.floor], ['map', 0]);
  run.potions = ['heil', 'feuer'];
  run.hp = 20;
  assert.ok(E.usePotion(run, 0), 'Heiltrank geht auf der Karte');
  assert.strictEqual(run.hp, 35);
  assert.ok(!E.usePotion(run, 0), 'Feuerwasser nur im Kampf');
  E.chooseNode(run, 0);
  const hp = run.combat.enemies.map((e) => e.hp);
  assert.ok(E.usePotion(run, 0));
  assert.ok(run.combat.enemies.every((e, k) => e.hp === Math.max(0, hp[k] - 10)));
  assert.strictEqual(run.potions.length, 0);
}
console.log('AUSWAHL UND TRÄNKE OK');

// --- Speichern mitten im Raum
{
  const run = E.newRun('brian', 'save-room');
  E.chooseNode(run, 0); // Kampf
  const enemies = run.combat.enemies.map((e) => e.id + e.hp);
  const resumed = E.loadRun(E.saveState(run));
  assert.strictEqual(resumed.phase, 'combat', 'nach dem Laden läuft derselbe Kampf');
  assert.deepStrictEqual(resumed.combat.enemies.map((e) => e.id + e.hp), enemies);
  assert.deepStrictEqual(resumed.combat.hand.map((x) => x.id), run.combat.hand.map((x) => x.id));
  run.combat.enemies.forEach((e) => (e.hp = 0));
  // Kampf gewinnen über eine echte Karte
  run.combat.enemies.forEach((e) => (e.hp = 1));
  run.combat.st.str = 99; run.combat.energy = 9;
  while (run.phase === 'combat') { const i = run.combat.hand.findIndex((x) => D.CARDS[x.id].type === 'atk'); if (i < 0) { E.endTurn(run); continue; } E.playCard(run, i, E.alive(run.combat)[0].key); }
  assert.strictEqual(run.phase, 'reward');
  const back = E.loadRun(E.saveState(run));
  assert.strictEqual(back.phase, 'reward');
  assert.deepStrictEqual(back.reward.cards, run.reward.cards);
  assert.strictEqual(back.gold, run.gold, 'Gold aus dem Kampf bleibt');
  E.takeReward(back, null);
  assert.deepStrictEqual([back.phase, back.floor], ['map', 1]);
}
{
  const run = E.newRun('jan', 'save-shop');
  run.floor = 5; run.path = [0, 0, 0, 0, 0]; run.phase = 'map'; run.gold = 500;
  run.shop = null;
  // einen Laden betreten und etwas kaufen
  E.chooseNode(run, 0);
  run.shop = run.shop || null;
  if (run.phase !== 'shop') { run.phase = 'shop'; run.shop = { cards: [{ id: 'hieb', price: 40, sold: false }], potions: [], relic: null, removePrice: 60, removed: false }; }
  E.buyCard(run, 0);
  const back = E.loadRun(E.saveState(run));
  assert.strictEqual(back.phase, 'shop');
  assert.strictEqual(back.gold, run.gold);
  assert.ok(back.shop.cards[0].sold, 'Kauf bleibt nach dem Laden erhalten');
}
console.log('SPEICHERN IM RAUM OK');
