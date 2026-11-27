// Stammtisch-Legenden – alle Inhalte als reine Daten. Werte als [normal, verbessert].
const Data = (() => {
  const CHARACTERS = {
    lukas: {
      id: 'lukas', name: 'Lukas', title: 'Der Bergwächter', flag: '🇨🇭', origin: 'Schweiz', hp: 80, relic: 'sackmesser',
      bio: 'Gross, stark, Brillenträger – und schlauer, als es der Bizeps vermuten lässt.',
      style: 'Panzer: viel Block, baut Wut auf.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 'l_praezision', 'l_fondue'],
    },
    jan: {
      id: 'jan', name: 'Jan', title: 'Der Braumönch', flag: '🇨🇿', origin: 'Tschechien', hp: 85, relic: 'bierkrug',
      bio: 'Gross, blond, leichter Bierbauch. Meist betrunken, trotzdem schlau und wissbegierig.',
      style: 'Promille: kurzfristig mehr Schaden, dazu viele Karten ziehen.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 'j_pivo', 'j_wissen'],
    },
    felix: {
      id: 'felix', name: 'Felix', title: 'Der Schelm', flag: '🇩🇪', origin: 'Deutschland', hp: 62, relic: 'terminkalender',
      bio: 'Klein, rothaarig, Brille. Pünktlich, flink und schwer zu treffen.',
      style: 'Tempo: viele billige Karten pro Zug.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 'f_tritt', 'f_wut'],
    },
    jason: {
      id: 'jason', name: 'Jason', title: 'Der Runenweber', flag: '🇰🇷', origin: 'Südkorea', hp: 70, relic: 'laptop',
      bio: 'Gross, schlank, schlau. Der Tüftler, der jeden Gegner mit Runenkäfern zu Tode debuggt.',
      style: 'Käfer: Gegner verlieren jede Runde Leben.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 's_bug', 's_debug'],
    },
    brian: {
      id: 'brian', name: 'Brian', title: 'Der Büchsenjäger', flag: '🇺🇸', origin: 'USA', hp: 78, relic: 'truckerkappe',
      bio: 'Gross, Bart, Redneck wie aus dem Bilderbuch. Selbsternannter MILF-Hunter.',
      style: 'Wumms: teure, harte Treffer und Flächenschaden.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 'b_flinte', 'b_spruch'],
    },
  };

  const c = (id, name, owner, rarity, type, cost, ops, extra = {}) =>
    ({ id, name, owner, rarity, type, cost, ops, ...extra });
  const T = { target: true };
  const X = { exhaust: true };

  const CARD_LIST = [
    // Basis
    c('hieb', 'Hieb', 'neutral', 'start', 'atk', 1, [{ k: 'dmg', v: [6, 9] }], T),
    c('deckung', 'Deckung', 'neutral', 'start', 'skill', 1, [{ k: 'block', v: [5, 8] }]),

    // Lukas
    c('l_praezision', 'Präzisionsschlag', 'lukas', 'start', 'atk', 2, [{ k: 'dmg', v: [8, 10] }, { k: 'foe', s: 'vuln', v: [2, 3] }], T),
    c('l_fondue', 'Käsefondue', 'lukas', 'start', 'skill', 1, [{ k: 'block', v: [6, 8] }, { k: 'draw', v: 1 }]),
    c('l_festung', 'Bergfestung', 'lukas', 'common', 'skill', 2, [{ k: 'block', v: [12, 16] }]),
    c('l_alphorn', 'Alphorn', 'lukas', 'common', 'atk', 1, [{ k: 'dmgAll', v: [4, 6] }, { k: 'foeAll', s: 'weak', v: 1 }]),
    c('l_schoggi', 'Schoggi', 'lukas', 'common', 'skill', 0, [{ k: 'heal', v: [3, 5] }], X),
    c('l_kraftakt', 'Kraftakt', 'lukas', 'uncommon', 'skill', 1, [{ k: 'self', s: 'str', v: [2, 3] }], X),
    c('l_hosenlupf', 'Hosenlupf', 'lukas', 'uncommon', 'atk', 2, [{ k: 'dmg', v: [13, 17] }, { k: 'foe', s: 'weak', v: [1, 2] }], T),
    c('l_uhrwerk', 'Uhrwerk', 'lukas', 'uncommon', 'power', 1, [{ k: 'power', p: 'blockPerTurn', v: [3, 4] }]),
    c('l_durchblick', 'Durchblick', 'lukas', 'uncommon', 'skill', 1, [{ k: 'draw', v: [2, 3] }, { k: 'foe', s: 'vuln', v: 1 }], T),
    c('l_neutral', 'Neutralität', 'lukas', 'rare', 'skill', 2, [{ k: 'block', v: [16, 22] }, { k: 'draw', v: 1 }]),
    c('l_lawine', 'Lawine', 'lukas', 'rare', 'atk', 3, [{ k: 'dmgAll', v: [20, 27] }]),

    // Jan
    c('j_pivo', 'Pivo', 'jan', 'start', 'skill', [1, 0], [{ k: 'self', s: 'prom', v: 2 }, { k: 'draw', v: 1 }]),
    c('j_wissen', 'Wissensdurst', 'jan', 'start', 'skill', 1, [{ k: 'draw', v: [2, 3] }]),
    c('j_torkel', 'Torkelschlag', 'jan', 'common', 'atk', 1, [{ k: 'dmgRange', lo: [3, 6], hi: [13, 16] }], T),
    c('j_bierbauch', 'Bierbauch', 'jan', 'common', 'skill', 1, [{ k: 'block', v: [8, 11] }]),
    c('j_schnaps', 'Kräuterschnaps', 'jan', 'common', 'skill', 0, [{ k: 'heal', v: [4, 6] }, { k: 'self', s: 'prom', v: 1 }], X),
    c('j_knedlik', 'Knödelwurf', 'jan', 'common', 'atk', 1, [{ k: 'dmg', v: [7, 10] }, { k: 'block', v: [3, 4] }], T),
    c('j_vortrag', 'Lallender Vortrag', 'jan', 'uncommon', 'skill', 1, [{ k: 'foeAll', s: 'weak', v: [2, 3] }]),
    c('j_bauchklatscher', 'Bauchklatscher', 'jan', 'uncommon', 'atk', [1, 0], [{ k: 'dmgFromBlock' }], T),
    c('j_doppelt', 'Doppelt sehen', 'jan', 'uncommon', 'atk', 1, [{ k: 'dmg', v: [5, 7], n: 2 }], T),
    c('j_philosophie', 'Kneipenphilosophie', 'jan', 'uncommon', 'power', [2, 1], [{ k: 'power', p: 'drawPerTurn', v: 1 }]),
    c('j_runde', 'Lokalrunde', 'jan', 'rare', 'skill', 2, [{ k: 'self', s: 'prom', v: [4, 6] }, { k: 'draw', v: 2 }]),
    c('j_fass', 'Fassanstich', 'jan', 'rare', 'power', 2, [{ k: 'power', p: 'promPerTurn', v: [1, 2] }]),

    // Felix
    c('f_tritt', 'Flinker Tritt', 'felix', 'start', 'atk', 0, [{ k: 'dmg', v: [4, 6] }], T),
    c('f_wut', 'Rotschopf-Wut', 'felix', 'start', 'atk', 1, [{ k: 'dmgPerPlayed', v: [5, 7], per: 2 }], T),
    c('f_ducken', 'Wegducken', 'felix', 'common', 'skill', 1, [{ k: 'block', v: [7, 10] }, { k: 'draw', v: 1 }]),
    c('f_schienbein', 'Schienbeintritt', 'felix', 'common', 'atk', 1, [{ k: 'dmg', v: [3, 4], n: 3 }], T),
    c('f_effizienz', 'Effizienz', 'felix', 'common', 'skill', 0, [{ k: 'draw', v: [1, 2] }]),
    c('f_weizen', 'Hefeweizen', 'felix', 'common', 'skill', 0, [{ k: 'heal', v: [3, 5] }], X),
    c('f_puenktlich', 'Pünktlichkeit', 'felix', 'uncommon', 'skill', 0, [{ k: 'energy', v: [2, 3] }], X),
    c('f_buero', 'Bürokratie', 'felix', 'uncommon', 'skill', 1, [{ k: 'foe', s: 'weak', v: [2, 3] }, { k: 'foe', s: 'vuln', v: [1, 2] }], T),
    c('f_klein', 'Klein, aber oho', 'felix', 'uncommon', 'atk', 2, [{ k: 'dmg', v: [16, 22] }], T),
    c('f_wirbel', 'Wirbelwind', 'felix', 'uncommon', 'atk', 1, [{ k: 'dmgAll', v: [6, 9] }]),
    c('f_plan', 'Masterplan', 'felix', 'rare', 'skill', 1, [{ k: 'draw', v: [3, 4] }], X),
    c('f_ordnung', 'Ordnung muss sein', 'felix', 'rare', 'power', [3, 2], [{ k: 'power', p: 'energyPerTurn', v: 1 }]),

    // Jason
    c('s_bug', 'Skarabäus', 'jason', 'start', 'skill', 1, [{ k: 'foe', s: 'bug', v: [4, 6] }], T),
    c('s_debug', 'Fehlersuche', 'jason', 'start', 'atk', 1, [{ k: 'dmg', v: [6, 8] }, { k: 'draw', v: 1 }], T),
    c('s_firewall', 'Feuerwall', 'jason', 'common', 'skill', 1, [{ k: 'block', v: [8, 11] }]),
    c('s_ctrlz', 'Zeit zurückdrehen', 'jason', 'common', 'skill', 1, [{ k: 'block', v: [5, 7] }, { k: 'draw', v: [1, 2] }]),
    c('s_kimchi', 'Kimchi', 'jason', 'common', 'skill', 0, [{ k: 'heal', v: [3, 5] }], X),
    c('s_brute', 'Rohe Gewalt', 'jason', 'common', 'atk', 2, [{ k: 'dmg', v: [14, 19] }], T),
    c('s_virus', 'Seuche', 'jason', 'uncommon', 'skill', 1, [{ k: 'foeAll', s: 'bug', v: [3, 5] }]),
    c('s_ddos', 'Schwarmsturm', 'jason', 'uncommon', 'atk', 2, [{ k: 'dmgAll', v: [5, 7] }, { k: 'foeAll', s: 'bug', v: [3, 4] }]),
    c('s_phishing', 'Köder', 'jason', 'uncommon', 'skill', 1, [{ k: 'foe', s: 'vuln', v: [2, 3] }, { k: 'foe', s: 'bug', v: [2, 3] }], T),
    c('s_overclock', 'Manarausch', 'jason', 'uncommon', 'skill', 0, [{ k: 'energy', v: 2 }, { k: 'selfDmg', v: [3, 2] }]),
    c('s_overflow', 'Brutstätte', 'jason', 'rare', 'skill', [2, 1], [{ k: 'doubleBug' }], T),
    c('s_botnet', 'Schwarmgeist', 'jason', 'rare', 'power', 2, [{ k: 'power', p: 'bugPerTurn', v: [2, 3] }]),

    // Brian
    c('b_flinte', 'Donnerbüchse', 'brian', 'start', 'atk', 2, [{ k: 'dmgRandom', v: [5, 7], n: 3 }]),
    c('b_spruch', 'Anmachspruch', 'brian', 'start', 'skill', 1, [{ k: 'foe', s: 'weak', v: [2, 3] }, { k: 'draw', v: 1 }], T),
    c('b_truck', 'Rammbock', 'brian', 'common', 'atk', 2, [{ k: 'dmg', v: [16, 21] }], T),
    c('b_bbq', 'Wildbraten', 'brian', 'common', 'skill', 1, [{ k: 'heal', v: [6, 9] }], X),
    c('b_bart', 'Bartpflege', 'brian', 'common', 'skill', 1, [{ k: 'block', v: [8, 11] }]),
    c('b_dosenbier', 'Methorn', 'brian', 'common', 'skill', 0, [{ k: 'draw', v: [1, 2] }]),
    c('b_klebeband', 'Notverband', 'brian', 'common', 'skill', 1, [{ k: 'block', v: [6, 8] }, { k: 'draw', v: 1 }]),
    c('b_yeehaw', 'Yeehaw!', 'brian', 'uncommon', 'skill', 1, [{ k: 'self', s: 'str', v: [2, 3] }], X),
    c('b_charme', 'MILF-Hunter-Charme', 'brian', 'uncommon', 'skill', 1, [{ k: 'foeAll', s: 'vuln', v: [2, 3] }]),
    c('b_doppellauf', 'Doppelsalve', 'brian', 'uncommon', 'atk', 2, [{ k: 'dmgAll', v: [10, 14] }]),
    c('b_stiernacken', 'Stiernacken', 'brian', 'uncommon', 'atk', 2, [{ k: 'dmg', v: [10, 13] }, { k: 'block', v: [8, 10] }], T),
    c('b_freiheit', 'Freiheit!', 'brian', 'rare', 'power', [3, 2], [{ k: 'power', p: 'strPerTurn', v: 1 }]),

    // Neutral
    c('n_rundum', 'Rundumschlag', 'neutral', 'common', 'atk', 1, [{ k: 'dmgAll', v: [4, 7] }]),
    c('n_kopfnuss', 'Kopfnuss', 'neutral', 'common', 'atk', 1, [{ k: 'dmg', v: [7, 10] }, { k: 'foe', s: 'vuln', v: 1 }], T),
    c('n_deckel', 'Fassdeckel', 'neutral', 'common', 'skill', 1, [{ k: 'block', v: [7, 10] }]),
    c('n_flasche', 'Krugwurf', 'neutral', 'common', 'atk', 1, [{ k: 'dmg', v: [9, 12] }], T),
    c('n_espresso', 'Wachtrank', 'neutral', 'uncommon', 'skill', 0, [{ k: 'energy', v: 1 }, { k: 'draw', v: [1, 2] }], X),
    c('n_hilfe', 'Heiltrank', 'neutral', 'uncommon', 'skill', 1, [{ k: 'heal', v: [5, 8] }], X),
    c('n_luft', 'Zweite Luft', 'neutral', 'rare', 'skill', 0, [{ k: 'energy', v: [1, 2] }, { k: 'draw', v: 2 }], X),
  ];
  const CARDS = Object.fromEntries(CARD_LIST.map((x) => [x.id, x]));

  const RELICS = {
    // Start-Andenken
    sackmesser: { name: 'Sackmesser', icon: 'knife', color: '#d94b3d', desc: 'Zugbeginn: 3 Block.', starter: true },
    bierkrug: { name: 'Ewiger Humpen', icon: 'mug', color: '#f2b63c', desc: 'Zugbeginn: 1 Promille.', starter: true },
    terminkalender: { name: 'Stundenglas', icon: 'hourglass', color: '#8fd0ff', desc: 'Die erste Karte jedes Zuges kostet 0.', starter: true },
    laptop: { name: 'Runentafel', icon: 'rune', color: '#7ee0a0', desc: 'Kampfbeginn: 3 Käfer auf alle Gegner.', starter: true },
    truckerkappe: { name: 'Jägerhut', icon: 'hat', color: '#c98a4b', desc: 'Nach jedem Kampf: heile 6 LP.', starter: true },
    // Allgemein
    bierdeckel: { name: 'Holzschild', icon: 'shield', color: '#b98552', desc: 'Kampfbeginn: 6 Block.' },
    energydrink: { name: 'Wachtrank', icon: 'potion', color: '#6fd3ff', desc: 'Im ersten Zug: +1 Energie.' },
    wanderschuhe: { name: 'Siebenmeilenstiefel', icon: 'boot', color: '#c98a4b', desc: '+12 maximale LP.' },
    gluecksrappen: { name: 'Glücksrappen', icon: 'coin', color: '#ffd04a', desc: 'Nach jedem Kampf: +12 Gold.' },
    kaugummi: { name: 'Heilkraut', icon: 'leaf', color: '#7ed06a', desc: 'Nach jedem Kampf: heile 4 LP.' },
    sonnenbrille: { name: 'Basiliskenauge', icon: 'eye', color: '#b8f06a', desc: 'Kampfbeginn: alle Gegner 1 Angeschlagen.' },
    notizbuch: { name: 'Zauberbuch', icon: 'book', color: '#c79bff', desc: 'Im ersten Zug: ziehe 2 Karten mehr.' },
    hantel: { name: 'Kriegsamulett', icon: 'amulet', color: '#ff7a5a', desc: 'Kampfbeginn: 1 Wut.' },
    thermoskanne: { name: 'Hexenkessel', icon: 'kettle', color: '#9aa7ff', desc: 'Jeder 3. Zug: +1 Energie.' },
    pflaster: { name: 'Feldverband', icon: 'bandage', color: '#ff9a9a', desc: 'Zugbeginn unter halben LP: 4 Block.' },
  };

  const e = (id, name, icon, hp, moves) => ({ id, name, icon, hp, moves });
  const ENEMY_LIST = [
    // Akt 1 – Der Tavernenkeller
    e('tourist', 'Trunkener Söldner', '', [26, 30], [{ dmg: 7 }, { dmg: 4, weak: 1 }, { block: 5, dmg: 4 }]),
    e('dart', 'Messerkobold', '', [20, 24], [{ dmg: 3, times: 2 }, { dmg: 8 }]),
    e('taube', 'Kellerkrähe', '', [11, 14], [{ dmg: 4 }, { dmg: 2, times: 2 }]),
    e('karaoke', 'Heulender Barde', '', [28, 32], [{ vuln: 2 }, { dmg: 8 }, { dmg: 6 }]),
    e('tuersteher', 'Türsteher-Oger', '', [58, 64], [{ block: 8, dmg: 8 }, { dmg: 14 }, { str: 2 }]),
    e('wirt', 'Der Kellermeister', '', [115, 115], [{ dmg: 9, weak: 1 }, { str: 2, block: 10 }, { dmg: 5, times: 3 }, { dmg: 16 }]),
    // Akt 2 – Der Nachtwald
    e('kontrolleur', 'Wegelagerer', '', [44, 50], [{ dmg: 11 }, { dmg: 6, weak: 2 }, { block: 8, dmg: 7 }]),
    e('scooter', 'Irrlicht', '', [15, 18], [{ dmg: 6 }, { dmg: 3, times: 2 }]),
    e('musiker', 'Pilzschamane', '', [40, 46], [{ str: 2 }, { dmg: 8 }, { dmg: 5, times: 2 }]),
    e('waschbaer', 'Schattenwolf', '', [34, 38], [{ dmg: 4, times: 3 }, { block: 10 }, { dmg: 10, vuln: 1 }]),
    e('polizist', 'Schwarzer Ritter', '', [95, 105], [{ dmg: 15 }, { vuln: 2, block: 10 }, { dmg: 8, times: 2 }, { str: 2, block: 8 }]),
    e('kater', 'Der Grosse Kater', '', [175, 175], [{ weak: 2, vuln: 2 }, { dmg: 20 }, { dmg: 7, times: 3 }, { str: 3, block: 15 }]),
    // Akt 3 – Die Zitadelle des Morgens
    e('wecker', 'Glockengolem', '', [50, 56], [{ dmg: 7, str: 2 }, { dmg: 5, times: 2 }]),
    e('beamter', 'Steuereintreiber', '', [68, 76], [{ vuln: 2, dmg: 6 }, { dmg: 15 }, { block: 15, dmg: 8 }]),
    e('pendler', 'Gehetzter Bote', '', [22, 26], [{ dmg: 8 }, { dmg: 4, times: 2 }, { block: 6, dmg: 5 }]),
    e('mailflut', 'Flüsterschwarm', '', [45, 50], [{ dmg: 3, times: 4 }, { weak: 2, dmg: 6 }]),
    e('chef', 'Der Vogt', '', [140, 150], [{ dmg: 19 }, { weak: 2, dmg: 10 }, { str: 3, block: 12 }, { dmg: 9, times: 2 }]),
    e('montag', 'Der Ewige Montag', '', [245, 245], [{ dmg: 12, weak: 2, vuln: 2 }, { dmg: 24 }, { dmg: 8, times: 3 }, { str: 3, block: 20 }]),
  ];
  const ENEMIES = Object.fromEntries(ENEMY_LIST.map((x) => [x.id, x]));

  const ACTS = [
    {
      name: 'Der Tavernenkeller', boss: ['wirt'], elites: [['tuersteher']],
      encounters: [['tourist'], ['dart', 'taube'], ['taube', 'taube', 'taube'], ['karaoke'], ['dart', 'dart'], ['tourist', 'taube']],
    },
    {
      name: 'Der Nachtwald', boss: ['kater'], elites: [['polizist']],
      encounters: [['kontrolleur'], ['scooter', 'scooter', 'scooter'], ['musiker', 'scooter'], ['waschbaer', 'waschbaer'], ['kontrolleur', 'scooter'], ['musiker', 'waschbaer']],
    },
    {
      name: 'Die Zitadelle des Morgens', boss: ['montag'], elites: [['chef']],
      encounters: [['wecker', 'pendler'], ['beamter'], ['pendler', 'pendler', 'pendler'], ['mailflut', 'pendler'], ['beamter', 'pendler'], ['wecker', 'mailflut']],
    },
  ];
  const FLOORS_PER_ACT = 7;

  const STATUS = {
    str: { name: 'Wut', icon: 'flame', color: '#ff7a3d', desc: '+1 Schaden pro Angriff je Stapel.' },
    prom: { name: 'Promille', icon: 'mug', color: '#f2b63c', desc: '+1 Schaden pro Angriff je Stapel. Sinkt am Zugende um 1.' },
    weak: { name: 'Müde', icon: 'moon', color: '#9fb4ff', desc: 'Verursacht 25 % weniger Schaden. Sinkt jede Runde um 1.' },
    vuln: { name: 'Angeschlagen', icon: 'crack', color: '#ff6b6b', desc: 'Erleidet 50 % mehr Schaden. Sinkt jede Runde um 1.' },
    bug: { name: 'Käfer', icon: 'beetle', color: '#8fd14f', desc: 'Verliert zu Beginn seines Zuges LP in Höhe der Käfer, dann 1 Käfer weniger.' },
  };

  return { CHARACTERS, CARDS, CARD_LIST, RELICS, ENEMIES, ACTS, FLOORS_PER_ACT, STATUS };
})();

if (typeof module !== 'undefined') module.exports = Data;
