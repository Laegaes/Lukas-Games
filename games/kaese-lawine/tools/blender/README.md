# Modelle bauen
Einmalig: `python3 -m venv v && v/bin/pip install bpy==5.3.1`. Danach `v/bin/python tools/blender/<datei>.py`, das Ergebnis liegt in `models/`.
`kit.py` ist der gemeinsame Werkzeugkasten, `kuh.py` das Vorbild. Im Spiel: `Models.mesh("kuh")` oder `Models.scene("kuh_anim", ["stehen"])`.
`hof.py` baut Hütte, Stall, Stationen und Hof-Deko, `natur.py` Bäume, Felsen, Blumen, Wolken und Bergketten, beide mit `weltkit.py`. Nur einzelne Modelle: `hof.py kessel presse`.
Pink (ff00ff) und Türkis (00ffff) sind Platzhalter, `Meshes.tinted()` färbt sie je Berg um.
