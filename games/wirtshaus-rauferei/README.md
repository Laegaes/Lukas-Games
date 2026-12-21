# Wirtshaus-Rauferei

Online-Partyspiel für 2–8 Leute im Browser, jeder am eigenen PC. Schubs die anderen vom Stammtisch,
wer zuletzt oben steht, gewinnt die Runde.

## Spielen
- `dist/wirtshaus-rauferei.html` bauen (`node tools/build_single.js`) und an alle verschicken.
- Einer klickt **Raum erstellen** und gibt den 4-stelligen Code weiter, die anderen klicken **Beitreten**.
- Freie Plätze lassen sich mit Bots füllen. **Üben gegen Bots** geht auch ohne Internet.

## Steuerung
WASD/Pfeile laufen · Maus zielen · Linksklick/Leertaste Schubser · Rechtsklick/Shift Rempler · E/Q Spezial · Esc Menü.
Controller: linker Stick laufen, rechter zielen, A/B/X.

## Technik
- `sim.js`: Regeln und Physik (läuft beim Gastgeber), `test.js`: Regeltests (`node test.js`).
- `game.js`: Menüs, Grafik, Ton, Verbindung über PeerJS (WebRTC, Vermittlung über den freien PeerJS-Server).
- Test mit eigenem Server: `index.html?peer=127.0.0.1:9000`.
- `tools/gen_art.py`: erzeugt gemalte Figuren nach `assets/` (optional, sonst Emoji-Köpfe).
- `lib/peerjs.min.js`: PeerJS (MIT-Lizenz, siehe `lib/PEERJS-LICENSE`).
