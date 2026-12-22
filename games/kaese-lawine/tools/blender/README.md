# Modelle bauen
Einmalig: `python3 -m venv v && v/bin/pip install bpy==5.3.1`. Danach `v/bin/python tools/blender/<datei>.py`, das Ergebnis liegt in `models/`.
`kit.py` ist der gemeinsame Werkzeugkasten. Im Spiel: `Models.mesh("name")` oder `Models.scene("name", ["stehen"])`.
Tiere und Roboter: `tiere.py [name]`, im Spiel über `Tiere` (scripts/tiere.gd) und `shaders/tier.gdshader`.
`hof.py` baut Hütte, Stall, Stationen und Hof-Deko, `natur.py` Bäume, Felsen, Blumen, Wolken und Bergketten, `shop.py` den Shop, die KI-Startrampe, den Bauhammer und die Pflasterplatte, alle mit `weltkit.py`. Nur einzelne Modelle: `hof.py kessel presse`.
Pink (ff00ff) und Türkis (00ffff) sind Platzhalter, `Meshes.tinted()` färbt sie je Berg um.

Abfahrt: `kaese.py` (Laib, angebissene Stufen, Stapel-Fassung), `strecke.py` (alle Strecken-Extras, Markt, Zielbogen), `gefaehrte.py` (Anbau je Fahrt-Art), `teilchen.py` (Splitter, Flammen, Konfetti). Gemeinsames in `fahrt_kit.py`.
Dorf am Ziel: `dorf.py` baut alle Teile von Unterkäsingen, `scripts/dorf.gd` stellt sie auf und färbt sie je Haus, Berg und Kapitel.
Jede Datei baut ein Sammel-glb. Im Spiel: `Teile.raw("strecke", "traktor")`. In den `.import`-Dateien sind LOD und Schattennetze aus, weil die Netze beim Laden zusammengelegt werden.

## Menschen (`figur.py` → `models/figur.glb`)
Baut alle Körper, Haare, Hüte, Kleider und Extras in eine Datei, Netze heißen `<teil>__<gruppe>` (z. B. `hat_tirol__head`). `scripts/looks.gd` wählt die Teile aus, färbt sie und verschmilzt sie zu einem Netz mit Skelett.
- Aufteilung: `figur_mass.py` (Maße, Kopf- und Körperform), `figur_kopf.py`, `figur_hut.py`, `figur_kleid.py`, `figur_extras.py`, Helfer in `figur_kit.py`.
- Paarige Gruppen (arm, hand, leg, foot, eye, lid, brow, wing, braid) nur rechts bauen, links wird gespiegelt.
- Farben: `t_()` = Farbe des Teils, `h_()` = Haarfarbe, `s_()` = Hautfarbe, sonst feste Farbe.
- Haare gibt es auch als `_f` (unter großen Hüten abgeschnitten); Dutt und Iro zusätzlich als `_g` für kleine Hüte.
- Immer ganz bauen (`python figur.py`): mit Modulnamen als Argument enthält die Datei nur diese Teile.
