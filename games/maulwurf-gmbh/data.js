// Maulwurf GmbH – Spieldaten: Erdschichten, Blöcke, Upgrade-Baum, Erfolge.
const Data = (() => {
  const TILE = 48;     // Pixel pro Block
  const COLS = 17;     // Blöcke pro Reihe
  const CORE = 500;    // Tiefe (m) des Erdkerns; 1 Reihe = 1 m

  // Blöcke: hp, Wert (Taler), Farbe, Kristalle, Besonderes
  const TILES = {
    erde:     { name: 'Erde', hp: 1, v: 1, c: '#6b4426', c2: '#5a3820' },
    wurzel:   { name: 'Wurzel', hp: 2, v: 2, c: '#7a5230', c2: '#a0703c', deco: 'wurzel' },
    kohle:    { name: 'Kohle', hp: 2, v: 6, c: '#6b4426', ore: '#1d1d1f', orename: 'Kohle' },
    kupfer:   { name: 'Kupfer', hp: 3, v: 15, c: '#6b4426', ore: '#d9813a', orename: 'Kupfer' },
    lehm:     { name: 'Lehm', hp: 4, v: 3, c: '#8a5a32', c2: '#7a4e2a' },
    fels:     { name: 'Fels', hp: 14, v: 4, c: '#6c6862', c2: '#5c5852' },
    eisen:    { name: 'Eisen', hp: 10, v: 45, c: '#6c6862', ore: '#c9a690', orename: 'Eisen' },
    silber:   { name: 'Silber', hp: 14, v: 110, c: '#6c6862', ore: '#e8eef2', orename: 'Silber' },
    kstein:   { name: 'Kristallstein', hp: 35, v: 10, c: '#3b3552', c2: '#332d48' },
    gold:     { name: 'Gold', hp: 30, v: 480, c: '#3b3552', ore: '#ffd23a', orename: 'Gold' },
    amethyst: { name: 'Amethyst', hp: 40, v: 60, c: '#3b3552', ore: '#c07af0', orename: 'Amethyst', kr: 1 },
    fossil:   { name: 'Fossil', hp: 60, v: 3000, c: '#3b3552', ore: '#efe3c4', orename: 'Fossil', deco: 'fossil' },
    basalt:   { name: 'Basalt', hp: 110, v: 25, c: '#2b2424', c2: '#231d1d' },
    obsidian: { name: 'Obsidian', hp: 160, v: 1800, c: '#2b2424', ore: '#6a4aa8', orename: 'Obsidian' },
    rubin:    { name: 'Rubin', hp: 200, v: 5200, c: '#2b2424', ore: '#ff3a5a', orename: 'Rubin', kr: 3 },
    lava:     { name: 'Lava', hp: 40, v: 0, c: '#ff5a1a', c2: '#ffb02a', hazard: 2 },
    kern:     { name: 'Kernstein', hp: 420, v: 80, c: '#5a1a10', c2: '#7a2614' },
    diamant:  { name: 'Diamant', hp: 500, v: 24000, c: '#5a1a10', ore: '#bff6ff', orename: 'Diamant', kr: 8 },
    splitter: { name: 'Kernsplitter', hp: 600, v: 9000, c: '#5a1a10', ore: '#ffe07a', orename: 'Kernsplitter', kr: 20 },
    herz:     { name: 'Herz der Erde', hp: 250000, v: 2000000, c: '#ff8a2a', c2: '#ffe07a', heart: 1 },
    tnt:      { name: 'Sprengkiste', hp: 1, v: 0, c: '#c0392b', tnt: 1 },
    wurm:     { name: 'Regenwurm-Snack', hp: 1, v: 0, c: '#6b4426', snack: 1 },
  };

  // Schichten: ab Tiefe, Grundblöcke (Gewicht), Erze (Chance pro Block)
  const LAYERS = [
    { from: 0, name: 'Mutterboden', bg: '#2a1a0f', base: [['erde', 8], ['wurzel', 1]], ores: [['kohle', 0.06], ['kupfer', 0.025]] },
    { from: 60, name: 'Lehm und Fels', bg: '#241a14', base: [['lehm', 5], ['fels', 3]], ores: [['kupfer', 0.03], ['eisen', 0.04], ['silber', 0.018]] },
    { from: 160, name: 'Kristallhöhlen', bg: '#16131f', base: [['kstein', 1]], ores: [['silber', 0.02], ['gold', 0.03], ['amethyst', 0.03], ['fossil', 0.003]], caves: 0.12 },
    { from: 300, name: 'Magma', bg: '#1d0d0a', base: [['basalt', 1]], ores: [['gold', 0.015], ['obsidian', 0.03], ['rubin', 0.012]], hazard: ['lava', 0.05] },
    { from: 450, name: 'Erdkern', bg: '#2a0b06', base: [['kern', 1]], ores: [['obsidian', 0.02], ['diamant', 0.02], ['splitter', 0.01]], hazard: ['lava', 0.04] },
  ];

  // Upgrade-Baum. pos in Rasterfeldern, req = Vorgänger (einer reicht).
  // fx: Werte pro Stufe. Wirkungen siehe core.js stats().
  const N = (id, name, desc, max, cost, grow, pos, req, fx, extra = {}) => ({ id, name, desc, max, cost, grow, pos, req, fx, ...extra });
  const UPGRADES = [
    N('kralle', 'Schärfere Krallen', '+1 Grabkraft', 10, 5, 1.5, [0, 0], [], { dmg: 1 }),
    // Ausdauer (oben)
    N('lunge', 'Große Lunge', '+3 s Puste', 8, 12, 1.7, [0, -1], ['kralle'], { puste: 3 }),
    N('wurmnase', 'Wurmnase', 'Mehr Regenwurm-Snacks (+1 s Puste pro Snack)', 5, 60, 1.9, [-1, -2], ['lunge'], { wurm: 0.002, wurmT: 1 }),
    N('fruehstueck', 'Zweites Frühstück', '+5 s Puste', 6, 400, 2.2, [0, -3], ['lunge'], { puste: 5 }),
    N('zaehigkeit', 'Dickes Fell', 'Lava und Gefahren kosten 25 % weniger Puste', 3, 20000, 3, [1, -4], ['fruehstueck'], { hazard: 0.25 }),
    N('kaffee', 'Grubenkaffee', '+8 s Puste', 5, 15000, 2.6, [0, -5], ['fruehstueck'], { puste: 8 }),
    N('wurmfarm', 'Wurmfarm', 'Snacks geben +2 s', 4, 2e5, 3, [-1, -6], ['kaffee'], { wurmT: 2 }),
    N('sauerstoff', 'Sauerstoffflasche', '+12 s Puste', 4, 3e6, 3, [0, -7], ['kaffee'], { puste: 12 }),
    // Grabkraft (rechts)
    N('tempo', 'Flinke Pfoten', '+15 % Grabtempo', 10, 25, 1.65, [1, 0], ['kralle'], { rate: 0.15 }),
    N('stahl', 'Stahlkrallen', '+40 % Grabkraft', 8, 150, 1.9, [2, 0], ['tempo'], { dmgPct: 0.4 }),
    N('wucht', 'Wuchtiger Hieb', '+3 Grabkraft', 10, 900, 1.7, [3, -1], ['stahl'], { dmg: 3 }),
    N('krit', 'Volltreffer', '+5 % Chance auf dreifache Grabkraft', 8, 1200, 1.9, [3, 1], ['stahl'], { crit: 0.05 }),
    N('bohrer', 'Handbohrer', '+75 % Grabkraft', 8, 12000, 2.1, [4, 0], ['wucht', 'krit'], { dmgPct: 0.75 }),
    N('kritmult', 'Schwachstelle', 'Volltreffer +1x stärker', 5, 50000, 2.4, [5, 1], ['bohrer'], { critMult: 1 }),
    N('hydraulik', 'Hydraulik-Klauen', '+20 % Grabtempo', 8, 80000, 2.2, [5, -1], ['bohrer'], { rate: 0.2 }),
    N('diamantbohrer', 'Diamantbohrer', '+150 % Grabkraft', 8, 1e6, 2.4, [6, 0], ['hydraulik', 'kritmult'], { dmgPct: 1.5 }),
    N('presslufthammer', 'Presslufthammer', '+25 Grabkraft', 10, 4e6, 2, [7, -1], ['diamantbohrer'], { dmg: 25 }),
    N('laserkralle', 'Laserkralle', 'Grabkraft x2', 5, 5e7, 3.5, [7, 1], ['diamantbohrer'], { dmgX: 1 }),
    // Reichweite und Bewegung (unten rechts)
    N('radius', 'Breite Schaufel', '+12 % Grabradius', 8, 40, 1.8, [1, 1], ['kralle'], { radius: 0.12 }),
    N('flink', 'Wieselflink', '+15 % Tempo durch die Erde', 6, 90, 1.8, [2, 2], ['radius'], { speed: 0.15 }),
    N('schaufelrad', 'Schaufelrad', '+15 % Grabradius', 6, 6000, 2.3, [1, 3], ['radius'], { radius: 0.15 }),
    N('tunnelblick', 'Tunnelblick', '+25 % Tempo durch die Erde', 5, 40000, 2.4, [2, 4], ['schaufelrad', 'flink'], { speed: 0.25 }),
    N('riesenschaufel', 'Riesenschaufel', '+20 % Grabradius', 5, 2e6, 2.8, [1, 5], ['tunnelblick'], { radius: 0.2 }),
    // Wert und Erze (links)
    N('waage', 'Geeichte Waage', '+20 % Taler', 10, 20, 1.6, [-1, 0], ['kralle'], { value: 0.2 }),
    N('lupe', 'Erzlupe', '+15 % mehr Erzadern', 8, 70, 1.85, [-2, 0], ['waage'], { ore: 0.15 }),
    N('haendler', 'Erzhändler', '+35 % Wert aller Erze', 8, 500, 1.9, [-3, -1], ['lupe'], { oreValue: 0.35 }),
    N('glueck', 'Glücksklee', '+4 % Chance auf doppelte Ausbeute', 8, 2500, 2, [-3, 1], ['lupe'], { double: 0.04 }),
    N('kristallauge', 'Kristallauge', '+1 Kristall pro Kristallfund', 5, 30000, 2.5, [-4, 0], ['haendler', 'glueck'], { kr: 1 }),
    N('boerse', 'Rohstoffbörse', '+60 % Taler', 8, 150000, 2.3, [-5, -1], ['kristallauge'], { value: 0.6 }),
    N('schatzkarte', 'Schatzkarte', '+30 % mehr Erzadern', 5, 6e5, 2.5, [-5, 1], ['kristallauge'], { ore: 0.3 }),
    N('goldader', 'Goldene Nase', 'Taler x2', 5, 2e7, 3.2, [-6, 0], ['boerse', 'schatzkarte'], { valueX: 1 }),
    // Sprengstoff und Ketten (unten links)
    N('tnt', 'Sprengmeister', 'Sprengkisten tauchen auf (+0,2 % pro Stufe)', 6, 300, 1.9, [-1, 1], ['kralle'], { tnt: 0.002 }),
    N('bumm', 'Mehr Bumm', '+25 % Explosionsradius', 6, 2000, 2.1, [-2, 2], ['tnt'], { blast: 0.25 }),
    N('kette', 'Kettenreaktion', 'Jede Explosion in Folge gibt +3 % Taler (bis 20er-Kette)', 5, 8000, 2.3, [-1, 3], ['tnt'], { chain: 0.03 }),
    N('nitro', 'Nitroglyzerin', 'Explosionen machen 3x mehr Schaden', 5, 90000, 2.5, [-2, 4], ['bumm', 'kette'], { blastDmg: 2 }),
    N('kistenregen', 'Kistenregen', '+0,3 % mehr Sprengkisten', 5, 7e5, 2.6, [-1, 5], ['nitro'], { tnt: 0.003 }),
    // Firma (ganz unten)
    N('aufzug', 'Förderaufzug', 'Starte jede Schicht 10 % tiefer (deiner Bestmarke)', 7, 1500, 2.3, [0, 2], ['radius', 'tnt'], { lift: 0.08 }),
    N('kollege', 'Kollegen einstellen', '+1 Maulwurf, der auch ohne dich gräbt', 10, 5000, 2.2, [0, 4], ['aufzug'], { workers: 1 }),
    N('gewerkschaft', 'Betriebsrat', 'Kollegen graben 50 % mehr', 6, 1e5, 2.6, [1, 6], ['kollege'], { workerPct: 0.5 }),
    N('schichtplan', 'Nachtschicht', 'Kollegen arbeiten bis zu 4 Std. länger offline', 3, 4e5, 3, [-1, 6], ['kollege'], { offlineH: 4 }),
    N('grosslift', 'Expressaufzug', 'Starte 5 % tiefer', 4, 5e6, 3, [0, 7], ['gewerkschaft', 'schichtplan'], { lift: 0.05 }),
  ];
  // Vorstandsetage: kostet Aktien (Neustart-Währung), bleibt für immer
  const BOARD = [
    N('b_bonus', 'Dividende', 'Jede Aktie gibt +2 % mehr Taler (zusätzlich)', 10, 1, 1.6, [0, 0], [], { aktieBonus: 0.02 }, { cur: 'aktien' }),
    N('b_start', 'Startkapital', 'Beginne mit 500 Taler pro Stufe hoch 3', 5, 2, 1.8, [1, 0], ['b_bonus'], { startCash: 1 }, { cur: 'aktien' }),
    N('b_puste', 'Firmenfitness', '+5 s Puste dauerhaft', 5, 2, 1.8, [-1, 0], ['b_bonus'], { puste: 5 }, { cur: 'aktien' }),
    N('b_auto', 'Automatik-Aufzug', 'Aufzug-Upgrades bleiben beim Neustart', 1, 8, 1, [0, 1], ['b_start', 'b_puste'], { keepLift: 1 }, { cur: 'aktien' }),
    N('b_kraft', 'Erbgut', 'Grabkraft x1,5 pro Stufe', 5, 4, 2, [1, 1], ['b_start'], { dmgX: 0.5 }, { cur: 'aktien' }),
    N('b_kr', 'Kristallnase', 'Kristalle x2', 3, 5, 2.5, [-1, 1], ['b_puste'], { krX: 1 }, { cur: 'aktien' }),
  ];
  // Kristall-Laden: kostet Kristalle, bleibt beim Neustart
  const GEMS = [
    N('g_value', 'Funkelnde Bilanz', '+25 % Taler', 20, 3, 1.45, [0, 0], [], { value: 0.25 }, { cur: 'kr' }),
    N('g_dmg', 'Kristallkrallen', '+25 % Grabkraft', 20, 3, 1.45, [1, 0], [], { dmgPct: 0.25 }, { cur: 'kr' }),
    N('g_puste', 'Kristallwasser', '+2 s Puste', 10, 5, 1.6, [2, 0], [], { puste: 2 }, { cur: 'kr' }),
  ];

  const ACH = [
    { id: 'd25', name: 'Erster Spatenstich', desc: '25 m tief', test: (s) => s.best >= 25 },
    { id: 'd60', name: 'Raus aus dem Garten', desc: '60 m tief', test: (s) => s.best >= 60 },
    { id: 'd160', name: 'Höhlenforscher', desc: '160 m tief', test: (s) => s.best >= 160 },
    { id: 'd300', name: 'Heiße Pfoten', desc: '300 m tief', test: (s) => s.best >= 300 },
    { id: 'd450', name: 'Kernkraft', desc: '450 m tief', test: (s) => s.best >= 450 },
    { id: 'core', name: 'Herz der Erde', desc: 'Den Erdkern geknackt', test: (s) => s.coreDone >= 1 },
    { id: 't1k', name: 'Taschengeld', desc: '1.000 Taler verdient', test: (s) => s.total >= 1e3 },
    { id: 't1m', name: 'Millionär', desc: '1 Mio. Taler verdient', test: (s) => s.total >= 1e6 },
    { id: 't1b', name: 'Milliardär', desc: '1 Mrd. Taler verdient', test: (s) => s.total >= 1e9 },
    { id: 'c10', name: 'Kettenhund', desc: '10 Explosionen in Folge', test: (s) => s.bestChain >= 10 },
    { id: 'c30', name: 'Feuerwerk', desc: '30 Explosionen in Folge', test: (s) => s.bestChain >= 30 },
    { id: 'fossil', name: 'Paläontologe', desc: 'Ein Fossil ausgegraben', test: (s) => (s.found.fossil || 0) >= 1 },
    { id: 'diamant', name: 'Glitzer!', desc: 'Einen Diamanten gefunden', test: (s) => (s.found.diamant || 0) >= 1 },
    { id: 'w5', name: 'Kleinunternehmer', desc: '5 Kollegen eingestellt', test: (s) => (s.up.kollege || 0) >= 5 },
    { id: 'runs50', name: 'Stammbelegschaft', desc: '50 Schichten gegraben', test: (s) => s.runs >= 50 },
    { id: 'prest', name: 'Börsengang', desc: 'Die Firma an die Börse gebracht', test: (s) => s.prestiges >= 1 },
  ];

  return { TILE, COLS, CORE, TILES, LAYERS, UPGRADES, BOARD, GEMS, ACH };
})();
if (typeof module !== 'undefined') module.exports = Data;
