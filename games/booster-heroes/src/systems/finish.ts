import { BALANCE, masteryFromWave } from '../data/balance';
import { CHAPTERS } from '../data/chapters';
import { commitQuests } from './quests';
import { markEnemy } from './meta';
import type { RunState } from './state';

/** Beendet den Run einmalig: Mastery fuer Welle, Kills, Packs und Entdeckungen; bei Sieg Bonus + Kapitel-Fortschritt. */
export function endRun(run: RunState, won: boolean): void {
  if (run.ended) return;
  run.ended = true; run.won = won;
  const s = run.stats, m = run.meta;
  let gain = masteryFromWave(run.wave) + s.kills * BALANCE.masteryPerKill + s.packs * BALANCE.masteryPerPack + s.discoveries * BALANCE.masteryPerDiscovery;
  gain *= BALANCE.masteryScale * run.mods.masteryGain * (1 + BALANCE.masteryChapterBonus * (run.chapter - 1));
  if (won) gain *= BALANCE.winMasteryMult;
  run.masteryGain = Math.max(1, Math.floor(gain));
  m.mastery += run.masteryGain; m.totalMastery += run.masteryGain; m.runs++;
  run.questsDone = commitQuests(m, run).map(q => q.name);
  m.prepActive = false;
  m.bestWave[run.chapter] = Math.max(m.bestWave[run.chapter] ?? 0, run.wave);
  if (won) { m.cleared = Math.max(m.cleared, run.chapter); m.chapter = Math.min(CHAPTERS.length, run.chapter + 1); }
  markEnemy(m, 'slime');
  run.events.push({ t: 'end', won });
}
