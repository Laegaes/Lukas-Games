# Pack Legends (Arbeitstitel)

Incremental + Tower Defense + Auto-Battler mit Pack-Opening. Eigenes Design, inspiriert vom Genre.

**Tech:** TypeScript + Vite + Phaser 3.90 (pixelgenaues Rendering). Reine Spiellogik liegt in `src/systems` ohne Phaser-Import und ist mit Vitest testbar.

```bash
npm install
npm run dev      # Dev-Server auf http://localhost:5173
npm test         # Logik-Tests + Balance-Simulation (Bot)
npm run build    # Typecheck + Produktions-Build nach dist/
```

## Spielablauf
1. **Vorbereitung (Shop):** Jede Schlacht startet mit einem festen Coin-Budget, dem *Einkommen* (anfangs 3). Das Einkommen wächst dauerhaft über **Quests**. Im Shop gibt es wenige zufällige Angebote: einzelne Packs, **Booster-Bundles** (3 gleiche Packs + Gems, teurer als ein Pack, günstiger als 3 einzelne) und einzelne Helden. Reroll, Reset, mehr Slots und Rabatt-Chancen (Gems).
2. **Schlacht:** Gekaufte Packs liegen auf dem Feld und werden durch mehrfaches Anklicken geöffnet (Skill-Baum reduziert die Klicks). Heraus kommt ein Held, der automatisch kämpft, oder ein Zauber. Nicht geöffnete Packs sind am Ende verloren.
3. **Wellen** laufen ohne Pause von allen Seiten auf den Turm zu. Gefallene Helden sind für die Schlacht weg. Cursor-Klicks und Zauber helfen mit. Boss in Welle 10 (stampft auf eng stehende Helden).
4. **Nachschub:** Gebäude aus dem Skill-Baum erzeugen Packs auf dem Feld (Taverne, Kaserne, Tempel, Schmiede). Ketten-Chance: Advanced → 15 % Basic, Magic → 15 % Advanced.
5. **Ende:** Sieg = Boss besiegt (nächstes Kapitel + neues Pack). Danach ist alles weg: Helden, Packs, Coins. Dauerhaft bleiben **Mastery** (Skill-Baum), **Gems** (Shop- und Truppen-Upgrades) und Quest-Fortschritt.

## Ordner
| Pfad | Inhalt |
|------|--------|
| `src/data` | Konfig und Balancing: `balance.ts` (alle Formeln), `cards`, `enemies`, `chapters`, `skills`, `shop`, `buildings`, `quests` |
| `src/systems` | Regeln ohne Phaser: Run, Wellen, Kampf, Helden-KI, Packs, Gebäude, Zauber, Shop, Meta (Speichern) |
| `src/scenes` | Boot, Game (Schlachtfeld), UI (Kampf-HUD), Debug-Overlay (Taste D) |
| `src/ui` | `prep.ts`: Vorbereitungs-Bildschirm mit Shop und Skill-Baum-Graph |
| `src/gfx` | Prozedurale Platzhalter-Sprites und Hintergrund (später ersetzbar) |

## Offen (Phase 2)
Relics, Prestige mit zweiter Währung, Rifts, Graveyard/Arcane Library, mehr Kapitel, PWA.
