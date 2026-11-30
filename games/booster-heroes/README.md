# Pack Legends (Arbeitstitel)

Incremental + Tower Defense + Auto-Battler mit Booster-Pack-Opening. Eigenes Design, inspiriert vom Genre.

**Tech:** TypeScript + Vite + Phaser 3.90. Phaser liefert Szenen, Tweens, Partikel, Kamera-Shake und Input;
pixelgenaues Rendering mit `pixelArt: true`. Reine Spiellogik liegt in `src/systems` ohne Phaser-Import (testbar mit Vitest).

## Starten

```bash
npm install
npm run dev      # Dev-Server auf http://localhost:5173
npm test         # Logik-Tests
npm run build    # Typecheck + Produktions-Build nach dist/
```

## Ordner

| Pfad | Inhalt |
|------|--------|
| `src/data` | Konfig und Balancing: `config.ts` (Layout, Farben), `enemies.ts`, `balance.ts` (alle Formeln) |
| `src/systems` | Regeln ohne Phaser: `state`, `waves`, `combat`, `run` |
| `src/scenes` | Boot, Game (Spielfeld), UI (HUD/Seitenleiste), Debug-Overlay |
| `src/gfx` | Prozedurale Platzhalter-Sprites und Hintergrund (später ersetzbar) |

## Debug (Taste D)
`1/2/5` Tempo, `N/B` Welle +/-, `H` Turm heilen, `K` alle Monster töten, `R` neuer Run.

## Stand
- [x] Meilenstein 1: Setup, Spielfeld, Turm in der Mitte, Monster aus 4 Portalen laufen zum Turm
- [ ] 2: Helden (KI), Auto-Kampf, Cursor-Angriff
- [ ] 3: Coins, Shop, Pack-Opening, Rarities/Foil
- [ ] 4: Run-Ende, Mastery, Skill Tree, Save/Load
- [ ] 5: Zauber, Kapitel, Bosse, Freischaltungen
- [ ] 6: Juice, Sound, UI-Polish, Balancing
- [ ] 7: Relics, Prestige, Rifts
