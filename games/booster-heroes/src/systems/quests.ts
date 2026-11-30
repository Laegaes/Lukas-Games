import { QUESTS } from '../data/quests';
import type { RunState } from './state';

export function questValue(run: RunState, metric: (typeof QUESTS)[number]['metric']): number {
  switch (metric) {
    case 'packs': return run.stats.packs;
    case 'kills': return run.stats.kills;
    case 'wave': return run.wave;
    case 'spells': return run.stats.spells;
    case 'heroes': return run.units.filter(u => !u.minion).length;
    case 'rare': return run.stats.rareDrops;
    case 'cursor': return run.stats.cursorHits;
  }
}

/** Summe der erfüllten Quest-Boni (Faktor auf das Coin-Einkommen). */
export function questBonus(run: RunState): number {
  let sum = 0;
  for (const q of QUESTS) if (run.questsDone[q.id]) sum += q.bonus;
  return sum * run.mods.questBonus;
}

export function stepQuests(run: RunState): void {
  for (const q of QUESTS) {
    if (run.questsDone[q.id]) continue;
    if (questValue(run, q.metric) >= q.target) { run.questsDone[q.id] = true; run.events.push({ t: 'quest', name: q.name }); }
  }
}
