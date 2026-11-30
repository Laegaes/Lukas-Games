import { BALANCE } from '../data/balance';
import { questBonus } from './quests';
import type { RunState } from './state';

/** Faktor auf alle Coin-Belohnungen (Quests + Skills). */
export const coinFactor = (run: RunState): number => 1 + questBonus(run);

/** Coin-Belohnung gutschreiben (Beute dieser Runde). x/y fuer das Flug-Symbol. */
export function addCoins(run: RunState, amount: number, x?: number, y?: number): void {
  run.coins += amount; run.stats.coinsEarned += amount;
  if (x !== undefined && y !== undefined) run.events.push({ t: 'coin', x, y, amount });
}

/** Bonus fuer jede geschaffte Welle. */
export function waveReward(run: RunState, clearedWave: number): number {
  return BALANCE.waveClearCoins * (1 + clearedWave * BALANCE.killCoinPerWave) * run.mods.waveCoins * coinFactor(run) * BALANCE.coinScale;
}
