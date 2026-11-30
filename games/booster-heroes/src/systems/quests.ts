import { QUESTS, type QuestDef } from '../data/quests';
import type { MetaState } from './meta';
import type { RunState } from './state';

/** Fortschritt einer Quest (ueber alle Schlachten + laufende Schlacht). */
export function questValue(m: MetaState, run: RunState | null, metric: QuestDef['metric']): number {
  const base = m.qp[metric] ?? 0, s = run?.stats;
  if (!s) return base;
  switch (metric) {
    case 'basicOpened': return base + s.basicOpened;
    case 'packs': return base + s.packs;
    case 'kills': return base + s.kills;
    case 'spells': return base + s.spells;
    case 'rare': return base + s.rareDrops;
    case 'bosses': return base + s.bosses;
    case 'wave': return Math.max(base, run!.wave);
    case 'heroes': return Math.max(base, s.maxHeroes);
  }
}

/** Nach einer Schlacht: Fortschritt festschreiben, erfuellte Quests geben dauerhaft mehr Einkommen und Gems. */
export function commitQuests(m: MetaState, run: RunState): QuestDef[] {
  const s = run.stats;
  m.qp.basicOpened = (m.qp.basicOpened ?? 0) + s.basicOpened; m.qp.packs = (m.qp.packs ?? 0) + s.packs;
  m.qp.kills = (m.qp.kills ?? 0) + s.kills; m.qp.spells = (m.qp.spells ?? 0) + s.spells;
  m.qp.rare = (m.qp.rare ?? 0) + s.rareDrops; m.qp.bosses = (m.qp.bosses ?? 0) + s.bosses;
  m.qp.wave = Math.max(m.qp.wave ?? 0, run.wave); m.qp.heroes = Math.max(m.qp.heroes ?? 0, s.maxHeroes);
  const done: QuestDef[] = [];
  for (const q of QUESTS) {
    if (m.questsDone[q.id] || (m.qp[q.metric] ?? 0) < q.target) continue;
    m.questsDone[q.id] = true; m.income += q.income; m.gems += q.gems; done.push(q);
  }
  return done;
}
