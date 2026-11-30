import { describe, expect, it } from 'vitest';
import { PACK_IDS, SPELLS, HERO_IDS, type PackId, type SpellId } from '../data/cards';
import { SKILLS } from '../data/skills';
import { buySkill, createMeta, nextSkillCost, nextHeroCost, skillState, upgradeHero, type MetaState } from './meta';
import { applyPull, bagPrice, beginBattle, buyToBag, canBuyToBag, openingQueue, rollCard } from './packs';
import { cursorAttack, initRun, stepRun } from './run';
import { createRun } from './state';
import { castSpell, canCast } from './spells';

/** Bot, der wie ein Spieler vorbereitet (Packs + Heldenstufen), die Runde startet, Zauber wirkt und klickt. */
function prep(meta: MetaState, packShare: number): void {
  let budget = meta.coins * packShare;
  for (let guard = 0; guard < 60; guard++) {
    const order = [...PACK_IDS].reverse() as PackId[];
    const pick = order.find(id => canBuyToBag(meta, id) && bagPrice(meta, id) <= budget);
    if (!pick) break;
    budget -= bagPrice(meta, pick); buyToBag(meta, pick);
  }
  // Rest in Heldenstufen: billigste gefundene Helden zuerst
  for (let guard = 0; guard < 60; guard++) {
    const c = HERO_IDS.filter(id => meta.cards[id].found && (meta.heroLevels[id] ?? 0) < 20).sort((a, b) => nextHeroCost(meta, a) - nextHeroCost(meta, b))[0];
    if (!c || !upgradeHero(meta, c)) break;
  }
}
function battle(meta: MetaState, chapter: number, seed: number) {
  const run = initRun(createRun({ meta, chapter, seed }));
  for (const id of openingQueue(run)) applyPull(run, rollCard(run, id));
  beginBattle(run);
  let tClick = 0, tSpell = 0;
  while (!run.ended && run.time < 1800) {
    stepRun(run, 0.1); run.events = [];
    tClick += 0.1; tSpell += 0.1;
    if (tSpell >= 0.5) {
      tSpell = 0;
      for (const id of Object.keys(run.spells) as SpellId[]) {
        if (!canCast(run, id) || !run.enemies.length) continue;
        if (SPELLS[id].target === 'area') { const e = run.enemies.slice().sort((a, b) => Math.hypot(a.x - 224, a.y - 196) - Math.hypot(b.x - 224, b.y - 196))[0]; castSpell(run, id, e.x, e.y); }
        else if (id !== 'heal' || run.tower.hp < run.tower.max * 0.7) castSpell(run, id);
      }
    }
    if (tClick >= 0.45 && run.enemies.length) {
      tClick = 0; const e = run.enemies.slice().sort((a, b) => Math.hypot(a.x - 224, a.y - 196) - Math.hypot(b.x - 224, b.y - 196))[0]; cursorAttack(run, e.x, e.y);
    }
  }
  return run;
}
const PRIORITY = ['u_knight', 'hhp', 'thp', 'kill', 'hdmg', 'u_barbarian', 'inc', 'u_ranger', 'u_frostmage', 'cdm', 'u_heal', 'tres', 'disc', 'u_monk', 'u_pyromancer', 'u_priest', 'hspd', 'csp'];
function spend(meta: MetaState): void {
  for (let guard = 0; guard < 100; guard++) {
    const cands = SKILLS.filter(s => skillState(meta, s.id) === 'available' && nextSkillCost(meta, s.id) <= meta.mastery);
    if (!cands.length) return;
    cands.sort((a, b) => {
      const pa = PRIORITY.indexOf(a.id), pb = PRIORITY.indexOf(b.id);
      return (pa < 0 ? 99 : pa) - (pb < 0 ? 99 : pb) || nextSkillCost(meta, a.id) - nextSkillCost(meta, b.id);
    });
    buySkill(meta, cands[0].id);
  }
}

describe('balance-simulation', () => {
  it('Bot spielt mehrere Runden (Ausgabe zum Tunen)', () => {
    const meta = createMeta();
    let totalTime = 0; const rows: string[] = [];
    for (let i = 1; i <= 250 && meta.cleared < 5; i++) {
      const ch = meta.chapter, coinsBefore = meta.coins;
      prep(meta, 0.7);
      const spent = coinsBefore - meta.coins;
      const run = battle(meta, ch, 1000 + i);
      spend(meta); totalTime += run.time;
      rows.push(`run ${String(i).padStart(2)} K${ch} welle ${String(run.wave).padStart(2)} ${(run.time / 60).toFixed(1)}min ${run.won ? 'SIEG' : 'tot '} ausgegeben ${Math.round(spent)} beute +${Math.round(run.coins)} +${run.masteryGain}M kasse ${Math.round(meta.coins)} gesamt ${(totalTime / 60).toFixed(0)}min helden ${run.hand.length}`);
    }
    const per: Record<number, { runs: number; min: number }> = {};
    rows.forEach(r => { const m = r.match(/K(\d) welle\s+(\d+) ([\d.]+)min/)!; const k = +m[1]; per[k] = per[k] ?? { runs: 0, min: 0 }; per[k].runs++; per[k].min += +m[3]; });
    console.log('\nKAPITEL', JSON.stringify(per), '\nERSTE RUNS\n' + rows.slice(7, 26).join('\n') + '\nGesamt ' + (totalTime / 60).toFixed(0) + 'min, cleared ' + meta.cleared);
    expect(rows.length).toBeGreaterThan(0);
  }, 180000);
});
