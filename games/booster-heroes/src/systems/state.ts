import { BALANCE } from '../data/balance';
import type { CardId, HeroId, SpellId } from '../data/cards';
import { chapterDef } from '../data/chapters';
import type { EnemyDef } from '../data/enemies';
import { mulberry32, type Rng } from '../util/rng';
import { computeMods, createMeta, type MetaState, type Mods } from './meta';

export interface Enemy {
  uid: number; def: EnemyDef;
  x: number; y: number; hp: number; maxHp: number; dmg: number; cd: number;
  facing: 1 | -1; boss: boolean; dead: boolean;
  slowT: number; slowMul: number; stunT: number; revealT: number;
  /** aktuelles Ziel: Held-uid oder 0 = Turm */
  targetUnit: number;
}

export interface Unit {
  uid: number; id: HeroId; minion: boolean; owner: number;
  x: number; y: number; hp: number; maxHp: number; dmg: number; cd: number; ability: number;
  facing: 1 | -1; foil: boolean; buff: number; atkAnim: number; dead: boolean; life: number;
  homeA: number; homeR: number; stun: number;
}

export interface Proj {
  uid: number; kind: 'arrow' | 'orb' | 'ball' | 'fire' | 'enemy';
  x: number; y: number; tx: number; ty: number; target: Enemy | null;
  speed: number; dmg: number; splash: number; slow: boolean; crit: boolean; color: number; dead: boolean; fromEnemy: boolean; targetUnit: Unit | null; bounces: number;
}

export interface SpellSlot { count: number; cd: number }

export type GameEvent =
  | { t: 'spawn'; enemy: Enemy }
  | { t: 'unitSpawn'; unit: Unit }
  | { t: 'hit'; x: number; y: number; dmg: number; crit: boolean; uid: number; boss: boolean }
  | { t: 'heal'; x: number; y: number; amount: number }
  | { t: 'enemyDie'; enemy: Enemy }
  | { t: 'unitDie'; unit: Unit }
  | { t: 'towerHit'; dmg: number; blocked: boolean }
  | { t: 'wave'; wave: number; boss: boolean }
  | { t: 'cursor'; x: number; y: number; r: number; hits: number }
  | { t: 'spell'; id: SpellId; x: number; y: number; r: number }
  | { t: 'bolt'; pts: { x: number; y: number }[] }
  | { t: 'leap'; x1: number; y1: number; x2: number; y2: number }
  | { t: 'coin'; x: number; y: number; amount: number }
  | { t: 'shot'; kind: Proj['kind'] }
  | { t: 'quest'; name: string }
  | { t: 'end'; won: boolean };

export interface RunStats { kills: number; packs: number; spells: number; cursorHits: number; rareDrops: number; discoveries: number; coinsEarned: number }

export interface RunState {
  rng: Rng; meta: MetaState; mods: Mods;
  time: number; chapter: number; wave: number; waveT: number; spawnAcc: number;
  nextUid: number;
  /** Beute dieser Runde (wird am Ende der Kasse gutgeschrieben) */
  coins: number;
  /** false = Vorbereitung (Packs kaufen/oeffnen), true = Schlacht laeuft */
  started: boolean;
  tower: { hp: number; max: number; shieldT: number; aegis: number };
  enemies: Enemy[]; units: Unit[]; projs: Proj[];
  spells: Partial<Record<SpellId, SpellSlot>>;
  spellCopies: Partial<Record<SpellId, number>>;
  rerollsLeft: number;
  cursorCd: number; cursorHeld: boolean; cursorClicks: number;
  bossSpawned: boolean; bossAlive: boolean;
  questsDone: Record<string, boolean>;
  events: GameEvent[];
  ended: boolean; won: boolean; stats: RunStats; masteryGain: number;
  /** Karten, die in diesem Run gezogen wurden (fuer die Sammlung) */
  hand: CardId[];
}

export function createRun(opts: { meta?: MetaState; chapter?: number; seed?: number } = {}): RunState {
  const meta = opts.meta ?? createMeta();
  const mods = computeMods(meta);
  const ch = chapterDef(opts.chapter ?? meta.chapter);
  const towerMax = BALANCE.towerBaseHp * mods.towerHp;
  const run: RunState = {
    rng: mulberry32(opts.seed ?? (Math.random() * 2 ** 32) >>> 0), meta, mods,
    time: 0, chapter: ch.id, wave: 1, waveT: 0, spawnAcc: 0, nextUid: 1,
    coins: 0, started: false,
    tower: { hp: towerMax, max: towerMax, shieldT: 0, aegis: mods.aegis > 0 ? towerMax * 0.5 : 0 },
    enemies: [], units: [], projs: [], spells: {}, spellCopies: {},
    rerollsLeft: mods.rerolls, cursorCd: 0, cursorHeld: false, cursorClicks: 0,
    bossSpawned: false, bossAlive: false, questsDone: {}, events: [],
    ended: false, won: false,
    stats: { kills: 0, packs: 0, spells: 0, cursorHits: 0, rareDrops: 0, discoveries: 0, coinsEarned: 0 },
    masteryGain: 0, hand: []
  };
  return run;
}
