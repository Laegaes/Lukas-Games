# Modelle bauen
Einmalig: `python3 -m venv v && v/bin/pip install bpy==5.3.1`. Danach `v/bin/python tools/blender/<datei>.py`, das Ergebnis liegt in `models/`.
`kit.py` ist der gemeinsame Werkzeugkasten. Im Spiel: `Models.mesh("name")` oder `Models.scene("name", ["stehen"])`.
Tiere und Roboter: `tiere.py [name]`, im Spiel über `Tiere` (scripts/tiere.gd) und `shaders/tier.gdshader`.
