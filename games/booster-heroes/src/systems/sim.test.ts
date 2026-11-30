import { describe, expect, it } from 'vitest';
import { PACK_IDS, SPELLS, type SpellId } from '../data/cards';
import { SKILLS } from '../data/skills';
import { buySkill, createMeta, nextSkillCost, skillLevel, type MetaState } from './meta';
import { applyPull, buyPack, canBuyPack, currentPackPrice } from './packs';
import { cursorAttack, initRun, stepRun } from './run';
import { createRun } from './state';
import { castSpell, canCast } from './spells';

/** Einfacher Bot, der wie ein Spieler Packs kauft, Zauber wirkt und klickt. Dient dem Balancing. */
function botRun(meta: MetaState, chapter: number, seed: number) {
  const run = initRun(createRun({ meta, chapter, seed }));
  let tPack = 0, tClick = 0;
  while (!run.ended && run.time < 1800) {
    stepRun(run, 0.1); run.events = [];
    tPack += 0.1; tClick += 0.1;
    if (tPack >= 0.3) {
      tPack = 0;
      const ids = [...PACK_IDS].reverse().filter(id => canBuyPack(run, id));
      // teuerstes Pack, das weniger als 60% der Coins kostet, sonst billigstes
      const pick = ids.find(id => currentPackPrice(run, id) <= run.coins) ?? null;
      if (pick) { const p = buyPack(run, pick); if (p) applyPull(run, p); }
      for (const id of Object.keys(run.spells) as SpellId[]) {
        if (!canCast(run, id) || !run.enemies.length) continue;
        if (SPELLS[id].target === 'area') { const e = run.enemies.slice().sort((a, b) => Math.hypot(a.x - 224, a.y - 196) - Math.hypot(b.x - 224, b.y - 196))[0]; castSpell(run, id, e.x, e.y); }
        else if (id !== 'heal' || run.tower.hp < run.tower.max * 0.7) castSpell(run, id);
      }
    }
    if (tClick >= 0.4 && run.enemies.length) {
      tClick = 0; const e = run.enemies.slice().sort((a, b) => Math.hypot(a.x - 224, a.y - 196) - Math.hypot(b.x - 224, b.y - 196))[0]; cursorAttack(run, e.x, e.y);
    }
  }
  return run;
}

const PRIORITY = ['u_knight', 'hhp', 'inc', 'u_barbarian', 'hdmg', 'start', 'thp', 'u_ranger', 'u_frostmage', 'cdm', 'u_heal', 'kill', 'u_monk', 'u_pyromancer', 'u_priest', 'u_frost', 'u_shield'];
function spend(meta: MetaState): void {
  for (let guard = 0; guard < 100; guard++) {
    const cands = SKILLS.filter(s => skillLevel(meta, s.id) < s.max && nextSkillCost(meta, s.id) <= meta.mastery);
    if (!cands.length) return;
    cands.sort((a, b) => {
      const pa = PRIORITY.indexOf(a.id), pb = PRIORITY.indexOf(b.id);
      return (pa < 0 ? 99 : pa) - (pb < 0 ? 99 : pb) || nextSkillCost(meta, a.id) - nextSkillCost(meta, b.id);
    });
    buySkill(meta, cands[0].id);
  }
}

describe('balance-simulation', () => {
  it('Bot spielt mehrere Runs (Ausgabe zum Tunen)', () => {
    const meta = createMeta();
    let totalTime = 0; const rows: string[] = [];
    for (let i = 1; i <= 200 && meta.cleared < 5; i++) {
      const ch = meta.chapter;
      const run = botRun(meta, ch, 1000 + i);
      spend(meta); totalTime += run.time;
      rows.push(`run ${String(i).padStart(2)} K${ch} welle ${String(run.wave).padStart(2)} ${(run.time / 60).toFixed(1)}min ${run.won ? 'SIEG' : 'tot '} +${run.masteryGain}M gesamt ${(totalTime / 60).toFixed(0)}min packs ${run.stats.packs} helden ${run.units.length}`);
    }
    const per: Record<number, { runs: number; min: number }> = {};
    rows.forEach(r => { const m = r.match(/K(\d) welle\s+(\d+) ([\d.]+)min/)!; const k = +m[1]; per[k] = per[k] ?? { runs: 0, min: 0 }; per[k].runs++; per[k].min += +m[3]; });
    console.log('\nKAPITEL', JSON.stringify(per), '\nERSTE RUNS\n' + rows.slice(0, 8).join('\n') + '\nGesamt ' + (totalTime / 60).toFixed(0) + 'min, cleared ' + meta.cleared);
    expect(rows.length).toBeGreaterThan(0);
  });
});
