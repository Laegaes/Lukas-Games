# Maulwurf GmbH

Kurzes, aktives Incremental-Game im Browser: Du bist ein Maulwurf mit Bauhelm und gräbst dich in
60-Sekunden-Schichten bis zum Herz der Erde (500 m). Zwischen den Schichten kaufst du Upgrades im
Firmenbaum. Später graben angestellte Kollegen auch, wenn das Spiel zu ist, und mit dem
Börsengang startest du neu mit dauerhaften Boni.

## Spielen
`node tools/build_single.js` baut `dist/maulwurf-gmbh.html` (eine Datei, läuft offline per Doppelklick).
Maus bewegen = graben, WASD geht auch. Esc beendet die Schicht. Leertaste im Firmenbildschirm = neue Schicht.

## Aufbau
- `data.js`: Schichten, Blöcke, Upgrade-Baum, Kristall-Laden, Börse, Erfolge
- `core.js`: Regeln ohne Grafik (Welt, Graben, Wirtschaft, Offline-Ertrag, Börsengang, Speichern)
- `game.js`: Grafik (alles im Code gezeichnet), Effekte, Ton und Musik, Menüs
- `test.js`: Regeltests (`node test.js`)
- `sim.js`: Balance-Bot, misst die Spieldauer bis zum Erdkern (`node sim.js`)

Speichert automatisch im Browser (localStorage, mit Backup). Export/Import unter Optionen.
