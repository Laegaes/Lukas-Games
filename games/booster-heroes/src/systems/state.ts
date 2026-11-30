import { BALANCE } from '../data/balance';
import type { CardId, HeroId, PackId, SpellId } from '../data/cards';
import type { BuildingId } from '../data/buildings';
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
  /** Boss-Flaechenangriff: Sekunden bis zum naechsten Stampfer; slamWind > 0 = Vorwarnung laeuft */
  slamT: number; slamWind: number; slamX: number; slamY: number;
}

export interface Unit {
  uid: number; id: HeroId; minion: boolean; owner: number;
  x: number; y: number; hp: number; maxHp: number; dmg: number; cd: number; ability: number;
  facing: 1 | -1; foil: boolean; buff: number; atkAnim: number; dead: boolean; life: number;
  homeA: number; homeR: number; stun: number;
  /** Riesen-Held (Kaserne Stufe 2) */
  giant: boolean;
}

export interface Proj {
  uid: number; kind: 'arrow' | 'orb' | 'ball' | 'fire' | 'enemy';
  x: number; y: number; tx: number; ty: number; target: Enemy | null;
  speed: number; dmg: number; splash: number; slow: boolean; crit: boolean; color: number; dead: boolean; fromEnemy: boolean; targetUnit: Unit | null; bounces: number;
}

/** Ein Pack, das auf dem Feld liegt und durch Anklicken geoeffnet wird. */
export interface FieldPack { uid: number; pack: PackId; hits: number; max: number; x: number; y: number; slot: number; giant: boolean; foilBonus: number }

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
  | { t: 'packDrop'; fp: FieldPack }
  | { t: 'packHit'; fp: FieldPack }
  | { t: 'packOpen'; fp: FieldPack; card: CardId; foil: boolean; rarity: string; isNew: boolean; giant: boolean }
  | { t: 'slam'; x: number; y: number; r: number; warn: boolean }
  | { t: 'build'; id: BuildingId }
  | { t: 'end'; won: boolean };

export interface RunStats { kills: number; packs: number; basicOpened: number; spells: number; cursorHits: number; rareDrops: number; discoveries: number; bosses: number; maxHeroes: number }

export interface RunState {
  rng: Rng; meta: MetaState; mods: Mods;
  time: number; chapter: number; wave: number; waveT: number; spawnAcc: number;
  nextUid: number;
  /** false = Vorbereitung (Packs kaufen/oeffnen), true = Schlacht laeuft */
  started: boolean;
  tower: { hp: number; max: number; shieldT: number; aegis: number };
  enemies: Enemy[]; units: Unit[]; projs: Proj[];
  spells: Partial<Record<SpellId, SpellSlot>>;
  spellCopies: Partial<Record<SpellId, number>>;
  fieldPacks: FieldPack[];
  buildingT: Partial<Record<BuildingId, number>>;
  thunderT: number; thunderAcc: number;
  cursorCd: number; cursorHeld: boolean; cursorClicks: number;
  bossSpawned: boolean; bossAlive: boolean;
  events: GameEvent[];
  ended: boolean; won: boolean; stats: RunStats; masteryGain: number; questsDone: string[];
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
    started: false,
    tower: { hp: towerMax, max: towerMax, shieldT: 0, aegis: mods.aegis > 0 ? towerMax * 0.5 : 0 },
    enemies: [], units: [], projs: [], spells: {}, spellCopies: {}, fieldPacks: [], buildingT: {}, thunderT: 0, thunderAcc: 0,
    cursorCd: 0, cursorHeld: false, cursorClicks: 0,
    bossSpawned: false, bossAlive: false, events: [],
    ended: false, won: false,
    stats: { kills: 0, packs: 0, basicOpened: 0, spells: 0, cursorHits: 0, rareDrops: 0, discoveries: 0, bosses: 0, maxHeroes: 0 },
    masteryGain: 0, questsDone: [], hand: []
  };
  return run;
}
