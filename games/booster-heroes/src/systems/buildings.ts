import { BUILDINGS, BUILDING_IDS, GIANT_CHANCE_UPGRADED } from '../data/buildings';
import { PACKS } from '../data/cards';
import type { RunState } from './state';
import { dropPack } from './packs';

export const buildingLevel = (run: RunState, id: (typeof BUILDING_IDS)[number]): number => Math.round(run.mods[id]);
export const buildingInterval = (run: RunState, id: (typeof BUILDING_IDS)[number]): number => { const d = BUILDINGS[id]; return d.every[Math.min(d.every.length, buildingLevel(run, id)) - 1]; };

/** Gebaeude erzeugen waehrend der Schlacht automatisch Packs auf dem Feld. */
export function stepBuildings(run: RunState, dt: number): void {
  for (const id of BUILDING_IDS) {
    const lvl = buildingLevel(run, id); if (lvl <= 0) continue;
    const every = buildingInterval(run, id);
    const t = (run.buildingT[id] ?? every) - dt;
    if (t > 0) { run.buildingT[id] = t; continue; }
    run.buildingT[id] = every;
    run.events.push({ t: 'build', id });
    switch (id) {
      case 'tavern': dropPack(run, 'basic'); break;
      case 'barracks': dropPack(run, 'advanced', { giant: lvl >= 2 && run.rng() < GIANT_CHANCE_UPGRADED }); break;
      case 'temple': dropPack(run, 'magic', { foilBonus: lvl >= 2 ? 0.1 : 0 }); break;
      case 'smith': {
        const cand = run.fieldPacks.filter(p => p.pack !== 'royal');
        if (!cand.length) { run.buildingT[id] = 3; break; } // nichts zu veredeln, bald nochmal versuchen
        const p = cand[Math.floor(run.rng() * cand.length)];
        p.pack = 'royal'; p.max = Math.max(1, PACKS.royal.hits - run.mods.packHits); p.hits = p.max;
        run.events.push({ t: 'packDrop', fp: p });
        break;
      }
    }
  }
}
