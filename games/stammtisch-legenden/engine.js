// Stammtisch-Legenden – Regelwerk ohne DOM. Läuft im Browser und in Node (Tests).
const Engine = (() => {
  const D = typeof module !== 'undefined' ? require('./data.js') : Data;
  const SAVE_VERSION = 1;
  const HAND_SIZE = 5;
  const HAND_CAP = 10;
  const BASE_ENERGY = 3;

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

  const val = (x, up) => (Array.isArray(x) ? x[up ? 1 : 0] : x);
  const has = (run, relic) => run.relics.includes(relic);

  // ---------- Lauf ----------
  function newRun(charId, seed) {
    const ch = D.CHARACTERS[charId];
    const run = {
      version: SAVE_VERSION, seed: String(seed), charId,
      hp: ch.hp, maxHp: ch.hp, gold: 50, deck: [], relics: [ch.relic],
      act: 0, floor: 0, nextUid: 1, phase: 'map', kills: 0, combat: null,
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
  }
  function heal(run, n) {
    const before = run.hp;
    run.hp = Math.min(run.maxHp, run.hp + n);
    return run.hp - before;
  }
  const floorNumber = (run) => run.act * D.FLOORS_PER_ACT + run.floor + 1;

  // Optionen der aktuellen Etappe – rein aus Seed + Position, also nach dem Laden identisch.
  function mapOptions(run) {
    const r = rngFor(run.seed, 'map', run.act, run.floor);
    const act = D.ACTS[run.act];
    if (run.floor === 6) return [{ type: 'boss', enc: act.boss }];
    if (run.floor === 5) return [{ type: 'rest' }, { type: 'shop' }];
    const encs = shuffle(r, act.encounters.slice());
    if (run.floor === 0) return [{ type: 'fight', enc: encs[0] }, { type: 'fight', enc: encs[1] }];
    const opts = [{ type: 'fight', enc: encs[0] }];
    const table = [['fight', 30], ['rest', 20], ['shop', 16], ['treasure', 12]];
    if (run.floor >= 2) table.push(['elite', 22]);
    let fights = 1;
    while (opts.length < 3) {
      const type = weighted(r, table);
      if (type === 'fight') opts.push({ type, enc: encs[fights++] });
      else if (opts.some((o) => o.type === type)) continue;
      else if (type === 'elite') opts.push({ type, enc: act.elites[rint(r, act.elites.length)] });
      else opts.push({ type });
    }
    return opts;
  }

  function chooseNode(run, idx) {
    if (run.phase !== 'map') return false;
    const opt = mapOptions(run)[idx];
    if (!opt) return false;
    if (opt.enc) startCombat(run, opt);
    else if (opt.type === 'rest') run.phase = 'rest';
    else if (opt.type === 'shop') { run.shop = makeShop(run); run.phase = 'shop'; }
    else if (opt.type === 'treasure') {
      const r = rngFor(run.seed, 'treasure', run.act, run.floor);
      const gold = range(r, 25, 40);
      run.gold += gold;
      const relic = rollRelic(r, run);
      if (relic) gainRelic(run, relic);
      run.reward = { title: 'Fundsache', gold, relic, cards: [] };
      run.phase = 'reward';
    }
    return true;
  }

  function advance(run) {
    run.reward = null; run.shop = null; run.combat = null;
    run.floor++;
    if (run.floor >= D.FLOORS_PER_ACT) { run.floor = 0; run.act++; }
    run.phase = run.act >= D.ACTS.length ? 'won' : 'map';
  }

  // ---------- Kampf ----------
  function makeEnemy(id, r, key) {
    const def = D.ENEMIES[id];
    const hp = range(r, def.hp[0], def.hp[1]);
    return {
      key, id, name: def.name, icon: def.icon, hp, maxHp: hp, block: 0,
      st: { str: 0, weak: 0, vuln: 0, bug: 0 },
      mi: def.moves.length > 3 ? 0 : rint(r, def.moves.length), // Bosse starten immer gleich
    };
  }
  const intent = (enemy) => D.ENEMIES[enemy.id].moves[enemy.mi];
  const alive = (c) => c.enemies.filter((e) => e.hp > 0);

  function startCombat(run, opt) {
    const ra = rngFor(run.seed, 'ai', run.act, run.floor);
    const c = {
      type: opt.type, turn: 0, energy: 0, block: 0, played: 0, freeCard: false,
      st: { str: 0, prom: 0, weak: 0, vuln: 0 }, pw: {},
      draw: shuffle(rngFor(run.seed, 'deck', run.act, run.floor), run.deck.map((x) => ({ ...x }))),
      hand: [], discard: [], exhaust: [], limbo: [],
      enemies: opt.enc.map((id, i) => makeEnemy(id, ra, i)),
      rs: rngFor(run.seed, 'shuffle', run.act, run.floor),
      events: [], log: [], over: null,
    };
    run.combat = c;
    run.phase = 'combat';
    if (has(run, 'hantel')) c.st.str += 1;
    if (has(run, 'sonnenbrille')) c.enemies.forEach((e) => (e.st.vuln += 1));
    if (has(run, 'laptop')) c.enemies.forEach((e) => (e.st.bug += 3));
    startTurn(run);
  }

  function startTurn(run) {
    const c = run.combat;
    c.turn++;
    c.played = 0;
    c.block = c.pw.blockPerTurn || 0;
    c.energy = BASE_ENERGY + (c.pw.energyPerTurn || 0);
    if (has(run, 'energydrink') && c.turn === 1) c.energy++;
    if (has(run, 'thermoskanne') && c.turn % 3 === 0) c.energy++;
    if (has(run, 'sackmesser')) c.block += 3;
    if (has(run, 'bierdeckel') && c.turn === 1) c.block += 6;
    if (has(run, 'pflaster') && run.hp * 2 < run.maxHp) c.block += 4;
    c.st.str += c.pw.strPerTurn || 0;
    c.st.prom += (c.pw.promPerTurn || 0) + (has(run, 'bierkrug') ? 1 : 0);
    if (c.pw.bugPerTurn) alive(c).forEach((e) => (e.st.bug += c.pw.bugPerTurn));
    c.freeCard = has(run, 'terminkalender');
    drawCards(c, HAND_SIZE + (c.pw.drawPerTurn || 0) + (has(run, 'notizbuch') && c.turn === 1 ? 2 : 0));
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
    let d = base + c.st.str + c.st.prom;
    if (c.st.weak > 0) d = Math.floor(d * 0.75);
    return Math.max(0, d);
  }
  function hitEnemy(c, e, dmg) {
    if (e.hp <= 0) return;
    if (e.st.vuln > 0) dmg = Math.floor(dmg * 1.5);
    const blocked = Math.min(e.block, dmg);
    e.block -= blocked;
    e.hp = Math.max(0, e.hp - (dmg - blocked));
    c.events.push({ who: e.key, dmg: dmg - blocked, blocked });
  }
  function hitPlayer(run, dmg, src) {
    const c = run.combat;
    if (c.st.vuln > 0) dmg = Math.floor(dmg * 1.5);
    const blocked = Math.min(c.block, dmg);
    c.block -= blocked;
    run.hp = Math.max(0, run.hp - (dmg - blocked));
    c.events.push({ who: 'player', dmg: dmg - blocked, blocked, src });
  }

  function runOp(run, op, up, target, playedBefore) {
    const c = run.combat;
    const v = val(op.v, up);
    switch (op.k) {
      case 'dmg':
        for (let i = 0; i < (op.n || 1); i++) hitEnemy(c, target, playerDamage(c, v));
        break;
      case 'dmgAll': alive(c).forEach((e) => hitEnemy(c, e, playerDamage(c, v))); break;
      case 'dmgRandom':
        for (let i = 0; i < op.n; i++) {
          const pool = alive(c);
          if (pool.length) hitEnemy(c, pool[rint(c.rs, pool.length)], playerDamage(c, v));
        }
        break;
      case 'dmgRange': hitEnemy(c, target, playerDamage(c, range(c.rs, val(op.lo, up), val(op.hi, up)))); break;
      case 'dmgFromBlock': hitEnemy(c, target, playerDamage(c, c.block)); break;
      case 'dmgPerPlayed': hitEnemy(c, target, playerDamage(c, v + op.per * playedBefore)); break;
      case 'block': c.block += v; break;
      case 'draw': drawCards(c, v); break;
      case 'energy': c.energy += v; break;
      case 'heal': c.events.push({ who: 'player', heal: heal(run, v) }); break;
      case 'selfDmg': run.hp = Math.max(0, run.hp - v); c.events.push({ who: 'player', dmg: v, blocked: 0 }); break;
      case 'self': c.st[op.s] += v; break;
      case 'foe': if (target.hp > 0) target.st[op.s] += v; break;
      case 'foeAll': alive(c).forEach((e) => (e.st[op.s] += v)); break;
      case 'doubleBug': if (target.hp > 0) target.st.bug *= 2; break;
      case 'power': c.pw[op.p] = (c.pw[op.p] || 0) + v; break;
      default: throw new Error('Unbekannter Effekt: ' + op.k);
    }
  }

  // Erst prüfen, dann bezahlen. Die Karte liegt während der Auflösung in "limbo".
  function canPlay(run, handIdx) {
    const c = run.combat;
    const card = c && !c.over && c.hand[handIdx];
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
    const playedBefore = c.played;
    for (const op of def.ops) runOp(run, op, card.up, target, playedBefore);
    c.played++;
    c.limbo.pop();
    (def.exhaust || def.type === 'power' ? c.exhaust : c.discard).push(card);
    c.log.push(`Du spielst ${def.name}.`);
    checkEnd(run);
    return true;
  }

  function endTurn(run) {
    const c = run.combat;
    if (!c || c.over) return false;
    c.discard.push(...c.hand);
    c.hand = [];
    c.st.prom = Math.max(0, c.st.prom - 1);
    c.st.weak = Math.max(0, c.st.weak - 1);
    c.st.vuln = Math.max(0, c.st.vuln - 1);
    for (const e of c.enemies) {
      if (e.hp <= 0) continue;
      e.block = 0;
      if (e.st.bug > 0) {
        e.hp = Math.max(0, e.hp - e.st.bug);
        c.events.push({ who: e.key, dmg: e.st.bug, blocked: 0, bug: true });
        e.st.bug--;
        if (e.hp <= 0) continue;
      }
      const m = intent(e);
      if (m.block) e.block += m.block;
      if (m.dmg) {
        let d = m.dmg + e.st.str;
        if (e.st.weak > 0) d = Math.floor(d * 0.75);
        for (let i = 0; i < (m.times || 1); i++) hitPlayer(run, d, e.key);
        c.log.push(`${e.name} greift an.`);
      }
      if (m.str) e.st.str += m.str;
      if (m.weak) c.st.weak += m.weak;
      if (m.vuln) c.st.vuln += m.vuln;
      e.st.weak = Math.max(0, e.st.weak - 1);
      e.st.vuln = Math.max(0, e.st.vuln - 1);
      e.mi = (e.mi + 1) % D.ENEMIES[e.id].moves.length;
      if (run.hp <= 0) { c.killer = e.name; break; }
    }
    if (!checkEnd(run)) startTurn(run);
    return true;
  }

  function checkEnd(run) {
    const c = run.combat;
    if (c.over) return true;
    if (run.hp <= 0) {
      c.over = 'lose';
      run.phase = 'dead';
      run.cause = c.killer || 'eigene Karte';
      return true;
    }
    if (alive(c).length) return false;
    c.over = 'win';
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
  function rollCards(r, run, n, kind) {
    const pool = D.CARD_LIST.filter((x) => x.rarity !== 'start' && (x.owner === run.charId || x.owner === 'neutral'));
    const picks = [];
    for (let guard = 0; picks.length < n && guard < 200; guard++) {
      const rarity = weighted(r, RARITY[kind]);
      const options = pool.filter((x) => x.rarity === rarity && !picks.includes(x.id));
      if (options.length) picks.push(options[rint(r, options.length)].id);
    }
    return picks;
  }
  function rollRelic(r, run) {
    const pool = Object.keys(D.RELICS).filter((id) => !D.RELICS[id].starter && !has(run, id));
    return pool.length ? pool[rint(r, pool.length)] : null;
  }

  function finishCombat(run) {
    const c = run.combat;
    const r = rngFor(run.seed, 'reward', run.act, run.floor);
    let healed = 0;
    if (has(run, 'kaugummi')) healed += heal(run, 4);
    if (has(run, 'truckerkappe')) healed += heal(run, 6);
    if (c.type === 'boss' && run.act === D.ACTS.length - 1) { advance(run); return; }
    let gold = c.type === 'boss' ? range(r, 55, 70) : c.type === 'elite' ? range(r, 30, 40) : range(r, 12, 20);
    if (has(run, 'gluecksrappen')) gold += 12;
    let relic = null;
    if (c.type !== 'fight') {
      relic = rollRelic(r, run);
      if (relic) gainRelic(run, relic); else gold += 40;
    }
    if (c.type === 'boss') healed += heal(run, Math.floor(run.maxHp / 2));
    run.gold += gold;
    run.reward = { title: 'Sieg!', gold, relic, healed, cards: rollCards(r, run, 3, c.type) };
    run.phase = 'reward';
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
  const restHealAmount = (run) => Math.floor(run.maxHp * 0.3);
  function restHeal(run) {
    if (run.phase !== 'rest') return false;
    heal(run, restHealAmount(run));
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

  // ---------- Laden ----------
  const PRICE = { common: 45, uncommon: 70, rare: 110 };
  function makeShop(run) {
    const r = rngFor(run.seed, 'shop', run.act, run.floor);
    const relic = rollRelic(r, run);
    return {
      cards: rollCards(r, run, 4, 'shop').map((id) => ({ id, price: PRICE[D.CARDS[id].rarity] + range(r, -5, 5), sold: false })),
      relic: relic && { id: relic, price: 130 + range(r, -10, 10), sold: false },
      removePrice: 60, removed: false,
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

  // ---------- Speichern: nur zwischen den Etappen (Phase "map") ----------
  function serialize(run) {
    const { combat, reward, shop, ...rest } = run;
    return JSON.stringify(rest);
  }
  function loadRun(raw) {
    const d = typeof raw === 'string' ? JSON.parse(raw) : raw;
    if (!d || typeof d !== 'object') throw new Error('Kein gültiger Spielstand');
    if (Math.floor(Number(d.version)) !== SAVE_VERSION) throw new Error('Unbekannte Spielstand-Version');
    const ch = D.CHARACTERS[d.charId];
    const int = (v, lo, hi) => Number.isInteger(v) && v >= lo && v <= hi;
    if (!ch || !int(d.act, 0, D.ACTS.length - 1) || !int(d.floor, 0, D.FLOORS_PER_ACT - 1)) throw new Error('Spielstand beschädigt');
    if (!int(d.maxHp, 1, 9999) || !int(d.hp, 1, d.maxHp) || !int(d.gold, 0, 1e9) || !Array.isArray(d.deck)) throw new Error('Spielstand beschädigt');
    const run = newRun(d.charId, String(d.seed));
    Object.assign(run, { hp: d.hp, maxHp: d.maxHp, gold: d.gold, act: d.act, floor: d.floor, kills: int(d.kills, 0, 1e6) ? d.kills : 0 });
    run.deck = []; run.nextUid = 1;
    for (const card of d.deck) if (card && D.CARDS[card.id]) addCard(run, card.id, !!card.up);
    if (run.deck.length < 1) throw new Error('Spielstand beschädigt');
    run.relics = [...new Set((Array.isArray(d.relics) ? d.relics : []).filter((id) => D.RELICS[id]))];
    return run;
  }

  // ---------- Kartentext ----------
  function describe(card) {
    const def = D.CARDS[card.id];
    const S = D.STATUS;
    const parts = def.ops.map((op) => {
      const v = val(op.v, card.up);
      switch (op.k) {
        case 'dmg': return op.n > 1 ? `${op.n}× ${v} Schaden.` : `${v} Schaden.`;
        case 'dmgAll': return `${v} Schaden an ALLEN Gegnern.`;
        case 'dmgRandom': return `${op.n}× ${v} Schaden an zufälligen Gegnern.`;
        case 'dmgRange': return `${val(op.lo, card.up)}–${val(op.hi, card.up)} Schaden (zufällig).`;
        case 'dmgFromBlock': return 'Schaden in Höhe deines Blocks.';
        case 'dmgPerPlayed': return `${v} Schaden, +${op.per} je zuvor in diesem Zug gespielter Karte.`;
        case 'block': return `${v} Block.`;
        case 'draw': return `Ziehe ${v} ${v === 1 ? 'Karte' : 'Karten'}.`;
        case 'energy': return `+${v} Energie.`;
        case 'heal': return `Heile ${v} LP.`;
        case 'selfDmg': return `Verliere ${v} LP.`;
        case 'self': return `+${v} ${S[op.s].name}.`;
        case 'foe': return `${v} ${S[op.s].name}.`;
        case 'foeAll': return `${v} ${S[op.s].name} auf ALLE Gegner.`;
        case 'doubleBug': return 'Verdopple die Käfer des Gegners.';
        case 'power': return {
          blockPerTurn: `Zugbeginn: ${v} Block.`, drawPerTurn: `Zugbeginn: ziehe ${v} Karte mehr.`,
          energyPerTurn: `Zugbeginn: +${v} Energie.`, strPerTurn: `Zugbeginn: +${v} Wut.`,
          promPerTurn: `Zugbeginn: +${v} Promille.`, bugPerTurn: `Zugbeginn: ${v} Käfer auf alle Gegner.`,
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
    SAVE_VERSION, rngFor, shuffle, val, newRun, mapOptions, chooseNode, floorNumber, intent, alive,
    cardCost, canPlay, playCard, endTurn, playerDamage, takeReward, restHeal, restHealAmount,
    restUpgrade, buyCard, buyRelic, removeCard, leaveShop, serialize, loadRun, describe, zoneUids,
  };
})();

if (typeof module !== 'undefined') module.exports = Engine;
