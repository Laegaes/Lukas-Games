import type { PackId } from './cards';

export type BuildingId = 'tavern' | 'barracks' | 'temple' | 'smith';
export interface BuildingDef {
  id: BuildingId; name: string; desc: string;
  /** Pack, das erzeugt wird (null = Schmiede) */
  pack: PackId | null;
  /** Sekunden pro Pack; Index = Ausbaustufe - 1 */
  every: number[];
  x: number; y: number;
}
/** Gebaeude kommen aus dem Skill-Baum und erzeugen waehrend der Schlacht automatisch Packs auf dem Feld. */
export const BUILDINGS: Record<BuildingId, BuildingDef> = {
  tavern:   { id: 'tavern', name: 'Taverne', desc: '1 Basic-Pack alle 20 Sek.', pack: 'basic', every: [20], x: 52, y: 74 },
  barracks: { id: 'barracks', name: 'Kaserne', desc: '1 Advanced-Pack alle 25 Sek. (Ausbau: 22 Sek., 10% Riesen-Held)', pack: 'advanced', every: [25, 22], x: 396, y: 74 },
  temple:   { id: 'temple', name: 'Tempel', desc: '1 Magic-Pack alle 30 Sek. (Ausbau: +10% Foil-Chance)', pack: 'magic', every: [30, 30], x: 52, y: 316 },
  smith:    { id: 'smith', name: 'Schmiede', desc: 'Macht alle 40 Sek. aus einem zufälligen Pack ein Royal-Pack', pack: null, every: [40], x: 396, y: 316 }
};
export const BUILDING_IDS = Object.keys(BUILDINGS) as BuildingId[];
/** Ketten-Chance: Advanced gibt 15% ein Basic, Magic 15% ein Advanced. */
export const CHAIN_CHANCE = 0.15;
export const GIANT_CHANCE_UPGRADED = 0.1;
