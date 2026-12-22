# Modelle bauen
Einmalig: `python3 -m venv v && v/bin/pip install bpy==5.3.1`. Danach `v/bin/python tools/blender/<datei>.py`, das Ergebnis liegt in `models/`.
`kit.py` ist der gemeinsame Werkzeugkasten, `kuh.py` das Vorbild. Im Spiel: `Models.mesh("kuh")` oder `Models.scene("kuh_anim", ["stehen"])`.

Abfahrt: `kaese.py` (Laib, angebissene Stufen, Stapel-Fassung), `strecke.py` (alle Strecken-Extras, Markt, Zielbogen), `gefaehrte.py` (Anbau je Fahrt-Art), `teilchen.py` (Splitter, Flammen, Konfetti). Gemeinsames in `fahrt_kit.py`.
Jede Datei baut ein Sammel-glb. Im Spiel: `Teile.raw("strecke", "traktor")`. In den `.import`-Dateien sind LOD und Schattennetze aus, weil die Netze beim Laden zusammengelegt werden.
