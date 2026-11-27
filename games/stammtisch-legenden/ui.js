// Stammtisch-Legenden – Oberfläche. Regeln: engine.js, Inhalte: data.js.
(() => {
  const E = Engine;
  const D = Data;
  const RUN_KEY = 'stammtisch.run';
  const PROFILE_KEY = 'stammtisch.profile';
  const app = document.getElementById('app');

  let run = null;
  let selected = null; // Index der gewählten Handkarte, die noch ein Ziel braucht
  let modal = null; // 'deck' | 'help' | 'upgrade' | 'remove'
  let profile = loadProfile();

  // ---------- Speichern ----------
  function store(key, value) {
    try {
      if (value == null) localStorage.removeItem(key); else localStorage.setItem(key, value);
    } catch { /* kein Speicher verfügbar: Spiel läuft trotzdem */ }
  }
  function read(key) {
    try { return localStorage.getItem(key); } catch { return null; }
  }
  function loadProfile() {
    const base = { version: 1, runs: 0, best: 0, wins: {} };
    try {
      const p = JSON.parse(read(PROFILE_KEY));
      if (p && p.version === 1) return { ...base, ...p, wins: { ...p.wins } };
    } catch { /* beschädigt: neu anfangen */ }
    return base;
  }
  function savedRun() {
    try { return E.loadRun(read(RUN_KEY)); } catch { return null; }
  }
  // Der Lauf wird nur zwischen den Etappen gesichert; ein Tod löscht ihn (Permadeath).
  function afterAction() {
    if (run && run.phase === 'map') store(RUN_KEY, E.serialize(run));
    if (run && (run.phase === 'dead' || run.phase === 'won') && !run.counted) {
      run.counted = true;
      store(RUN_KEY, null);
      profile.runs++;
      const reached = run.phase === 'won' ? D.ACTS.length * D.FLOORS_PER_ACT : E.floorNumber(run);
      profile.best = Math.max(profile.best, reached);
      if (run.phase === 'won') profile.wins[run.charId] = (profile.wins[run.charId] || 0) + 1;
      store(PROFILE_KEY, JSON.stringify(profile));
    }
    render();
  }

  // ---------- Figuren (SVG aus Merkmalen) ----------
  const LOOKS = {
    lukas: { h: 1.0, w: 1.2, hair: '#5a3a22', glasses: true, shirt: '#c8281e', emblem: 'cross', strong: true },
    jan: { h: 1.0, w: 1.25, hair: '#f0cf62', shirt: '#2f6fb5', belly: true, cheeks: true, item: '🍺' },
    felix: { h: 0.74, w: 0.92, hair: '#d9531e', glasses: true, shirt: '#2f7a4a', messy: true },
    jason: { h: 1.06, w: 0.8, hair: '#16161d', shirt: '#454a66', emblem: 'hoodie', item: '💻' },
    brian: { h: 1.03, w: 1.15, hair: '#7a4a25', shirt: '#a8322c', beard: true, cap: true, emblem: 'plaid' },
  };
  function portrait(id) {
    const L = LOOKS[id];
    const skin = '#f0c8a2';
    const cx = 50, ground = 126, r = 12;
    const legH = 32 * L.h, torsoH = 38 * L.h, tw = 28 * L.w;
    const legTop = ground - legH, top = legTop - torsoH, hy = top - r + 3;
    const arm = L.strong ? 10 : 7;
    let s = `<svg viewBox="0 0 100 130" aria-hidden="true">`;
    s += `<ellipse cx="${cx}" cy="${ground + 1}" rx="${tw * 0.8}" ry="3" fill="rgba(0,0,0,.35)"/>`;
    for (const dx of [-tw * 0.36, tw * 0.06]) {
      s += `<rect x="${cx + dx}" y="${legTop - 2}" width="${tw * 0.3}" height="${legH}" fill="#2b3350"/>`;
      s += `<rect x="${cx + dx - 1}" y="${ground - 4}" width="${tw * 0.3 + 3}" height="5" rx="2" fill="#1b1b1b"/>`;
    }
    for (const side of [-1, 1]) {
      const ax = cx + side * (tw / 2 + arm / 2 - 1) - arm / 2;
      s += `<rect x="${ax}" y="${top + 2}" width="${arm}" height="${torsoH * 0.8}" rx="3.5" fill="${L.shirt}"/>`;
      s += `<circle cx="${ax + arm / 2}" cy="${top + 2 + torsoH * 0.8}" r="3.6" fill="${skin}"/>`;
    }
    s += `<rect x="${cx - tw / 2}" y="${top}" width="${tw}" height="${torsoH + 2}" rx="7" fill="${L.shirt}"/>`;
    if (L.belly) s += `<ellipse cx="${cx}" cy="${top + torsoH * 0.66}" rx="${tw * 0.6}" ry="${torsoH * 0.36}" fill="${L.shirt}"/>`;
    if (L.emblem === 'cross') {
      const y = top + torsoH * 0.42;
      s += `<rect x="${cx - 2.5}" y="${y - 8}" width="5" height="16" fill="#fff"/><rect x="${cx - 8}" y="${y - 2.5}" width="16" height="5" fill="#fff"/>`;
    }
    if (L.emblem === 'plaid') {
      for (let i = 1; i < 4; i++) s += `<rect x="${cx - tw / 2}" y="${top + (torsoH * i) / 4}" width="${tw}" height="2" fill="rgba(0,0,0,.35)"/>`;
      for (let i = 1; i < 4; i++) s += `<rect x="${cx - tw / 2 + (tw * i) / 4 - 1}" y="${top + 3}" width="2" height="${torsoH - 3}" fill="rgba(0,0,0,.35)"/>`;
    }
    if (L.emblem === 'hoodie') {
      s += `<path d="M${cx - 11} ${top + 3} Q${cx} ${top + 14} ${cx + 11} ${top + 3}" fill="none" stroke="#2c3047" stroke-width="3"/>`;
      s += `<rect x="${cx - 8}" y="${top + torsoH * 0.55}" width="16" height="${torsoH * 0.25}" rx="3" fill="#2c3047"/>`;
    }
    s += `<rect x="${cx - 4}" y="${hy + r - 3}" width="8" height="6" fill="${skin}"/>`;
    s += `<circle cx="${cx}" cy="${hy}" r="${r}" fill="${skin}"/>`;
    if (L.beard) s += `<path d="M${cx - r} ${hy} A${r} ${r} 0 0 0 ${cx + r} ${hy} Q${cx + 9} ${hy + 22} ${cx} ${hy + 20} Q${cx - 9} ${hy + 22} ${cx - r} ${hy} Z" fill="${L.hair}"/>`;
    s += `<path d="M${cx - r - 0.5} ${hy - 1} A${r + 0.5} ${r + 0.5} 0 0 1 ${cx + r + 0.5} ${hy - 1} Q${cx + 6} ${hy - 9} ${cx} ${hy - 7} Q${cx - 6} ${hy - 9} ${cx - r - 0.5} ${hy - 1} Z" fill="${L.hair}"/>`;
    if (L.messy) s += `<path d="M${cx - 10} ${hy - 8} l3 -7 l3 5 l4 -8 l4 8 l3 -5 l3 7 Z" fill="${L.hair}"/>`;
    if (L.cap) {
      s += `<path d="M${cx - r - 1} ${hy - 3} A${r + 1} ${r + 1} 0 0 1 ${cx + r + 1} ${hy - 3} Z" fill="#1f3d7a"/>`;
      s += `<rect x="${cx - 2}" y="${hy - 6}" width="${r + 9}" height="3.5" rx="1.5" fill="#152a55"/>`;
    }
    if (L.cheeks) s += `<circle cx="${cx - 7}" cy="${hy + 4}" r="3" fill="#ee8f8f" opacity=".8"/><circle cx="${cx + 7}" cy="${hy + 4}" r="3" fill="#ee8f8f" opacity=".8"/>`;
    s += `<circle cx="${cx - 4.5}" cy="${hy + 0.5}" r="1.4" fill="#222"/><circle cx="${cx + 4.5}" cy="${hy + 0.5}" r="1.4" fill="#222"/>`;
    if (L.glasses) {
      s += `<g fill="rgba(255,255,255,.25)" stroke="#111" stroke-width="1.3"><circle cx="${cx - 4.5}" cy="${hy + 0.5}" r="4"/><circle cx="${cx + 4.5}" cy="${hy + 0.5}" r="4"/></g>`;
      s += `<path d="M${cx - 0.7} ${hy + 0.5} h1.4" stroke="#111" stroke-width="1.3"/>`;
    }
    if (!L.beard) s += `<path d="M${cx - 3} ${hy + 6} q3 2.5 6 0" fill="none" stroke="#7a3b2e" stroke-width="1.2" stroke-linecap="round"/>`;
    if (L.item) s += `<text x="${cx + tw / 2 + arm / 2 - 1}" y="${top + torsoH * 0.8 + 7}" font-size="15" text-anchor="middle">${L.item}</text>`;
    return s + '</svg>';
  }

  // ---------- Bausteine ----------
  const TYPE_NAME = { atk: 'Angriff', skill: 'Fertigkeit', power: 'Dauerhaft' };
  function cardHtml(card, attrs = '', extra = '', cost = null, cls = '') {
    const def = D.CARDS[card.id];
    const shown = cost == null ? E.val(def.cost, card.up) : cost;
    const tag = attrs ? 'button' : 'div';
    return `<${tag} class="card t-${def.type} r-${def.rarity} ${card.up ? 'up' : ''} ${cls}" ${attrs}>
      <span class="cost">${shown}</span>
      <span class="cname">${def.name}${card.up ? '+' : ''}</span>
      <span class="ctype">${TYPE_NAME[def.type]}</span>
      <span class="ctext">${E.describe(card)}</span>${extra}</${tag}>`;
  }
  const relicHtml = (id) => `<span class="relic" title="${D.RELICS[id].name}: ${D.RELICS[id].desc}">${D.RELICS[id].icon}</span>`;
  const relicLine = (id) => `${D.RELICS[id].icon} <b>${D.RELICS[id].name}</b> – ${D.RELICS[id].desc}`;
  function statusTags(st) {
    return Object.keys(D.STATUS).filter((k) => st[k] > 0)
      .map((k) => `<span class="tag" title="${D.STATUS[k].name}: ${D.STATUS[k].desc}">${D.STATUS[k].icon}${st[k]}</span>`).join('');
  }
  const hpBar = (hp, max) => `<div class="hp"><i style="width:${(100 * hp) / max}%"></i><span>${hp} / ${max}</span></div>`;

  function topbar() {
    const ch = D.CHARACTERS[run.charId];
    return `<div class="topbar">
      <span class="who">${ch.flag} ${ch.name}</span>
      <span>❤️ ${run.hp}/${run.maxHp}</span><span>🪙 ${run.gold}</span>
      <span class="muted small">Akt ${run.act + 1}: ${D.ACTS[run.act].name} · Etappe ${run.floor + 1}/${D.FLOORS_PER_ACT}</span>
      <span class="relics">${run.relics.map(relicHtml).join('')}</span>
      <span class="spacer"></span>
      <button class="btn" data-a="modal" data-m="deck">Deck (${run.deck.length})</button>
      <button class="btn" data-a="modal" data-m="help">?</button>
      <button class="btn ghost" data-a="quit">Aufgeben</button>
    </div>`;
  }

  // ---------- Bildschirme ----------
  function titleScreen() {
    const saved = savedRun();
    const chars = Object.values(D.CHARACTERS).map((ch) => `
      <button class="char" data-a="new" data-c="${ch.id}">
        ${portrait(ch.id)}
        <span class="name">${ch.flag} ${ch.name}</span>
        <span class="bio">${ch.bio}</span>
        <span class="style">${ch.style}</span>
        <span class="small">❤️ ${ch.hp} · ${relicLine(ch.relic)}</span>
        <span class="small muted">Siege: ${profile.wins[ch.id] || 0}</span>
      </button>`).join('');
    return `<div class="screen">
      <h1>Stammtisch-Legenden</h1>
      <p class="muted center">Fünf Freunde, eine lange Nacht. Kämpfe dich mit Karten durch Kneipe, Stadt und Montagmorgen.</p>
      ${saved ? `<button class="btn primary" data-a="continue">Lauf fortsetzen: ${D.CHARACTERS[saved.charId].name}, Etappe ${E.floorNumber(saved)}</button>` : ''}
      <h3>Wähle deinen Helden</h3>
      <div class="chars">${chars}</div>
      <p class="muted small">Läufe: ${profile.runs} · Beste Etappe: ${profile.best}/${D.ACTS.length * D.FLOORS_PER_ACT}
        · <button class="btn ghost small" data-a="modal" data-m="help">Spielregeln</button></p>
    </div>`;
  }

  const NODE = {
    fight: ['⚔️', 'Kampf'], elite: ['💀', 'Elitekampf'], boss: ['👑', 'Bosskampf'],
    rest: ['🛏️', 'Rast'], shop: ['🛒', 'Laden'], treasure: ['🎁', 'Fundsache'],
  };
  const NODE_SUB = {
    rest: 'Heilen oder eine Karte verbessern', shop: 'Karten, Andenken, Karte entfernen', treasure: 'Gold und ein Andenken',
  };
  function mapScreen() {
    const dots = Array.from({ length: D.FLOORS_PER_ACT }, (_, i) =>
      `<span class="dot ${i < run.floor ? 'done' : i === run.floor ? 'now' : ''} ${i === 6 ? 'boss' : ''}"></span>`).join('');
    const opts = E.mapOptions(run).map((o, i) => {
      const sub = o.enc ? o.enc.map((id) => D.ENEMIES[id].icon + ' ' + D.ENEMIES[id].name).join('<br>') : NODE_SUB[o.type];
      return `<button class="option" data-a="node" data-i="${i}">
        <span class="big">${NODE[o.type][0]}</span><span class="title">${NODE[o.type][1]}</span>
        <span class="small muted">${sub}${o.type === 'elite' ? '<br>Belohnung: Andenken' : ''}</span></button>`;
    }).join('');
    return `<div class="screen"><h2>Akt ${run.act + 1}: ${D.ACTS[run.act].name}</h2>
      <div class="track">${dots}</div><h3>Wohin jetzt?</h3><div class="options">${opts}</div></div>`;
  }

  function intentText(c, e) {
    const m = E.intent(e);
    const parts = [];
    if (m.dmg) {
      let d = m.dmg + e.st.str;
      if (e.st.weak > 0) d = Math.floor(d * 0.75);
      if (c.st.vuln > 0) d = Math.floor(d * 1.5);
      parts.push(`⚔️ ${d}${m.times > 1 ? '×' + m.times : ''}`);
    }
    if (m.block) parts.push(`🛡️ ${m.block}`);
    if (m.str) parts.push(`💢 +${m.str}`);
    if (m.weak) parts.push(`😴 ${m.weak}`);
    if (m.vuln) parts.push(`🎯 ${m.vuln}`);
    return parts.join(' ');
  }
  function needsTarget(c, card) {
    return D.CARDS[card.id].target && E.alive(c).length > 1;
  }
  function combatScreen() {
    const c = run.combat;
    const ch = D.CHARACTERS[run.charId];
    const enemies = c.enemies.map((e) => {
      const dead = e.hp <= 0;
      return `<button class="unit enemy ${dead ? 'dead' : ''} ${selected != null && !dead ? 'can' : ''}" id="u-${e.key}" data-a="target" data-k="${e.key}" ${dead ? 'disabled' : ''}>
        <span class="intent" title="Das hat der Gegner als Nächstes vor">${dead ? '☠️' : intentText(c, e)}</span>
        <span class="icon">${e.icon}</span><span class="uname">${e.name}</span>
        ${hpBar(e.hp, e.maxHp)}
        <span class="tags">${e.block ? `<span class="tag block">🛡️${e.block}</span>` : ''}${statusTags(e.st)}</span></button>`;
    }).join('');
    const powers = Object.keys(c.pw).length ? `<span class="tag" title="Aktive Dauerhaft-Karten">✨${Object.keys(c.pw).length}</span>` : '';
    const hand = c.hand.map((card, i) => {
      const ok = E.canPlay(run, i);
      return cardHtml(card, `data-a="card" data-i="${i}" ${ok ? '' : 'disabled'}`, '', E.cardCost(c, card), selected === i ? 'sel' : '');
    }).join('');
    return `<div class="screen">
      <div class="arena">
        <div class="unit" id="u-player">${portrait(run.charId)}<span class="uname">${ch.name}</span>
          ${hpBar(run.hp, run.maxHp)}
          <span class="tags">${c.block ? `<span class="tag block" title="Block fängt Schaden ab und verfällt zu Beginn deines Zuges">🛡️${c.block}</span>` : ''}${statusTags(c.st)}${powers}</span></div>
        <div class="enemies">${enemies}</div>
      </div>
      <div class="controls">
        <div class="energy" title="Energie">${c.energy}</div>
        <div class="piles">Zug ${c.turn}<br>Nachziehen ${c.draw.length} · Ablage ${c.discard.length}</div>
        <div class="hint">${selected != null ? 'Wähle ein Ziel (nochmal auf die Karte: abbrechen)' : 'Karte anklicken zum Ausspielen'}</div>
        <button class="btn primary" data-a="end">Zug beenden (E)</button>
      </div>
      <div class="hand">${hand}</div>
    </div>`;
  }

  function rewardScreen() {
    const rw = run.reward;
    const lines = [`🪙 +${rw.gold} Gold`];
    if (rw.healed) lines.push(`❤️ +${rw.healed} LP geheilt`);
    if (rw.relic) lines.push('Neues Andenken: ' + relicLine(rw.relic));
    const cards = rw.cards.map((id, i) => cardHtml({ id, up: false }, `data-a="reward" data-i="${i}"`)).join('');
    return `<div class="screen"><h2>${rw.title}</h2>
      <div class="panel loot">${lines.join('<br>')}</div>
      ${cards ? `<h3>Nimm eine Karte in dein Deck</h3><div class="cards">${cards}</div>` : ''}
      <button class="btn" data-a="reward">${cards ? 'Keine Karte nehmen' : 'Weiter'}</button></div>`;
  }

  function restScreen() {
    return `<div class="screen"><h2>🛏️ Rast</h2><p class="muted">Kurz durchatmen. Was tust du?</p>
      <div class="options">
        <button class="option" data-a="heal"><span class="big">❤️</span><span class="title">Ausruhen</span>
          <span class="small muted">Heile ${E.restHealAmount(run)} LP</span></button>
        <button class="option" data-a="modal" data-m="upgrade"><span class="big">⬆️</span><span class="title">Üben</span>
          <span class="small muted">Verbessere eine Karte dauerhaft</span></button>
      </div></div>`;
  }

  function shopScreen() {
    const s = run.shop;
    const cards = s.cards.map((it, i) => it.sold ? '' :
      cardHtml({ id: it.id, up: false }, `data-a="buy" data-i="${i}" ${run.gold < it.price ? 'disabled' : ''}`, `<span class="price">🪙 ${it.price}</span>`)).join('');
    const relic = s.relic && !s.relic.sold
      ? `<div class="shop-relic"><span>${relicLine(s.relic.id)}</span>
          <button class="btn" data-a="buyrelic" ${run.gold < s.relic.price ? 'disabled' : ''}>🪙 ${s.relic.price}</button></div>` : '';
    return `<div class="screen"><h2>🛒 Laden</h2>
      <div class="cards">${cards || '<span class="muted">Ausverkauft.</span>'}</div>
      <div class="panel">${relic}
        <div class="shop-relic" style="margin-top:8px"><span>🗑️ <b>Karte entfernen</b> – ein schlankes Deck zieht seine besten Karten öfter.</span>
          <button class="btn" data-a="modal" data-m="remove" ${s.removed || run.gold < s.removePrice ? 'disabled' : ''}>${s.removed ? 'Erledigt' : '🪙 ' + s.removePrice}</button></div>
      </div>
      <button class="btn primary" data-a="leave">Weitergehen</button></div>`;
  }

  function endScreen() {
    const won = run.phase === 'won';
    const ch = D.CHARACTERS[run.charId];
    return `<div class="screen">
      <h1>${won ? 'Montag besiegt!' : 'Feierabend.'}</h1>
      ${portrait(run.charId).replace('<svg', '<svg style="width:140px;height:182px"')}
      <div class="panel loot">
        ${won ? `${ch.name} hat die Nacht überstanden und den Montag bezwungen. Legende!`
          : `${ch.name} wurde in Akt ${run.act + 1} (${D.ACTS[run.act].name}), Etappe ${run.floor + 1}, gestoppt.<br>Todesursache: <b>${run.cause}</b>`}
        <br>Besiegte Gegner: ${run.kills} · Deck: ${run.deck.length} Karten · Gold: ${run.gold}
        <br><span class="muted small">Seed: ${run.seed}</span>
      </div>
      <button class="btn primary" data-a="title">Neuer Lauf</button></div>`;
  }

  function modalHtml() {
    let body = '';
    const sorted = () => run.deck.slice().sort((a, b) => D.CARDS[a.id].name.localeCompare(D.CARDS[b.id].name, 'de'));
    if (modal === 'deck') {
      body = `<h2>Dein Deck (${run.deck.length})</h2><div class="cards">${sorted().map((x) => cardHtml(x)).join('')}</div>`;
    } else if (modal === 'upgrade') {
      const list = sorted().filter((x) => !x.up);
      body = `<h2>Welche Karte verbessern?</h2><p class="muted small">Gezeigt wird die verbesserte Fassung.</p>
        <div class="cards">${list.map((x) => cardHtml({ ...x, up: true }, `data-a="upgrade" data-u="${x.uid}"`)).join('') || 'Alles schon verbessert.'}</div>`;
    } else if (modal === 'remove') {
      body = `<h2>Welche Karte entfernen?</h2><div class="cards">${sorted().map((x) => cardHtml(x, `data-a="remove" data-u="${x.uid}"`)).join('')}</div>`;
    } else if (modal === 'help') {
      body = `<h2>Spielregeln</h2><ul>
        <li>Jeden Zug ziehst du 5 Karten und hast 3 Energie. Karten kosten Energie (Zahl oben links).</li>
        <li>Am Zugende wandert die Hand auf die Ablage; ist der Nachziehstapel leer, wird die Ablage neu gemischt.</li>
        <li>Über jedem Gegner steht, was er als Nächstes tut: ⚔️ Angriff, 🛡️ Block, 💢 wird stärker, 😴/🎯 schwächt dich.</li>
        <li>🛡️ Block fängt Schaden ab und verfällt zu Beginn deines nächsten Zuges.</li>
        <li>„Einmalig“-Karten und Dauerhaft-Karten sind nach dem Ausspielen für diesen Kampf weg.</li>
        <li>Stirbst du, ist der Lauf vorbei. Gespeichert wird zwischen den Etappen.</li></ul>
        <h3>Zustände</h3><ul>${Object.values(D.STATUS).map((s) => `<li>${s.icon} <b>${s.name}</b>: ${s.desc}</li>`).join('')}</ul>`;
    }
    return `<div class="overlay" data-a="close"><div class="modal">${body}
      <button class="btn" data-a="close" data-force="1">Schliessen</button></div></div>`;
  }

  function render() {
    let html = '';
    if (!run) html = titleScreen();
    else if (run.phase === 'dead' || run.phase === 'won') html = endScreen();
    else {
      const screens = { map: mapScreen, combat: combatScreen, reward: rewardScreen, rest: restScreen, shop: shopScreen };
      html = topbar() + screens[run.phase]();
    }
    if (modal && (run || modal === 'help')) html += modalHtml();
    app.innerHTML = html;
    if (run && run.combat) showEvents(run.combat);
  }

  // Treffer-Feedback: schwebende Zahlen und kurzes Wackeln
  function showEvents(c) {
    const count = {};
    for (const ev of c.events.splice(0)) {
      const el = document.getElementById('u-' + ev.who);
      if (!el) continue;
      const n = (count[ev.who] = (count[ev.who] || 0) + 1);
      const f = document.createElement('span');
      f.className = 'float';
      if (ev.heal != null) { f.textContent = '+' + ev.heal; f.classList.add('heal'); }
      else if (ev.dmg > 0) { f.textContent = (ev.bug ? '🐛' : '') + '-' + ev.dmg; el.classList.add('hit'); }
      else { f.textContent = 'geblockt'; f.classList.add('blocked'); }
      f.style.animationDelay = (n - 1) * 0.12 + 's';
      f.style.marginLeft = ((n % 3) - 1) * 26 + 'px';
      el.appendChild(f);
      f.addEventListener('animationend', () => f.remove());
    }
  }

  // ---------- Eingaben ----------
  const actions = {
    new: (d) => {
      if (savedRun() && !confirm('Der gespeicherte Lauf geht dabei verloren. Neu starten?')) return;
      run = E.newRun(d.c, Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36));
      afterAction();
    },
    continue: () => { run = savedRun(); render(); },
    title: () => { run = null; modal = null; render(); },
    quit: () => {
      if (!confirm('Lauf wirklich aufgeben? Er zählt als Niederlage.')) return;
      run.phase = 'dead'; run.cause = 'Aufgegeben'; modal = null; selected = null;
      afterAction();
    },
    modal: (d) => { modal = d.m; render(); },
    close: (d, ev) => {
      if (!d.force && ev.target.closest('.modal')) return; // Klick ins Fenster schliesst nicht
      modal = null; render();
    },
    node: (d) => { selected = null; E.chooseNode(run, Number(d.i)); afterAction(); },
    card: (d) => {
      const i = Number(d.i);
      const c = run.combat;
      if (!E.canPlay(run, i)) return;
      if (selected === i) selected = null;
      else if (needsTarget(c, c.hand[i])) selected = i;
      else { selected = null; E.playCard(run, i); }
      afterAction();
    },
    target: (d) => {
      if (selected == null) return;
      const i = selected;
      selected = null;
      E.playCard(run, i, Number(d.k));
      afterAction();
    },
    end: () => { selected = null; E.endTurn(run); afterAction(); },
    reward: (d) => { E.takeReward(run, d.i == null ? null : Number(d.i)); afterAction(); },
    heal: () => { E.restHeal(run); afterAction(); },
    upgrade: (d) => { if (E.restUpgrade(run, Number(d.u))) modal = null; afterAction(); },
    buy: (d) => { E.buyCard(run, Number(d.i)); afterAction(); },
    buyrelic: () => { E.buyRelic(run); afterAction(); },
    remove: (d) => { if (E.removeCard(run, Number(d.u))) modal = null; afterAction(); },
    leave: () => { E.leaveShop(run); afterAction(); },
  };

  app.addEventListener('click', (ev) => {
    const el = ev.target.closest('[data-a]');
    if (!el || el.disabled) return;
    actions[el.dataset.a](el.dataset, ev);
  });

  document.addEventListener('keydown', (ev) => {
    if (ev.key === 'Escape' && (modal || selected != null)) { modal = null; selected = null; render(); return; }
    if (!run || run.phase !== 'combat' || modal || ev.ctrlKey || ev.metaKey || ev.altKey) return;
    if (ev.key === 'e' || ev.key === 'E') actions.end();
    else if (/^[1-9]$/.test(ev.key) && run.combat.hand[Number(ev.key) - 1]) actions.card({ i: Number(ev.key) - 1 });
  });

  render();
  window.__game = { get run() { return run; }, render };
})();
