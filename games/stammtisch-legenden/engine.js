// Stammtisch-Legenden – Regelwerk ohne DOM. Läuft im Browser und in Node (Tests).
const Engine = (() => {
  const D = typeof module !== 'undefined' ? require('./data.js') : Data;
  const SAVE_VERSION = 1;
  const HAND_SIZE = 5;
  const HAND_CAP = 10;
  const BASE_ENERGY = 3;
  const MAX_LEVEL = 5;

  // ---------- Zufall: eigener PRNG, pro Zweck ein abgeleiteter Strom ----------
  function hash(str) {
    let h = 1779033703 ^ str.length;
    for (let i = 0; i < str.length; i++) {
      h = Math.imul(h ^ str.charCodeAt(i), 3432918353);
      h = (h << 13) | (h >>> 19);
    }
    h = Math.imul(h ^ (h >>> 16), 2246822507);
    h = Math.imul(h ^ (h >>> 13), 3266489909);
    return (h ^ (h >>> 16)) >>> 0;
  }
  function mulberry32(a) {
    return () => {
      a = (a + 0x6d2b79f5) | 0;
      let t = Math.imul(a ^ (a >>> 15), 1 | a);
      t = (t + Math.imul(t ^ (t >>> 7), 61 | t)) ^ t;
      return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
    };
  }
  const rngFor = (seed, ...parts) => mulberry32(hash(seed + '|' + parts.join('|')));
  const rint = (r, n) => Math.floor(r() * n);
  const range = (r, lo, hi) => lo + rint(r, hi - lo + 1);
  function shuffle(r, arr) { // Fisher-Yates
    for (let i = arr.length - 1; i > 0; i--) {
      const j = rint(r, i + 1);
      [arr[i], arr[j]] = [arr[j], arr[i]];
    }
    return arr;
  }
  function weighted(r, table) {
    let roll = r() * table.reduce((s, [, w]) => s + w, 0);
    for (const [item, w] of table) {
      roll -= w;
      if (roll < 0) return item;
    }
    return table[table.length - 1][0];
  }

  const process_env = (k) => (typeof process !== 'undefined' && process.env ? process.env[k] : null); // nur zum Abstimmen in Tests
  const val = (x, up) => (Array.isArray(x) ? x[up ? 1 : 0] : x);
  const has = (run, relic) => run.relics.includes(relic);

  // ---------- Lauf ----------
  function newRun(charId, seed, level = 0) {
    const ch = D.CHARACTERS[charId];
    const run = {
      version: SAVE_VERSION, seed: String(seed), charId, level: Math.max(0, Math.min(MAX_LEVEL, level | 0)),
      hp: ch.hp, maxHp: ch.hp, gold: 50, deck: [], relics: [ch.relic],
      act: 0, floor: 0, path: [], potions: [], pendingChoice: null, nextUid: 1, phase: 'map', kills: 0, phoenix: false, combat: null,
      stats: { dealt: 0, taken: 0, turns: 0, played: 0, fights: 0 },
    };
    for (const id of ch.deck) addCard(run, id);
    return run;
  }
  function addCard(run, id, up = false) {
    run.deck.push({ uid: run.nextUid++, id, up });
  }
  function gainRelic(run, id) {
    run.relics.push(id);
    if (id === 'wanderschuhe') { run.maxHp += 12; run.hp += 12; }
    if (id === 'herz') { run.maxHp += 25; run.hp = run.maxHp; }
    if (id === 'hammer') run.deck.forEach((x) => { if (D.CARDS[x.id].rarity === 'start' && D.CARDS[x.id].owner === 'neutral') x.up = true; });
  }
  function heal(run, n) {
    const before = run.hp;
    run.hp = Math.min(run.maxHp, run.hp + n);
    return run.hp - before;
  }
  const floorNumber = (run) => run.act * D.FLOORS_PER_ACT + run.floor + 1;

  // Wegenetz eines Akts: 15 Räume plus Boss, je Reihe 3–5 Stationen, verbunden ohne Kreuzungen. Rein aus Seed + Akt,
  // also nach dem Laden identisch.
  const mapCache = new Map();
  function actMap(run) {
    const key = run.seed + '|' + run.act;
    if (mapCache.has(key)) return mapCache.get(key);
    const r = rngFor(run.seed, 'actmap', run.act);
    const act = D.ACTS[run.act];
    const encs = shuffle(r, act.encounters.slice());
    let ei = 0, ei2 = 0;
    const easy = act.easy ? shuffle(r, act.easy.slice()) : [];
    const rows = [];
    const LAST = D.FLOORS_PER_ACT - 1, MID = 8; // Boss ganz oben, Rast davor, Schatz in der Mitte
    const free = (f) => f > 0 && f < LAST - 1 && f !== MID;
    for (let f = 0; f < D.FLOORS_PER_ACT; f++) {
      const n = f === LAST ? 1 : f === 0 ? 4 : f === LAST - 1 || f === MID ? 3 : 3 + rint(r, 3);
      const table = [['fight', 30], ['rest', 14], ['shop', 12], ['treasure', 9], ['event', 20]];
      if (f >= 5) table.push(['elite', 18]);
      const row = [];
      for (let i = 0; i < n; i++) {
        let type = f === LAST ? 'boss' : f === 0 ? 'fight' : f === LAST - 1 ? 'rest' : f === MID ? 'treasure' : weighted(r, table);
        for (let guard = 0; guard < 6 && type !== 'fight' && free(f) && row.some((x) => x.type === type); guard++) type = weighted(r, table);
        row.push({ type, x: (i + 0.5) / n + (r() - 0.5) * 0.3 / n, next: [] });
      }
      if (free(f) && !row.some((x) => x.type === 'fight')) row[rint(r, n)].type = 'fight';
      for (const node of row) {
        if (node.type === 'fight' && f < 3 && act.easy) node.enc = easy[ei2++ % easy.length]; // leichter Einstieg in jeden Akt
        else if (node.type === 'fight') node.enc = encs[ei++ % encs.length];
        else if (node.type === 'elite') node.enc = act.elites[rint(r, act.elites.length)];
        else if (node.type === 'boss') node.enc = act.boss;
      }
      rows.push(row);
    }
    for (let f = 0; f + 1 < rows.length; f++) {
      const a = rows[f], b = rows[f + 1];
      const prim = a.map((_, i) => (a.length === 1 ? 0 : Math.round((i * (b.length - 1)) / (a.length - 1))));
      a.forEach((node, i) => {
        node.next.push(prim[i]);
        const hi = i + 1 < a.length ? prim[i + 1] : b.length - 1;
        if (prim[i] + 1 <= hi && r() < 0.55) node.next.push(prim[i] + 1);
      });
      b.forEach((_, j) => { // jede Station muss erreichbar sein
        if (a.some((node) => node.next.includes(j))) return;
        const i = b.length === 1 ? 0 : Math.round((j * (a.length - 1)) / (b.length - 1));
        a[i].next.push(j);
        a[i].next.sort((x, y) => x - y);
      });
    }
    const map = { rows };
    mapCache.set(key, map);
    return map;
  }
  // Stationen, die von der aktuellen Position aus erreichbar sind.
  function mapOptions(run) {
    const rows = actMap(run).rows;
    const row = rows[run.floor];
    const prev = run.floor > 0 && run.path.length === run.floor ? rows[run.floor - 1][run.path[run.floor - 1]] : null;
    const idxs = prev ? prev.next : row.map((_, i) => i);
    return idxs.map((i) => ({ type: row[i].type, enc: row[i].enc, idx: i }));
  }

  function chooseNode(run, idx) {
    if (run.phase !== 'map') return false;
    const opt = mapOptions(run)[idx];
    if (!opt) return false;
    const before = serialize(run);
    run.path = run.path.slice(0, run.floor);
    run.path[run.floor] = opt.idx;
    if (opt.enc) { run.resumeSave = JSON.stringify({ ...JSON.parse(before), resume: idx }); startCombat(run, opt); }
    else if (opt.type === 'rest') run.phase = 'rest';
    else if (opt.type === 'shop') { run.shop = makeShop(run); run.phase = 'shop'; }
    else if (opt.type === 'event') {
      const r = rngFor(run.seed, 'event', run.act, run.floor);
      run.event = { id: D.EVENTS[rint(r, D.EVENTS.length)].id, done: false, lines: [] };
      run.phase = 'event';
    } else if (opt.type === 'treasure') {
      const r = rngFor(run.seed, 'treasure', run.act, run.floor);
      const gold = range(r, 25, 40);
      run.gold += gold;
      const relic = rollRelic(r, run);
      if (relic) gainRelic(run, relic);
      run.reward = { title: 'Schatz!', gold, relic, cards: [] };
      run.phase = 'reward';
    }
    return true;
  }

  function advance(run) {
    run.reward = null; run.shop = null; run.combat = null; run.event = null;
    run.floor++;
    if (run.floor >= D.FLOORS_PER_ACT) { run.floor = 0; run.act++; run.path = []; }
    run.phase = run.act >= D.ACTS.length ? 'won' : 'map';
    if (run.phase === 'map' && run.floor === 0 && run.act > 0) startChoice(run, 'act');
  }

  // ---------- Kampf ----------
  // Lange Akte bringen viel Beute, deshalb wachsen Gegner mit Akt und Raum mit.
  const ACT_HP = (process_env('SL_HP') || '1.05,1.45,1.9').split(',').map(Number);
  const ACT_DMG = (process_env('SL_DMG') || '0,2,4').split(',').map(Number);
  const FLOOR_HP = Number(process_env('SL_FLOOR') || 0.015);
  function makeEnemy(run, id, r, key) {
    const def = D.ENEMIES[id];
    const hp = Math.round(range(r, def.hp[0], def.hp[1]) * (1 + 0.1 * run.level) * ACT_HP[run.act] * (1 + FLOOR_HP * run.floor));
    return {
      key, id, name: def.name, hp, maxHp: hp, block: 0,
      st: { str: 0, weak: 0, vuln: 0, bug: 0 },
      mi: def.moves.length > 3 ? 0 : rint(r, def.moves.length), // Bosse starten immer gleich
    };
  }
  const intent = (enemy) => D.ENEMIES[enemy.id].moves[enemy.mi];
  const alive = (c) => c.enemies.filter((e) => e.hp > 0);
  // Schaden eines Treffers, wie er beim Spieler ankommt (vor Block).
  function enemyDamage(run, e, m) {
    let d = m.dmg + e.st.str + Math.floor(run.level / 2) + ACT_DMG[run.act] + Math.floor(run.floor / 6);
    if (e.st.weak > 0) d = Math.floor(d * 0.75);
    if (run.combat.st.vuln > 0) d = Math.floor(d * 1.5);
    return d;
  }

  function startCombat(run, opt) {
    const ra = rngFor(run.seed, 'ai', run.act, run.floor);
    const c = {
      type: opt.type, turn: 0, energy: 0, block: 0, played: 0, freeCard: false, bonus: 0, phase: 'player', ei: 0,
      st: { str: 0, prom: 0, weak: 0, vuln: 0 }, pw: {},
      draw: shuffle(rngFor(run.seed, 'deck', run.act, run.floor), run.deck.map((x) => ({ ...x }))),
      hand: [], discard: [], exhaust: [], limbo: [],
      enemies: opt.enc.map((id, i) => makeEnemy(run, id, ra, i)),
      rs: rngFor(run.seed, 'shuffle', run.act, run.floor),
      whet: has(run, 'wetzstein'), mult: 1, double: false, bounty: 0, events: [], over: null,
    };
    run.combat = c;
    run.phase = 'combat';
    run.stats.fights++;
    if (has(run, 'hantel')) c.st.str += 1;
    if (has(run, 'sonnenbrille')) c.enemies.forEach((e) => (e.st.vuln += 1));
    if (has(run, 'laptop')) c.enemies.forEach((e) => (e.st.bug += 4));
    if (has(run, 'kompendium')) c.st.vuln += 2;
    startTurn(run);
  }

  function startTurn(run) {
    const c = run.combat;
    c.phase = 'player';
    c.turn++;
    run.stats.turns++;
    c.played = 0;
    c.block = (c.pw.keepBlock ? c.block : 0) + (c.pw.blockPerTurn || 0);
    c.energy = BASE_ENERGY + (c.pw.energyPerTurn || 0) + ['krone', 'fass', 'kette'].filter((id) => has(run, id)).length;
    if (has(run, 'energydrink') && c.turn === 1) c.energy++;
    if (has(run, 'thermoskanne') && c.turn % 3 === 0) c.energy++;
    if (has(run, 'sackmesser')) c.block += 3;
    if (has(run, 'bierdeckel') && c.turn === 1) c.block += 6;
    if (has(run, 'pflaster') && run.hp * 2 < run.maxHp) c.block += 4;
    c.st.str += c.pw.strPerTurn || 0;
    c.st.prom += (c.pw.promPerTurn || 0) + (has(run, 'bierkrug') ? 1 : 0);
    if (c.pw.bugPerTurn) alive(c).forEach((e) => (e.st.bug += c.pw.bugPerTurn));
    c.freeCard = has(run, 'terminkalender');
    drawCards(c, HAND_SIZE + (c.pw.drawPerTurn || 0) + (has(run, 'notizbuch') && c.turn === 1 ? 2 : 0) - (has(run, 'krone') ? 1 : 0) + (has(run, 'kompendium') ? 2 : 0));
  }

  function drawCards(c, n) {
    for (let i = 0; i < n; i++) {
      if (!c.draw.length) {
        if (!c.discard.length) return;
        c.draw = shuffle(c.rs, c.discard);
        c.discard = [];
      }
      const card = c.draw.pop();
      (c.hand.length >= HAND_CAP ? c.discard : c.hand).push(card);
    }
  }

  const cardCost = (c, card) => (c.freeCard ? 0 : val(D.CARDS[card.id].cost, card.up));

  function playerDamage(c, base) {
    let d = base + c.bonus + c.st.str + c.st.prom;
    if (c.st.weak > 0) d = Math.floor(d * 0.75);
    return Math.max(0, d) * (c.mult || 1);
  }
  function onKill(run, e) {
    if (has(run, 'kelch')) run.combat.events.push({ who: 'player', heal: heal(run, 2) });
  }
  function loseHp(run, e, amount, extra) { // direkter LP-Verlust, ignoriert Block
    if (e.hp <= 0 || amount <= 0) return;
    e.hp = Math.max(0, e.hp - amount);
    run.combat.events.push({ who: e.key, dmg: amount, blocked: 0, ...extra });
    if (e.hp <= 0) onKill(run, e);
  }
  function hitEnemy(run, e, dmg) {
    const c = run.combat;
    if (e.hp <= 0) return;
    if (e.st.vuln > 0) dmg = Math.floor(dmg * (c.pw.vulnBonus ? 1.75 : 1.5));
    const blocked = Math.min(e.block, dmg);
    e.block -= blocked;
    e.hp = Math.max(0, e.hp - (dmg - blocked));
    run.stats.dealt += dmg - blocked;
    c.events.push({ who: e.key, dmg: dmg - blocked, blocked, src: 'player' });
    if (e.hp <= 0) onKill(run, e);
  }
  function hitPlayer(run, dmg, e) {
    const c = run.combat;
    const blocked = Math.min(c.block, dmg);
    c.block -= blocked;
    run.hp = Math.max(0, run.hp - (dmg - blocked));
    run.stats.taken += dmg - blocked;
    c.events.push({ who: 'player', dmg: dmg - blocked, blocked, src: e.key });
    const thorns = (has(run, 'dornenweste') ? 3 : 0) + (c.pw.thorns || 0);
    if (thorns) loseHp(run, e, thorns, { thorns: true });
  }

  function runOp(run, op, up, target, playedBefore) {
    const c = run.combat;
    const v = val(op.v, up);
    const status = (e, s, n) => {
      if (s === 'bug') n += c.pw.bugBonus || 0;
      if (e.hp > 0 && n > 0) { e.st[s] += n; c.events.push({ who: e.key, status: s, v: n }); }
    };
    switch (op.k) {
      case 'dmg':
        for (let i = 0; i < (op.n || 1); i++) hitEnemy(run, target, playerDamage(c, v));
        break;
      case 'dmgAll': alive(c).forEach((e) => hitEnemy(run, e, playerDamage(c, v))); break;
      case 'dmgRandom':
        for (let i = 0; i < op.n; i++) {
          const pool = alive(c);
          if (pool.length) hitEnemy(run, pool[rint(c.rs, pool.length)], playerDamage(c, v));
        }
        break;
      case 'dmgRange': hitEnemy(run, target, playerDamage(c, range(c.rs, val(op.lo, up), val(op.hi, up)))); break;
      case 'dmgFromBlock': hitEnemy(run, target, playerDamage(c, c.block)); break;
      case 'dmgPerPlayed': hitEnemy(run, target, playerDamage(c, v + op.per * playedBefore)); break;
      case 'dmgStr': hitEnemy(run, target, playerDamage(c, v + c.st.str * (val(op.mult, up) - 1))); break;
      case 'dmgPerProm': hitEnemy(run, target, playerDamage(c, v * c.st.prom)); break;
      case 'dmgPerHand': hitEnemy(run, target, playerDamage(c, v * c.hand.length)); break;
      case 'dmgIfVuln': hitEnemy(run, target, playerDamage(c, v) * (target.st.vuln > 0 ? 2 : 1)); break;
      case 'bugBurst': loseHp(run, target, target.st.bug, { bug: true }); break;
      case 'block': c.block += v; c.events.push({ who: 'player', block: v }); break;
      case 'blockDouble': c.events.push({ who: 'player', block: c.block }); c.block *= 2; break;
      case 'draw': drawCards(c, v); break;
      case 'energy': c.energy += v; break;
      case 'heal': c.events.push({ who: 'player', heal: heal(run, v) }); break;
      case 'selfDmg': run.hp = Math.max(0, run.hp - v); c.events.push({ who: 'player', dmg: v, blocked: 0 }); break;
      case 'self': c.st[op.s] += v; c.events.push({ who: 'player', status: op.s, v }); break;
      case 'foe': status(target, op.s, v); break;
      case 'foeAll': alive(c).forEach((e) => status(e, op.s, v)); break;
      case 'doubleBug': if (target.hp > 0 && target.st.bug > 0) { c.events.push({ who: target.key, status: 'bug', v: target.st.bug }); target.st.bug *= 2; } break;
      case 'dmgAllPerProm': alive(c).forEach((e) => hitEnemy(run, e, playerDamage(c, v * c.st.prom))); break;
      case 'doubleProm': c.events.push({ who: 'player', status: 'prom', v: c.st.prom }); c.st.prom *= 2; break;
      case 'dmgPerBug': hitEnemy(run, target, playerDamage(c, Math.floor(v * target.st.bug))); break;
      case 'doubleNext': c.double = true; c.events.push({ who: 'player', power: true }); break;
      case 'goldOnKill': if (target.hp <= 0) { c.bounty += v; c.events.push({ who: 'player', gold: v }); } break;
      case 'power': c.pw[op.p] = (c.pw[op.p] || 0) + v; c.events.push({ who: 'player', power: true }); break;
      default: throw new Error('Unbekannter Effekt: ' + op.k);
    }
  }

  // Erst prüfen, dann bezahlen. Die Karte liegt während der Auflösung in "limbo".
  function canPlay(run, handIdx) {
    const c = run.combat;
    const card = c && !c.over && c.phase === 'player' && c.hand[handIdx];
    return !!card && c.energy >= cardCost(c, card);
  }
  function playCard(run, handIdx, targetKey) {
    const c = run.combat;
    if (!canPlay(run, handIdx)) return false;
    const card = c.hand[handIdx];
    const def = D.CARDS[card.id];
    let target = null;
    if (def.target) {
      const pool = alive(c);
      target = targetKey == null ? (pool.length === 1 ? pool[0] : null) : pool.find((e) => e.key === targetKey);
      if (!target) return false;
    }
    c.energy -= cardCost(c, card);
    c.freeCard = false;
    c.hand.splice(handIdx, 1);
    c.limbo.push(card);
    if (def.type === 'atk' && c.whet) { c.bonus = 8; c.whet = false; }
    if (def.type === 'atk' && c.double) { c.mult = 2; c.double = false; }
    const playedBefore = c.played;
    for (const op of def.ops) runOp(run, op, card.up, target, playedBefore);
    c.bonus = 0;
    c.mult = 1;
    if (def.type === 'skill' && c.pw.onSkillBlock) { c.block += c.pw.onSkillBlock; c.events.push({ who: 'player', block: c.pw.onSkillBlock }); }
    if (c.pw.onPlayDmg && alive(c).length) { const pool = alive(c); hitEnemy(run, pool[rint(c.rs, pool.length)], c.pw.onPlayDmg); }
    c.played++;
    run.stats.played++;
    c.limbo.pop();
    (def.exhaust || def.type === 'power' ? c.exhaust : c.discard).push(card);
    checkEnd(run);
    return true;
  }

  // Gegnerphase in Schritten, damit die Oberfläche jeden Gegner einzeln zeigen kann.
  function beginEnemyPhase(run) {
    const c = run.combat;
    if (!c || c.over || c.phase !== 'player') return false;
    c.discard.push(...c.hand);
    c.hand = [];
    if (!c.pw.promKeep) c.st.prom = Math.max(0, c.st.prom - 1);
    c.st.weak = Math.max(0, c.st.weak - 1);
    c.st.vuln = Math.max(0, c.st.vuln - 1);
    c.phase = 'enemy';
    c.ei = 0;
    return true;
  }
  function enemyAct(run, e) {
    const c = run.combat;
    e.block = 0;
    if (e.st.bug > 0) {
      const n = e.st.bug;
      if (!c.pw.bugKeep) e.st.bug--;
      loseHp(run, e, n, { bug: true });
      if (e.hp <= 0) return;
    }
    const m = intent(e);
    if (m.block) { e.block += m.block; c.events.push({ who: e.key, block: m.block }); }
    if (m.dmg) {
      const d = enemyDamage(run, e, m);
      for (let i = 0; i < (m.times || 1) && e.hp > 0 && run.hp > 0; i++) hitPlayer(run, d, e);
      if (run.hp <= 0) c.killer = e.name;
    }
    if (m.str) { e.st.str += m.str; c.events.push({ who: e.key, status: 'str', v: m.str }); }
    if (m.weak) { c.st.weak += m.weak; c.events.push({ who: 'player', status: 'weak', v: m.weak }); }
    if (m.vuln) { c.st.vuln += m.vuln; c.events.push({ who: 'player', status: 'vuln', v: m.vuln }); }
    e.st.weak = Math.max(0, e.st.weak - 1);
    e.st.vuln = Math.max(0, e.st.vuln - 1);
    e.mi = (e.mi + 1) % D.ENEMIES[e.id].moves.length;
  }
  // Lässt den nächsten lebenden Gegner handeln; sind alle durch, beginnt dein Zug. true = weiter aufrufen.
  function stepEnemy(run) {
    const c = run.combat;
    if (!c || c.phase !== 'enemy') return false;
    while (c.ei < c.enemies.length && c.enemies[c.ei].hp <= 0) c.ei++;
    if (c.ei < c.enemies.length) {
      enemyAct(run, c.enemies[c.ei++]);
      return !checkEnd(run); // der Zugwechsel folgt im nächsten Schritt
    }
    if (!checkEnd(run)) startTurn(run);
    return false;
  }
  function endTurn(run) {
    if (!beginEnemyPhase(run)) return false;
    while (stepEnemy(run));
    return true;
  }

  function checkEnd(run) {
    const c = run.combat;
    if (c.over) return true;
    if (run.hp <= 0 && has(run, 'phoenix') && !run.phoenix) {
      run.phoenix = true;
      run.hp = Math.max(1, Math.floor(run.maxHp * 0.3));
      c.killer = null;
      c.events.push({ who: 'player', revive: true, heal: run.hp });
    }
    if (run.hp <= 0) {
      c.over = 'lose'; c.phase = 'over';
      run.phase = 'dead';
      run.cause = c.killer || 'die eigene Karte';
      return true;
    }
    if (alive(c).length) return false;
    c.over = 'win'; c.phase = 'over';
    run.kills += c.enemies.length;
    finishCombat(run);
    return true;
  }

  // ---------- Belohnungen ----------
  const RARITY = {
    fight: [['common', 62], ['uncommon', 32], ['rare', 6]],
    elite: [['common', 40], ['uncommon', 45], ['rare', 15]],
    boss: [['common', 0], ['uncommon', 50], ['rare', 50]],
    shop: [['common', 45], ['uncommon', 40], ['rare', 15]],
  };
  const cardPool = (run) => D.CARD_LIST.filter((x) => x.rarity !== 'start' && (x.owner === run.charId || x.owner === 'neutral'));
  function rollCards(r, run, n, kind) {
    const pool = cardPool(run);
    const picks = [];
    for (let guard = 0; picks.length < n && guard < 200; guard++) {
      const rarity = weighted(r, RARITY[kind]);
      const options = pool.filter((x) => x.rarity === rarity && !picks.includes(x.id));
      if (options.length) picks.push(options[rint(r, options.length)].id);
    }
    return picks;
  }
  function rollRelic(r, run) {
    const pool = Object.keys(D.RELICS).filter((id) => !D.RELICS[id].starter && !D.RELICS[id].boss && !has(run, id));
    return pool.length ? pool[rint(r, pool.length)] : null;
  }

  function finishCombat(run) {
    const c = run.combat;
    const r = rngFor(run.seed, 'reward', run.act, run.floor);
    let healed = 0;
    if (has(run, 'kaugummi')) healed += heal(run, 4);
    if (has(run, 'truckerkappe')) healed += heal(run, 6);
    if (c.type !== 'fight' && has(run, 'banner')) { run.maxHp += 5; run.hp += 5; }
    if (c.type === 'boss' && run.act === D.ACTS.length - 1) { advance(run); return; }
    let gold = c.type === 'boss' ? range(r, 55, 70) : c.type === 'elite' ? range(r, 30, 40) : range(r, 12, 20);
    if (has(run, 'kette')) gold = 0;
    gold += c.bounty;
    if (has(run, 'gluecksrappen')) gold += 12;
    let relic = null;
    if (c.type === 'elite') {
      relic = rollRelic(r, run);
      if (relic) gainRelic(run, relic); else gold += 40;
    }
    if (c.type === 'boss') healed += heal(run, Math.floor(run.maxHp / 2));
    run.gold += gold;
    let potion = null;
    if (run.potions.length < POTION_SLOTS && r() < (c.type === 'fight' ? 0.4 : 0.7)) { potion = rollPotion(r); run.potions.push(potion); }
    run.reward = { title: c.type === 'boss' ? 'Boss bezwungen!' : 'Sieg!', gold, relic, potion, healed, cards: rollCards(r, run, 3, c.type) };
    run.phase = 'reward';
  }

  // ---------- Tränke ----------
  const POTION_SLOTS = 3;
  const rollPotion = (r) => { const ids = Object.keys(D.POTIONS); return ids[rint(r, ids.length)]; };
  function canUsePotion(run, idx) {
    const def = D.POTIONS[run.potions[idx]];
    if (!def) return false;
    const c = run.combat;
    const inFight = run.phase === 'combat' && c && !c.over && c.phase === 'player';
    return inFight || (def.anytime && run.phase !== 'dead' && run.phase !== 'won' && run.phase !== 'combat');
  }
  function usePotion(run, idx) {
    if (!canUsePotion(run, idx)) return false;
    const def = D.POTIONS[run.potions[idx]];
    run.potions.splice(idx, 1);
    const c = run.phase === 'combat' ? run.combat : null;
    for (const op of def.ops) {
      if (op.k === 'heal') { const n = heal(run, op.v); if (c) c.events.push({ who: 'player', heal: n }); }
      else if (!c) continue;
      else if (op.k === 'dmgAll') alive(c).forEach((e) => hitEnemy(run, e, op.v));
      else if (op.k === 'block') { c.block += op.v; c.events.push({ who: 'player', block: op.v }); }
      else if (op.k === 'energy') c.energy += op.v;
      else if (op.k === 'draw') drawCards(c, op.v);
      else if (op.k === 'self') { c.st[op.s] += op.v; c.events.push({ who: 'player', status: op.s, v: op.v }); }
      else if (op.k === 'foeAll') alive(c).forEach((e) => { e.st[op.s] += op.v; c.events.push({ who: e.key, status: op.s, v: op.v }); });
    }
    if (c) checkEnd(run);
    return true;
  }
  function buyPotion(run, idx) {
    const item = run.phase === 'shop' && run.shop.potions[idx];
    if (!item || item.sold || run.gold < item.price || run.potions.length >= POTION_SLOTS) return false;
    run.gold -= item.price; item.sold = true; run.potions.push(item.id);
    return true;
  }

  function takeReward(run, idx) { // idx null = überspringen
    if (run.phase !== 'reward') return false;
    if (idx != null) {
      const id = run.reward.cards[idx];
      if (!id) return false;
      addCard(run, id);
    }
    advance(run);
    return true;
  }

  // ---------- Rast ----------
  const restHealAmount = (run) => has(run, 'fass') ? 0 : Math.floor(run.maxHp * (run.level >= 4 ? 0.25 : 0.3)) + (has(run, 'proviant') ? 15 : 0);
  function restHeal(run) {
    if (run.phase !== 'rest' || restHealAmount(run) <= 0) return false;
    heal(run, restHealAmount(run));
    advance(run);
    return true;
  }
  function restLeave(run) { // weiterziehen, ohne etwas zu tun
    if (run.phase !== 'rest') return false;
    advance(run);
    return true;
  }
  function restUpgrade(run, uid) {
    const card = run.deck.find((x) => x.uid === uid);
    if (run.phase !== 'rest' || !card || card.up) return false;
    card.up = true;
    advance(run);
    return true;
  }

  // ---------- Händler ----------
  const PRICE = { common: 45, uncommon: 70, rare: 110 };
  function makeShop(run) {
    const r = rngFor(run.seed, 'shop', run.act, run.floor);
    const k = has(run, 'feilscher') ? 0.8 : 1;
    const relic = rollRelic(r, run);
    return {
      cards: rollCards(r, run, 4, 'shop').map((id) => ({ id, price: Math.round((PRICE[D.CARDS[id].rarity] + range(r, -5, 5)) * k), sold: false })),
      relic: relic && { id: relic, price: Math.round((130 + range(r, -10, 10)) * k), sold: false },
      potions: [0, 1].map(() => ({ id: rollPotion(r), price: Math.round((38 + range(r, -4, 6)) * k), sold: false })),
      removePrice: Math.round(60 * k), removed: false,
    };
  }
  function buyCard(run, idx) {
    const item = run.phase === 'shop' && run.shop.cards[idx];
    if (!item || item.sold || run.gold < item.price) return false;
    run.gold -= item.price; item.sold = true; addCard(run, item.id);
    return true;
  }
  function buyRelic(run) {
    const item = run.phase === 'shop' && run.shop.relic;
    if (!item || item.sold || run.gold < item.price) return false;
    run.gold -= item.price; item.sold = true; gainRelic(run, item.id);
    return true;
  }
  function removeCard(run, uid) {
    const s = run.phase === 'shop' && run.shop;
    const i = run.deck.findIndex((x) => x.uid === uid);
    if (!s || s.removed || run.gold < s.removePrice || i < 0 || run.deck.length <= 5) return false;
    run.gold -= s.removePrice; s.removed = true; run.deck.splice(i, 1);
    return true;
  }
  function leaveShop(run) {
    if (run.phase !== 'shop') return false;
    advance(run);
    return true;
  }

  // ---------- Ereignisse ----------
  const eventDef = (run) => run.event.custom || D.EVENTS.find((x) => x.id === run.event.id);
  // Auswahl zu Beginn: beim Start eine von drei Gaben, zu Beginn von Akt 2 und 3 eines von drei Boss-Artefakten.
  function startChoice(run, kind) {
    if (kind) run.pendingChoice = kind;
    const r = rngFor(run.seed, 'choice', run.act);
    let custom;
    if (run.pendingChoice === 'start') {
      custom = { title: 'Eine Runde aufs Haus', icon: 'mug', text: 'Bevor es losgeht, schiebt dir der Wirt etwas über den Tresen. „Geht aufs Haus. Nimm eins, die anderen gehören mir.“', choices: shuffle(r, D.BOONS.slice()).slice(0, 3) };
    } else if (run.pendingChoice === 'act') {
      const ids = shuffle(r, Object.keys(D.RELICS).filter((id) => D.RELICS[id].boss && !has(run, id))).slice(0, 3);
      if (!ids.length) { run.pendingChoice = null; return false; }
      custom = { title: 'Beute des Bosses', icon: 'crown', text: 'Im Nachlass des Bosses liegen drei mächtige Artefakte. Du kannst nur eines tragen, und jedes hat seinen Preis.', choices: ids.map((id) => ({ label: D.RELICS[id].name, hint: D.RELICS[id].desc, ops: [{ k: 'relicId', id }] })) };
    } else return false;
    run.event = { custom, done: false, lines: [], stay: true };
    run.phase = 'event';
    return true;
  }
  function eventChoiceOk(run, choice) {
    return run.gold >= (choice.gold || 0) && run.hp > (choice.hp || 0);
  }
  function chooseEvent(run, idx) {
    if (run.phase !== 'event' || run.event.done) return false;
    const choice = eventDef(run).choices[idx];
    if (!choice || !eventChoiceOk(run, choice)) return false;
    const r = rngFor(run.seed, 'eventroll', run.act, run.floor, idx);
    const lines = run.event.lines;
    if (choice.gold) { run.gold -= choice.gold; lines.push(`−${choice.gold} Gold`); }
    if (choice.hp) { run.hp -= choice.hp; lines.push(`−${choice.hp} LP`); }
    for (const op of choice.ops || []) {
      if (op.k === 'gold') { run.gold += op.v; lines.push(`+${op.v} Gold`); }
      else if (op.k === 'heal') lines.push(`+${heal(run, op.v)} LP geheilt`);
      else if (op.k === 'maxHp') { run.maxHp = Math.max(10, run.maxHp + op.v); run.hp = Math.max(1, Math.min(run.maxHp, run.hp + Math.max(0, op.v))); lines.push(`${op.v > 0 ? '+' : '−'}${Math.abs(op.v)} maximale LP`); }
      else if (op.k === 'relic') {
        const id = rollRelic(r, run);
        if (id) { gainRelic(run, id); lines.push(`Artefakt: ${D.RELICS[id].name} – ${D.RELICS[id].desc}`); } else { run.gold += 50; lines.push('+50 Gold'); }
      } else if (op.k === 'card') {
        const options = cardPool(run).filter((x) => x.rarity === op.rarity);
        const id = options[rint(r, options.length)].id;
        addCard(run, id);
        lines.push(`Neue Karte: ${D.CARDS[id].name}`);
      } else if (op.k === 'upgrade') {
        for (let i = 0; i < op.v; i++) {
          const options = run.deck.filter((x) => !x.up);
          if (!options.length) break;
          const card = options[rint(r, options.length)];
          card.up = true;
          lines.push(`Verbessert: ${D.CARDS[card.id].name}+`);
        }
      } else if (op.k === 'removeBasic') {
        const options = run.deck.filter((x) => D.CARDS[x.id].rarity === 'start' && D.CARDS[x.id].owner === 'neutral');
        if (options.length && run.deck.length > 5) {
          const card = options[rint(r, options.length)];
          run.deck.splice(run.deck.indexOf(card), 1);
          lines.push(`Entfernt: ${D.CARDS[card.id].name}`);
        } else lines.push('Nichts zu entfernen.');
      } else if (op.k === 'relicId') {
        gainRelic(run, op.id);
        lines.push(`Artefakt: ${D.RELICS[op.id].name} – ${D.RELICS[op.id].desc}`);
      } else if (op.k === 'gamble') {
        if (r() < op.chance) { run.gold += op.win; lines.push(`Gewonnen! +${op.win} Gold`); } else lines.push('Verloren. Die Kobolde kichern.');
      }
    }
    if (!lines.length) lines.push('Du ziehst weiter.');
    run.event.done = true;
    if (run.event.stay) run.pendingChoice = null; // gewählt ist gewählt, auch nach dem Neuladen
    return true;
  }
  function leaveEvent(run) {
    if (run.phase !== 'event' || !run.event.done) return false;
    if (run.event.stay) { run.event = null; run.phase = 'map'; return true; }
    advance(run);
    return true;
  }

  // ---------- Speichern ----------
  // Karte, Belohnung, Laden, Rast und Ereignisse werden genau so gesichert. Im Kampf gilt der Stand
  // direkt vor dem Raum: Nach dem Neuladen beginnt derselbe Kampf von vorn (gleiche Gegner, gleiches Mischen).
  const RESTORABLE = ['map', 'reward', 'shop', 'rest', 'event'];
  function serialize(run) {
    const { combat, resumeSave, counted, ...rest } = run;
    if (rest.phase !== 'reward') delete rest.reward;
    if (rest.phase !== 'shop') delete rest.shop;
    if (rest.phase !== 'event') delete rest.event;
    return JSON.stringify(rest);
  }
  function saveState(run) {
    if (run.phase === 'combat') return run.resumeSave || null;
    if (RESTORABLE.includes(run.phase)) return serialize(run);
    return null; // tot oder gewonnen: nichts zu sichern
  }
  function loadRun(raw) {
    const d = typeof raw === 'string' ? JSON.parse(raw) : raw;
    if (!d || typeof d !== 'object') throw new Error('Kein gültiger Spielstand');
    if (Math.floor(Number(d.version)) !== SAVE_VERSION) throw new Error('Unbekannte Spielstand-Version');
    const ch = D.CHARACTERS[d.charId];
    const int = (v, lo, hi) => Number.isInteger(v) && v >= lo && v <= hi;
    if (!ch || !int(d.act, 0, D.ACTS.length - 1) || !int(d.floor, 0, D.FLOORS_PER_ACT - 1)) throw new Error('Spielstand beschädigt');
    if (!int(d.maxHp, 1, 9999) || !int(d.hp, 1, d.maxHp) || !int(d.gold, 0, 1e9) || !Array.isArray(d.deck)) throw new Error('Spielstand beschädigt');
    const run = newRun(d.charId, String(d.seed), int(d.level, 0, MAX_LEVEL) ? d.level : 0);
    Object.assign(run, { hp: d.hp, maxHp: d.maxHp, gold: d.gold, act: d.act, floor: d.floor, kills: int(d.kills, 0, 1e6) ? d.kills : 0, phoenix: !!d.phoenix });
    if (Array.isArray(d.potions)) run.potions = d.potions.filter((id) => D.POTIONS[id]).slice(0, POTION_SLOTS);
    const inRoom = ['reward', 'shop', 'rest', 'event'].includes(d.phase);
    if (Array.isArray(d.path) && (d.path.length === d.floor || (inRoom && d.path.length === d.floor + 1)) && d.path.every((v, f) => int(v, 0, actMap(run).rows[f].length - 1))) run.path = d.path.slice();
    for (const k of Object.keys(run.stats)) if (d.stats && int(d.stats[k], 0, 1e9)) run.stats[k] = d.stats[k];
    run.deck = []; run.nextUid = 1;
    for (const card of d.deck) if (card && D.CARDS[card.id]) addCard(run, card.id, !!card.up);
    if (run.deck.length < 1) throw new Error('Spielstand beschädigt');
    run.relics = [...new Set((Array.isArray(d.relics) ? d.relics : []).filter((id) => D.RELICS[id]))];
    const plain = (o) => o && typeof o === 'object' && !Array.isArray(o);
    if (d.phase === 'reward' && plain(d.reward) && Array.isArray(d.reward.cards)) {
      run.reward = { ...d.reward, cards: d.reward.cards.filter((id) => D.CARDS[id]) };
      run.phase = 'reward';
    } else if (d.phase === 'shop' && plain(d.shop) && Array.isArray(d.shop.cards) && Array.isArray(d.shop.potions)) {
      run.shop = { ...d.shop, cards: d.shop.cards.filter((it) => it && D.CARDS[it.id]), potions: d.shop.potions.filter((it) => it && D.POTIONS[it.id]), relic: d.shop.relic && D.RELICS[d.shop.relic.id] ? d.shop.relic : null };
      run.phase = 'shop';
    } else if (d.phase === 'rest') {
      run.phase = 'rest';
    } else if (d.phase === 'event' && plain(d.event) && (d.event.custom || D.EVENTS.some((x) => x.id === d.event.id))) {
      run.event = { ...d.event, lines: Array.isArray(d.event.lines) ? d.event.lines : [] };
      run.pendingChoice = d.pendingChoice || null;
      run.phase = 'event';
    } else if (d.pendingChoice === 'start' || d.pendingChoice === 'act') startChoice(run, d.pendingChoice);
    else if (d.phase === 'map' && int(d.resume, 0, 9)) chooseNode(run, d.resume); // mitten im Kampf geladen: Kampf neu beginnen
    return run;
  }

  // ---------- Kartentext ----------
  // Mit Kampfzustand c werden Schadenswerte ausgerechnet und als [+12] / [-4] markiert.
  function describe(card, c) {
    const def = D.CARDS[card.id];
    const S = D.STATUS;
    const up = card.up;
    const dv = (base) => {
      if (!c) return String(base);
      const d = playerDamage(c, base);
      return d > base ? `[+${d}]` : d < base ? `[-${d}]` : String(d);
    };
    const parts = def.ops.map((op) => {
      const v = val(op.v, up);
      switch (op.k) {
        case 'dmg': return op.n > 1 ? `${op.n}× ${dv(v)} Schaden.` : `${dv(v)} Schaden.`;
        case 'dmgAll': return `${dv(v)} Schaden an ALLEN Gegnern.`;
        case 'dmgRandom': return `${op.n}× ${dv(v)} Schaden an zufälligen Gegnern.`;
        case 'dmgRange': return `${dv(val(op.lo, up))}–${dv(val(op.hi, up))} Schaden (zufällig).`;
        case 'dmgFromBlock': return c ? `${dv(c.block)} Schaden (dein Block).` : 'Schaden in Höhe deines Blocks.';
        case 'dmgPerPlayed': return c ? `${dv(v + op.per * c.played)} Schaden (+${op.per} je zuvor gespielter Karte).` : `${v} Schaden, +${op.per} je zuvor in diesem Zug gespielter Karte.`;
        case 'dmgStr': return `${c ? dv(v + c.st.str * (val(op.mult, up) - 1)) : v} Schaden. Wut zählt ${val(op.mult, up)}-fach.`;
        case 'dmgPerProm': return c ? `${dv(v * c.st.prom)} Schaden (${v} je Promille).` : `${v} Schaden je Promille.`;
        case 'dmgPerHand': return c ? `${dv(v * Math.max(0, c.hand.length - 1))} Schaden (${v} je übriger Handkarte).` : `${v} Schaden je übriger Handkarte.`;
        case 'dmgIfVuln': return `${dv(v)} Schaden. Doppelt gegen Angeschlagen.`;
        case 'bugBurst': return 'Gegner verliert sofort LP in Höhe seiner Käfer.';
        case 'block': return `${v} Block.`;
        case 'blockDouble': return 'Verdopple deinen Block.';
        case 'draw': return `Ziehe ${v} ${v === 1 ? 'Karte' : 'Karten'}.`;
        case 'energy': return `+${v} Energie.`;
        case 'heal': return `Heile ${v} LP.`;
        case 'selfDmg': return `Verliere ${v} LP.`;
        case 'self': return `+${v} ${S[op.s].name}.`;
        case 'foe': return `${v} ${S[op.s].name}.`;
        case 'foeAll': return `${v} ${S[op.s].name} auf ALLE Gegner.`;
        case 'doubleBug': return 'Verdopple die Käfer des Gegners.';
        case 'dmgAllPerProm': return c ? `${dv(v * c.st.prom)} Schaden an ALLEN (${v} je Promille).` : `${v} Schaden je Promille an ALLEN Gegnern.`;
        case 'doubleProm': return 'Verdopple deine Promille.';
        case 'dmgPerBug': return c ? `Schaden: Käfer des Gegners × ${String(v).replace('.', ',')}.` : `Schaden in Höhe der Käfer des Gegners × ${String(v).replace('.', ',')}.`;
        case 'doubleNext': return 'Dein nächster Angriff macht doppelten Schaden.';
        case 'goldOnKill': return `Tötet das: +${v} Gold.`;
        case 'power': return {
          blockPerTurn: `Zugbeginn: ${v} Block.`, drawPerTurn: `Zugbeginn: ziehe ${v} Karte mehr.`,
          energyPerTurn: `Zugbeginn: +${v} Energie.`, strPerTurn: `Zugbeginn: +${v} Wut.`,
          promPerTurn: `Zugbeginn: +${v} Promille.`, bugPerTurn: `Zugbeginn: ${v} Käfer auf alle Gegner.`,
          keepBlock: 'Dein Block verfällt nicht mehr.', thorns: `Wer dich trifft, verliert ${v} LP.`, promKeep: 'Promille sinken nicht mehr.',
          onSkillBlock: `Jede Fertigkeit gibt ${v} Block.`, onPlayDmg: `Jede gespielte Karte: ${v} Schaden an einem zufälligen Gegner.`,
          bugKeep: 'Käfer werden nicht mehr weniger.', bugBonus: `Du verteilst immer ${v} Käfer mehr.`, vulnBonus: 'Angeschlagene Gegner erleiden 75 % statt 50 % mehr Schaden.',
        }[op.p];
        default: return '';
      }
    });
    if (def.exhaust) parts.push('Einmalig.');
    return parts.join(' ');
  }

  // Jede Karteninstanz liegt in genau einer Zone (Testhilfe).
  const zoneUids = (c) => [...c.draw, ...c.hand, ...c.discard, ...c.exhaust, ...c.limbo].map((x) => x.uid);

  return {
    SAVE_VERSION, MAX_LEVEL, saveState, rngFor, shuffle, val, newRun, actMap, mapOptions, chooseNode, floorNumber, intent, alive, enemyDamage,
    startChoice, canUsePotion, usePotion, buyPotion, POTION_SLOTS,
    cardCost, canPlay, playCard, endTurn, beginEnemyPhase, stepEnemy, playerDamage, takeReward, restHeal, restHealAmount,
    restUpgrade, restLeave, buyCard, buyRelic, removeCard, leaveShop, eventDef, eventChoiceOk, chooseEvent, leaveEvent,
    serialize, loadRun, describe, zoneUids,
  };
})();

if (typeof module !== 'undefined') module.exports = Engine;
