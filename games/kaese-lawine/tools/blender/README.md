# Modelle bauen
Einmalig: `python3 -m venv v && v/bin/pip install bpy==5.3.1`. Danach `v/bin/python tools/blender/<datei>.py`, das Ergebnis liegt in `models/`.
`kit.py` ist der gemeinsame Werkzeugkasten, `kuh.py` das Vorbild. Im Spiel: `Models.mesh("kuh")` oder `Models.scene("kuh_anim", ["stehen"])`.
