import { describe, expect, it } from 'vitest';
import { SPELLS, HERO_IDS, type SpellId } from '../data/cards';
import { mulberry32 } from '../util/rng';
import { SKILLS } from '../data/skills';
import { buySkill, createMeta, nextSkillCost, nextHeroCost, skillState, upgradeHero, upgradeShop, type MetaState } from './meta';
import { beginBattle, clickPack } from './packs';
import { buyOffer, startPrep } from './shop';
import { cursorAttack, initRun, stepRun } from './run';
import { createRun } from './state';
import { castSpell, canCast } from './spells';

/** Bot, der wie ein Spieler vorbereitet (Shop + Gem-Upgrades), packs oeffnet, klickt und zaubert. */
function prep(meta: MetaState, rng: ReturnType<typeof mulberry32>): void {
  startPrep(meta, rng);
  // Gems: Helden-Upgrades (billigste zuerst), Shop-Upgrades wenn Rest
  for (let g = 0; g < 40; g++) {
    const c = HERO_IDS.filter(id => meta.cards[id].found && (meta.heroLevels[id] ?? 0) < 20).sort((a, b) => nextHeroCost(meta, a) - nextHeroCost(meta, b))[0];
    if (c && upgradeHero(meta, c)) continue;
    if (upgradeShop(meta, 'slots') || upgradeShop(meta, 'reroll')) continue;
    break;
  }
  // Coins: beste Pack-Menge pro Coin zuerst
  for (let g = 0; g < 20; g++) {
    const idx = meta.offers.map((o, i) => ({ o, i })).filter(x => !x.o.sold && x.o.price <= meta.coins)
      .sort((a, b) => (b.o.qty * (b.o.kind === 'hero' ? 1.5 : 1) * 10 + b.o.gems) / b.o.price - (a.o.qty * (a.o.kind === 'hero' ? 1.5 : 1) * 10 + a.o.gems) / a.o.price)[0];
    if (!idx) break; buyOffer(meta, idx.i);
  }
}
function battle(meta: MetaState, chapter: number, seed: number) {
  const run = createRun({ meta, chapter, seed }); initRun(run);
  beginBattle(run);
  let tClick = 0, tSpell = 0, tPack = 0;
  while (!run.ended && run.time < 1800) {
    stepRun(run, 0.1); run.events = [];
    tClick += 0.1; tSpell += 0.1; tPack += 0.1;
    if (tPack >= 0.25 && run.fieldPacks.length) { tPack = 0; clickPack(run, run.fieldPacks[0].uid); } // Packs anklicken
    if (tSpell >= 0.5) {
      tSpell = 0;
      for (const id of Object.keys(run.spells) as SpellId[]) {
        if (!canCast(run, id) || !run.enemies.length) continue;
        if (SPELLS[id].target === 'area') { const e = run.enemies.slice().sort((a, b) => Math.hypot(a.x - 224, a.y - 196) - Math.hypot(b.x - 224, b.y - 196))[0]; castSpell(run, id, e.x, e.y); }
        else if (id !== 'heal' || run.tower.hp < run.tower.max * 0.7) castSpell(run, id);
      }
    }
    if (tClick >= 0.6 && run.enemies.length && !run.fieldPacks.length) {
      tClick = 0; const e = run.enemies.slice().sort((a, b) => Math.hypot(a.x - 224, a.y - 196) - Math.hypot(b.x - 224, b.y - 196))[0]; cursorAttack(run, e.x, e.y);
    }
  }
  return run;
}
const PRIORITY = ['b_tavern', 'phit', 'u_knight', 'hhp', 'thp', 'qinc', 'b_barracks', 'hdmg', 'u_barbarian', 'u_ranger', 'u_frostmage', 'cdm', 'u_heal', 'tres', 'b_temple', 'u_monk', 'u_pyromancer', 'u_priest', 'hspd', 'csp'];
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
      const ch = meta.chapter;
      prep(meta, mulberry32(500 + i));
      const spent = meta.bag.length;
      const run = battle(meta, ch, 1000 + i);
      spend(meta); totalTime += run.time;
      rows.push(`run ${String(i).padStart(2)} K${ch} welle ${String(run.wave).padStart(2)} ${(run.time / 60).toFixed(1)}min ${run.won ? 'SIEG' : 'tot '} start-packs ${spent} einkommen ${meta.income} gems ${meta.gems} +${run.masteryGain}M gesamt ${(totalTime / 60).toFixed(0)}min gezogen ${run.hand.length}`);
    }
    const per: Record<number, { runs: number; min: number }> = {};
    rows.forEach(r => { const m = r.match(/K(\d) welle\s+(\d+) ([\d.]+)min/)!; const k = +m[1]; per[k] = per[k] ?? { runs: 0, min: 0 }; per[k].runs++; per[k].min += +m[3]; });
    console.log('\nKAPITEL', JSON.stringify(per), '\nERSTE RUNS\n' + rows.slice(7, 26).join('\n') + '\nGesamt ' + (totalTime / 60).toFixed(0) + 'min, cleared ' + meta.cleared);
    expect(rows.length).toBeGreaterThan(0);
  }, 180000);
});
