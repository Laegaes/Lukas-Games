# Stammtisch-Legenden

Roguelike-Deckbuilder im Browser: fünf Helden, drei Akte, Kartenkampf mit sichtbaren Gegner-Absichten.

## Spielen

- **Steuerung PC:** Karte anklicken oder aufs Ziel ziehen, 1–9 wählt eine Karte, Pfeiltasten und Enter wählen das Ziel, E beendet den Zug, Esc bricht ab.
- **Steuerung Handy:** Karte antippen (vergrössert), nochmal antippen oder ziehen zum Ausspielen; Symbole antippen oder lange drücken zeigt ihre Erklärung.
- **Speichern:** läuft automatisch. Wer mitten im Kampf neu lädt, beginnt denselben Kampf von vorn.
- **Optionen:** Lautstärke, Wackeln, Blitze reduzieren, Weniger Effekte, Blut und derbe Sprüche.

## Starten

`index.html` im Browser öffnen. Es braucht keinen Server und keine Installation.

## Entwickeln

| Befehl | Zweck |
|---|---|
| `node test.js` | Regeltests und Balance-Simulation |
| `node tools/build_assets.js` | Bildliste `assets.js` nach neuen Bildern aktualisieren |
| `node tools/build_single.js` | Einzeldatei zum Weitergeben nach `dist/` bauen |
| `python3 tools/gen_art.py --cache <ordner>` | Bilder neu erzeugen (Prompts stehen im Skript) |

## Aufbau

- `data.js` – Helden, Karten, Artefakte, Gegner, Ereignisse als Daten
- `engine.js` – Regeln ohne Oberfläche (läuft auch in Node)
- `ui.js`, `style.css` – Oberfläche und Animationen
- `art.js` – Icons und gezeichnete Ersatzfiguren, lädt gemalte Bilder aus `assets/`
- `audio.js` – Musik und Effekte, im Browser erzeugt

Herkunft der Grafik: siehe `CREDITS.md`.
