import type { EnemyId } from './enemies';
import type { PackId } from './cards';

export interface ChapterDef {
  id: number; name: string; boss: EnemyId;
  /** Monster-Pool dieses Kapitels (Wellen-Gating steht in den Monster-Definitionen) */
  pool: EnemyId[];
  newMonsters: EnemyId[];
  unlocksPack?: PackId;
  /** Farbton des Spielfelds */
  tint: number;
}

export const CHAPTERS: ChapterDef[] = [
  { id: 1, name: 'Moorrand', boss: 'boss_slime', pool: ['slime', 'goblin', 'wolf'], newMonsters: ['slime', 'goblin', 'wolf'], unlocksPack: 'advanced', tint: 0xffffff },
  { id: 2, name: 'Orkpass', boss: 'boss_orc', pool: ['slime', 'goblin', 'wolf', 'orc', 'armored'], newMonsters: ['orc', 'armored'], unlocksPack: 'magic', tint: 0xd8c8b8 },
  { id: 3, name: 'Die Gruften', boss: 'boss_skel', pool: ['goblin', 'wolf', 'orc', 'armored', 'ghost'], newMonsters: ['ghost'], unlocksPack: 'royal', tint: 0xb8b8d8 },
  { id: 4, name: 'Spalterwald', boss: 'boss_golem', pool: ['slime', 'wolf', 'orc', 'armored', 'ghost', 'splitter'], newMonsters: ['splitter'], tint: 0xb8d8c8 },
  { id: 5, name: 'Das Nichts', boss: 'boss_void', pool: ['goblin', 'wolf', 'orc', 'armored', 'ghost', 'splitter'], newMonsters: [], tint: 0xc8b0d8 }
];
export const chapterDef = (n: number): ChapterDef => CHAPTERS[Math.min(CHAPTERS.length, Math.max(1, n)) - 1];
