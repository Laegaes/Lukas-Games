import { describe, expect, it } from 'vitest';
import { BALANCE, masteryFromWave, monsterHp, packPrice, skillCost, spawnRate } from '../data/balance';
import { formatNumber } from '../util/format';
import { stepRun } from './run';
import { createRun } from './state';
import { ENEMIES } from '../data/enemies';
import { TOWER } from '../data/config';
import { spawnEnemy } from './waves';

describe('balance', () => {
  it('skaliert Monster-HP mit 1.12^welle und 2.5^(kapitel-1)', () => {
    const d = ENEMIES.slime;
    expect(monsterHp(d, 10, 1)).toBeCloseTo(d.baseHp * Math.pow(1.12, 10));
    expect(monsterHp(d, 10, 2)).toBeCloseTo(monsterHp(d, 10, 1) * 2.5);
    expect(monsterHp(d, 10, 3)).toBeCloseTo(monsterHp(d, 10, 1) * 6.25 * BALANCE.lateChapterExtra);
  });
  it('Spawnrate steigt und hat einen Deckel', () => {
    expect(spawnRate(2)).toBeGreaterThan(spawnRate(1));
    expect(spawnRate(999)).toBe(BALANCE.spawnMax);
  });
  it('Preise und Kosten wachsen exponentiell', () => {
    expect(packPrice(10, 0)).toBe(10);
    expect(packPrice(10, 5)).toBe(Math.ceil(10 * Math.pow(1.15, 5)));
    expect(skillCost(10, 3)).toBe(Math.ceil(10 * Math.pow(1.6, 3)));
  });
  it('Mastery wächst überlinear mit der Welle', () => {
    expect(masteryFromWave(20) / masteryFromWave(10)).toBeGreaterThan(2);
  });
});

describe('format', () => {
  it('formatiert große Zahlen', () => {
    expect(formatNumber(950)).toBe('950');
    expect(formatNumber(1234)).toBe('1.23K');
    expect(formatNumber(3.4e6)).toBe('3.40M');
    expect(formatNumber(5.6e9)).toBe('5.60B');
  });
});

describe('run', () => {
  it('Vorbereitung: ohne Start passiert nichts', () => {
    const run = createRun({ seed: 3 });
    for (let i = 0; i < 100; i++) stepRun(run, 0.1);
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
  it('Run endet, wenn der Turm fällt', () => {
    const run = createRun({ seed: 2 }); run.started = true;
    for (let i = 0; i < 20000 && !run.ended; i++) stepRun(run, 0.1);
    expect(run.ended).toBe(true);
    expect(run.events.some(e => e.t === 'end' && !e.won)).toBe(true);
  });
  it('ist mit gleichem Seed reproduzierbar', () => {
    const a = createRun({ seed: 7 }), b = createRun({ seed: 7 }); a.started = true; b.started = true;
    for (let i = 0; i < 300; i++) { stepRun(a, 0.1); stepRun(b, 0.1); }
    expect(a.enemies.length).toBe(b.enemies.length);
    expect(a.tower.hp).toBe(b.tower.hp);
  });
});

import { applyPull, bagPrice, beginBattle, buyToBag, openingQueue, rollCard } from './packs';
import { createMeta, buySkill, skillState, upgradeHero, computeMods } from './meta';
import { endRun } from './finish';

describe('vor der Runde: Packs, Tasche, Upgrades, Skills', () => {
  it('Packs werden in die Tasche gekauft, Preis steigt, Kasse sinkt', () => {
    const m = createMeta(); m.coins = 1000;
    const p0 = bagPrice(m, 'basic'); expect(buyToBag(m, 'basic')).toBe(true);
    expect(m.bag.basic).toBe(1); expect(m.coins).toBe(1000 - p0); expect(bagPrice(m, 'basic')).toBeGreaterThan(p0);
  });
  it('gesperrte Packs sind nicht kaufbar', () => {
    const m = createMeta(); m.coins = 1e6; expect(buyToBag(m, 'advanced')).toBe(false);
    m.cleared = 1; expect(buyToBag(m, 'advanced')).toBe(true);
  });
  it('Rundenstart oeffnet Tasche + Gratis-Packs, danach ist die Tasche leer', () => {
    const m = createMeta(); m.coins = 500; buyToBag(m, 'basic'); buyToBag(m, 'basic');
    const run = createRun({ meta: m, seed: 5 });
    const q = openingQueue(run); expect(q.length).toBeGreaterThanOrEqual(2 + 3);
    q.forEach(id => applyPull(run, rollCard(run, id))); beginBattle(run);
    expect(run.units.length + Object.keys(run.spells).length).toBeGreaterThan(0);
    expect(m.bag.basic).toBe(0); expect(run.started).toBe(true);
  });
  it('Skill-Baum: Voraussetzungen und Zustaende', () => {
    const m = createMeta(); m.mastery = 1e6;
    expect(skillState(m, 'hspd')).toBe('locked'); expect(buySkill(m, 'hspd')).toBe(false);
    buySkill(m, 'hdmg'); expect(skillState(m, 'hspd')).toBe('available'); expect(buySkill(m, 'hspd')).toBe(true);
    expect(computeMods(m).heroSpeed).toBeCloseTo(1.06);
  });
  it('Helden-Upgrade kostet Coins und wirkt nur auf gefundene Helden', () => {
    const m = createMeta(); m.coins = 1000;
    expect(upgradeHero(m, 'squire')).toBe(false); m.cards.squire.found = true;
    expect(upgradeHero(m, 'squire')).toBe(true); expect(m.heroLevels.squire).toBe(1); expect(m.coins).toBeLessThan(1000);
  });
  it('Rundenende schreibt Beute der Kasse gut', () => {
    const m = createMeta(); const c0 = m.coins; const run = createRun({ meta: m, seed: 9 }); run.started = true; run.coins = 40;
    endRun(run, false); expect(m.coins).toBe(c0 + 40); expect(m.mastery).toBeGreaterThan(0);
  });
});
