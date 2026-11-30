import { BALANCE } from '../data/balance';
import type { EnemyDef } from '../data/enemies';
import { mulberry32, type Rng } from '../util/rng';

export interface Enemy {
  uid: number;
  def: EnemyDef;
  x: number;
  y: number;
  hp: number;
  maxHp: number;
  dmg: number;
  /** Abklingzeit bis zum nächsten Turmangriff */
  cd: number;
  portal: number;
  facing: 1 | -1;
  boss: boolean;
  dead: boolean;
}

/** Ereignisse, die die Szene abholt (Effekte, Töne, UI). Logik kennt kein Phaser. */
export type GameEvent =
  | { t: 'spawn'; enemy: Enemy }
  | { t: 'towerHit'; enemy: Enemy; dmg: number }
  | { t: 'wave'; wave: number; boss: boolean }
  | { t: 'towerDown' };

export interface RunState {
  rng: Rng;
  time: number;
  chapter: number;
  wave: number;
  waveT: number;
  spawnAcc: number;
  nextUid: number;
  tower: { hp: number; max: number };
  enemies: Enemy[];
  events: GameEvent[];
  ended: boolean;
  kills: number;
}

export function createRun(opts: { chapter?: number; seed?: number } = {}): RunState {
  return {
    rng: mulberry32(opts.seed ?? (Math.random() * 2 ** 32) >>> 0),
    time: 0,
    chapter: opts.chapter ?? 1,
    wave: 1,
    waveT: 0,
    spawnAcc: 0,
    nextUid: 1,
    tower: { hp: BALANCE.towerBaseHp, max: BALANCE.towerBaseHp },
    enemies: [],
    events: [],
    ended: false,
    kills: 0
  };
}
