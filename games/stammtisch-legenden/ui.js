// Stammtisch-Legenden – Oberfläche. Regeln: engine.js, Inhalte: data.js, Grafik: art.js, Klang: audio.js.
(() => {
  const E = Engine;
  const D = Data;
  const A = Art;
  const TOUCH = matchMedia('(hover: none)').matches;
  const RUN_KEY = 'stammtisch.run';
  const PROFILE_KEY = 'stammtisch.profile';
  const app = document.getElementById('app');
  const bg = document.getElementById('bg');
  const TOTAL_FLOORS = D.ACTS.length * D.FLOORS_PER_ACT;

  let run = null;
  let selected = null; // Index der gewählten Handkarte, die noch ein Ziel braucht
  let modal = null; // 'deck' | 'help' | 'upgrade' | 'remove' | 'pile' | 'settings'
  let pile = null; // Inhalt für das Stapel-Fenster
  let ending = false; // letzter Kampfmoment wird noch gezeigt, bevor der nächste Bildschirm kommt
  let busy = false; // Gegner sind am Zug
  let dealing = false; // neue Hand wird ausgeteilt
  let lastScreen = '';
  let shownMap = ''; // Karte nur beim Betreten zur aktuellen Reihe rollen
  let level = 0; // gewählte Fluchstufe für den nächsten Lauf
  let peek = null; // auf Touch-Geräten: angetippte Karte wird erst vergrössert, der zweite Tipp spielt sie
  let cardW = 150; // Kartenbreite in der Hand, an das Fenster angepasst
  let splats = []; // Blutflecken des laufenden Kampfes
  let lowWarned = false; // Spruch bei wenig Leben nur einmal pro Kampf
  let aimKey = null; // per Tastatur angepeilter Gegner
  let tutStep = 0;
  let picked = null; // ausgewählter Held auf dem Titelbildschirm
  let rewardBusy = false;
  const shown = { gold: null, hp: null, relics: 0, energy: null, turn: 0, run: null }; // für Zähl- und Auftritt-Animationen
  let coachAt = 0;
  let coach = null; // Einführungsschritt im ersten Kampf (0–2), null = aus // Seite der Einführung beim ersten Kampf
  const shownHp = new Map(); // zuletzt gezeigte LP je Figur, für die nachlaufende Leiste
  let profile = loadProfile();
  const speed = () => (profile.settings.fast ? 0.5 : 1);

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
    const base = { version: 1, runs: 0, best: 0, wins: {}, records: {}, history: [], maxLevel: 0, tutorial: false, settings: { sfx: true, music: true, sfxVol: 0.8, musicVol: 0.7, fast: false, crude: true, shake: 1, noflash: false, lite: matchMedia('(prefers-reduced-motion: reduce)').matches } };
    try {
      const p = JSON.parse(read(PROFILE_KEY));
      if (p && p.version === 1 && p.settings) { // alte An/Aus-Schalter auf Regler übertragen
        if (p.settings.music === false) { p.settings.musicVol = 0; p.settings.music = true; }
        if (p.settings.sfx === false) { p.settings.sfxVol = 0; p.settings.sfx = true; }
      }
      if (p && p.version === 1) return { ...base, ...p, wins: { ...p.wins }, records: { ...p.records }, history: Array.isArray(p.history) ? p.history.slice(0, 8) : [], settings: { ...base.settings, ...p.settings } };
    } catch { /* beschädigt: neu anfangen */ }
    return base;
  }
  const saveProfile = () => store(PROFILE_KEY, JSON.stringify(profile));
  // Zwei Kopien: fällt die erste aus (beschädigt oder weg), hilft die Sicherung.
  function savedRun() {
    for (const key of [RUN_KEY, RUN_KEY + '.bak']) {
      try { const r = E.loadRun(read(key)); if (r) return r; } catch { /* nächste Kopie versuchen */ }
    }
    return null;
  }
  function saveRun() {
    const data = E.saveState(run);
    if (!data) return;
    store(RUN_KEY, data);
    if (read(RUN_KEY) !== data) store(RUN_KEY, data); // gelesen, was geschrieben wurde? sonst nochmal
    store(RUN_KEY + '.bak', data);
  }
  // Gesichert wird nach jeder Aktion; ein Tod löscht den Lauf (Permadeath).
  // Punkte eines Laufs: Räume, Gegner, Bosse, Sieg – Fluchstufen zählen mehr
  function runScore(r) {
    const won = r.phase === 'won';
    const rooms = won ? TOTAL_FLOORS : E.floorNumber(r) - 1;
    const bosses = won ? D.ACTS.length : r.act;
    return Math.round((rooms * 10 + r.kills * 5 + bosses * 100 + (won ? 500 : 0)) * (1 + 0.25 * r.level));
  }
  function afterAction(wasCombat) {
    if (run) saveRun();
    if (run && (run.phase === 'dead' || run.phase === 'won') && !run.counted) {
      run.counted = true;
      store(RUN_KEY, null);
      store(RUN_KEY + '.bak', null);
      profile.runs++;
      profile.best = Math.max(profile.best, run.phase === 'won' ? TOTAL_FLOORS : E.floorNumber(run));
      run.score = runScore(run);
      run.record = run.score > (profile.records[run.charId] || 0);
      run.prevRecord = profile.records[run.charId] || 0;
      if (run.record) profile.records[run.charId] = run.score;
      profile.history = [{ c: run.charId, s: run.score, r: run.phase === 'won' ? TOTAL_FLOORS : E.floorNumber(run), w: run.phase === 'won', l: run.level }, ...profile.history].slice(0, 8);
      if (run.phase === 'won') {
        profile.wins[run.charId] = (profile.wins[run.charId] || 0) + 1;
        profile.maxLevel = Math.max(profile.maxLevel, Math.min(E.MAX_LEVEL, run.level + 1));
      }
      saveProfile();
    }
    if (wasCombat && run && run.combat && run.phase !== 'combat') {
      ending = true; // Todesstoss noch ausspielen
      setTimeout(() => { ending = false; announce(true); render(); }, 1500 * speed());
    } else if (!wasCombat) announce(false);
    render();
  }
  // Klang zum Bildschirmwechsel
  function announce(fromCombat) {
    if (!run) return;
    if (run.phase === 'reward') Sound.play(fromCombat ? 'win' : 'coin');
    else if (run.phase === 'won') Sound.play('win');
    else if (run.phase === 'dead') Sound.play('lose');
  }
  function updateMusic() {
    if (!run || run.phase === 'dead' || run.phase === 'won') Sound.music('title');
    else if (run.combat && run.combat.type === 'boss' && (run.phase === 'combat' || ending)) Sound.music('boss');
    else Sound.music('act' + Math.min(run.act, D.ACTS.length - 1));
  }

  // ---------- Bausteine ----------
  const HUE = { lukas: '#d2402f', jan: '#e0a02c', felix: '#3fb45c', jason: '#3fd0b8', brian: '#d9743a', neutral: '#8f97a8' };
  const ENERGY = { lukas: '#e0382b', jan: '#f2b21d', felix: '#49c45e', jason: '#22cfc0', brian: '#f07a2a' };
  const TYPE_NAME = { atk: 'Angriff', skill: 'Fertigkeit', power: 'Dauerhaft' };
  const RARITY_NAME = { start: 'Basis', common: 'Gewöhnlich', uncommon: 'Ungewöhnlich', rare: 'Selten' };
  const OP_ICON = {
    dmg: 'sword', dmgAll: 'swords', dmgRandom: 'swords', dmgRange: 'sword', dmgFromBlock: 'shield', dmgPerPlayed: 'flame',
    dmgStr: 'flame', dmgPerProm: 'mug', dmgPerHand: 'scroll', dmgIfVuln: 'crack', bugBurst: 'beetle',
    block: 'shield', blockDouble: 'shield', draw: 'scroll', energy: 'bolt', heal: 'potion', selfDmg: 'bolt', doubleBug: 'beetle', power: 'star',
  };
  const CARD_ART = {
    l_fondue: 'kettle', l_raclette: 'kettle', l_schoggi: 'heart', l_uhrwerk: 'hourglass', l_durchblick: 'eye', l_lawine: 'star', l_stich: 'knife',
    j_wissen: 'book', j_streit: 'book', j_philosophie: 'book', j_schnaps: 'potion', j_knedlik: 'coin',
    f_tritt: 'boot', f_schienbein: 'boot', f_puenktlich: 'hourglass', f_weizen: 'mug', f_buero: 'scroll', f_plan: 'book', f_ordnung: 'hourglass', f_konter: 'knife',
    s_firewall: 'flame', s_ctrlz: 'hourglass', s_kimchi: 'leaf', s_overclock: 'bolt', s_botnet: 'rune', s_phishing: 'eye', s_blitz: 'bolt', s_debug: 'rune',
    b_flinte: 'bolt', b_bbq: 'camp', b_bart: 'hat', b_dosenbier: 'mug', b_klebeband: 'bandage', b_yeehaw: 'hat', b_charme: 'heart', b_feuerwerk: 'star', b_lasso: 'amulet',
    n_cockschelle: 'swords', n_stinkefinger: 'eye', n_arschtritt: 'boot', n_nippel: 'crack', n_tiefschlag: 'skull', n_espresso: 'potion', n_hilfe: 'potion', n_deckel: 'shield', n_schrei: 'flame', n_tat: 'skull',
  };
  function cardIcon(def) {
    if (CARD_ART[def.id]) return CARD_ART[def.id];
    const op = def.ops[0];
    if (op.k === 'self' || op.k === 'foe' || op.k === 'foeAll') return D.STATUS[op.s].icon;
    if (def.type === 'power') return 'star';
    return OP_ICON[op.k] || 'star';
  }
  const KEYWORDS = new RegExp(`(\\[[+-]\\d+\\]|\\d+(?:,\\d+)?(?:–\\d+)?(?:× \\d+(?:,\\d+)?)?|Block|${Object.values(D.STATUS).map((s) => s.name).join('|')}|Einmalig)`, 'g');
  const markup = (text) => text.replace(KEYWORDS, (m) =>
    m[0] === '[' ? `<b class="${m[1] === '+' ? 'more' : 'less'}">${m.slice(2, -1)}</b>` : `<b>${m}</b>`);
  const KW = {
    Block: 'Fängt Schaden ab. Verfällt zu Beginn deines nächsten Zuges.',
    Einmalig: 'Nach dem Ausspielen für den Rest des Kampfes weg.',
    Dauerhaft: 'Wirkt bis zum Ende des Kampfes.',
  };
  function keywordBox(def, text) {
    const items = [];
    if (/Block/.test(text)) items.push(['Block', KW.Block]);
    for (const s of Object.values(D.STATUS)) if (text.includes(s.name)) items.push([s.name, s.desc]);
    if (def.exhaust) items.push(['Einmalig', KW.Einmalig]);
    if (def.type === 'power') items.push(['Dauerhaft', KW.Dauerhaft]);
    return items.length ? `<span class="kws">${items.map(([k, v]) => `<span><b>${k}</b>${v}</span>`).join('')}</span>` : '';
  }
  function cardHtml(card, o = {}) {
    const def = D.CARDS[card.id];
    const base = E.val(def.cost, card.up);
    const shown = o.cost == null ? base : o.cost;
    const tag = o.attrs ? 'button' : 'div';
    return `<${tag} class="card t-${def.type} r-${def.rarity} ${card.up ? 'up' : ''} ${o.cls || ''}" style="--hue:${HUE[def.owner]};${o.style || ''}" ${o.attrs || ''}>
      <span class="cost ${shown < base ? 'free' : ''}">${shown}</span>
      <span class="cname" lang="de">${def.name}${card.up ? '+' : ''}</span>
      <span class="cart">${A.file('card_' + def.id) ? `<img src="${A.file('card_' + def.id)}" alt="" draggable="false" loading="lazy">` : A.icon(cardIcon(def))}</span>
      <span class="ctype">${TYPE_NAME[def.type]} · ${RARITY_NAME[def.rarity]}</span>
      <span class="ctext"><span>${markup(E.describe(card, o.combat))}</span></span>${o.extra || ''}${keywordBox(def, E.describe(card))}</${tag}>`;
  }
  const relicHtml = (id, cls = '') => {
    const r = D.RELICS[id];
    const spent = id === 'phoenix' && run && run.phoenix;
    return `<span class="relic ${cls} ${spent ? 'spent' : ''}" data-tip="${r.name}: ${r.desc}${spent ? ' (verbraucht)' : ''}">${A.icon(r.icon, r.color)}</span>`;
  };
  const relicLine = (id) => `${relicHtml(id, 'inline')}<b>${D.RELICS[id].name}</b> – ${D.RELICS[id].desc}`;
  function statusTags(st) {
    return Object.keys(D.STATUS).filter((k) => st[k] > 0).map((k) => {
      const s = D.STATUS[k];
      return `<span class="tag" data-tip="${s.name}: ${s.desc}">${A.icon(s.icon, s.color)}${st[k]}</span>`;
    }).join('');
  }
  function plate(key, name, hp, max, block, tags) {
    const pct = (100 * hp) / max;
    const id = run.stats.fights + ':' + key;
    const prev = shownHp.has(id) ? shownHp.get(id) : pct;
    shownHp.set(id, pct);
    return `<div class="plate"><span class="uname">${name}</span>
      <div class="hpwrap"><div class="hp ${block ? 'shielded' : ''}"><u style="width:${prev}%" data-to="${pct}"></u><i style="width:${pct}%"></i><span>${hp} / ${max}</span></div>
      ${block ? `<span class="blockbadge" data-tip="Block fängt Schaden ab und verfällt zu Zugbeginn.">${A.icon('shield')}<b>${block}</b></span>` : ''}</div>
      <span class="tags">${tags}</span></div>`;
  }

  function setBackground() {
    const act = run && run.act < D.ACTS.length ? run.act : 0;
    if (bg.dataset.act === String(act)) return;
    bg.dataset.act = act;
    let embers = '';
    for (let i = 0; i < 18; i++) embers += `<i class="ember" style="left:${(i * 61) % 100}%;animation-duration:${7 + (i % 5) * 2}s;animation-delay:-${(i * 1.7) % 9}s"></i>`;
    const painted = A.file('bg' + act);
    bg.innerHTML = (painted ? `<div class="bgimg" style="background-image:url(${painted})"></div>` : A.scene(act)) + '<div class="light"></div><div class="fog"></div><div class="fog two"></div>' + embers;
  }

  const levelText = (n) => n ? `Fluchstufe ${n}: Gegner haben ${n * 10} % mehr LP${n >= 2 ? `, +${Math.floor(n / 2)} Schaden` : ''}${n >= 4 ? ', Rast heilt weniger' : ''}.` : 'Normale Schwierigkeit.';
  function topbar() {
    const ch = D.CHARACTERS[run.charId];
    return `<div class="topbar">
      <span class="who">${ch.name} · ${ch.title}</span>
      <span class="stat">${A.icon('heart', '#ff6a5a')} ${run.hp}/${run.maxHp}</span>
      <span class="stat">${A.icon('coin', '#ffd04a')} ${run.gold}</span>
      <span class="muted small">Akt ${run.act + 1} · ${D.ACTS[run.act].name} · Raum ${run.floor + 1}/${D.FLOORS_PER_ACT}</span>
      ${run.level ? `<span class="tag" data-tip="${levelText(run.level)}">${A.icon('skull', '#c79bff')}${run.level}</span>` : ''}
      <span class="relics">${run.relics.map((id) => relicHtml(id)).join('')}</span>
      <span class="potions">${Array.from({ length: E.POTION_SLOTS }, (_, i) => {
        const def = D.POTIONS[run.potions[i]];
        if (!def) return '<span class="potion empty" data-tip="Leerer Trankplatz"></span>';
        const ok = E.canUsePotion(run, i) && !ending && !busy;
        return `<button class="potion ${ok ? '' : 'off'}" data-a="potion" data-i="${i}" data-tip="${def.name}: ${def.desc}${ok ? ' (Klick: trinken)' : ''}">${A.potionIcon(def.color)}</button>`;
      }).join('')}</span>
      <span class="spacer"></span>
      <button class="btn" data-a="modal" data-m="deck">Deck (${run.deck.length})</button>
      <button class="btn" data-a="modal" data-m="settings">Optionen</button>
    </div>`;
  }

  // ---------- Bildschirme ----------
  function titleScreen() {
    const saved = savedRun();
    const pick = D.CHARACTERS[picked] || null;
    const chars = Object.values(D.CHARACTERS).map((ch) => `
      <button class="char ${picked === ch.id ? 'picked' : ''}" data-a="pick" data-c="${ch.id}" style="--hue:${HUE[ch.id]}">
        ${A.hero(ch.id)}
        <span class="name">${ch.name}</span>
        <span class="cls">${ch.title} · ${ch.origin}</span>
        <span class="bio">${ch.bio}</span>
        <span class="style">${ch.style}</span>
        <span class="meta">${A.icon('heart', '#ff6a5a')} ${ch.hp} LP · ${D.RELICS[ch.relic].name}<br>Siege: ${profile.wins[ch.id] || 0} · Rekord: ${profile.records[ch.id] || 0}</span>
      </button>`).join('');
    let levels = '';
    if (profile.maxLevel > 0) {
      levels = '<div class="levels"><span class="muted small">Fluchstufe</span>';
      for (let i = 0; i <= profile.maxLevel; i++) levels += `<button class="btn ${i === level ? 'primary' : 'ghost'}" data-a="level" data-l="${i}" data-tip="${levelText(i)}">${i}</button>`;
      levels += '</div>';
    }
    return `<div class="screen">
      <div class="logo"><h1>Stammtisch-<br>Legenden</h1><div class="rule"></div>
        <div class="sub">Fünf Gefährten · Eine verfluchte Nacht</div></div>
      ${saved ? `<button class="btn primary big" data-a="continue">Lauf fortsetzen – ${D.CHARACTERS[saved.charId].name}, Raum ${E.floorNumber(saved)}</button>` : ''}
      <h3>Wähle deinen Helden</h3>${levels}
      <div class="chars">${chars}</div>
      ${pick ? `<div class="embark"><span><b>${pick.name}</b> · ${pick.title}<span class="embark-bio">${pick.bio}<br><i>${pick.style}</i> · ❤ ${pick.hp} LP</span></span><button class="btn primary big" data-a="new" data-c="${pick.id}">Losziehen mit ${pick.name}</button></div>` : '<p class="muted">Tippe einen Helden an, um ihn auszuwählen.</p>'}
      <p class="muted small">Läufe: ${profile.runs} · Bester Raum: ${profile.best}/${TOTAL_FLOORS} &nbsp;
        <button class="btn ghost small" data-a="modal" data-m="help">Spielregeln</button>
        <button class="btn ghost small" data-a="modal" data-m="settings">Optionen</button></p>
    </div>`;
  }

  const NODE = {
    fight: ['swords', 'Kampf', '#d9533f'], elite: ['skull', 'Elitekampf', '#b05ad6'], boss: ['crown', 'Bosskampf', '#ff8a2a'],
    rest: ['camp', 'Rast', '#ff9d3c'], shop: ['bag', 'Händler', '#e9b44c'], treasure: ['chest', 'Schatz', '#4fd0a0'], event: ['eye', 'Ereignis', '#6aa8ff'],
  };
  const NODE_SUB = { rest: 'Heilen oder eine Karte verbessern', shop: 'Karten, Artefakte, Karte entfernen', treasure: 'Gold und ein Artefakt', event: 'Unbekannt – Chance und Risiko' };
  function mapScreen() {
    const rows = E.actMap(run).rows;
    const options = E.mapOptions(run);
    const H = 100 * rows.length;
    const pos = (f, i) => [Math.round(rows[f][i].x * 1000), Math.round(H - (f + 0.5) * 100)];
    let lines = '';
    rows.forEach((row, f) => row.forEach((node, i) => node.next.forEach((j) => {
      const [x1, y1] = pos(f, i), [x2, y2] = pos(f + 1, j);
      const walked = run.path[f] === i && run.path[f + 1] === j;
      const open = f + 1 === run.floor && (run.floor === 0 || run.path[f] === i) && options.some((o) => o.idx === j);
      lines += `<path class="${walked ? 'walked' : open ? 'open' : ''}" d="M${x1} ${y1} Q${x1} ${(y1 + y2) / 2} ${(x1 + x2) / 2} ${(y1 + y2) / 2} T${x2} ${y2}"/>`;
    })));
    let nodes = '';
    rows.forEach((row, f) => row.forEach((node, i) => {
      const [ic, title, col] = NODE[node.type];
      const optIdx = f === run.floor ? options.findIndex((o) => o.idx === i) : -1;
      const done = f < run.floor && run.path[f] === i;
      const sub = node.enc ? node.enc.map((id) => D.ENEMIES[id].name).join(', ') : NODE_SUB[node.type];
      const cls = done ? 'done' : optIdx >= 0 ? 'avail' : f < run.floor ? 'missed' : 'later';
      nodes += `<button class="mnode ${cls} ${node.type}" style="left:${node.x * 100}%;bottom:${((f + 0.5) / rows.length) * 100}%;--c:${col}"
        ${optIdx >= 0 ? `data-a="node" data-i="${optIdx}"` : 'disabled'} data-tip="${title}: ${sub}${node.type === 'elite' ? ' · Belohnung: Artefakt' : ''}">${A.mapIcon(node.type)}${done ? '<i class="tick">✓</i>' : ''}</button>`;
    }));
    const acts = D.ACTS.map((a, i) => `<span class="${i === run.act ? 'now' : i < run.act ? 'past' : ''}">${i + 1}. ${a.name}</span>`).join('<i>›</i>');
    const legend = Object.entries(NODE).map(([type, [, title]]) => `<span class="leg">${A.mapIcon(type)} ${title}</span>`).join('');
    return `<div class="screen"><div class="parchment mapsheet">
      <div class="acts">${acts}</div>
      <h2>Akt ${run.act + 1} – ${D.ACTS[run.act].name}</h2><div class="lead">Wähle deinen Weg nach oben · Raum ${run.floor + 1} von ${rows.length}</div>
      <div class="actmap" style="height:${rows.length * 82}px">
        <svg viewBox="0 0 1000 ${H}" preserveAspectRatio="none" aria-hidden="true">${lines}</svg>${nodes}
      </div>
      <div class="legend">${legend}</div></div></div>`;
  }

  function intentHtml(c, e) {
    const m = E.intent(e);
    const parts = [], tips = [];
    if (m.dmg) {
      const d = E.enemyDamage(run, e, m);
      parts.push(`${A.icon('sword')}${d}${m.times > 1 ? '×' + m.times : ''}`);
      tips.push(`Greift an: ${d} Schaden${m.times > 1 ? ', ' + m.times + '-mal' : ''}.`);
    }
    if (m.block) { parts.push(`${A.icon('shield', '#7fbfff')}${m.block}`); tips.push(`Erhält ${m.block} Block.`); }
    if (m.str) { parts.push(`${A.icon('flame', '#ff7a3d')}+${m.str}`); tips.push(`Wird stärker: +${m.str} Wut.`); }
    if (m.weak) { parts.push(`${A.icon('moon', '#9fb4ff')}${m.weak}`); tips.push(`Macht dich müde (${m.weak}).`); }
    if (m.vuln) { parts.push(`${A.icon('crack', '#ff6b6b')}${m.vuln}`); tips.push(`Macht dich angeschlagen (${m.vuln}).`); }
    return `<span class="intent ${m.dmg ? 'atk' : ''}" data-tip="${tips.join(' ')}">${parts.join(' ')}</span>`;
  }
  // Abstand der Handkarten, damit immer alle in eine Reihe passen
  function handGap(n) {
    const avail = Math.min(innerWidth, 1500) - 28;
    const step = Math.min(cardW * 0.9, (avail - cardW) / Math.max(1, n - 1));
    return Math.round(step - cardW);
  }
  const needsTarget = (c, card) => D.CARDS[card.id].target && E.alive(c).length > 1;
  function incomingDamage(c) {
    let sum = 0;
    for (const e of E.alive(c)) { const m = E.intent(e); if (m.dmg) sum += E.enemyDamage(run, e, m) * (m.times || 1); }
    return sum;
  }

  function combatScreen() {
    const c = run.combat;
    const ch = D.CHARACTERS[run.charId];
    const lock = ending || busy;
    const fresh = new Set(c.events.map((ev) => ev.who)); // eben getroffen: erst nach der Animation ausblenden
    const enemies = c.enemies.map((e) => {
      const m = A.monster(e.id);
      const dead = e.hp <= 0;
      return `<button class="unit enemy ${m.size >= 190 ? 'big' : ''} ${dead && !fresh.has(e.key) ? 'dead' : ''} ${selected != null && !dead ? 'can' : ''} ${selected != null && aimKey === e.key ? 'aimed' : ''}"
        id="u-${e.key}" data-a="target" data-k="${e.key}" data-dead="${dead ? 1 : ''}" style="--depth:${c.enemies.length > 1 ? (e.key % 2) : 0};--w:${Math.min(Math.round(m.size * 1.5), 310)}px;--h:${m.h}px">
        ${dead ? '' : intentHtml(c, e)}${m.svg}${plate(e.key, e.name, e.hp, e.maxHp, e.block, statusTags(e.st))}</button>`;
    }).join('');
    const powers = Object.keys(c.pw).length ? `<span class="tag" data-tip="Aktive Dauerhaft-Karten">${A.icon('star', '#c79bff')}${Object.keys(c.pw).length}</span>` : '';
    const n = c.hand.length, mid = (n - 1) / 2;
    const hand = c.hand.map((card, i) => {
      const ok = E.canPlay(run, i) && !lock;
      const st = `--r:${(i - mid) * 2.6}deg;--y:${Math.pow(Math.abs(i - mid), 2) * 3}px;--i:${i};--px:${innerWidth < 700 ? Math.round(((mid - i) / (mid || 1)) * 46) : 0}px`;
      return cardHtml(card, { attrs: `data-a="card" data-i="${i}"`, cost: E.cardCost(c, card), combat: c, style: st, extra: !TOUCH && i < 9 ? `<span class="hotkey">${i + 1}</span>` : '',
        cls: (ok ? '' : 'off ') + (selected === i ? 'sel ' : '') + (peek === i ? 'peek ' : '') + (dealing ? 'deal ' : '') + (i > mid ? 'kwl' : '') });
    }).join('');
    const inc = incomingDamage(c), gap = Math.max(0, inc - c.block);
    const threat = lock || !inc ? ''
      : `<span class="threat ${gap ? 'bad' : 'ok'}" data-tip="Angekündigter Schaden aller Gegner abzüglich deines Blocks.">${A.icon(gap ? 'sword' : 'shield')} ${gap ? `Es drohen ${gap} Schaden` : 'Angriff vollständig geblockt'}</span>`;
    const hint = busy ? 'Die Gegner sind am Zug …' : ending ? '' : selected != null ? 'Wähle ein Ziel' : c.energy > 0 ? 'Spiele Karten aus deiner Hand' : 'Keine Energie mehr – beende deinen Zug';
    return `<div class="screen">
      <div class="arena ${dealing && c.turn === 1 ? 'entrance' : ''}">
        <div class="floor3d act${run.act}"></div>
        <div class="unit player" id="u-player" style="--h:${A.heroHeight(run.charId)}px">${A.hero(run.charId, true)}${plate('player', ch.name, run.hp, run.maxHp, c.block, statusTags(c.st) + powers)}</div>
        <div class="enemies" style="--n:${c.enemies.length}">${enemies}</div>
      </div>
      <div class="controls">
        <div class="cl">
          <div class="energy ${c.energy ? '' : 'empty'}" data-tip="Energie: damit bezahlst du Karten. Füllt sich jeden Zug auf.">${c.energy}</div>
          <button class="pile" data-a="pile" data-p="draw" data-tip="Nachziehstapel ansehen">${A.icon('scroll', '#e9cf96')} ${c.draw.length}</button>
        </div>
        <div class="hint">${hint}<br>${threat}</div>
        <div class="cr">
          ${c.exhaust.length ? `<button class="pile" data-a="pile" data-p="exhaust" data-tip="Für diesen Kampf verbrauchte Karten">${A.icon('flame', '#8a7a6a')} ${c.exhaust.length}</button>` : ''}
          <button class="pile" data-a="pile" data-p="discard" data-tip="Ablagestapel ansehen">${A.icon('book', '#b9a281')} ${c.discard.length}</button>
          <button class="btn primary big ${!lock && c.energy === 0 ? 'pulse' : ''}" data-a="end" ${lock ? 'disabled' : ''}>Zug beenden${TOUCH ? '' : ' <kbd>E</kbd>'}</button>
        </div>
      </div>
      <div class="hand" style="--gap:${handGap(n)}px">${hand}</div>
    </div>`;
  }

  function rewardScreen() {
    const rw = run.reward;
    const lines = [`${A.icon('coin', '#ffd04a')} +${rw.gold} Gold`];
    if (rw.healed) lines.push(`${A.icon('heart', '#ff6a5a')} +${rw.healed} LP geheilt`);
    if (rw.relic) lines.push('Neues Artefakt: ' + relicLine(rw.relic));
    if (rw.potion) lines.push(`Trank gefunden: <span class="potion inline">${A.potionIcon(D.POTIONS[rw.potion].color)}</span><b>${D.POTIONS[rw.potion].name}</b> – ${D.POTIONS[rw.potion].desc}`);
    const cards = rw.cards.map((id, i) => cardHtml({ id, up: false }, { attrs: `data-a="reward" data-i="${i}"`, cls: 'rise', style: `--i:${i}` })).join('');
    return `<div class="screen"><div class="banner">${rw.title}</div>
      <div class="panel loot">${lines.join('<br>')}</div>
      ${cards ? `<h3>Wähle eine Karte für dein Deck</h3><div class="cards">${cards}</div>` : ''}
      <button class="btn" data-a="reward">${cards ? 'Keine Karte nehmen' : 'Weiter'}</button></div>`;
  }

  function restScreen() {
    return `<div class="screen"><h2>Rast am Lagerfeuer</h2><p class="muted">${profile.settings.crude ? 'Kurz durchatmen, pinkeln, Wunden lecken. Was tust du?' : 'Kurz durchatmen. Was tust du?'}</p>
      <div class="options">
        <button class="option" data-a="heal" style="--c:#ff6a5a" ${E.restHealAmount(run) > 0 ? '' : 'disabled'}>${A.icon('heart')}<span class="title">Ausruhen</span>
          <span class="small muted">${E.restHealAmount(run) > 0 ? `Heile ${E.restHealAmount(run)} LP` : 'Das Bodenlose Fass lässt dich nicht schlafen'}</span></button>
        <button class="option" data-a="modal" data-m="upgrade" style="--c:#8fe06a">${A.icon('star')}<span class="title">Üben</span>
          <span class="small muted">Verbessere eine Karte dauerhaft</span></button>
      </div><button class="btn ghost" data-a="restleave">Ohne Rast weiterziehen</button></div>`;
  }

  function eventScreen() {
    const ev = E.eventDef(run);
    const body = run.event.done
      ? `<div class="loot">${run.event.lines.join('<br>')}</div><div class="options"><button class="btn primary big" data-a="eventleave">Weiter</button></div>`
      : `<div class="options">${ev.choices.map((ch, i) => `<button class="option wide" data-a="event" data-i="${i}" style="--c:#6aa8ff" ${E.eventChoiceOk(run, ch) ? '' : 'disabled'}>
          <span class="title">${ch.label}</span><span class="small muted">${ch.hint}</span></button>`).join('')}</div>`;
    return `<div class="screen"><div class="panel eventpanel"><div class="eventicon">${A.icon(ev.icon)}</div>
      <h2>${ev.title}</h2><p class="eventtext">${ev.text}</p>${body}</div></div>`;
  }

  function shopScreen() {
    const s = run.shop;
    const price = (p) => `<span class="price">${A.icon('coin', '#ffd04a')} ${p}</span>`;
    const cards = s.cards.map((it, i) => it.sold ? '' :
      cardHtml({ id: it.id, up: false }, { attrs: `data-a="buy" data-i="${i}"`, extra: price(it.price), cls: run.gold < it.price ? 'off' : '' })).join('');
    const relic = s.relic && !s.relic.sold
      ? `<div class="shoprow"><span>${relicLine(s.relic.id)}</span>
          <button class="btn" data-a="buyrelic" ${run.gold < s.relic.price ? 'disabled' : ''}>${A.icon('coin', '#ffd04a')} ${s.relic.price}</button></div>` : '';
    return `<div class="screen"><h2>Fahrender Händler</h2>
      <div class="cards shopcards">${cards || '<span class="muted">Ausverkauft.</span>'}</div>
      <div class="panel">${relic}
        ${s.potions.map((it, i) => it.sold ? '' : `<div class="shoprow"><span><span class="potion inline">${A.potionIcon(D.POTIONS[it.id].color)}</span><b>${D.POTIONS[it.id].name}</b> – ${D.POTIONS[it.id].desc}</span>
          <button class="btn" data-a="buypotion" data-i="${i}" ${run.gold < it.price || run.potions.length >= E.POTION_SLOTS ? 'disabled' : ''}>${A.icon('coin', '#ffd04a')} ${it.price}</button></div>`).join('')}
        <div class="shoprow"><span><b>Karte entfernen</b> – ein schlankes Deck zieht seine besten Karten öfter.</span>
          <button class="btn" data-a="modal" data-m="remove" ${s.removed || run.gold < s.removePrice ? 'disabled' : ''}>${s.removed ? 'Erledigt' : A.icon('coin', '#ffd04a') + ' ' + s.removePrice}</button></div>
      </div>
      <button class="btn primary big" data-a="leave">Weiterziehen</button></div>`;
  }

  function endScreen() {
    const won = run.phase === 'won';
    const ch = D.CHARACTERS[run.charId];
    const st = run.stats;
    const unlocked = won && run.level < E.MAX_LEVEL && profile.maxLevel === run.level + 1;
    const cell = (label, v) => `<div><b>${v}</b><span>${label}</span></div>`;
    return `<div class="screen">
      <div class="banner ${won ? '' : 'dead'}">${won ? 'Sieg!' : 'Gefallen'}</div>
      <div class="endfig">${A.hero(run.charId)}</div>
      <div class="panel loot">
        ${won ? `${ch.name}, ${ch.title}, hat die verfluchte Nacht überstanden und den Ewigen Montag bezwungen.`
          : `${ch.name} fiel in Akt ${run.act + 1} (${D.ACTS[run.act].name}), Raum ${run.floor + 1}.<br>Bezwungen von: <b>${run.cause}</b>${profile.settings.crude ? `<br><i>${D.EPITAPHS[run.charId][run.kills % D.EPITAPHS[run.charId].length]}</i>` : ''}`}
        ${unlocked ? `<br><b class="unlock">Neue Fluchstufe ${run.level + 1} freigeschaltet!</b>` : ''}
        <div class="score"><span class="muted">Punkte</span><b class="count" data-to="${run.score || 0}">0</b>${run.record ? `<span class="newrec">Neuer Rekord!</span>` : `<span class="muted small">Rekord: ${run.prevRecord || 0}</span>`}</div>
        <div class="stats">${cell('Raum', won ? TOTAL_FLOORS : E.floorNumber(run) + ' / ' + TOTAL_FLOORS)}${cell('Besiegte Gegner', run.kills)}${cell('Schaden verursacht', st.dealt)}
          ${cell('Schaden erlitten', st.taken)}${cell('Karten gespielt', st.played)}${cell('Züge', st.turns)}${cell('Deckgrösse', run.deck.length)}${cell('Artefakte', run.relics.length)}</div>
        <span class="muted small">Seed: ${run.seed}${run.level ? ' · Fluchstufe ' + run.level : ''}</span>
      </div>
      <div class="options"><button class="btn primary big" data-a="again">Nochmal mit ${ch.name}</button>
        <button class="btn big" data-a="title">Anderer Held</button></div>
      ${profile.history.length > 1 ? `<div class="history"><b>Letzte Läufe</b>${profile.history.map((h) => `<span class="${h.w ? 'won' : ''}">${D.CHARACTERS[h.c].name} · Raum ${h.r} · ${h.s} P.</span>`).join('')}</div>` : ''}</div>`;
  }

  function modalHtml() {
    let body = '';
    const byName = (list) => list.slice().sort((a, b) => D.CARDS[a.id].name.localeCompare(D.CARDS[b.id].name, 'de'));
    const toggle = (key, label) => `<button class="btn ${profile.settings[key] ? 'primary' : 'ghost'}" data-a="setting" data-s="${key}">${label}: ${profile.settings[key] ? 'An' : 'Aus'}</button>`;
    if (modal === 'deck') {
      body = `<h2>Dein Deck (${run.deck.length})</h2><div class="cards">${byName(run.deck).map((x) => cardHtml(x)).join('')}</div>
        <h3>Artefakte</h3><div class="reliclist">${run.relics.map((id) => `<div>${relicLine(id)}</div>`).join('')}</div>`;
    } else if (modal === 'pile') {
      body = `<h2>${pile.title} (${pile.cards.length})</h2>${pile.note ? `<p class="muted small">${pile.note}</p>` : ''}
        <div class="cards">${byName(pile.cards).map((x) => cardHtml(x)).join('') || '<span class="muted">Leer.</span>'}</div>`;
    } else if (modal === 'upgrade') {
      const list = byName(run.deck).filter((x) => !x.up);
      body = `<h2>Welche Karte verbessern?</h2><p class="muted small">Gezeigt wird die verbesserte Fassung.</p>
        <div class="cards">${list.map((x) => cardHtml({ ...x, up: true }, { attrs: `data-a="upgrade" data-u="${x.uid}"` })).join('') || 'Alles schon verbessert.'}</div>`;
    } else if (modal === 'remove') {
      body = `<h2>Welche Karte entfernen?</h2><div class="cards">${byName(run.deck).map((x) => cardHtml(x, { attrs: `data-a="remove" data-u="${x.uid}"` })).join('')}</div>`;
    } else if (modal === 'tutorial') {
      const pages = [
        ['sword', 'Lies die Absicht deiner Gegner', 'Über jedem Gegner steht, was er in seinem nächsten Zug tut: Angriff mit Schadenszahl, Block oder ein Fluch auf dich. Darauf baust du deinen Zug auf.'],
        ['bolt', 'Karten kosten Energie', 'Du hast jeden Zug 3 Energie und 5 neue Karten. Die Zahl oben links auf einer Karte ist ihr Preis. Angriffe sind rot, Fertigkeiten blau, dauerhafte Karten violett.'],
        ['shield', 'Block rettet dein Leben', 'Block fängt Schaden ab, verfällt aber zu Beginn deines nächsten Zuges. Die Anzeige in der Mitte sagt dir, wie viel Schaden noch droht. Danach: Zug beenden.'],
      ];
      const [ic, title, text] = pages[tutStep];
      return `<div class="overlay"><div class="modal tutorial"><div class="eventicon">${A.icon(ic)}</div><h2>${title}</h2>
        <p class="eventtext">${text}</p><div class="dots">${pages.map((_, i) => `<i class="${i === tutStep ? 'on' : ''}"></i>`).join('')}</div>
        <div class="options"><button class="btn ghost" data-a="tutskip">Überspringen</button>
        <button class="btn primary big" data-a="tutnext" data-last="${tutStep === pages.length - 1 ? 1 : ''}">${tutStep === pages.length - 1 ? 'Los geht\u2019s' : 'Weiter'}</button></div></div></div>`;
    } else if (modal === 'settings') {
      const slider = (key, label) => `<label class="vol"><span>${label}</span><input type="range" min="0" max="100" value="${Math.round((profile.settings[key] ?? 1) * 100)}" data-vol="${key}"><b>${Math.round((profile.settings[key] ?? 1) * 100)} %</b></label>`;
      body = `<h2>Optionen</h2><div class="vols">${slider('musicVol', 'Musik')}${slider('sfxVol', 'Effekte')}</div><div class="options">${toggle('fast', 'Schnelle Animationen')}${toggle('crude', 'Blut und derbe Sprüche')}${toggle('noflash', 'Blitze reduzieren')}${toggle('lite', 'Weniger Effekte (schwache Geräte)')}
        <button class="btn" data-a="shake">Wackeln: ${['Aus', 'Halb', 'Voll'][Math.round((profile.settings.shake ?? 1) * 2)]}</button></div>
        <div class="options"><button class="btn" data-a="modal" data-m="help">Spielregeln</button>
        ${run ? '<button class="btn ghost" data-a="quit">Lauf aufgeben</button>' : ''}</div>`;
    } else if (modal === 'help') {
      body = `<h2>Spielregeln</h2><ul>
        <li>Jeden Zug ziehst du 5 Karten und hast 3 Energie. Karten kosten Energie (Kristall oben links).</li>
        <li>Am Zugende wandert die Hand auf die Ablage; ist der Nachziehstapel leer, wird die Ablage neu gemischt.</li>
        <li>Über jedem Gegner steht, was er als Nächstes vorhat – plane deinen Block danach.</li>
        <li>Block fängt Schaden ab und verfällt zu Beginn deines nächsten Zuges.</li>
        <li>Grüne Zahlen auf Karten sind durch Wut oder Promille erhöht, rote durch Müde gesenkt.</li>
        <li>„Einmalig“-Karten und Dauerhaft-Karten sind nach dem Ausspielen für diesen Kampf weg.</li>
        <li>Stirbst du, ist der Lauf vorbei. Gespeichert wird laufend; lädst du mitten im Kampf neu, beginnt dieser Kampf von vorn.</li>
        <li>Nach einem Sieg schaltest du die nächste Fluchstufe frei: härtere Gegner für den nächsten Lauf.</li>
        <li>Tasten: 1–9 spielt eine Karte, Pfeiltasten wählen das Ziel, Enter bestätigt, E beendet den Zug, Esc bricht ab.</li></ul>
        <p class="muted small">Illustrationen: KI-generiert mit pollinations.ai. Musik und Effekte werden im Browser erzeugt.</p>
        <h3>Zustände</h3><ul>${Object.values(D.STATUS).map((s) => `<li>${A.icon(s.icon, s.color)} <b>${s.name}</b>: ${s.desc}</li>`).join('')}</ul>`;
    }
    return `<div class="overlay" data-a="close"><div class="modal">${body}
      <button class="btn" data-a="close" data-force="1">Schliessen</button></div></div>`;
  }

  function render() {
    setBackground();
    updateMusic();
    const fighting = !!run && !!run.combat && (run.phase === 'combat' || ending);
    document.body.classList.toggle('fight', fighting);
    document.body.classList.toggle('lite', !!profile.settings.lite);
    document.body.style.setProperty('--e', run ? ENERGY[run.charId] : '#e3a83a'); // Energiefarbe des Helden
    if (!fighting) document.querySelectorAll('.turnbanner').forEach((b) => b.remove());
    let html = '', key = 'title';
    if (!run) html = titleScreen();
    else if (fighting) { html = topbar() + combatScreen(); key = 'combat' + run.stats.fights; }
    else if (run.phase === 'dead' || run.phase === 'won') { html = endScreen(); key = 'end'; }
    else {
      const screens = { map: mapScreen, reward: rewardScreen, rest: restScreen, shop: shopScreen, event: eventScreen };
      html = topbar() + screens[run.phase]();
      key = run.phase + (run.phase === 'map' ? run.act * 10 + run.floor : '');
    }
    if (modal && (run || modal === 'help' || modal === 'settings')) html += modalHtml();
    app.innerHTML = html;
    if (key !== lastScreen) {
      const major = (k) => k.replace(/\d+$/, '');
      if (lastScreen && major(key) !== major(lastScreen)) wipe();
      lastScreen = key;
      const el = app.querySelector('.screen');
      if (el) el.classList.add('enter');
    }
    // nachlaufende LP-Leisten
    requestAnimationFrame(() => app.querySelectorAll('.hp u').forEach((u) => (u.style.width = u.dataset.to + '%')));
    app.querySelectorAll('.count[data-to]').forEach((el) => countUp(el, Number(el.dataset.to)));
    const here = app.querySelector('.mnode.avail');
    if (here && key !== shownMap) { shownMap = key; here.scrollIntoView({ block: 'center' }); }
    if (fighting && splats.length) { const arena = app.querySelector('.arena'); if (arena) arena.insertAdjacentHTML('afterbegin', splats.join('')); }
    document.body.classList.toggle('lowhp', fighting && profile.settings.crude && run.hp > 0 && run.hp * 10 < run.maxHp * 3);
    animateHud(fighting);
    if (fighting) showEvents(run.combat);
    if (selected != null && fighting) drawAim(mouse[0], mouse[1]); else aim.style.display = 'none';
    drawCoach(fighting);
  }

  function animateHud(fighting) {
    if (!run) { shown.run = null; return; }
    if (shown.run !== run) { Object.assign(shown, { gold: run.gold, hp: run.hp, relics: run.relics.length, energy: null, turn: 0, run }); }
    const stats = app.querySelectorAll('.topbar .stat');
    if (stats[1] && shown.gold !== run.gold) {
      const num = document.createElement('span'); num.className = 'num';
      stats[1].lastChild.replaceWith(num);
      countUp(num, run.gold, shown.gold, 650, run.gold > shown.gold);
      replay(stats[1], run.gold > shown.gold ? 'bump' : 'drop');
      shown.gold = run.gold;
    }
    if (stats[0] && shown.hp !== run.hp && !fighting) { replay(stats[0], run.hp > shown.hp ? 'bump' : 'drop'); }
    shown.hp = run.hp;
    const relicEls = app.querySelectorAll('.topbar .relics .relic');
    if (relicEls.length > shown.relics) { for (let i = shown.relics; i < relicEls.length; i++) relicEls[i].classList.add('fresh'); Sound.play('relic'); }
    shown.relics = run.relics.length;
    if (!fighting) { shown.energy = null; return; }
    const c = run.combat, orb = app.querySelector('.energy');
    if (orb && shown.energy != null && c.energy < shown.energy) { replay(orb, 'spend'); burst(orb, getComputedStyle(document.body).getPropertyValue('--e') || '#e3a83a', 6); }
    if (orb && shown.energy != null && c.energy > shown.energy) replay(orb, 'fill');
    shown.energy = c.energy;
    if (c.turn !== shown.turn && c.phase === 'player') {
      shown.turn = c.turn;
      app.querySelectorAll('.intent').forEach((it, i) => { it.style.animationDelay = i * 0.12 + 's'; it.classList.add('intentin'); });
      if (dealing) c.hand.forEach((_, i) => setTimeout(() => Sound.play('draw'), i * 70 * speed()));
    }
  }
  function countUp(el, to, from = 0, ms = 1200, ticks = true) {
    const t0 = performance.now();
    let lastTick = 0;
    const step = (t) => {
      const k = Math.min(1, (t - t0) / ms), v = Math.round(from + (to - from) * (1 - Math.pow(1 - k, 3)));
      el.textContent = v;
      if (ticks && t - lastTick > 70 && k < 1) { lastTick = t; Sound.play('tick'); }
      if (k < 1) requestAnimationFrame(step);
      else if (el.closest('.score') && el.closest('.score').querySelector('.newrec')) Sound.play('relic');
    };
    requestAnimationFrame(step);
  }
  // Hinweise der Einführung zeigen direkt auf die Elemente, um die es geht
  const COACH = [
    [['.enemy:not([data-dead="1"]) .intent', 'below', 'Über jedem Gegner steht, was er gleich tut. ⚔ mit Zahl = so viel Schaden kommt auf dich zu.'],
     ['.hand', 'top', 'Zieh eine Karte nach oben oder tippe sie an. Die Zahl oben links kostet Energie.']],
    [['.threat', 'above', 'Hier siehst du, wie viel Schaden noch durchkommt. Deckung gibt Block und fängt ihn ab.']],
    [['[data-a="end"]', 'above', 'Energie verbraucht? Zug beenden – dann sind die Gegner dran. Danach ziehst du 5 neue Karten.']],
  ];
  function drawCoach(fighting) {
    document.querySelectorAll('.coach').forEach((c) => c.remove());
    if (coach == null || !fighting || busy || ending || modal) return;
    if (performance.now() < coachAt) { setTimeout(() => drawCoach(!!run && run.phase === 'combat'), coachAt - performance.now() + 20); return; }
    const c = run.combat;
    if (coach === 1 && (c.energy === 0 || !app.querySelector('.threat'))) coach = 2;
    for (const [sel, side, text] of COACH[coach] || []) {
      const el = app.querySelector(sel);
      if (!el) continue;
      const r = el.getBoundingClientRect();
      const b = document.createElement('div');
      b.className = 'coach ' + (side === 'top' ? 'above' : side);
      b.innerHTML = `<span>${text}</span><button data-coach="skip">Einführung überspringen</button>`;
      b.style.left = Math.max(8, Math.min(innerWidth - 268, r.left + r.width / 2 - 130)) + 'px';
      b.style.top = (side === 'above' ? r.top - 12 : side === 'top' ? r.top + 8 : r.bottom + 12) + 'px';
      b.style.setProperty('--ax', Math.max(16, Math.min(244, r.left + r.width / 2 - parseFloat(b.style.left))) + 'px');
      document.body.appendChild(b);
    }
  }
  document.addEventListener('click', (ev) => {
    if (ev.target.closest('[data-coach="skip"]')) { coach = null; profile.tutorial = true; saveProfile(); drawCoach(false); }
  });
  function coachStep(event) { // Fortschritt der Einführung
    if (coach == null) return;
    if (event === 'played' && coach === 0) coach = 1;
    else if (event === 'end' && coach >= 1) { coach = null; profile.tutorial = true; saveProfile(); }
  }

  // ---------- Kamera: Wackeln aus abklingendem Trauma, Hit-Stop bei harten Treffern ----------
  const cam = { trauma: 0, t: 0, last: 0, on: false };
  function addTrauma(a) {
    cam.trauma = Math.min(1, cam.trauma + a);
    if (!cam.on) { cam.on = true; cam.last = performance.now(); requestAnimationFrame(camTick); }
  }
  function camTick(now) {
    const dt = Math.min(0.05, (now - cam.last) / 1000);
    cam.last = now;
    cam.trauma = Math.max(0, cam.trauma - 1.6 * dt);
    cam.t += dt * 30;
    const k = cam.trauma * cam.trauma * (profile.settings.shake ?? 1);
    app.style.translate = `${(14 * k * Math.sin(cam.t * 1.7)).toFixed(1)}px ${(9 * k * Math.sin(cam.t * 2.3)).toFixed(1)}px`;
    app.style.rotate = `${(1.2 * k * Math.sin(cam.t * 1.1)).toFixed(2)}deg`;
    if (cam.trauma > 0) requestAnimationFrame(camTick);
    else { cam.on = false; app.style.translate = ''; app.style.rotate = ''; }
  }
  let stopUntil = 0;
  function hitStop(ms) {
    if (profile.settings.fast) ms *= 0.6;
    const end = performance.now() + ms;
    if (end <= stopUntil) return; // ein laufender längerer Stopp gewinnt
    stopUntil = end;
    document.body.classList.add('hitstop');
    setTimeout(() => { if (performance.now() >= stopUntil - 1) document.body.classList.remove('hitstop'); }, ms);
  }
  // Ein Aufruf pro Treffer, abgestuft nach Wucht
  function impact(dmg, onPlayer, kill) {
    const tier = kill || dmg >= 15 ? 2 : dmg >= 5 ? 1 : 0;
    addTrauma([0.15, 0.35, 0.7][tier] + (onPlayer ? 0.1 : 0));
    if (tier) hitStop(tier === 2 ? 110 : 55);
  }
  let lastFlash = 0;

  // ---------- Kampf-Effekte ----------
  function replay(el, cls) { el.classList.remove(cls); void el.offsetWidth; el.classList.add(cls); }
  function floater(el, text, cls, n) {
    const f = document.createElement('span');
    f.className = 'float ' + cls;
    f.textContent = text;
    f.style.marginLeft = ((n % 3) - 1) * 34 + 'px';
    el.appendChild(f);
    f.addEventListener('animationend', () => f.remove());
  }
  function vfx(el, cls) {
    const v = document.createElement('span');
    v.className = 'vfx ' + cls;
    v.style.setProperty('--rot', Math.round(Math.random() * 70 - 35) + 'deg');
    el.appendChild(v);
    v.addEventListener('animationend', () => v.remove());
  }
  // Partikel: Funken beim Treffer, Rauch beim Tod
  function burst(el, color, n = 8, cls = 'spark') {
    for (let i = 0; i < n; i++) {
      const s = document.createElement('span');
      const ang = (Math.PI * 2 * i) / n + Math.random() * 0.6, dist = 40 + Math.random() * 70;
      s.className = 'particle ' + cls;
      s.style.setProperty('--dx', Math.round(Math.cos(ang) * dist) + 'px');
      s.style.setProperty('--dy', Math.round(Math.sin(ang) * dist - 20) + 'px');
      s.style.setProperty('--c', color);
      s.style.animationDuration = 0.45 + Math.random() * 0.35 + 's';
      el.appendChild(s);
      s.addEventListener('animationend', () => s.remove());
    }
  }
  // Sprechblase über einer Figur (Helden-Sprüche, Boss-Ansagen)
  const said = {}; // letzter Spruch je Art, damit sich nichts direkt wiederholt
  function say(who, text, ms = 4200) {
    if (!profile.settings.crude || !text) return;
    setTimeout(() => {
      const el = document.getElementById('u-' + who);
      if (!el) return;
      el.querySelectorAll('.quip').forEach((q) => q.remove());
      const q = document.createElement('span');
      q.className = 'quip' + (who === 'player' ? '' : ' foe');
      q.textContent = text;
      q.style.animationDuration = ms + 'ms';
      el.appendChild(q);
      q.addEventListener('animationend', () => q.remove());
    }, 60);
  }
  function quip(kind, chance = 1) {
    if (!run || Math.random() > chance) return;
    const list = (D.QUIPS[run.charId] || {})[kind];
    if (!list) return;
    let text = list[Math.floor(Math.random() * list.length)];
    if (text === said[kind] && list.length > 1) text = list[(list.indexOf(text) + 1) % list.length];
    said[kind] = text;
    say('player', text);
  }
  // Blutfleck am Boden, bleibt bis zum Kampfende liegen
  function splat(el) {
    const arena = app.querySelector('.arena');
    if (!arena || !profile.settings.crude) return;
    const a = arena.getBoundingClientRect(), r = el.getBoundingClientRect();
    const s = document.createElement('span');
    s.className = 'splat';
    const size = 26 + Math.random() * 44;
    Object.assign(s.style, { left: r.left - a.left + r.width * (0.2 + Math.random() * 0.6) + 'px', bottom: 30 + Math.random() * 26 + 'px', width: size + 'px', height: size * 0.34 + 'px' });
    s.style.setProperty('--rot', Math.round(Math.random() * 40 - 20) + 'deg');
    splats.push(s.outerHTML);
    if (splats.length > 16) splats.shift();
    arena.insertAdjacentHTML('afterbegin', s.outerHTML);
  }
  // Comic-Lautmalerei bei Treffern
  const POW = { hit: ['ZACK!', 'BAMM!', 'WUMMS!', 'KLATSCH!', 'RUMMS!', 'KNACK!', 'SPLATSCH!', 'MATSCH!'], big: ['KRAWUMM!', 'KAWOOM!', 'RUMMMS!', 'SPLADDER!'], block: ['KLONK!', 'PLONK!', 'DOING!'], bug: ['KRABBEL!', 'KNISTER!'] };
  function pow(el, kind) {
    const words = POW[kind];
    const b = document.createElement('span');
    b.className = 'pow ' + kind;
    b.textContent = words[Math.floor(Math.random() * words.length)];
    b.style.setProperty('--rot', Math.round(Math.random() * 30 - 15) + 'deg');
    b.style.left = 20 + Math.random() * 50 + '%';
    b.style.top = 5 + Math.random() * 30 + '%';
    el.appendChild(b);
    b.addEventListener('animationend', () => b.remove());
  }
  function flash() {
    if (performance.now() - lastFlash < 400) return; // höchstens 2–3 Blitze pro Sekunde
    lastFlash = performance.now();
    const f = document.createElement('div');
    f.className = 'screenflash' + (profile.settings.noflash ? ' soft' : '');
    document.body.appendChild(f);
    f.addEventListener('animationend', () => f.remove());
  }
  function showEvents(c) {
    const events = c.events.splice(0);
    const gap = 150 * speed();
    events.forEach((ev, n) => {
      setTimeout(() => {
        const el = document.getElementById('u-' + ev.who);
        if (!el || !el.isConnected) return;
        if (ev.heal != null) {
          if (ev.heal > 0 || ev.revive) { floater(el, ev.revive ? 'Phönix!' : '+' + ev.heal, 'heal', n); vfx(el, 'glow green'); burst(el, '#a8f59a', 8, 'spark up'); Sound.play('heal'); }
        } else if (ev.block != null) { floater(el, '+' + ev.block + ' Block', 'blockup', n); vfx(el, 'glow blue'); Sound.play('shield'); }
        else if (ev.status) {
          const good = (ev.who === 'player') === (ev.status === 'str' || ev.status === 'prom');
          floater(el, `+${ev.v} ${D.STATUS[ev.status].name}`, good ? 'buff' : 'debuff', n);
          Sound.play(ev.status === 'bug' ? 'bug' : good ? 'buff' : 'debuff');
        } else if (ev.power) { vfx(el, 'glow purple'); Sound.play('upgrade'); }
        else if (ev.gold) { floater(el, '+' + ev.gold + ' Gold', 'buff', n); Sound.play('coin'); }
        else if (ev.dmg != null) {
          const special = ev.bug || ev.thorns;
          const attacker = special || ev.src == null ? null : document.getElementById('u-' + ev.src);
          if (attacker) replay(attacker, ev.who === 'player' ? 'lunge-l' : 'lunge-r');
          if (ev.dmg > 0) {
            floater(el, ev.dmg, special ? 'bug' : '', n);
            replay(el, 'hit');
            vfx(el, special ? 'glow green' : 'slash');
            const gore = profile.settings.crude && !special;
            burst(el, special ? '#9be86a' : gore ? '#b3121a' : ev.who === 'player' ? '#ff6a4a' : '#ffd98a', Math.min(18, 5 + Math.round(ev.dmg / 1.5)), gore ? 'spark blood' : 'spark');
            if (gore && ev.dmg >= 5) splat(el);
            if (ev.who === 'player') {
              quip('hurt', ev.dmg >= 6 ? 0.5 : 0.15);
              if (profile.settings.crude) replay(document.body, profile.settings.noflash ? 'bloodied-soft' : 'bloodied');
              if (!lowWarned && run.hp > 0 && run.hp * 10 < run.maxHp * 3) { lowWarned = true; quip('low'); }
            }
            if (ev.dmg >= 15) flash();
            impact(ev.dmg, ev.who === 'player', false);
            if (special) { if (ev.dmg >= 4) pow(el, 'bug'); } else if (ev.dmg >= 5) pow(el, ev.dmg >= 15 ? 'big' : 'hit');
            Sound.play(ev.bug ? 'bug' : 'hit', ev.dmg);
          } else { pow(el, 'block'); vfx(el, 'glow blue'); Sound.play('block'); }
        }
      }, n * gap);
    });
    setTimeout(() => {
      const dying = app.querySelectorAll('.enemy[data-dead="1"]:not(.dead)');
      dying.forEach((el) => {
        burst(el, 'rgba(40,30,25,.9)', 10, 'smoke');
        if (profile.settings.crude) { burst(el, '#b3121a', 22, 'spark blood'); splat(el); splat(el); pow(el, 'big'); }
        el.classList.add('dead'); Sound.play('die');
        impact(20, false, true);
      });
      if (dying.length) quip('kill', 0.8);
    }, events.length * gap + 220);
  }
  function wipe() {
    document.querySelectorAll('.wipe').forEach((w) => w.remove());
    const w = document.createElement('div');
    w.className = 'wipe';
    document.body.appendChild(w);
    w.addEventListener('animationend', () => w.remove());
  }
  function showBanner(text, cls = '') {
    document.querySelectorAll('.turnbanner').forEach((b) => b.remove());
    const b = document.createElement('div');
    b.className = 'turnbanner ' + cls;
    b.textContent = text;
    document.body.appendChild(b);
    b.addEventListener('animationend', () => b.remove());
  }
  // Gespielte Karte fliegt zum Ziel
  function flyCard(cardEl, targetEl) {
    if (!cardEl || !cardEl.animate) return;
    const from = cardEl.getBoundingClientRect();
    const ghost = cardEl.cloneNode(true);
    ghost.className = ghost.className.replace(/\b(sel|deal|off)\b/g, '') + ' ghost';
    Object.assign(ghost.style, { left: from.left + 'px', top: from.top + 'px', width: from.width + 'px', height: from.height + 'px' });
    document.body.appendChild(ghost);
    const to = (targetEl || app).getBoundingClientRect();
    const dx = to.left + to.width / 2 - (from.left + from.width / 2);
    const dy = to.top + to.height * 0.45 - (from.top + from.height / 2);
    const anim = ghost.animate([
      { transform: 'translate(0,0) scale(1.1)', opacity: 1 },
      { transform: `translate(${dx * 0.5}px, ${dy * 0.7 - 40}px) scale(0.8) rotate(8deg)`, opacity: 1, offset: 0.55 },
      { transform: `translate(${dx}px, ${dy}px) scale(0.25) rotate(20deg)`, opacity: 0 },
    ], { duration: 420 * speed(), easing: 'ease-in' });
    anim.onfinish = () => ghost.remove();
    setTimeout(() => ghost.remove(), 1000); // falls die Animation nie endet (Tab im Hintergrund)
  }
  // Allgemeiner Kartenflug zu einem Ziel (Belohnung ins Deck, Kauf, …)
  function flyTo(cardEl, targetEl, endScale = 0.2) {
    if (!cardEl.animate) return;
    const from = cardEl.getBoundingClientRect(), to = targetEl.getBoundingClientRect();
    const ghost = cardEl.cloneNode(true);
    ghost.className = ghost.className.replace(/\b(rise|off|peek|sel)\b/g, '') + ' ghost';
    Object.assign(ghost.style, { left: from.left + 'px', top: from.top + 'px', width: from.width + 'px', height: from.height + 'px' });
    document.body.appendChild(ghost);
    const dx = to.left + to.width / 2 - (from.left + from.width / 2), dy = to.top + to.height / 2 - (from.top + from.height / 2);
    ghost.animate([
      { transform: 'translate(0,0) scale(1)', opacity: 1 },
      { transform: `translate(${dx * 0.3}px, ${dy * 0.3 - 60}px) scale(1.15) rotate(-6deg)`, opacity: 1, offset: 0.35 },
      { transform: `translate(${dx}px, ${dy}px) scale(${endScale}) rotate(10deg)`, opacity: 0.4 },
    ], { duration: 480 * speed(), easing: 'cubic-bezier(.5,0,.75,0)', fill: 'both' }).onfinish = () => ghost.remove();
    setTimeout(() => ghost.remove(), 1500);
  }
  // Zugende: die Handkarten fliegen auf den Ablagestapel
  function discardFly() {
    const pileEl = app.querySelector('[data-p="discard"]');
    if (!pileEl) return;
    const to = pileEl.getBoundingClientRect();
    app.querySelectorAll('.hand .card').forEach((cardEl, i) => {
      if (!cardEl.animate) return;
      const from = cardEl.getBoundingClientRect();
      const ghost = cardEl.cloneNode(true);
      ghost.className = ghost.className.replace(/\b(sel|deal|off|peek)\b/g, '') + ' ghost';
      Object.assign(ghost.style, { left: from.left + 'px', top: from.top + 'px', width: from.width + 'px', height: from.height + 'px' });
      document.body.appendChild(ghost);
      const dx = to.left + to.width / 2 - (from.left + from.width / 2), dy = to.top + to.height / 2 - (from.top + from.height / 2);
      const anim = ghost.animate([
        { transform: 'translate(0,0) rotate(0deg) scale(1)', opacity: 1 },
        { transform: `translate(${dx}px, ${dy}px) rotate(${200 + i * 30}deg) scale(0.12)`, opacity: 0.6 },
      ], { duration: 380 * speed(), delay: i * 45 * speed(), easing: 'ease-in', fill: 'both' });
      anim.onfinish = () => ghost.remove();
      setTimeout(() => ghost.remove(), 1500);
    });
  }
  // Zielpfeil von der gewählten Karte zum Mauszeiger
  const aim = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
  aim.setAttribute('id', 'aim');
  aim.innerHTML = '<path class="shaft"/><path class="head"/>';
  document.body.appendChild(aim);
  function drawAim(x, y) {
    const cardEl = selected != null && app.querySelector(`.hand .card[data-i="${selected}"]`);
    const aimed = aimKey != null && app.querySelector(`#u-${aimKey}`);
    if (cardEl && aimed && keyAim) { const r = aimed.getBoundingClientRect(); x = r.left + r.width / 2; y = r.top + r.height * 0.4; }
    if (!cardEl) { aim.style.display = 'none'; return; }
    const r = cardEl.getBoundingClientRect();
    const x0 = r.left + r.width / 2, y0 = r.top + 6;
    const cx = x0 + (x - x0) * 0.15, cy = Math.min(y0, y) - 160;
    const ang = Math.atan2(y - cy, x - cx);
    aim.style.display = 'block';
    aim.querySelector('.shaft').setAttribute('d', `M${x0} ${y0} Q${cx} ${cy} ${x - Math.cos(ang) * 16} ${y - Math.sin(ang) * 16}`);
    aim.querySelector('.head').setAttribute('d', `M${x} ${y} L${x - Math.cos(ang - 0.5) * 30} ${y - Math.sin(ang - 0.5) * 30} L${x - Math.cos(ang + 0.5) * 30} ${y - Math.sin(ang + 0.5) * 30} Z`);
  }
  let mouse = [innerWidth / 2, innerHeight / 3];
  let keyAim = false; // zuletzt per Tastatur gezielt
  // Räumliche Tiefe: die Kamera folgt leicht der Maus, Ebenen verschieben sich gegeneinander
  const rootStyle = document.documentElement.style;
  let tilted = null;
  addEventListener('mousemove', (ev) => {
    rootStyle.setProperty('--mx', ((ev.clientX / innerWidth) * 2 - 1).toFixed(3));
    rootStyle.setProperty('--my', ((ev.clientY / innerHeight) * 2 - 1).toFixed(3));
    const card = ev.target.closest && ev.target.closest('.card');
    if (tilted && tilted !== card) { tilted.style.removeProperty('--tx'); tilted.style.removeProperty('--ty'); }
    tilted = card;
    if (card) {
      const r = card.getBoundingClientRect();
      card.style.setProperty('--ty', (((ev.clientX - r.left) / r.width - 0.5) * 22).toFixed(1) + 'deg');
      card.style.setProperty('--tx', ((0.5 - (ev.clientY - r.top) / r.height) * 18).toFixed(1) + 'deg');
    }
  });
  let lastHover = null, lastHoverT = 0;
  app.addEventListener('mouseover', (ev) => {
    const card = ev.target.closest('button.card, .mnode.avail, .option, .char');
    if (!card || card === lastHover) return;
    lastHover = card;
    if (performance.now() - lastHoverT > 60) { lastHoverT = performance.now(); Sound.play('hover'); }
  });
  addEventListener('deviceorientation', (ev) => { // Handy: Neigen statt Maus
    if (ev.gamma == null) return;
    rootStyle.setProperty('--mx', Math.max(-1, Math.min(1, ev.gamma / 25)).toFixed(3));
    rootStyle.setProperty('--my', Math.max(-1, Math.min(1, (ev.beta - 45) / 25)).toFixed(3));
  });
  addEventListener('mousemove', (ev) => { mouse = [ev.clientX, ev.clientY]; keyAim = false; if (selected != null) drawAim(ev.clientX, ev.clientY); });
  // Nicht spielbar: Karte wackelt, Energie blinkt rot, kurzer Hinweis
  let toastTimer = null;
  function toast(text) {
    let t = document.getElementById('toast');
    if (!t) { t = document.createElement('div'); t.id = 'toast'; document.body.appendChild(t); }
    t.textContent = text;
    replay(t, 'show');
    clearTimeout(toastTimer);
    toastTimer = setTimeout(() => t.classList.remove('show'), 1800);
  }
  function reject(i, why) {
    const cardEl = app.querySelector(`.hand .card[data-i="${i}"]`);
    if (cardEl) replay(cardEl, 'nope');
    const orb = app.querySelector('.energy');
    if (orb && !why) replay(orb, 'nope');
    Sound.play('nope');
    toast(why || 'Zu wenig Energie');
  }
  function play(i, targetKey) {
    const c = run.combat;
    const def = D.CARDS[c.hand[i].id];
    const cardEl = app.querySelector(`.hand .card[data-i="${i}"]`);
    const key = targetKey != null ? targetKey : def.target ? E.alive(c)[0].key : null;
    if (!E.playCard(run, i, targetKey)) return;
    Sound.play('card');
    coachStep('played');
    afterAction(true);
    if (run.phase === 'combat') quip(def.type === 'atk' ? 'atk' : 'skill', 0.3);
    flyCard(cardEl, document.getElementById(key != null ? 'u-' + key : 'u-player'));
  }
  function enemyPhase() {
    if (!E.beginEnemyPhase(run)) return;
    busy = true; selected = null;
    Sound.play('enemy');
    showBanner('Gegnerzug', 'foe');
    render();
    const step = () => {
      if (!run || !run.combat) { busy = false; return; } // Lauf wurde inzwischen aufgegeben
      const more = E.stepEnemy(run);
      if (more) { render(); setTimeout(step, 1100 * speed()); return; }
      busy = false;
      if (run.phase === 'combat') { dealing = true; showBanner('Dein Zug'); Sound.play('turn'); }
      afterAction(true);
      dealing = false;
    };
    setTimeout(step, 950 * speed());
  }

  // ---------- Eingaben ----------
  const locked = () => ending || busy;
  const actions = {
    new: (d) => {
      if (savedRun() && !confirm('Der gespeicherte Lauf geht dabei verloren. Neu starten?')) return;
      run = E.newRun(d.c, Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36), level);
      E.startChoice(run, 'start');
      shownHp.clear();
      afterAction();
    },
    level: (d) => { level = Number(d.l); render(); },
    pick: (d) => { picked = d.c; Sound.play('card'); render(); const e = app.querySelector('.embark'); if (e) e.scrollIntoView({ block: 'nearest', behavior: 'smooth' }); },
    tutnext: (d) => {
      if (d.last) actions.tutskip(); else { tutStep++; render(); }
    },
    tutskip: () => { profile.tutorial = true; saveProfile(); modal = null; coach = null; render(); },
    continue: () => { run = savedRun(); shownHp.clear(); render(); },
    title: () => { run = null; modal = null; render(); },
    again: () => {
      const ch = run.charId;
      run = E.newRun(ch, Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36), level);
      E.startChoice(run, 'start');
      shownHp.clear();
      afterAction();
    },
    quit: () => {
      if (!confirm('Lauf wirklich aufgeben? Er zählt als Niederlage.')) return;
      run.combat = null; run.phase = 'dead'; run.cause = 'Aufgegeben'; modal = null; selected = null; busy = false; ending = false;
      afterAction();
    },
    modal: (d) => { modal = d.m; render(); },
    pile: (d) => {
      const c = run.combat;
      pile = {
        draw: { title: 'Nachziehstapel', cards: c.draw, note: 'Alphabetisch sortiert – die echte Reihenfolge bleibt geheim.' },
        discard: { title: 'Ablagestapel', cards: c.discard },
        exhaust: { title: 'Verbraucht', cards: c.exhaust, note: 'Diese Karten sind bis zum Kampfende aus dem Spiel.' },
      }[d.p];
      modal = 'pile'; render();
    },
    shake: () => { const v = profile.settings.shake ?? 1; profile.settings.shake = v >= 1 ? 0 : v >= 0.5 ? 1 : 0.5; saveProfile(); addTrauma(0.6); render(); },
    setting: (d) => {
      profile.settings[d.s] = !profile.settings[d.s];
      saveProfile();
      Sound.set({ sfx: profile.settings.sfx, music: profile.settings.music });
      render();
    },
    close: (d, ev) => {
      if (!d.force && ev.target.closest('.modal')) return; // Klick ins Fenster schliesst nicht
      modal = null; render();
    },
    node: (d) => {
      selected = null;
      if (!E.chooseNode(run, Number(d.i))) return;
      if (run.phase === 'combat') {
        const type = run.combat.type;
        dealing = true;
        showBanner(type === 'boss' ? 'Bosskampf!' : type === 'elite' ? 'Elitekampf!' : 'Kampf!', type === 'fight' ? '' : 'foe');
        Sound.play('turn');
        splats = []; lowWarned = false;
        if (!profile.tutorial) { coach = 0; coachAt = performance.now() + 1700; }
        {
          const boss = run.combat.enemies.find((e) => D.TAUNTS[e.id]);
          setTimeout(() => quip('start'), 900);
          if (boss) setTimeout(() => say(boss.key, D.TAUNTS[boss.id], 4500), 3200);
        }
      }
      afterAction();
      dealing = false;
    },
    card: (d) => {
      const i = Number(d.i);
      const c = run.combat;
      if (locked()) { reject(i, busy ? 'Die Gegner sind am Zug' : '…'); return; }
      if (TOUCH && peek !== i) { peek = i; selected = null; render(); return; } // erster Tipp: nur ansehen
      if (!E.canPlay(run, i)) { reject(i); return; }
      peek = null;
      if (selected === i) { selected = null; render(); }
      else if (needsTarget(c, c.hand[i])) { selected = i; aimKey = E.alive(c)[0].key; render(); }
      else { selected = null; play(i); }
    },
    target: (d) => {
      if (selected == null || locked()) return;
      const i = selected;
      selected = null;
      play(i, Number(d.k));
    },
    end: () => { if (!locked() && run.phase === 'combat') { peek = null; coachStep('end'); discardFly(); enemyPhase(); } },
    reward: (d, ev) => {
      if (rewardBusy) return;
      if (d.i == null) { E.takeReward(run, null); afterAction(); return; }
      const cardEl = ev && ev.target.closest('.card');
      const deckBtn = app.querySelector('[data-m="deck"]');
      rewardBusy = true;
      Sound.play('card');
      if (cardEl && deckBtn) flyTo(cardEl, deckBtn, 0.15);
      setTimeout(() => { rewardBusy = false; replay(app.querySelector('[data-m="deck"]') || app, 'bump'); E.takeReward(run, Number(d.i)); Sound.play('drop'); afterAction(); }, 480 * speed());
    },
    heal: () => { if (E.restHeal(run)) Sound.play('heal'); afterAction(); },
    restleave: () => { E.restLeave(run); afterAction(); },
    potion: (d) => {
      const inFight = run.phase === 'combat';
      if (locked() || !E.usePotion(run, Number(d.i))) return;
      Sound.play('heal');
      afterAction(inFight);
    },
    buypotion: (d) => { if (E.buyPotion(run, Number(d.i))) Sound.play('coin'); afterAction(); },
    upgrade: (d) => { if (E.restUpgrade(run, Number(d.u))) { modal = null; Sound.play('upgrade'); } afterAction(); },
    event: (d) => { if (E.chooseEvent(run, Number(d.i))) Sound.play('coin'); afterAction(); },
    eventleave: () => { E.leaveEvent(run); afterAction(); },
    buy: (d, ev) => { const el = ev && ev.target.closest('.card'); const deckBtn = app.querySelector('[data-m="deck"]'); if (E.buyCard(run, Number(d.i))) { Sound.play('coin'); if (el && deckBtn) flyTo(el, deckBtn); } afterAction(); },
    buyrelic: () => { if (E.buyRelic(run)) Sound.play('coin'); afterAction(); },
    remove: (d) => { if (E.removeCard(run, Number(d.u))) { modal = null; Sound.play('coin'); } afterAction(); },
    leave: () => { E.leaveShop(run); afterAction(); },
  };

  // ---------- Karten ziehen: aufs Ziel oder nach oben ins Spielfeld ----------
  let drag = null;
  app.addEventListener('pointerdown', (ev) => {
    const card = ev.target.closest('.hand .card');
    if (!card || locked() || ev.button > 0 || !run || run.phase !== 'combat') return;
    drag = { i: Number(card.dataset.i), el: card, x0: ev.clientX, y0: ev.clientY, moved: false, id: ev.pointerId };
  });
  addEventListener('pointermove', (ev) => {
    if (!drag || ev.pointerId !== drag.id) return;
    const dx = ev.clientX - drag.x0, dy = ev.clientY - drag.y0;
    if (!drag.moved) {
      if (Math.hypot(dx, dy) < 14) return;
      drag.moved = true;
      clearTimeout(pressTimer);
      try { drag.el.setPointerCapture(ev.pointerId); } catch { /* nicht überall möglich */ }
      peek = null;
      drag.el.classList.add('dragging');
      document.body.classList.add('dragging');
      drag.target = needsTarget(run.combat, run.combat.hand[drag.i]);
      if (drag.target) { selected = drag.i; app.querySelectorAll('.enemy:not([data-dead="1"])').forEach((e) => e.classList.add('can')); }
      Sound.play('hover');
    }
    mouse = [ev.clientX, ev.clientY];
    keyAim = false;
    if (drag.target) {
      drag.el.style.transform = `translate(${dx * 0.25}px, ${Math.min(0, dy) * 0.6 - 30}px) scale(1.25)`;
      app.querySelectorAll('.enemy.aimed').forEach((e) => e.classList.remove('aimed'));
      const over = document.elementFromPoint(ev.clientX, ev.clientY);
      const en = over && over.closest('.enemy:not([data-dead="1"])');
      if (en) en.classList.add('aimed');
      drawAim(ev.clientX, ev.clientY);
    } else {
      drag.el.style.transform = `translate(${dx}px, ${dy}px) scale(1.15) rotate(${dx * 0.03}deg)`;
    }
  });
  function endDrag(ev) {
    if (!drag || ev.pointerId !== drag.id) return;
    const d = drag;
    drag = null;
    document.body.classList.remove('dragging');
    if (!d.moved) return; // war nur ein Klick
    suppressUntil = performance.now() + 350;
    aim.style.display = 'none';
    const over = document.elementFromPoint(ev.clientX, ev.clientY);
    const hand = app.querySelector('.hand');
    const handTop = hand ? hand.getBoundingClientRect().top : innerHeight;
    if (!E.canPlay(run, d.i)) { selected = null; render(); reject(d.i); return; }
    if (d.target) {
      const en = over && over.closest('.enemy:not([data-dead="1"])');
      selected = null;
      if (en && ev.type === 'pointerup') { Sound.play('drop'); play(d.i, Number(en.dataset.k)); } else render();
    } else if (ev.type === 'pointerup' && ev.clientY < handTop - 10) { selected = null; Sound.play('drop'); play(d.i); }
    else render();
  }
  addEventListener('pointerup', endDrag);
  addEventListener('pointercancel', endDrag);

  // ---------- Erklärungen am Handy: antippen oder lange drücken ----------
  const tipBox = document.createElement('div');
  tipBox.id = 'tipbox';
  document.body.appendChild(tipBox);
  let tipTimer = null, pressTimer = null, suppressUntil = 0;
  function showTip(el) {
    const text = el && el.dataset.tip;
    if (!text) return false;
    tipBox.textContent = text;
    const r = el.getBoundingClientRect();
    tipBox.style.left = Math.max(8, Math.min(innerWidth - 248, r.left + r.width / 2 - 120)) + 'px';
    const above = r.top > 140;
    tipBox.style.top = (above ? r.top - 10 : r.bottom + 10) + 'px';
    tipBox.classList.toggle('below', !above);
    replay(tipBox, 'show');
    clearTimeout(tipTimer);
    tipTimer = setTimeout(() => tipBox.classList.remove('show'), 3800);
    return true;
  }
  addEventListener('pointerdown', (ev) => {
    tipBox.classList.remove('show');
    if (ev.pointerType === 'mouse') return;
    const el = ev.target.closest && ev.target.closest('[data-tip]');
    clearTimeout(pressTimer);
    if (el) pressTimer = setTimeout(() => { if (showTip(el)) suppressUntil = performance.now() + 600; }, 450);
  }, true);
  addEventListener('pointerup', () => clearTimeout(pressTimer), true);
  addEventListener('pointercancel', () => clearTimeout(pressTimer), true);

  app.addEventListener('click', (ev) => {
    if (performance.now() < suppressUntil) { ev.preventDefault(); return; }
    if (TOUCH) { // Antippen eines Symbols ohne eigene Aktion zeigt seine Erklärung
      const tipEl = ev.target.closest('[data-tip]');
      const act = ev.target.closest('[data-a]');
      const tipOnly = tipEl && (!act || (act.dataset.a === 'target' && selected == null && act !== tipEl));
      if (tipOnly && showTip(tipEl)) return;
      if (act && act.dataset.a === 'target' && selected == null) { const it = act.querySelector('.intent'); if (it && showTip(it)) return; }
    }
    const el = ev.target.closest('[data-a]');
    if (!el || el.disabled) return;
    if (el.tagName === 'BUTTON' && !el.classList.contains('card') && !el.classList.contains('enemy')) Sound.play('click');
    actions[el.dataset.a](el.dataset, ev);
  });

  document.addEventListener('keydown', (ev) => {
    if (ev.key === 'Escape' && (modal || selected != null)) { if (modal === 'tutorial') { profile.tutorial = true; saveProfile(); } modal = null; selected = null; render(); return; }
    if (!run || run.phase !== 'combat' || modal || ev.ctrlKey || ev.metaKey || ev.altKey) return;
    if (selected != null && ['ArrowLeft', 'ArrowRight', 'ArrowUp', 'ArrowDown', 'Tab'].includes(ev.key)) { // Ziel wechseln
      ev.preventDefault();
      const pool = E.alive(run.combat).map((e) => e.key);
      const k = pool.indexOf(aimKey), dir = ev.key === 'ArrowLeft' || ev.key === 'ArrowUp' || (ev.key === 'Tab' && ev.shiftKey) ? -1 : 1;
      aimKey = pool[(k + dir + pool.length) % pool.length];
      keyAim = true; Sound.play('click'); render(); return;
    }
    if (selected != null && (ev.key === 'Enter' || ev.key === ' ')) { ev.preventDefault(); keyAim = true; actions.target({ k: aimKey }); return; }
    if (ev.key === 'e' || ev.key === 'E') actions.end();
    else if (/^[1-9]$/.test(ev.key) && run.combat.hand[Number(ev.key) - 1]) actions.card({ i: Number(ev.key) - 1 });
  });
  for (const type of ['pointerdown', 'keydown']) addEventListener(type, () => Sound.unlock());

  // Kampfgrössen an die Fensterhöhe anpassen, damit Arena und Hand ohne Scrollen passen
  function fit() {
    const root = document.documentElement.style;
    cardW = Math.round(Math.max(88, Math.min(136, innerWidth / 10.5, innerHeight * 0.17)));
    const visible = Math.round(cardW * 1.42 * 0.94); // sichtbarer Teil der Hand; der Rest ragt unten aus dem Bild
    root.setProperty('--cwh', cardW + 'px');
    root.setProperty('--handvis', visible + 'px');
    root.setProperty('--k', Math.max(0.5, Math.min(1.15, (innerHeight - visible) / 640)).toFixed(3));
  }
  addEventListener('resize', () => { fit(); if (run && run.phase === 'combat') render(); });
  fit();

  app.addEventListener('input', (ev) => {
    const key = ev.target.dataset && ev.target.dataset.vol;
    if (!key) return;
    profile.settings[key] = Number(ev.target.value) / 100;
    ev.target.nextElementSibling.textContent = ev.target.value + ' %';
    Sound.set({ [key]: profile.settings[key] });
    if (key === 'sfxVol') Sound.play('coin');
  });
  app.addEventListener('change', (ev) => { if (ev.target.dataset && ev.target.dataset.vol) saveProfile(); });
  Sound.set({ sfx: profile.settings.sfx, music: profile.settings.music, sfxVol: profile.settings.sfxVol ?? 0.8, musicVol: profile.settings.musicVol ?? 0.7 });
  render();
  window.__game = { get run() { return run; }, get busy() { return ending || busy; }, render };
})();
