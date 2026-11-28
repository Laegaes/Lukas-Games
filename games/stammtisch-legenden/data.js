// Stammtisch-Legenden – alle Inhalte als reine Daten. Werte als [normal, verbessert].
const Data = (() => {
  const CHARACTERS = {
    lukas: {
      id: 'lukas', name: 'Lukas', title: 'Der Bergwächter', flag: '🇨🇭', origin: 'Schweiz', hp: 80, relic: 'sackmesser',
      bio: 'Ging als Brillenträger ins Fitnessstudio und kam als Kleiderschrank wieder raus. Neutral bleibt er nur, bis jemand sein Fondue anrührt.',
      style: 'Panzer: viel Block, baut Wut auf.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 'l_praezision', 'l_fondue'],
    },
    jan: {
      id: 'jan', name: 'Jan', title: 'Der Braumönch', flag: '🇨🇿', origin: 'Tschechien', hp: 85, relic: 'bierkrug',
      bio: 'Trägt Funktionskleidung, obwohl seine einzige Funktion das Bierholen ist. Erklärt dir nach dem achten Pivo die Quantenphysik – und hat meistens recht.',
      style: 'Promille: kurzfristig mehr Schaden, dazu viele Karten ziehen.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 'j_pivo', 'j_wissen'],
    },
    felix: {
      id: 'felix', name: 'Felix', title: 'Der Schelm', flag: '🇩🇪', origin: 'Deutschland', hp: 62, relic: 'terminkalender',
      bio: 'Klein, rothaarig und so pünktlich, dass selbst Monster nervös auf die Uhr schauen. Wer ihn übersieht, merkt es am Schienbein.',
      style: 'Tempo: viele billige Karten pro Zug.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 'f_tritt', 'f_wut'],
    },
    jason: {
      id: 'jason', name: 'Jason', title: 'Der Runenweber', flag: '🇰🇷', origin: 'Südkorea', hp: 76, relic: 'laptop',
      bio: 'Hat es schon aus- und wieder eingeschaltet. Löst jedes Problem mit Käfern, ausser denen, die er selbst programmiert hat.',
      style: 'Käfer: Gegner verlieren jede Runde Leben.',
      deck: ['hieb', 'hieb', 'hieb', 'hieb', 'deckung', 'deckung', 'deckung', 'deckung', 's_bug', 's_debug'],
    },
    brian: {
      id: 'brian', name: 'Brian', title: 'Der Büchsenjäger', flag: '🇺🇸', origin: 'USA', hp: 78, relic: 'truckerkappe',
      bio: 'Redneck mit Bart, Büchse und grenzenlosem Selbstvertrauen. Selbsternannter MILF-Hunter, getroffen hat er bisher vor allem Monster.',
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
    c('s_bug', 'Skarabäus', 'jason', 'start', 'skill', 1, [{ k: 'foe', s: 'bug', v: [5, 8] }], T),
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

    // Erweiterung
    c('l_stich', 'Hellebardenstich', 'lukas', 'common', 'atk', 1, [{ k: 'dmg', v: [5, 7] }, { k: 'block', v: [5, 7] }], T),
    c('l_raclette', 'Raclette', 'lukas', 'common', 'skill', 1, [{ k: 'block', v: [6, 8] }, { k: 'heal', v: [2, 3] }]),
    c('l_schwinger', 'Schwingerwurf', 'lukas', 'uncommon', 'atk', 2, [{ k: 'dmgStr', v: [12, 14], mult: [3, 5] }], T),
    c('l_bollwerk', 'Alpenbollwerk', 'lukas', 'rare', 'skill', [2, 1], [{ k: 'blockDouble' }]),
    c('j_absacker', 'Absacker', 'jan', 'common', 'skill', 1, [{ k: 'block', v: [5, 7] }, { k: 'self', s: 'prom', v: [2, 3] }]),
    c('j_schnapsidee', 'Schnapsidee', 'jan', 'uncommon', 'atk', 1, [{ k: 'dmgPerProm', v: [4, 6] }], T),
    c('j_streit', 'Gelehrtenstreit', 'jan', 'uncommon', 'atk', 1, [{ k: 'dmg', v: [6, 9] }, { k: 'draw', v: 2 }], T),
    c('j_vollrausch', 'Vollrausch', 'jan', 'rare', 'skill', [1, 0], [{ k: 'self', s: 'prom', v: [5, 7] }, { k: 'selfDmg', v: 3 }], X),
    c('f_konter', 'Konter', 'felix', 'common', 'atk', 0, [{ k: 'dmg', v: [3, 5] }, { k: 'block', v: [2, 3] }], T),
    c('f_zettel', 'Zettelkasten', 'felix', 'uncommon', 'atk', 1, [{ k: 'dmgPerHand', v: [3, 4] }], T),
    c('f_hektik', 'Hektik', 'felix', 'uncommon', 'skill', 0, [{ k: 'draw', v: [2, 3] }], X),
    c('f_doppel', 'Doppelschlag', 'felix', 'rare', 'atk', 1, [{ k: 'dmg', v: [8, 10], n: 2 }], T),
    c('s_panzer', 'Chitinpanzer', 'jason', 'common', 'skill', 1, [{ k: 'block', v: [6, 8] }, { k: 'foeAll', s: 'bug', v: [1, 2] }]),
    c('s_schluepfen', 'Schlüpfen', 'jason', 'uncommon', 'skill', 1, [{ k: 'bugBurst' }, { k: 'draw', v: [0, 1] }], T),
    c('s_blitz', 'Kettenblitz', 'jason', 'uncommon', 'atk', 2, [{ k: 'dmgRandom', v: [6, 8], n: 3 }]),
    c('s_plage', 'Heuschreckenplage', 'jason', 'rare', 'skill', 2, [{ k: 'foeAll', s: 'bug', v: [6, 9] }]),
    c('b_falle', 'Bärenfalle', 'brian', 'common', 'skill', 1, [{ k: 'foe', s: 'vuln', v: [2, 3] }, { k: 'block', v: [4, 5] }], T),
    c('b_lasso', 'Lasso', 'brian', 'common', 'skill', 1, [{ k: 'foe', s: 'weak', v: 2 }, { k: 'block', v: [5, 7] }], T),
    c('b_blattschuss', 'Blattschuss', 'brian', 'uncommon', 'atk', 1, [{ k: 'dmgIfVuln', v: [7, 9] }], T),
    c('b_feuerwerk', 'Vierter Juli', 'brian', 'rare', 'atk', 3, [{ k: 'dmgRandom', v: [7, 9], n: 5 }]),
    c('n_schrei', 'Kampfschrei', 'neutral', 'uncommon', 'skill', 1, [{ k: 'self', s: 'str', v: [1, 2] }, { k: 'draw', v: 1 }], X),
    c('n_tat', 'Verzweiflungstat', 'neutral', 'rare', 'atk', 1, [{ k: 'dmg', v: [18, 24] }, { k: 'selfDmg', v: 4 }], T),
    // Unter der Gürtellinie
    c('n_cockschelle', 'Cockschelle', 'neutral', 'common', 'atk', 1, [{ k: 'dmg', v: [8, 11] }, { k: 'foe', s: 'weak', v: 1 }], T),
    c('n_stinkefinger', 'Stinkefinger', 'neutral', 'common', 'skill', 0, [{ k: 'foe', s: 'vuln', v: 1 }, { k: 'draw', v: 1 }], T),
    c('n_arschtritt', 'Arschtritt', 'neutral', 'uncommon', 'atk', 2, [{ k: 'dmg', v: [15, 20] }, { k: 'draw', v: 1 }], T),
    c('n_nippel', 'Nippelzwirbler', 'neutral', 'uncommon', 'skill', 1, [{ k: 'foe', s: 'weak', v: [2, 3] }, { k: 'foe', s: 'vuln', v: [2, 3] }], T),
    c('n_tiefschlag', 'Tiefschlag', 'neutral', 'rare', 'atk', 2, [{ k: 'dmg', v: [12, 16] }, { k: 'foe', s: 'weak', v: 3 }], T),
    // Deck-Typen: Karten, die sich gegenseitig stark machen
    // Lukas – Block-Festung und Wut
    c('l_schildstoss', 'Schildstoss', 'lukas', 'common', 'atk', 1, [{ k: 'dmgFromBlock' }], T),
    c('l_eidgenosse', 'Eidgenosse', 'lukas', 'uncommon', 'skill', 1, [{ k: 'block', v: [8, 11] }, { k: 'self', s: 'str', v: 1 }]),
    c('l_stachel', 'Stacheldraht', 'lukas', 'uncommon', 'power', 1, [{ k: 'power', p: 'thorns', v: [3, 5] }]),
    c('l_urschrei', 'Urschrei', 'lukas', 'uncommon', 'skill', 0, [{ k: 'self', s: 'str', v: [2, 3] }, { k: 'selfDmg', v: 3 }], X),
    c('l_hammer', 'Vorschlaghammer', 'lukas', 'uncommon', 'atk', 3, [{ k: 'dmg', v: [26, 34] }], T),
    c('l_barrikade', 'Barrikade', 'lukas', 'rare', 'power', [2, 1], [{ k: 'power', p: 'keepBlock', v: 1 }]),
    // Jan – Promille stapeln und ausgeben
    c('j_sliwo', 'Sliwowitz', 'jan', 'common', 'skill', 1, [{ k: 'self', s: 'prom', v: [3, 4] }]),
    c('j_kater', 'Katerfrühstück', 'jan', 'common', 'skill', 1, [{ k: 'heal', v: [3, 4] }, { k: 'block', v: [5, 7] }]),
    c('j_kampftrinker', 'Kampftrinker', 'jan', 'uncommon', 'atk', 2, [{ k: 'dmgAllPerProm', v: [3, 4] }]),
    c('j_trinkspruch', 'Trinkspruch', 'jan', 'uncommon', 'power', 1, [{ k: 'power', p: 'onSkillBlock', v: [2, 3] }]),
    c('j_pegel', 'Pegel halten', 'jan', 'rare', 'power', [2, 1], [{ k: 'power', p: 'promKeep', v: 1 }]),
    c('j_filmriss', 'Filmriss', 'jan', 'rare', 'skill', 1, [{ k: 'doubleProm' }, { k: 'selfDmg', v: [4, 2] }], X),
    // Felix – viele billige Karten pro Zug
    c('f_nadel', 'Nadelstich', 'felix', 'common', 'atk', 0, [{ k: 'dmg', v: [3, 4] }, { k: 'draw', v: 1 }], T),
    c('f_reflex', 'Reflexe', 'felix', 'common', 'skill', 0, [{ k: 'block', v: [3, 5] }]),
    c('f_endspurt', 'Endspurt', 'felix', 'uncommon', 'atk', 1, [{ k: 'dmg', v: [5, 7], n: 2 }], T),
    c('f_uhr', 'Taschenuhr', 'felix', 'uncommon', 'skill', 1, [{ k: 'energy', v: 1 }, { k: 'draw', v: [2, 3] }]),
    c('f_akkord', 'Akkordarbeit', 'felix', 'rare', 'power', 1, [{ k: 'power', p: 'onPlayDmg', v: [2, 3] }]),
    c('f_finale', 'Grosses Finale', 'felix', 'rare', 'atk', 2, [{ k: 'dmgPerPlayed', v: [6, 10], per: 5 }], T),
    // Jason – Käfer züchten
    c('s_larven', 'Larven', 'jason', 'common', 'skill', 0, [{ k: 'foe', s: 'bug', v: [2, 3] }], T),
    c('s_schadcode', 'Schadcode', 'jason', 'common', 'atk', 1, [{ k: 'dmg', v: [5, 7] }, { k: 'foe', s: 'bug', v: [2, 3] }], T),
    c('s_kokon', 'Kokon', 'jason', 'common', 'skill', 1, [{ k: 'block', v: [6, 8] }, { k: 'foe', s: 'bug', v: [2, 3] }], T),
    c('s_infektion', 'Infektion', 'jason', 'uncommon', 'power', 1, [{ k: 'power', p: 'bugBonus', v: [1, 2] }]),
    c('s_schwarmangriff', 'Schwarmangriff', 'jason', 'uncommon', 'atk', 1, [{ k: 'dmgPerBug', v: [1, 1.5] }], T),
    c('s_metamorph', 'Metamorphose', 'jason', 'rare', 'power', [2, 1], [{ k: 'power', p: 'bugKeep', v: 1 }]),
    // Brian – Angeschlagen ausnutzen, grosse Einzeltreffer
    c('b_markieren', 'Markieren', 'brian', 'common', 'skill', 0, [{ k: 'foe', s: 'vuln', v: [2, 3] }], T),
    c('b_bourbon', 'Bourbon', 'brian', 'uncommon', 'skill', 0, [{ k: 'self', s: 'str', v: [1, 2] }, { k: 'selfDmg', v: 2 }], X),
    c('b_kopfgeld', 'Kopfgeld', 'brian', 'uncommon', 'atk', 1, [{ k: 'dmg', v: [9, 12] }, { k: 'goldOnKill', v: [12, 18] }], T),
    c('b_nachladen', 'Nachladen', 'brian', 'uncommon', 'skill', [1, 0], [{ k: 'doubleNext' }]),
    c('b_sperrfeuer', 'Sperrfeuer', 'brian', 'rare', 'atk', 2, [{ k: 'dmgAll', v: [7, 9] }, { k: 'foeAll', s: 'vuln', v: 1 }]),
    c('b_zielfernrohr', 'Zielfernrohr', 'brian', 'rare', 'power', 1, [{ k: 'power', p: 'vulnBonus', v: 1 }]),
  ];
  const CARDS = Object.fromEntries(CARD_LIST.map((x) => [x.id, x]));

  const RELICS = {
    // Start-Andenken
    sackmesser: { name: 'Sackmesser', icon: 'knife', color: '#d94b3d', desc: 'Zugbeginn: 3 Block.', starter: true },
    bierkrug: { name: 'Ewiger Humpen', icon: 'mug', color: '#f2b63c', desc: 'Zugbeginn: 1 Promille.', starter: true },
    terminkalender: { name: 'Stundenglas', icon: 'hourglass', color: '#8fd0ff', desc: 'Die erste Karte jedes Zuges kostet 0.', starter: true },
    laptop: { name: 'Runentafel', icon: 'rune', color: '#7ee0a0', desc: 'Kampfbeginn: 4 Käfer auf alle Gegner.', starter: true },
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
    wetzstein: { name: 'Wetzstein', icon: 'sword', color: '#cfd6dd', desc: 'Dein erster Angriff jedes Kampfes: +8 Schaden pro Treffer.' },
    dornenweste: { name: 'Dornenweste', icon: 'crack', color: '#9ad06a', desc: 'Wer dich trifft, verliert 3 LP pro Treffer.' },
    feilscher: { name: 'Feilscherbörse', icon: 'bag', color: '#e9b44c', desc: 'Beim Händler ist alles 20 % billiger.' },
    proviant: { name: 'Proviant', icon: 'camp', color: '#ff9d3c', desc: 'Ausruhen heilt 15 LP mehr.' },
    // Boss-Artefakte: nur als Wahl zu Beginn von Akt 2 und 3
    krone: { name: 'Verfluchte Krone', icon: 'crown', color: '#c79bff', boss: true, desc: 'Jeden Zug +1 Energie, aber 1 Karte weniger.' },
    fass: { name: 'Bodenloses Fass', icon: 'mug', color: '#f2b63c', boss: true, desc: 'Jeden Zug +1 Energie, aber an Rastplätzen kannst du nicht mehr heilen.' },
    kette: { name: 'Protzige Goldkette', icon: 'coin', color: '#ffd04a', boss: true, desc: 'Jeden Zug +1 Energie, aber Kämpfe bringen kein Gold mehr.' },
    herz: { name: 'Trollherz', icon: 'heart', color: '#e0465a', boss: true, desc: '+25 maximale LP und volle Heilung.' },
    kompendium: { name: 'Verbotenes Kompendium', icon: 'book', color: '#9aa7ff', boss: true, desc: 'Jeden Zug 2 Karten mehr, aber du beginnst jeden Kampf 2 Züge angeschlagen.' },
    hammer: { name: 'Runenhammer', icon: 'star', color: '#ffb03c', boss: true, desc: 'Alle deine Hiebe und Deckungen werden sofort verbessert.' },
    phoenix: { name: 'Phönixfeder', icon: 'flame', color: '#ffb03c', desc: 'Einmal pro Lauf: statt zu sterben, stehst du mit 30 % LP wieder auf.' },
    banner: { name: 'Kriegsbanner', icon: 'star', color: '#ff7a5a', desc: 'Nach jedem Elite- und Bosskampf: +5 maximale LP.' },
    kelch: { name: 'Blutkelch', icon: 'heart', color: '#e0465a', desc: 'Jeder besiegte Gegner heilt dich um 2 LP.' },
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
    e('ratte', 'Riesenratte', '', [16, 19], [{ dmg: 5 }, { dmg: 3, times: 2 }]),
    e('koch', 'Wütender Koch', '', [52, 58], [{ dmg: 6, times: 2 }, { vuln: 2, dmg: 5 }, { dmg: 12, str: 1 }]),
    // Akt 2 – Der Nachtwald
    e('kontrolleur', 'Wegelagerer', '', [44, 50], [{ dmg: 11 }, { dmg: 6, weak: 2 }, { block: 8, dmg: 7 }]),
    e('scooter', 'Irrlicht', '', [15, 18], [{ dmg: 6 }, { dmg: 3, times: 2 }]),
    e('musiker', 'Pilzschamane', '', [40, 46], [{ str: 2 }, { dmg: 8 }, { dmg: 5, times: 2 }]),
    e('waschbaer', 'Schattenwolf', '', [34, 38], [{ dmg: 4, times: 3 }, { block: 10 }, { dmg: 10, vuln: 1 }]),
    e('polizist', 'Schwarzer Ritter', '', [95, 105], [{ dmg: 15 }, { vuln: 2, block: 10 }, { dmg: 8, times: 2 }, { str: 2, block: 8 }]),
    e('kater', 'Der Grosse Kater', '', [175, 175], [{ weak: 2, vuln: 2 }, { dmg: 20 }, { dmg: 7, times: 3 }, { str: 3, block: 15 }]),
    e('baer', 'Höhlenbär', '', [60, 66], [{ dmg: 13 }, { str: 2, block: 8 }, { dmg: 7, times: 2 }]),
    e('hexe', 'Sumpfhexe', '', [85, 92], [{ weak: 2, vuln: 1 }, { dmg: 9, times: 2 }, { dmg: 14 }, { block: 14, str: 2 }]),
    // Akt 3 – Die Zitadelle des Morgens
    e('wecker', 'Glockengolem', '', [50, 56], [{ dmg: 7, str: 2 }, { dmg: 5, times: 2 }]),
    e('beamter', 'Steuereintreiber', '', [68, 76], [{ vuln: 2, dmg: 6 }, { dmg: 15 }, { block: 15, dmg: 8 }]),
    e('pendler', 'Gehetzter Bote', '', [22, 26], [{ dmg: 8 }, { dmg: 4, times: 2 }, { block: 6, dmg: 5 }]),
    e('mailflut', 'Flüsterschwarm', '', [45, 50], [{ dmg: 3, times: 4 }, { weak: 2, dmg: 6 }]),
    e('chef', 'Der Vogt', '', [140, 150], [{ dmg: 19 }, { weak: 2, dmg: 10 }, { str: 3, block: 12 }, { dmg: 9, times: 2 }]),
    e('montag', 'Der Ewige Montag', '', [245, 245], [{ dmg: 12, weak: 2, vuln: 2 }, { dmg: 24 }, { dmg: 8, times: 3 }, { str: 3, block: 20 }]),
    e('gargoyle', 'Wasserspeier', '', [58, 64], [{ block: 12, dmg: 6 }, { dmg: 16 }, { dmg: 6, times: 2 }]),
    e('inquisitor', 'Grossinquisitor', '', [130, 138], [{ vuln: 3 }, { dmg: 11, times: 2 }, { dmg: 20 }, { str: 2, block: 14, weak: 1 }]),
  ];
  const ENEMIES = Object.fromEntries(ENEMY_LIST.map((x) => [x.id, x]));

  const ACTS = [
    {
      name: 'Der Tavernenkeller', easy: [['tourist'], ['taube', 'taube'], ['ratte', 'ratte'], ['dart'], ['karaoke']], boss: ['wirt'], elites: [['tuersteher'], ['koch']],
      encounters: [['tourist'], ['dart', 'taube'], ['taube', 'taube', 'taube'], ['karaoke'], ['dart', 'dart'], ['tourist', 'taube'], ['ratte', 'ratte', 'ratte'], ['ratte', 'dart']],
    },
    {
      name: 'Der Nachtwald', easy: [['scooter', 'scooter'], ['kontrolleur'], ['waschbaer'], ['musiker']], boss: ['kater'], elites: [['polizist'], ['hexe']],
      encounters: [['kontrolleur'], ['scooter', 'scooter', 'scooter'], ['musiker', 'scooter'], ['waschbaer', 'waschbaer'], ['kontrolleur', 'scooter'], ['musiker', 'waschbaer'], ['baer'], ['waschbaer', 'scooter', 'scooter']],
    },
    {
      name: 'Die Zitadelle des Morgens', easy: [['pendler', 'pendler'], ['wecker'], ['mailflut'], ['gargoyle']], boss: ['montag'], elites: [['chef'], ['inquisitor']],
      encounters: [['wecker', 'pendler'], ['beamter'], ['pendler', 'pendler', 'pendler'], ['mailflut', 'pendler'], ['beamter', 'pendler'], ['wecker', 'mailflut'], ['gargoyle', 'pendler'], ['gargoyle', 'gargoyle']],
    },
  ];
  const FLOORS_PER_ACT = 16; // 15 Räume plus Boss

  const STATUS = {
    str: { name: 'Wut', icon: 'flame', color: '#ff7a3d', desc: '+1 Schaden pro Angriff je Stapel.' },
    prom: { name: 'Promille', icon: 'mug', color: '#f2b63c', desc: '+1 Schaden pro Angriff je Stapel. Sinkt am Zugende um 1.' },
    weak: { name: 'Müde', icon: 'moon', color: '#9fb4ff', desc: 'Verursacht 25 % weniger Schaden. Sinkt jede Runde um 1.' },
    vuln: { name: 'Angeschlagen', icon: 'crack', color: '#ff6b6b', desc: 'Erleidet 50 % mehr Schaden. Sinkt jede Runde um 1.' },
    bug: { name: 'Käfer', icon: 'beetle', color: '#8fd14f', desc: 'Verliert zu Beginn seines Zuges LP in Höhe der Käfer, dann 1 Käfer weniger.' },
  };

  // Ereignisse: gold/hp sind Kosten der Wahl, ops die Folgen.
  const EVENTS = [
    { id: 'stammtisch', title: 'Der verlassene Stammtisch', icon: 'mug',
      text: 'Ein gedeckter Tisch mitten im Nichts. Die Humpen sind voll, das Trinkgeld liegt unbewacht daneben. Scheiss auf Moral?',
      choices: [
        { label: 'Einen Humpen leeren', hint: '+7 maximale LP', ops: [{ k: 'maxHp', v: 7 }] },
        { label: 'Das Trinkgeld einstecken', hint: '+45 Gold, −6 LP (schlechtes Gewissen)', hp: 6, ops: [{ k: 'gold', v: 45 }] },
      ] },
    { id: 'wahrsagerin', title: 'Die Wahrsagerin', icon: 'eye',
      text: '„Ich sehe … Verbesserungspotenzial.“ Sie streckt die Hand nach deinem Geldbeutel aus.',
      choices: [
        { label: 'Bezahlen', hint: '−35 Gold: verbessere 2 zufällige Karten', gold: 35, ops: [{ k: 'upgrade', v: 2 }] },
        { label: 'Dankend ablehnen', hint: 'Nichts passiert', ops: [] },
      ] },
    { id: 'schrein', title: 'Schrein der Mässigung', icon: 'leaf',
      text: 'Ein moosbewachsener Schrein. Eine Inschrift mahnt: „Weniger ist mehr.“',
      choices: [
        { label: 'Ballast ablegen', hint: 'Entferne einen zufälligen Hieb oder eine Deckung', ops: [{ k: 'removeBasic' }] },
        { label: 'Rasten', hint: 'Heile 15 LP', ops: [{ k: 'heal', v: 15 }] },
      ] },
    { id: 'kobolde', title: 'Würfelspiel der Kobolde', icon: 'coin',
      text: 'Drei Kobolde winken dich an ihren Fasstisch. Die Würfel sehen verdächtig abgegriffen aus.',
      choices: [
        { label: 'Mitspielen', hint: '−40 Gold: 50 % Chance auf 100 Gold', gold: 40, ops: [{ k: 'gamble', chance: 0.5, win: 100 }] },
        { label: 'Weitergehen', hint: 'Nichts passiert', ops: [] },
      ] },
    { id: 'blutpakt', title: 'Der Blutpakt', icon: 'skull',
      text: 'Eine Stimme aus dem Dunkel bietet Macht gegen einen Teil von dir. „Keine Sorge“, raunt sie, „den wichtigen Teil lasse ich dran.“',
      choices: [
        { label: 'Einschlagen', hint: '−8 maximale LP: erhalte ein Artefakt', ops: [{ k: 'maxHp', v: -8 }, { k: 'relic' }] },
        { label: 'Ablehnen', hint: 'Nichts passiert', ops: [] },
      ] },
    { id: 'barde', title: 'Der verirrte Barde', icon: 'scroll',
      text: 'Ein Barde hat sich verlaufen und bietet dir zum Dank für den Weg ein Lied oder seine letzten Münzen.',
      choices: [
        { label: 'Das Lied lernen', hint: 'Erhalte eine zufällige ungewöhnliche Karte', ops: [{ k: 'card', rarity: 'uncommon' }] },
        { label: 'Die Münzen nehmen', hint: '+30 Gold', ops: [{ k: 'gold', v: 30 }] },
      ] },
    { id: 'quelle', title: 'Die Heilquelle', icon: 'potion',
      text: 'Klares Wasser sprudelt aus dem Fels. Es schmeckt nach Minze und zweiter Chance.',
      choices: [
        { label: 'Trinken', hint: 'Heile 25 LP', ops: [{ k: 'heal', v: 25 }] },
        { label: 'Baden', hint: '+4 maximale LP', ops: [{ k: 'maxHp', v: 4 }] },
      ] },
    { id: 'schmied', title: 'Der fahrende Schmied', icon: 'sword',
      text: 'Funken stieben. „Für ein paar Münzen mach ich aus Schrott was Scharfes.“',
      choices: [
        { label: 'Schmieden lassen', hint: '−25 Gold: verbessere 1 zufällige Karte', gold: 25, ops: [{ k: 'upgrade', v: 1 }] },
        { label: 'Am Amboss helfen', hint: '−5 LP: +35 Gold', hp: 5, ops: [{ k: 'gold', v: 35 }] },
      ] },
    { id: 'wirtin', title: 'Die Wirtin vom Goldenen Fass', icon: 'heart',
      text: 'Sie mustert dich von oben bis unten und poliert dabei sehr, sehr langsam ein Glas. „Na, Süsser. Was darf es denn sein?“',
      choices: [
        { label: 'Zurückflirten', hint: '−15 Gold: heile 14 LP (zahlen musst du trotzdem)', gold: 15, ops: [{ k: 'heal', v: 14 }] },
        { label: 'Ihren Spezialschnaps kippen', hint: '−6 LP, +5 maximale LP (brennt wie die Hölle)', hp: 6, ops: [{ k: 'maxHp', v: 5 }] },
        { label: 'Rot werden und gehen', hint: 'Nichts passiert', ops: [] },
      ] },
    { id: 'abschied', title: 'Der Junggesellenabschied', icon: 'mug',
      text: 'Zwölf sturzbesoffene Zwerge in rosa Tutus versperren den Weg. Der Bräutigam trägt einen Bauchladen voller Schnaps und schlechter Entscheidungen.',
      choices: [
        { label: 'Mitsaufen', hint: '−5 LP: verbessere 1 zufällige Karte (Details weisst du morgen nicht mehr)', hp: 5, ops: [{ k: 'upgrade', v: 1 }] },
        { label: 'Den Bauchladen plündern', hint: '−8 LP: +55 Gold (Zwerge treten tief)', hp: 8, ops: [{ k: 'gold', v: 55 }] },
        { label: 'Unauffällig vorbeischleichen', hint: 'Nichts passiert', ops: [] },
      ] },
    { id: 'truhe', title: 'Die verfluchte Truhe', icon: 'chest',
      text: 'Die Truhe knurrt, sabbert und riecht nach nassem Hund. Etwas Seltenes klappert darin.',
      choices: [
        { label: 'Hineingreifen', hint: '−9 LP: erhalte eine seltene Karte', hp: 9, ops: [{ k: 'card', rarity: 'rare' }] },
        { label: 'Lieber nicht', hint: 'Nichts passiert', ops: [] },
      ] },
  ];

  // Sprüche der Helden im Kampf (abschaltbar in den Optionen)
  const QUIPS = {
    lukas: {
      start: ['Ich bin neutral. Meine Hellebarde nicht.', 'Kurz aufwärmen, dann Fressen polieren.', 'Wer zuerst blutet, zahlt das Fondue.'],
      atk: ['Schweizer Präzision, direkt in die Fresse!', 'Das war erst das Aufwärmgewicht.', 'Stillhalten, du Sauhund!', 'Pünktlich wie ein Uhrwerk, hart wie ein Gotthard.'],
      skill: ['Bollwerk steht. Wie ich nach zwölf Bier.', 'Erst denken, dann draufhauen.', 'Mich schiebt hier keiner. Hab ich auf dem Schwingfest gelernt.'],
      hurt: ['Verdammte Scheisse, die Rüstung war frisch poliert!', 'Aua, du Arsch!', 'Das gibt einen Eintrag ins Unfallprotokoll.'],
      kill: ['Sauber weggeputzt. Wie mein Bankkonto.', 'Der steht nicht mehr auf. Im Gegensatz zu mir heute Morgen.', 'Nächster Lappen, bitte.'],
      low: ['Scheisse, ich blute auf die guten Stiefel.', 'Jetzt bin ich aber nicht mehr neutral.'],
    },
    jan: {
      start: ['Halt mein Bier. Nein, warte, das brauch ich.', 'Na zdraví, ihr Säcke!', 'Wer von euch dreien will zuerst? Ach so, ihr seid nur einer.'],
      atk: ['Ups. Wollte eigentlich den daneben treffen.', 'Prost, du Penner!', 'Wissenschaftlich betrachtet tut das weh.', 'Das war für den verschütteten Schnaps!'],
      skill: ['Noch einer geht immer rein. Sagt sie auch.', 'Funktionskleidung. Funktioniert.', 'Moment, ich muss das kurz nachschlagen. Und nachschenken.'],
      hurt: ['Au! Mein Bier! Und mein Gesicht.', 'Kurva!', 'Nicht auf die Leber, die hat genug Probleme!'],
      kill: ['Der hat weniger vertragen als ich.', 'Schon umgekippt? Amateur.', 'Den trag ich nicht nach Hause.'],
      low: ['Ich seh doppelt. Beide sehen scheisse aus.', 'Ich brauch einen Arzt. Oder ein Bier. Eher das Bier.'],
    },
    felix: {
      start: ['Pünktlich zur Schlägerei.', 'Ich hab einen Termin: 20 Uhr, dir aufs Maul.', 'Von hier unten seht ihr noch hässlicher aus.'],
      atk: ['Schienbein, Arschloch!', 'Klein, aber ich komm überall ran.', 'Zack, abgeheftet!', 'Das war DIN-genormt in die Eier.'],
      skill: ['Ordnung muss sein, du Chaot.', 'Auf die Grösse kommt es nicht an. Sagt man.', 'Schnell rein, schnell raus. Meine Spezialität.'],
      hurt: ['Wer war das?! Ich schreib dich auf!', 'Verdammte Axt, das gibt eine Beschwerde!', 'Nicht die Brille, du Vollidiot!'],
      kill: ['Ordnungsgemäss erledigt. Stempel drauf.', 'Vorgang abgeschlossen.', 'Wer ist jetzt klein, hm?'],
      low: ['Ich blute rot. Passt wenigstens zu den Haaren.', 'Das war so nicht im Zeitplan, Scheisse nochmal.'],
    },
    jason: {
      start: ['Hast du es schon mit Sterben probiert?', 'Ticket eröffnet: Gegner nervt.', 'Ich fixe das. Mit Gewalt.'],
      atk: ['Feature, kein Bug.', 'Hart rebootet!', 'Ctrl, Alt, Fresse.', 'Das war ein Zero-Day in deine Visage.'],
      skill: ['Ich steck dir was rein. Käfer. Ich meine Käfer.', 'Läuft bei mir. Bei dir gleich nicht mehr.', 'Kurz Hand anlegen, dann läuft er wieder. Der Zauber.'],
      hurt: ['Kernel Panic, verdammte Scheisse!', 'Aua! Das ist nicht abwärtskompatibel!', 'Wer hat dem Admin-Rechte gegeben?!'],
      kill: ['Prozess beendet.', 'Deinstalliert, du Bloatware.', 'Der kommt auch im abgesicherten Modus nicht mehr hoch.'],
      low: ['Akku bei fünf Prozent. Wie meine Laune.', 'Ich brauch ein Backup. Von mir.'],
    },
    brian: {
      start: ['Howdy. Ist deine Mutter auch hier?', 'Yeehaw, ihr Hurensöhne!', 'Ich hab eine grosse Büchse und keine Hemmungen.'],
      atk: ['Friss Blei, du Mistkerl!', 'Grüsse aus Texas, Arschloch!', 'So macht man das in Amerika!', 'Die war geladen. Ich übrigens auch.'],
      skill: ['Darlin’, bei mir ist immer Jagdsaison.', 'Ich ziel immer auf reife Jahrgänge.', 'Mit Charme und Schrot kommt man überall rein.'],
      hurt: ['Son of a bitch!', 'Nicht ins Gesicht, davon lebe ich!', 'Verdammt, der Bart ist angesengt!'],
      kill: ['Grüss deine Mama von mir.', 'Der Nächste. Oder seine Mutter.', 'Das nenn ich einen sauberen Abgang.'],
      low: ['Nur ein Kratzer. Ein verdammt tiefer Kratzer.', 'Wenn ich sterbe, löscht meinen Browserverlauf.'],
    },
  };
  const TAUNTS = {
    wirt: 'Letzte Runde, ihr Flaschen!', kater: 'MIAU, ihr Opfer.', montag: 'Ich komme. Jede verdammte Woche.',
    tuersteher: 'Du kommst hier nicht rein.', koch: 'Heute auf der Karte: du.', polizist: 'Ausweis. Und dann Fresse.',
    hexe: 'Na, mein Hübscher? Komm näher.', chef: 'Überstunden. Unbezahlt. Für immer.', inquisitor: 'Beichte. Es wird wehtun.',
  };
  const EPITAPHS = {
    lukas: ['Starb, wie er lebte: breit.', 'Neutral bis zum Schluss. Hat ihm einen Scheiss genützt.'],
    jan: ['Sein letztes Wort: „Prost.“', 'Die Leber hat länger durchgehalten als erwartet.'],
    felix: ['Pünktlich gestorben. Immerhin.', 'Wurde übersehen. Diesmal von der Rettung.'],
    jason: ['Fatal Error. Kein Backup.', 'Hat es aus-, aber nicht wieder eingeschaltet.'],
    brian: ['Hinterlässt eine Büchse und sehr viele enttäuschte Mütter.', 'Sein Browserverlauf wurde leider nicht gelöscht.'],
  };

  const POTIONS = {
    heil: { name: 'Heiltrank', color: '#e0465a', desc: 'Heile 15 LP. Geht auch ausserhalb von Kämpfen.', anytime: true, ops: [{ k: 'heal', v: 15 }] },
    feuer: { name: 'Feuerwasser', color: '#ff7a2a', desc: '10 Schaden an ALLEN Gegnern.', ops: [{ k: 'dmgAll', v: 10 }] },
    panzer: { name: 'Panzertrank', color: '#5b9bd5', desc: '12 Block.', ops: [{ k: 'block', v: 12 }] },
    kraft: { name: 'Krafttrunk', color: '#ff5a3a', desc: '+2 Wut für diesen Kampf.', ops: [{ k: 'self', s: 'str', v: 2 }] },
    wach: { name: 'Wachmacher', color: '#f2d21d', desc: '+2 Energie.', ops: [{ k: 'energy', v: 2 }] },
    weisheit: { name: 'Trank der Einsicht', color: '#b98cff', desc: 'Ziehe 3 Karten.', ops: [{ k: 'draw', v: 3 }] },
    schlaf: { name: 'Schlummertrunk', color: '#9fb4ff', desc: '3 Müde auf ALLE Gegner.', ops: [{ k: 'foeAll', s: 'weak', v: 3 }] },
    kaefer: { name: 'Käferglas', color: '#8fd14f', desc: '6 Käfer auf ALLE Gegner.', ops: [{ k: 'foeAll', s: 'bug', v: 6 }] },
  };
  // Gaben zum Start eines Laufs: drei davon stehen zur Wahl
  const BOONS = [
    { label: 'Deftige Brotzeit', hint: '+8 maximale LP', ops: [{ k: 'maxHp', v: 8 }] },
    { label: 'Prall gefüllter Beutel', hint: '+100 Gold', ops: [{ k: 'gold', v: 100 }] },
    { label: 'Ein guter Rat', hint: 'Verbessere 2 zufällige Karten', ops: [{ k: 'upgrade', v: 2 }] },
    { label: 'Ballast abwerfen', hint: 'Entferne 2 zufällige Hiebe oder Deckungen', ops: [{ k: 'removeBasic' }, { k: 'removeBasic' }] },
    { label: 'Ein Geheimtipp', hint: 'Erhalte eine seltene Karte', ops: [{ k: 'card', rarity: 'rare' }] },
    { label: 'Das Zeug unterm Tresen', hint: '−7 LP: erhalte ein Artefakt', hp: 7, ops: [{ k: 'relic' }] },
    { label: 'Zwei alte Rezepte', hint: 'Erhalte 2 ungewöhnliche Karten', ops: [{ k: 'card', rarity: 'uncommon' }, { k: 'card', rarity: 'uncommon' }] },
  ];

  return { POTIONS, BOONS, QUIPS, TAUNTS, EPITAPHS, EVENTS, CHARACTERS, CARDS, CARD_LIST, RELICS, ENEMIES, ACTS, FLOORS_PER_ACT, STATUS };
})();

if (typeof module !== 'undefined') module.exports = Data;
