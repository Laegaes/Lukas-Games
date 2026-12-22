"""Menschen: alle Körper-, Haar-, Hut- und Kleidungsteile in EINER Datei figur.glb; scripts/looks.gd setzt sie zusammen.
Umfärbbar über Vertexfarben, siehe figur_kit.py. Bauen: python figur.py (oder nur ansehen: python figur.py kopf)"""
import sys, time, importlib
t0 = time.time(); nur = sys.argv[1:]
from figur_mass import *
for m in nur or ("kopf", "hut", "kleid", "extras"): importlib.import_module("figur_" + m)
if "-v" in nur or not nur:
    for o in PARTS: print("%-28s %5d" % (o.name, tris(o)))
export("figur", PARTS); print("%.0f s, %d Teile" % (time.time() - t0, len(PARTS)))
