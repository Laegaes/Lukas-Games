// Stammtisch-Legenden – Oberfläche. Regeln: engine.js, Inhalte: data.js, Grafik: art.js.
(() => {
  const E = Engine;
  const D = Data;
  const A = Art;
  const RUN_KEY = 'stammtisch.run';
  const PROFILE_KEY = 'stammtisch.profile';
  const app = document.getElementById('app');
  const bg = document.getElementById('bg');

  let run = null;
  let selected = null; // Index der gewählten Handkarte, die noch ein Ziel braucht
  let modal = null; // 'deck' | 'help' | 'upgrade' | 'remove'
  let ending = false; // letzter Kampfmoment wird noch gezeigt, bevor der nächste Bildschirm kommt
  let lastScreen = '';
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
  function afterAction(wasCombat) {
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
    if (wasCombat && run && run.combat && run.phase !== 'combat') {
      ending = true; // Todesstoss noch ausspielen
      setTimeout(() => { ending = false; render(); }, 950);
    }
    render();
  }

  // ---------- Bausteine ----------
  const HUE = { lukas: '#d2402f', jan: '#e0a02c', felix: '#3fb45c', jason: '#3fd0b8', brian: '#d9743a', neutral: '#8f97a8' };
  const TYPE_NAME = { atk: 'Angriff', skill: 'Fertigkeit', power: 'Dauerhaft' };
  const OP_ICON = {
    dmg: 'sword', dmgAll: 'swords', dmgRandom: 'swords', dmgRange: 'sword', dmgFromBlock: 'shield', dmgPerPlayed: 'flame',
    block: 'shield', draw: 'scroll', energy: 'bolt', heal: 'potion', selfDmg: 'bolt', doubleBug: 'beetle', power: 'star',
  };
  function cardIcon(def) {
    const op = def.ops[0];
    if (op.k === 'self' || op.k === 'foe' || op.k === 'foeAll') return D.STATUS[op.s].icon;
    if (def.type === 'power') return 'star';
    return OP_ICON[op.k] || 'star';
  }
  const KEYWORDS = new RegExp(`(\\d+(?:–\\d+)?(?:× \\d+)?|Block|${Object.values(D.STATUS).map((s) => s.name).join('|')}|Einmalig)`, 'g');
  function cardHtml(card, attrs = '', extra = '', cost = null, cls = '', style = '') {
    const def = D.CARDS[card.id];
    const base = E.val(def.cost, card.up);
    const shown = cost == null ? base : cost;
    const tag = attrs ? 'button' : 'div';
    return `<${tag} class="card t-${def.type} r-${def.rarity} ${card.up ? 'up' : ''} ${cls}" style="--hue:${HUE[def.owner]};${style}" ${attrs}>
      <span class="cost ${shown < base ? 'free' : ''}">${shown}</span>
      <span class="cname" lang="de">${def.name}${card.up ? '+' : ''}</span>
      <span class="cart">${A.icon(cardIcon(def))}</span>
      <span class="ctype">${TYPE_NAME[def.type]}</span>
      <span class="ctext"><span>${E.describe(card).replace(KEYWORDS, '<b>$1</b>')}</span></span>${extra}</${tag}>`;
  }
  const relicHtml = (id, cls = '') => {
    const r = D.RELICS[id];
    return `<span class="relic ${cls}" data-tip="${r.name}: ${r.desc}">${A.icon(r.icon, r.color)}</span>`;
  };
  const relicLine = (id) => `${relicHtml(id, 'inline')}<b>${D.RELICS[id].name}</b> – ${D.RELICS[id].desc}`;
  function statusTags(st) {
    return Object.keys(D.STATUS).filter((k) => st[k] > 0).map((k) => {
      const s = D.STATUS[k];
      return `<span class="tag" data-tip="${s.name}: ${s.desc}">${A.icon(s.icon, s.color)}${st[k]}</span>`;
    }).join('');
  }
  function plate(name, hp, max, block, tags) {
    return `<div class="plate"><span class="uname">${name}</span>
      <div class="hpwrap"><div class="hp ${block ? 'shielded' : ''}"><i style="width:${(100 * hp) / max}%"></i><span>${hp} / ${max}</span></div>
      ${block ? `<span class="blockbadge" data-tip="Block fängt Schaden ab und verfällt zu Zugbeginn.">${A.icon('shield')}<b>${block}</b></span>` : ''}</div>
      <span class="tags">${tags}</span></div>`;
  }

  function setBackground() {
    const act = run && run.act < D.ACTS.length ? run.act : 0;
    if (bg.dataset.act === String(act)) return;
    bg.dataset.act = act;
    let embers = '';
    for (let i = 0; i < 16; i++) embers += `<i class="ember" style="left:${(i * 61) % 100}%;animation-duration:${7 + (i % 5) * 2}s;animation-delay:-${(i * 1.7) % 9}s"></i>`;
    bg.innerHTML = A.scene(act) + embers;
  }

  function topbar() {
    const ch = D.CHARACTERS[run.charId];
    return `<div class="topbar">
      <span class="who">${ch.name} · ${ch.title}</span>
      <span class="stat">${A.icon('heart', '#ff6a5a')} ${run.hp}/${run.maxHp}</span>
      <span class="stat">${A.icon('coin', '#ffd04a')} ${run.gold}</span>
      <span class="muted small">Akt ${run.act + 1} · ${D.ACTS[run.act].name} · Etappe ${run.floor + 1}/${D.FLOORS_PER_ACT}</span>
      <span class="relics">${run.relics.map((id) => relicHtml(id)).join('')}</span>
      <span class="spacer"></span>
      <button class="btn" data-a="modal" data-m="deck">Deck (${run.deck.length})</button>
      <button class="btn" data-a="modal" data-m="help">Regeln</button>
      <button class="btn ghost" data-a="quit">Aufgeben</button>
    </div>`;
  }

  // ---------- Bildschirme ----------
  function titleScreen() {
    const saved = savedRun();
    const chars = Object.values(D.CHARACTERS).map((ch) => `
      <button class="char" data-a="new" data-c="${ch.id}" style="--hue:${HUE[ch.id]}">
        ${A.hero(ch.id)}
        <span class="name">${ch.name}</span>
        <span class="cls">${ch.title} · ${ch.origin}</span>
        <span class="bio">${ch.bio}</span>
        <span class="style">${ch.style}</span>
        <span class="meta">${A.icon('heart', '#ff6a5a')} ${ch.hp} LP · ${D.RELICS[ch.relic].name}<br>Siege: ${profile.wins[ch.id] || 0}</span>
      </button>`).join('');
    return `<div class="screen">
      <div class="logo"><h1>Stammtisch-<br>Legenden</h1><div class="rule"></div>
        <div class="sub">Fünf Gefährten · Eine verfluchte Nacht</div></div>
      ${saved ? `<button class="btn primary big" data-a="continue">Lauf fortsetzen – ${D.CHARACTERS[saved.charId].name}, Etappe ${E.floorNumber(saved)}</button>` : ''}
      <h3>Wähle deinen Helden</h3>
      <div class="chars">${chars}</div>
      <p class="muted small">Läufe: ${profile.runs} · Beste Etappe: ${profile.best}/${D.ACTS.length * D.FLOORS_PER_ACT}
        &nbsp; <button class="btn ghost small" data-a="modal" data-m="help">Spielregeln</button></p>
    </div>`;
  }

  const NODE = {
    fight: ['swords', 'Kampf', '#d9533f'], elite: ['skull', 'Elitekampf', '#b05ad6'], boss: ['crown', 'Bosskampf', '#ff8a2a'],
    rest: ['camp', 'Rast', '#ff9d3c'], shop: ['bag', 'Händler', '#e9b44c'], treasure: ['chest', 'Schatz', '#4fd0a0'],
  };
  const NODE_SUB = { rest: 'Heilen oder eine Karte verbessern', shop: 'Karten, Artefakte, Karte entfernen', treasure: 'Gold und ein Artefakt' };
  function mapScreen() {
    const opts = E.mapOptions(run).map((o, i) => {
      const [ic, title, col] = NODE[o.type];
      const sub = o.enc ? o.enc.map((id) => D.ENEMIES[id].name).join(', ') : NODE_SUB[o.type];
      return `<button class="choice" data-a="node" data-i="${i}" style="--c:${col}">
        <span class="medal">${A.icon(ic)}</span>
        <span><span class="title">${title}</span><br><span class="small">${sub}${o.type === 'elite' ? ' · Belohnung: Artefakt' : ''}</span></span></button>`;
    }).join('');
    let trail = '';
    for (let i = 0; i < D.FLOORS_PER_ACT; i++) {
      if (i) trail += `<span class="link ${i <= run.floor ? 'done' : ''}"></span>`;
      if (i === run.floor) trail += `<div class="choices">${opts}</div>`;
      else if (i === D.FLOORS_PER_ACT - 1) trail += `<span class="stop boss">${A.icon('crown')}</span>`;
      else trail += `<span class="stop ${i < run.floor ? 'done' : ''}">${i < run.floor ? '✓' : '?'}</span>`;
    }
    return `<div class="screen"><div class="parchment">
      <h2>Akt ${run.act + 1} – ${D.ACTS[run.act].name}</h2><div class="lead">Wähle deinen Weg</div>
      <div class="trail">${trail}</div></div></div>`;
  }

  function intentHtml(c, e) {
    const m = E.intent(e);
    const parts = [], tips = [];
    if (m.dmg) {
      let d = m.dmg + e.st.str;
      if (e.st.weak > 0) d = Math.floor(d * 0.75);
      if (c.st.vuln > 0) d = Math.floor(d * 1.5);
      parts.push(`${A.icon('sword')}${d}${m.times > 1 ? '×' + m.times : ''}`);
      tips.push(`Greift an: ${d} Schaden${m.times > 1 ? ', ' + m.times + '-mal' : ''}.`);
    }
    if (m.block) { parts.push(`${A.icon('shield', '#7fbfff')}${m.block}`); tips.push(`Erhält ${m.block} Block.`); }
    if (m.str) { parts.push(`${A.icon('flame', '#ff7a3d')}+${m.str}`); tips.push(`Wird stärker: +${m.str} Wut.`); }
    if (m.weak) { parts.push(`${A.icon('moon', '#9fb4ff')}${m.weak}`); tips.push(`Macht dich müde (${m.weak}).`); }
    if (m.vuln) { parts.push(`${A.icon('crack', '#ff6b6b')}${m.vuln}`); tips.push(`Macht dich angeschlagen (${m.vuln}).`); }
    return `<span class="intent ${m.dmg ? 'atk' : ''}" data-tip="${tips.join(' ')}">${parts.join(' ')}</span>`;
  }
  const needsTarget = (c, card) => D.CARDS[card.id].target && E.alive(c).length > 1;

  function combatScreen() {
    const c = run.combat;
    const ch = D.CHARACTERS[run.charId];
    const fresh = new Set(c.events.map((ev) => ev.who)); // eben getroffen: erst nach der Animation ausblenden
    const enemies = c.enemies.map((e) => {
      const m = A.monster(e.id);
      const dead = e.hp <= 0;
      return `<button class="unit enemy ${m.size >= 190 ? 'big' : ''} ${dead && !fresh.has(e.key) ? 'dead' : ''} ${selected != null && !dead ? 'can' : ''}"
        id="u-${e.key}" data-a="target" data-k="${e.key}" data-dead="${dead ? 1 : ''}" style="--w:${Math.min(Math.round(m.size * 1.5), 310)}px">
        ${dead ? '' : intentHtml(c, e)}${m.svg}${plate(e.name, e.hp, e.maxHp, e.block, statusTags(e.st))}</button>`;
    }).join('');
    const powers = Object.keys(c.pw).length ? `<span class="tag" data-tip="Aktive Dauerhaft-Karten">${A.icon('star', '#c79bff')}${Object.keys(c.pw).length}</span>` : '';
    const n = c.hand.length, mid = (n - 1) / 2;
    const ov = n > 8 ? -0.26 : n > 6 ? -0.19 : n > 5 ? -0.13 : -0.07;
    const hand = c.hand.map((card, i) => {
      const ok = E.canPlay(run, i) && !ending;
      const st = `--r:${(i - mid) * 3.5}deg;--y:${Math.pow(Math.abs(i - mid), 2) * 4}px;--ov:${ov}`;
      return cardHtml(card, `data-a="card" data-i="${i}"`, '', E.cardCost(c, card), (ok ? '' : 'off ') + (selected === i ? 'sel' : ''), st);
    }).join('');
    const hint = ending ? '' : selected != null ? 'Wähle ein Ziel' : c.energy > 0 ? 'Spiele Karten aus deiner Hand' : 'Keine Energie mehr – beende deinen Zug';
    return `<div class="screen">
      <div class="arena">
        <div class="unit player" id="u-player">${A.hero(run.charId, true)}${plate(ch.name, run.hp, run.maxHp, c.block, statusTags(c.st) + powers)}</div>
        <div class="enemies">${enemies}</div>
      </div>
      <div class="controls">
        <div class="energy ${c.energy ? '' : 'empty'}" data-tip="Energie: damit bezahlst du Karten. Füllt sich jeden Zug auf.">${c.energy}</div>
        <div class="piles"><span class="pile" data-tip="Nachziehstapel">${A.icon('scroll', '#e9cf96')} ${c.draw.length}</span>
          <span class="pile" data-tip="Ablagestapel – wird neu gemischt, wenn der Nachziehstapel leer ist.">${A.icon('book', '#b9a281')} ${c.discard.length}</span></div>
        <div class="hint">${hint}</div>
        <button class="btn primary big" data-a="end" ${ending ? 'disabled' : ''}>Zug beenden</button>
      </div>
      <div class="hand">${hand}</div>
    </div>`;
  }

  function rewardScreen() {
    const rw = run.reward;
    const lines = [`${A.icon('coin', '#ffd04a')} +${rw.gold} Gold`];
    if (rw.healed) lines.push(`${A.icon('heart', '#ff6a5a')} +${rw.healed} LP geheilt`);
    if (rw.relic) lines.push('Neues Artefakt: ' + relicLine(rw.relic));
    const cards = rw.cards.map((id, i) => cardHtml({ id, up: false }, `data-a="reward" data-i="${i}"`)).join('');
    return `<div class="screen"><div class="banner">${rw.title}</div>
      <div class="panel loot">${lines.join('<br>')}</div>
      ${cards ? `<h3>Wähle eine Karte für dein Deck</h3><div class="cards">${cards}</div>` : ''}
      <button class="btn" data-a="reward">${cards ? 'Keine Karte nehmen' : 'Weiter'}</button></div>`;
  }

  function restScreen() {
    return `<div class="screen"><h2>Rast am Lagerfeuer</h2><p class="muted">Kurz durchatmen. Was tust du?</p>
      <div class="options">
        <button class="option" data-a="heal" style="--c:#ff6a5a">${A.icon('heart')}<span class="title">Ausruhen</span>
          <span class="small muted">Heile ${E.restHealAmount(run)} LP</span></button>
        <button class="option" data-a="modal" data-m="upgrade" style="--c:#8fe06a">${A.icon('star')}<span class="title">Üben</span>
          <span class="small muted">Verbessere eine Karte dauerhaft</span></button>
      </div></div>`;
  }

  function shopScreen() {
    const s = run.shop;
    const price = (p) => `<span class="price">${A.icon('coin', '#ffd04a')} ${p}</span>`;
    const cards = s.cards.map((it, i) => it.sold ? '' :
      cardHtml({ id: it.id, up: false }, `data-a="buy" data-i="${i}"`, price(it.price), null, run.gold < it.price ? 'off' : '')).join('');
    const relic = s.relic && !s.relic.sold
      ? `<div class="shoprow"><span>${relicLine(s.relic.id)}</span>
          <button class="btn" data-a="buyrelic" ${run.gold < s.relic.price ? 'disabled' : ''}>${A.icon('coin', '#ffd04a')} ${s.relic.price}</button></div>` : '';
    return `<div class="screen"><h2>Fahrender Händler</h2>
      <div class="cards shopcards">${cards || '<span class="muted">Ausverkauft.</span>'}</div>
      <div class="panel">${relic}
        <div class="shoprow"><span><b>Karte entfernen</b> – ein schlankes Deck zieht seine besten Karten öfter.</span>
          <button class="btn" data-a="modal" data-m="remove" ${s.removed || run.gold < s.removePrice ? 'disabled' : ''}>${s.removed ? 'Erledigt' : A.icon('coin', '#ffd04a') + ' ' + s.removePrice}</button></div>
      </div>
      <button class="btn primary big" data-a="leave">Weiterziehen</button></div>`;
  }

  function endScreen() {
    const won = run.phase === 'won';
    const ch = D.CHARACTERS[run.charId];
    return `<div class="screen">
      <div class="banner ${won ? '' : 'dead'}">${won ? 'Sieg!' : 'Gefallen'}</div>
      <div class="endfig">${A.hero(run.charId)}</div>
      <div class="panel loot">
        ${won ? `${ch.name}, ${ch.title}, hat die verfluchte Nacht überstanden und den Ewigen Montag bezwungen.`
          : `${ch.name} fiel in Akt ${run.act + 1} (${D.ACTS[run.act].name}), Etappe ${run.floor + 1}.<br>Bezwungen von: <b>${run.cause}</b>`}
        <br>Besiegte Gegner: ${run.kills} · Deck: ${run.deck.length} Karten · Gold: ${run.gold}
        <br><span class="muted small">Seed: ${run.seed}</span>
      </div>
      <button class="btn primary big" data-a="title">Neuer Lauf</button></div>`;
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
        <li>Jeden Zug ziehst du 5 Karten und hast 3 Energie. Karten kosten Energie (Kristall oben links).</li>
        <li>Am Zugende wandert die Hand auf die Ablage; ist der Nachziehstapel leer, wird die Ablage neu gemischt.</li>
        <li>Über jedem Gegner steht, was er als Nächstes vorhat – plane deinen Block danach.</li>
        <li>Block fängt Schaden ab und verfällt zu Beginn deines nächsten Zuges.</li>
        <li>„Einmalig“-Karten und Dauerhaft-Karten sind nach dem Ausspielen für diesen Kampf weg.</li>
        <li>Stirbst du, ist der Lauf vorbei. Gespeichert wird zwischen den Etappen.</li>
        <li>Tasten: 1–9 spielt eine Karte, E beendet den Zug, Esc bricht ab.</li></ul>
        <h3>Zustände</h3><ul>${Object.values(D.STATUS).map((s) => `<li>${A.icon(s.icon, s.color)} <b>${s.name}</b>: ${s.desc}</li>`).join('')}</ul>`;
    }
    return `<div class="overlay" data-a="close"><div class="modal">${body}
      <button class="btn" data-a="close" data-force="1">Schliessen</button></div></div>`;
  }

  function render() {
    setBackground();
    document.body.classList.toggle('fight', !!run && (run.phase === 'combat' || ending));
    let html = '', key = 'title';
    if (!run) html = titleScreen();
    else if (ending) { html = topbar() + combatScreen(); key = 'combat'; }
    else if (run.phase === 'dead' || run.phase === 'won') { html = endScreen(); key = 'end'; }
    else {
      const screens = { map: mapScreen, combat: combatScreen, reward: rewardScreen, rest: restScreen, shop: shopScreen };
      html = topbar() + screens[run.phase]();
      key = run.phase + (run.phase === 'map' ? run.act * 10 + run.floor : '');
    }
    if (modal && (run || modal === 'help')) html += modalHtml();
    app.innerHTML = html;
    if (key !== lastScreen) {
      lastScreen = key;
      const el = app.querySelector('.screen');
      if (el) el.classList.add('enter');
    }
    if (run && run.combat && (run.phase === 'combat' || ending)) showEvents(run.combat);
  }

  // Treffer-Feedback: Ausfallschritt des Angreifers, Aufblitzen, schwebende Zahlen
  function showEvents(c) {
    const events = c.events.splice(0);
    const player = document.getElementById('u-player');
    events.forEach((ev, n) => {
      const el = document.getElementById('u-' + ev.who);
      if (!el) return;
      const delay = n * 140;
      setTimeout(() => {
        if (!el.isConnected) return;
        const attacker = ev.who === 'player' ? document.getElementById('u-' + ev.src) : ev.bug || ev.heal != null ? null : player;
        if (attacker && ev.heal == null) {
          const cls = ev.who === 'player' ? 'lunge-l' : 'lunge-r';
          attacker.classList.remove(cls); void attacker.offsetWidth; attacker.classList.add(cls);
        }
        const f = document.createElement('span');
        f.className = 'float';
        if (ev.heal != null) { f.textContent = '+' + ev.heal; f.classList.add('heal'); }
        else if (ev.dmg > 0) {
          f.textContent = ev.dmg;
          if (ev.bug) f.classList.add('bug');
          el.classList.remove('hit'); void el.offsetWidth; el.classList.add('hit');
        } else { f.textContent = 'Geblockt'; f.classList.add('blocked'); }
        f.style.marginLeft = ((n % 3) - 1) * 30 + 'px';
        el.appendChild(f);
        f.addEventListener('animationend', () => f.remove());
      }, delay);
    });
    setTimeout(() => {
      app.querySelectorAll('.enemy[data-dead="1"]').forEach((el) => el.classList.add('dead'));
    }, events.length * 140 + 200);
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
      run.combat = null; run.phase = 'dead'; run.cause = 'Aufgegeben'; modal = null; selected = null;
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
      if (ending || !E.canPlay(run, i)) return;
      if (selected === i) selected = null;
      else if (needsTarget(c, c.hand[i])) selected = i;
      else { selected = null; E.playCard(run, i); }
      afterAction(true);
    },
    target: (d) => {
      if (selected == null || ending) return;
      const i = selected;
      selected = null;
      E.playCard(run, i, Number(d.k));
      afterAction(true);
    },
    end: () => { if (ending) return; selected = null; E.endTurn(run); afterAction(true); },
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

  // Kampfgrössen an die Fensterhöhe anpassen, damit Arena und Hand ohne Scrollen passen
  function fit() {
    document.documentElement.style.setProperty('--k', Math.max(0.5, Math.min(1.15, innerHeight / 860)).toFixed(3));
  }
  addEventListener('resize', fit);
  fit();

  render();
  window.__game = { get run() { return run; }, get busy() { return ending; }, render };
})();
