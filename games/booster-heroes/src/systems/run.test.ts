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
  it('Monster laufen zum Turm und greifen ihn an', () => {
    const run = createRun({ seed: 1 });
    const e = spawnEnemy(run, ENEMIES.slime, { x: 40, y: 60 });
    const d0 = Math.hypot(TOWER.x - e.x, TOWER.y - e.y);
    for (let i = 0; i < 60; i++) stepRun(run, 0.1);
    expect(Math.hypot(TOWER.x - e.x, TOWER.y - e.y)).toBeLessThan(d0);
    for (let i = 0; i < 1200 && run.tower.hp >= run.tower.max; i++) stepRun(run, 0.1);
    expect(run.tower.hp).toBeLessThan(run.tower.max);
  });
  it('Run endet, wenn der Turm fällt', () => {
    const run = createRun({ seed: 2 });
    for (let i = 0; i < 20000 && !run.ended; i++) stepRun(run, 0.1);
    expect(run.ended).toBe(true);
    expect(run.events.some(e => e.t === 'end' && !e.won)).toBe(true);
  });
  it('ist mit gleichem Seed reproduzierbar', () => {
    const a = createRun({ seed: 7 }), b = createRun({ seed: 7 });
    for (let i = 0; i < 300; i++) { stepRun(a, 0.1); stepRun(b, 0.1); }
    expect(a.enemies.length).toBe(b.enemies.length);
    expect(a.tower.hp).toBe(b.tower.hp);
  });
});
