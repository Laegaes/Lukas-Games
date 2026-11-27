# Stammtisch-Legenden

Roguelike-Deckbuilder im Browser: fünf Helden, drei Akte, Kartenkampf mit sichtbaren Gegner-Absichten.

## Spielen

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
