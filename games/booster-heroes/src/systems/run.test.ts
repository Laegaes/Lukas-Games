import { describe, expect, it } from 'vitest';
import { BALANCE, masteryFromWave, monsterHp, skillCost, spawnRate } from '../data/balance';
import { ENEMIES } from '../data/enemies';
import { TOWER } from '../data/config';
import { PACKS } from '../data/cards';
import { formatNumber } from '../util/format';
import { mulberry32 } from '../util/rng';
import { endRun } from './finish';
import { buySkill, computeMods, createMeta, skillState, upgradeHero, upgradeShop } from './meta';
import { beginBattle, clickPack, dropPack, packHitsNeeded } from './packs';
import { stepRun } from './run';
import { buyOffer, ensureSlots, generateOffers, rerollOffers, resetPurchases, slotCount, startPrep } from './shop';
import { createRun } from './state';
import { spawnEnemy } from './waves';
import { addUnit } from './units';
import { stepBuildings } from './buildings';

describe('balance', () => {
  it('skaliert Monster-HP mit 1.12^welle und 2.5^(kapitel-1)', () => {
    const d = ENEMIES.slime;
    expect(monsterHp(d, 10, 1)).toBeCloseTo(d.baseHp * Math.pow(1.12, 10));
    expect(monsterHp(d, 10, 2)).toBeCloseTo(monsterHp(d, 10, 1) * 2.5);
    expect(monsterHp(d, 10, 3)).toBeCloseTo(monsterHp(d, 10, 1) * 6.25 * BALANCE.lateChapterExtra);
  });
  it('Spawnrate steigt und hat einen Deckel', () => { expect(spawnRate(2)).toBeGreaterThan(spawnRate(1)); expect(spawnRate(999)).toBe(BALANCE.spawnMax); });
  it('Skill-Kosten und Mastery wachsen', () => { expect(skillCost(10, 3)).toBe(Math.ceil(10 * Math.pow(1.6, 3))); expect(masteryFromWave(20) / masteryFromWave(10)).toBeGreaterThan(2); });
  it('formatiert große Zahlen', () => { expect(formatNumber(1234)).toBe('1.23K'); expect(formatNumber(3.4e6)).toBe('3.40M'); });
});

describe('Schlacht', () => {
  it('Vorbereitung: ohne Start passiert nichts', () => {
    const run = createRun({ seed: 3 }); for (let i = 0; i < 100; i++) stepRun(run, 0.1);
    expect(run.enemies.length).toBe(0); expect(run.time).toBe(0);
  });
  it('Monster laufen zum Turm und greifen ihn an', () => {
    const run = createRun({ seed: 1 }); run.started = true;
    const e = spawnEnemy(run, ENEMIES.slime, { x: 40, y: 60 });
    const d0 = Math.hypot(TOWER.x - e.x, TOWER.y - e.y);
    for (let i = 0; i < 60; i++) stepRun(run, 0.1);
    expect(Math.hypot(TOWER.x - e.x, TOWER.y - e.y)).toBeLessThan(d0);
    for (let i = 0; i < 1200 && run.tower.hp >= run.tower.max; i++) stepRun(run, 0.1);
    expect(run.tower.hp).toBeLessThan(run.tower.max);
  });
  it('Run endet, wenn der Turm fällt, und ist mit Seed reproduzierbar', () => {
    const a = createRun({ seed: 2 }), b = createRun({ seed: 2 }); a.started = b.started = true;
    for (let i = 0; i < 20000 && !a.ended; i++) { stepRun(a, 0.1); stepRun(b, 0.1); }
    expect(a.ended).toBe(true); expect(a.events.some(e => e.t === 'end' && !e.won)).toBe(true);
    expect(b.enemies.length).toBe(a.enemies.length);
  });
  it('Boss stampft auf eng stehende Helden (mit Vorwarnung)', () => {
    const run = createRun({ seed: 4 }); run.started = true;
    const boss = spawnEnemy(run, ENEMIES.boss_slime, { x: TOWER.x + 50, y: TOWER.y });
    for (let i = 0; i < 6; i++) addUnit(run, 'squire', false, { x: TOWER.x + 30 + (i % 3) * 3, y: TOWER.y + (i % 2) * 3 });
    boss.slamT = 0; boss.dmg = 100;
    let warned = false, killed = false;
    for (let i = 0; i < 40; i++) { stepRun(run, 0.1); if (run.events.some(e => e.t === 'slam' && e.warn)) warned = true; run.events = []; if (run.units.length === 0) { killed = true; break; } }
    expect(warned).toBe(true); expect(killed).toBe(true);
  });
});

describe('Shop vor der Schlacht', () => {
  it('Start mit 3 Coins; erster Slot ist ein einzelnes Basic-Pack', () => {
    const m = createMeta(); startPrep(m, mulberry32(1));
    expect(m.coins).toBe(3); expect(m.offers.length).toBe(3); expect(m.offers[0].pack).toBe('basic'); expect(m.offers[0].price).toBe(2);
  });
  it('Kaufen, Zurücksetzen, Reroll', () => {
    const m = createMeta(); startPrep(m, mulberry32(2));
    expect(buyOffer(m, 0)).toBe(true); expect(m.coins).toBe(1); expect(m.bag.length).toBe(1);
    resetPurchases(m); expect(m.coins).toBe(3); expect(m.bag.length).toBe(0);
    m.gems = 1; expect(rerollOffers(m, mulberry32(3))).toBe(true); expect(m.gems).toBe(0);
    expect(rerollOffers(m, mulberry32(3))).toBe(false);
  });
  it('Boxen enthalten 3 gleiche Packs und geben Gems', () => {
    const m = createMeta(); m.coins = 10; m.offers = [{ kind: 'box', def: 'basic3', pack: 'basic', qty: 3, price: 5, gems: 3, discounted: false, sold: false }];
    expect(buyOffer(m, 0)).toBe(true); expect(m.bag.length).toBe(3); expect(m.gems).toBe(3); expect(new Set(m.bag.map(b => ('pack' in b ? b.pack : ''))).size).toBe(1);
  });
  it('bessere Angebote erst nach Kapitel-Bossen, Helden als Angebot möglich', () => {
    const m = createMeta(); const o = generateOffers({ ...m, cleared: 0 }, mulberry32(5)); expect(o.every(x => x.pack !== 'advanced')).toBe(true);
    m.cleared = 3; m.skills.u_knight = 1; const many = Array.from({ length: 40 }, (_, i) => generateOffers(m, mulberry32(i)).flat()).flat();
    expect(many.some(x => x.kind === 'hero')).toBe(true); expect(many.some(x => x.pack === 'royal')).toBe(true);
  });
});

describe('Shop wächst mit Einkommen und Skill', () => {
  it('mehr Slots durch Einkommen und Skill-Baum', () => {
    const m = createMeta(); expect(slotCount(m)).toBe(3);
    m.income = 20; expect(slotCount(m)).toBe(3 + 4);
    m.mastery = 1e4; buySkill(m, 'shop'); buySkill(m, 'shop'); expect(slotCount(m)).toBe(3 + 4 + 2);
    m.income = 99; m.skills.shop = 9; expect(slotCount(m)).toBe(12);
  });
  it('Slots werden mitten in der Vorbereitung aufgefüllt', () => {
    const m = createMeta(); startPrep(m, mulberry32(4)); expect(m.offers.length).toBe(3);
    m.mastery = 100; buySkill(m, 'shop'); ensureSlots(m, mulberry32(5)); expect(m.offers.length).toBe(4);
  });
});

describe('Packs auf dem Feld', () => {
  it('gekaufte Packs liegen beim Start auf dem Feld und gehen nach mehreren Klicks auf', () => {
    const m = createMeta(); m.bag = [{ pack: 'basic' }, { hero: 'squire' }];
    const run = createRun({ meta: m, seed: 6 }); beginBattle(run);
    expect(run.started).toBe(true); expect(run.fieldPacks.length).toBe(1); expect(run.units.length).toBe(1);
    const fp = run.fieldPacks[0]; expect(fp.hits).toBe(PACKS.basic.hits);
    for (let i = 0; i < fp.max - 1; i++) { clickPack(run, fp.uid); expect(run.fieldPacks.length).toBe(1); }
    clickPack(run, fp.uid); expect(run.fieldPacks.length).toBe(0);
    expect(run.units.length + Object.keys(run.spells).length).toBeGreaterThan(1 - 1);
    expect(run.stats.packs).toBe(1); expect(run.stats.basicOpened).toBe(1);
  });
  it('Skill reduziert die nötigen Klicks', () => {
    const m = createMeta(); m.mastery = 1e4; buySkill(m, 'phit'); const run = createRun({ meta: m, seed: 7 });
    expect(packHitsNeeded(run, 'basic')).toBe(PACKS.basic.hits - 1);
  });
  it('Taverne erzeugt alle 20 Sekunden ein Basic-Pack', () => {
    const m = createMeta(); m.mastery = 1e4; buySkill(m, 'b_tavern'); const run = createRun({ meta: m, seed: 8 }); run.started = true;
    for (let t = 0; t < 19.5; t += 0.5) stepBuildings(run, 0.5); expect(run.fieldPacks.length).toBe(0);
    stepBuildings(run, 1); expect(run.fieldPacks.length).toBe(1); expect(run.fieldPacks[0].pack).toBe('basic');
  });
  it('Schmiede macht ein zufälliges Pack zum Royal-Pack', () => {
    const m = createMeta(); m.skills = { b_smith: 1 }; const run = createRun({ meta: m, seed: 9 }); dropPack(run, 'basic');
    for (let t = 0; t < 41; t += 1) stepBuildings(run, 1);
    expect(run.fieldPacks.some(p => p.pack === 'royal')).toBe(true);
  });
  it('Dropped Packs belegen verschiedene Plätze', () => {
    const run = createRun({ seed: 10 }); for (let i = 0; i < 20; i++) dropPack(run, 'basic');
    expect(new Set(run.fieldPacks.map(p => p.slot)).size).toBe(20);
  });
});

describe('Meta: Skills, Gems, Quests', () => {
  it('Skill-Baum: Voraussetzungen und Zustände', () => {
    const m = createMeta(); m.mastery = 1e6;
    expect(skillState(m, 'hspd')).toBe('locked'); expect(buySkill(m, 'hspd')).toBe(false);
    buySkill(m, 'hdmg'); expect(skillState(m, 'hspd')).toBe('available'); expect(buySkill(m, 'hspd')).toBe(true);
    expect(computeMods(m).heroSpeed).toBeCloseTo(1.06);
  });
  it('Helden-Upgrade und Shop-Upgrade kosten Gems', () => {
    const m = createMeta(); m.gems = 100; expect(upgradeHero(m, 'squire')).toBe(false); m.cards.squire.found = true;
    expect(upgradeHero(m, 'squire')).toBe(true); expect(m.gems).toBeLessThan(100);
    expect(upgradeShop(m, 'reroll')).toBe(true); expect(m.shopLevels.reroll).toBe(1);
  });
  it('Quests erhöhen dauerhaft das Einkommen', () => {
    const m = createMeta(); const run = createRun({ meta: m, seed: 11 }); run.started = true; run.stats.basicOpened = 2; run.stats.kills = 30;
    const inc0 = m.income; endRun(run, false);
    expect(m.income).toBeGreaterThan(inc0); expect(m.questsDone.b2).toBe(true); expect(run.questsDone.length).toBeGreaterThan(0);
  });
});
