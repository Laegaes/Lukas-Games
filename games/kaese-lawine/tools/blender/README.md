# Modelle bauen
Einmalig: `python3 -m venv v && v/bin/pip install bpy==5.3.1`. Danach `v/bin/python tools/blender/<datei>.py`, das Ergebnis liegt in `models/`.
`kit.py` ist der gemeinsame Werkzeugkasten. Im Spiel: `Models.mesh("name")` oder `Models.scene("name", ["stehen"])`.
Tiere und Roboter: `tiere.py [name]`, im Spiel über `Tiere` (scripts/tiere.gd) und `shaders/tier.gdshader`.

## Menschen (`figur.py` → `models/figur.glb`)
Baut alle Körper, Haare, Hüte, Kleider und Extras in eine Datei, Netze heißen `<teil>__<gruppe>` (z. B. `hat_tirol__head`). `scripts/looks.gd` wählt die Teile aus, färbt sie und verschmilzt sie zu einem Netz mit Skelett.
- Aufteilung: `figur_mass.py` (Maße, Kopf- und Körperform), `figur_kopf.py`, `figur_hut.py`, `figur_kleid.py`, `figur_extras.py`, Helfer in `figur_kit.py`.
- Paarige Gruppen (arm, hand, leg, foot, eye, lid, brow, wing, braid) nur rechts bauen, links wird gespiegelt.
- Farben: `t_()` = Farbe des Teils, `h_()` = Haarfarbe, `s_()` = Hautfarbe, sonst feste Farbe.
- Haare gibt es auch als `_f` (unter großen Hüten abgeschnitten); Dutt und Iro zusätzlich als `_g` für kleine Hüte.
- Immer ganz bauen (`python figur.py`): mit Modulnamen als Argument enthält die Datei nur diese Teile.
