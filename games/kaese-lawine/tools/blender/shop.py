"""Omas Marktstand (der feste Shop), Bauhammer, KI-Startrampe und Pflasterplatte.
Gebaut wird mit der Vorderseite nach -Y wie auf dem Hof, umdrehen() stellt sie beim Speichern nach +Y (im Spiel -z, siehe scripts/bau.gd)."""
from weltkit import *
from hof import fass, kanne, ENDE
GOLD, STIEL = "ffb81e", "a8683a"

def umdrehen(): return [stelle([o for o in bpy.data.objects if o.type == "MESH"], (0, 0, 0), 180)]

def tuch(x0, x1, col, hinten=(2.1, 3.95), vorn=(-2.35, 3.1), n=5, zipfel=.42):
    """Eine Bahn des Streifendachs, bauchig, vorn mit rundem Zipfel"""
    pts = []; m, h = (x0 + x1) / 2, (x1 - x0) / 2
    for i in range(n + 1):
        u = i / n; pts.append((hinten[0] + (vorn[0] - hinten[0]) * u, hinten[1] + (vorn[1] - hinten[1]) * u + .3 * math.sin(math.pi * u ** .8)))
    vs, fs = [], []
    for y, z in pts: vs += [(x0, y, z), (m, y, z + .09), (x1, y, z)]
    y, z = pts[-1]
    for k in range(1, 5):                                 # Zipfel hängt herunter
        a = k / 4; w = h * math.sqrt(max(1 - a ** 2.6, 0)); vs += [(m - w, y - .05 - .06 * a, z - zipfel * a), (m, y - .1 - .06 * a, z - zipfel * a + .09 * (1 - a)), (m + w, y - .05 - .06 * a, z - zipfel * a)]
    q = len(vs) // 3         # Reihen zu drei Punkten
    for i in range(q - 1):
        for j in (0, 1): a = i * 3 + j; fs.append((a, a + 1, a + 4, a + 3))
    o = neu(vs, fs, col); paint(o, lambda p: dunkler(col, .16 * max(0, min(1, (3.1 - p.z) / .4)))); mod(o, "SOLIDIFY", thickness=.07, offset=0)
    return o

def hammer(p=(0, 0, 0), k=1.0, rot=(0, 0, 0)):
    """Bauhammer, Ursprung = Griff, Kopf oben (+Z), Schlagfläche nach -X. 1 m lang"""
    kopf = [lathe([(0, -.3), (.15, -.3), (.185, -.27), (.185, -.2), (.15, -.17), (.135, -.12), (.135, .1), (.15, .14), (.15, .2), (.11, .25), (0, .26)], ROT, (0, 0, .68), (0, 90, 0), 16),
        lathe([(.186, -.262), (.2, -.235), (.186, -.208)], GOLD, (0, 0, .68), (0, 90, 0), 16), lathe([(.151, .15), (.166, .17), (.151, .19)], GOLD, (0, 0, .68), (0, 90, 0), 16),
        lathe([(0, -.325), (.12, -.325), (.15, -.3)], "ffd85a", (0, 0, .68), (0, 90, 0), 16)]
    kopf += [platte(herz(.16), .04, GOLD, (-.01, s * .135, .68), (0, 0, 0 if s < 0 else 180), .01) for s in (-1, 1)]
    stiel = [tube([(0, 0, -.18), (.012, 0, .05), (-.008, 0, .3), (0, 0, .8)], [.052, .043, .04, .046], STIEL, 8, 3), ball((0, 0, .83), (.07, .07, .045), GOLD, seg=10), ball((0, 0, -.185), (.066, .066, .05), GOLD, seg=10)]
    stiel += [lathe([(.04, -.03), (.066, 0), (.04, .03)], ROT if i % 2 else CREME, (0, 0, -.1 + i * .06), seg=8) for i in range(4)]
    o = join(*kopf, *stiel); o.data.transform(Matrix.Translation(Vector(p)) @ Euler(grad(*rot)).to_matrix().to_4x4() @ Matrix.Scale(k, 4))
    return o

def laib(p, r, h, col, rinde, seg=16): return [lathe([(0, h), (r * .86, h), (r * .98, h * .85), (r, h * .5), (r * .98, h * .15), (r * .86, 0)], rinde, p, seg=seg), lathe([(0, h + .012), (r * .78, h + .012), (r * .84, h - .01)], col, p, seg=seg)]

def shop():
    out = []
    # Dielenboden auf Steinen
    for i in range(8): out.append(brett((-2.1 + i * .6, .02, .08), (.58, 4.3 + R.uniform(-.1, .06), .13), bunt(HOLZ, .12), (0, 0, R.uniform(-.6, .6)), .03))
    out += [ico((x, y, -.02), (.34, .3, .2), bunt(STEIN, .1), 1, wild=.1) for x in (-2.25, 0, 2.25) for y in (-1.95, 1.95)]
    # Pfosten, leicht krumm
    for s in (-1, 1):
        out += [tube([(s * 2.28, -1.72, -.3), (s * 2.33, -1.74, 1.4), (s * 2.24, -1.72, 3.3)], [.15, .12, .13], bunt(DUNKEL, .08), 7, 2), tube([(s * 2.28, 1.85, -.3), (s * 2.25, 1.85, 1.7), (s * 2.24, 1.88, 3.95)], [.15, .13, .13], bunt(DUNKEL, .08), 7, 2)]
        out.append(stamm((s * 2.24, -2.2, 3.08), (s * 2.24, 2.15, 3.86), .1, DUNKEL, seg=6, ende=ENDE)); out.append(stamm((s * 2.28, -1.7, 2.35), (s * 1.6, -1.8, 3.1), .07, HOLZ, seg=6))
    out += [stamm((-2.5, -1.75, 3.14), (2.5, -1.75, 3.14), .11, DUNKEL, seg=7, ende=ENDE), stamm((-2.5, 1.9, 3.8), (2.5, 1.9, 3.8), .11, DUNKEL, seg=7, ende=ENDE)]
    # Rückwand und halbe Seitenwände
    for i in range(9): h = 3.55 + R.uniform(-.06, .05); out.append(brett((-2.0 + i * .5, 1.85, h / 2 + .1), (.48, .12, h), bunt("d9a468", .1), (0, R.uniform(-.8, .8), 0), .035))
    for s in (-1, 1):
        for i in range(5): h = 1.5 + .28 * i + R.uniform(-.05, .05); out.append(brett((s * 2.27, -.32 + i * .47, h / 2 + .1), (.11, .45, h), bunt("d9a468", .1), (R.uniform(-1, 1), 0, 0), .035))
    # Theke: Bretter abwechselnd rot und creme, dicke Platte
    for i in range(7): out.append(brett((-1.86 + i * .62, -1.45, .6), (.6, .14, .98), bunt("d8483a" if i % 2 == 0 else CREME, .04), (0, R.uniform(-1, 1), 0), .05))
    out += [brett((s * 2.08, -1.12, .6), (.12, .66, .96), bunt(HOLZ), fase=.03) for s in (-1, 1)]
    out += [brett((0, -1.16, 1.13), (4.62, .98, .15), HELL, (0, .4, 0), .06), brett((0, -1.62, 1.03), (4.5, .08, .1), GOLD, (0, .4, 0), .03), platte(herz(.5), .1, KAESE, (0, -1.56, .64), fase=.03)]
    t = 1.21
    # Auslage: Käsetürme, Glas mit Nägeln, Kasse, Glocke
    out += laib((-1.75, -1.16, t), .36, .24, "ffd25a", ROT) + laib((-1.72, -1.14, t + .25), .29, .2, "ffe9a0", "d99a2b") + laib((-1.76, -1.17, t + .46), .2, .17, "fbf3d9", "5a8ad0", 12)
    out += [platte([(-.26, 0), (.28, 0), (.28, .24), (-.26, .1)], .3, KAESE, (-1.08, -1.25, t), (0, 0, 8), .03)] + [platte(kreis(q, 8), .04, "e59a1c", (-1.08 + x, -1.415 + x * .14, t + z), (0, 0, 8), .008) for x, z, q in ((-.06, .09, .045), (.13, .13, .055))]
    out += [brett((1.62, -1.1, t + .13), (.62, .5, .26), "5a9aa2", fase=.06), brett((1.62, -1.0, t + .4), (.56, .26, .34), "5a9aa2", (-18, 0, 0), .06), brett((1.62, -1.15, t + .44), (.42, .03, .16), "ffe48a", (-18, 0, 0), .01, glow=True), brett((1.62, -1.36, t + .1), (.5, .06, .12), KAESE, fase=.02), ico((1.62, -1.4, t + .1), .035, ROT, 1)]
    out += [ico((1.45 + (i % 4) * .115, -1.27, t + .29 - .02 * (i // 4)), .035, CREME, 1) for i in range(4)] + [stamm((1.93, -1.1, t + .2), (2.08, -1.1, t + .42), .025, "9aa6b4", seg=5), ico((2.09, -1.1, t + .45), .06, ROT, 1)]
    out += [lathe([(.0, .24), (.02, .22), (.1, .15), (.14, .04), (.16, 0)], GOLD, (1.02, -1.3, t), seg=12), ico((1.02, -1.3, t + .25), .035, "a8701e", 1)]
    # Werkzeugwand: Rahmen, darin gross der Bauhammer, daneben Säge, Schraubenschlüssel, Zange, Seil
    y = 1.74
    out += [brett((-1.05, y, 2.1), (1.75, .08, 1.66), "3f7f86", fase=.05)] + [brett((-1.05, y - .03, 2.1 + s * .84), (1.95, .14, .13), GOLD, fase=.04) for s in (-1, 1)] + [brett((-1.05 + s * .92, y - .03, 2.1), (.13, .14, 1.7), GOLD, fase=.04) for s in (-1, 1)]
    out += [platte([(math.cos(a) * q, math.sin(a) * q) for a, q in ((i * math.tau / 24, .72 if i % 2 else .46) for i in range(24))], .03, "ffe27a", (-1.05, y - .06, 2.05), fase=.01, glow=True)]
    h = hammer((-.84, y - .26, 1.62), 1.34, (0, -28, 0)); ton(h, lambda p: 1.55); out.append(h)        # hängt im Schatten, darum heller gemalt
    st, gr = "c4ced8", "8c97a6"
    um = [(-.5, .1), (.32, .16), (.32, -.13), (-.5, -.03)]; out += [platte(um, .03, st, (.72, y - .06, 2.72), (0, 8, 0), .01), platte([(0, .19), (.3, .15), (.33, -.12), (.03, -.17)], .08, "e8a24a", (1.0, y - .08, 2.68), (0, 8, 0), .03)]
    out += [platte([(.32 - i * .1 - .05, -.13 + .012 * i), (.32 - i * .1 - .1, -.2 + .012 * i), (.32 - i * .1 - .15, -.115 + .012 * i)], .03, st, (.72, y - .06, 2.72), (0, 8, 0), 0) for i in range(7)]
    out += [stamm((1.72, y - .08, 1.72), (1.72, y - .08, 2.45), .05, gr, seg=6), ring((1.72, y - .08, 1.65), .09, .035, gr, (90, 0, 0), 10), platte([(-.06, -.12), (.06, -.12), (.17, .04), (.14, .2), (.06, .16), (.05, .06), (-.05, .06), (-.06, .16), (-.14, .2), (-.17, .04)], .08, gr, (1.72, y - .08, 2.54), fase=.015)]
    for s in (-1, 1): out += [tube([(.62 + s * .13, y - .07, 1.66), (.62 + s * .1, y - .07, 1.95), (.62 - s * .03, y - .07, 2.14), (.62 - s * .06, y - .07, 2.3)], [.035, .035, .05, .03], ROT if s < 0 else "b83428", 6, 2)]
    out += [ring((1.18, y - .1, 1.95), .2, .035, "e2c084", (90, 0, 0), 14), ring((1.18, y - .15, 1.93), .2, .035, "d4ac6c", (90, 0, 0), 14), ico((1.18, y - .06, 2.16), .04, DUNKEL, 1)]
    # Regalbrett darunter: Farbtöpfe, Pläne, Milchkanne
    out += [brett((0, 1.62, 1.12), (4.0, .42, .08), HOLZ, fase=.03)] + [cyl((-1.65 + i * .38, 1.6, 1.3), .14, .14, .27, c, seg=10, bevel=.02) for i, c in enumerate(("f0604c", "5a8ad0", "8cc04a"))] + [stamm((.0 + i * .13, 1.62, 1.18), (.02 + i * .13, 1.66, 1.62 + .05 * (i % 2)), .055, [CREME, "bcd8f4", CREME][i], seg=7) for i in range(3)] + [kanne((1.0, 1.6, 1.16), .32, seg=8), kanne((1.4, 1.62, 1.16), .26, "f0604c", 8)]
    # Streifendach
    n = 9; b = 5.5 / n
    for i in range(n): out.append(tuch(-2.75 + i * b, -2.75 + (i + 1) * b, "d8392e" if i % 2 == 0 else CREME))
    # Tafel für die Schrift (SHOP kommt im Spiel darauf), dahinter der Käselaib
    sy = -2.02
    out += [brett((0, sy + .06, 4.02), (3.7, .2, 1.14), "7a4a2c", fase=.07), brett((0, sy - .03, 4.02), (3.42, .12, .88), "fff0c4", fase=.04)] + [stamm((s * 1.35, sy + .22, 3.0), (s * 1.35, sy + .22, 4.5), .09, DUNKEL, seg=6) for s in (-1, 1)] + [stamm((s * 1.35, sy + .25, 4.3), (s * 1.35, .1, 3.75), .07, DUNKEL, seg=6) for s in (-1, 1)]
    out += [ico((s * 1.72, sy - .06, 4.02 + z), .075, "ffe27a", 1, glow=True) for s in (-1, 1) for z in (-.42, -.14, .14, .42)] + [ico((x, sy - .06, 4.02 + s * .5), .075, "ffe27a", 1, glow=True) for s in (-1, 1) for x in (-1.4, -.84, -.28, .28, .84, 1.4)]
    kz = 5.28; r = .98
    out += [platte(kreis(r, 22), .5, KAESE, (0, sy + .24, kz), fase=.12), ring((0, sy + .24, kz), r, .09, "e08a1e", (90, 0, 0), 22)] + [platte(kreis(q, 10), .05, "e59a1c", (x, sy - .03, kz + z), fase=.01) for x, z, q in ((-.55, .42, .17), (.12, .68, .12), (.66, .2, .13), (-.68, -.2, .11), (.58, -.45, .14))]
    for s in (-1, 1): out += [ball((s * .25, sy - .02, kz + .16), (.165, .09, .2), "fffdf4", seg=12), ball((s * .22, sy - .1, kz + .13), (.08, .045, .11), "2c1c20", seg=8), ball((s * .19, sy - .14, kz + .18), .028, "ffffff", seg=6)]
    out += [platte([(-.38, -.13), (-.2, -.2), (0, -.23), (.2, -.2), (.38, -.13), (.24, -.42), (0, -.5), (-.24, -.42)], .07, "8a3040", (0, sy - .02, kz), fase=.02), brett((0, sy - .06, kz - .27), (.26, .03, .08), "fffdf4", fase=.01)]
    # Bauhelm auf dem Laib
    out += [lathe([(0, .5), (.3, .44), (.5, .22), (.54, 0), (.72, -.03), (.72, -.1), (0, -.1)], ROT, (.05, sy + .22, kz + r - .1), (0, 7, 0), 16), brett((.09, sy + .22, kz + r + .33), (.13, .86, .16), CREME, (0, 7, 0), .06)]
    # Laternen, Wimpel, Blumen
    out += laterne((-2.55, -2.0, 3.02), 1.3) + laterne((2.55, -2.0, 3.02), 1.3) + [stamm((s * 2.24, -1.9, 3.12), (s * 2.6, -2.02, 3.06), .05, "5a4a46", seg=5) for s in (-1, 1)]
    # Neben der Theke: Fass mit Plänen, Kiste mit Käse und einer Maus
    out += [brett((-2.02, -2.0, .3), (.78, .4, .46), bunt(HOLZ), (0, 0, 4), .05)] + [ico((-2.2 + i * .2, -2.0, .56), .14, c, 1) for i, c in enumerate(("e8402c", "8fcf4a", "ffb03a"))]
    out += [ico((1.98, -1.98, .3), (.3, .24, .28), "e2c890", 2, wild=.05), ring((1.98, -1.98, .53), .12, .04, ROT, seg=10), lathe([(.06, .0), (.16, .16), (.12, .15)], "e2c890", (1.98, -1.98, .54), seg=8), platte(kreis(.12, 8), .03, KAESE, (1.98, -2.23, .3), fase=.01)]
    umdrehen(); fertig("shop", None, lambda v: Vector((v.x + .035 * math.sin(v.z * 1.1), v.y, v.z)), dist=.7, shade=.36)

def bauhammer():
    hammer(); fertig("bauhammer", dist=.2, shade=.3, floor=False)

def kirampe():
    """Startrampe der KI: 4.4 breit, 10 tief, Startkante vorn. Flach, denn die Fahrer stehen auf dem Boden; Pfosten nur vorn, wo niemand wartet"""
    out = []; bl, tk = "4a90c8", "4583ac"
    for i in range(6): out.append(brett((R.uniform(-.03, .03), -4.72 + i * .5, 0), (4.0 + R.uniform(-.12, .1), .48, .1), bunt(HELL, .1), (0, 0, R.uniform(-.7, .7)), .03))
    for k in range(3): out += [brett((s * .5, -4.3 + k * .85, .055), (1.3, .26, .02), ["ff8a2a", "ffb02e", "ffd23e"][k], (0, 0, 33 * s), 0) for s in (-1, 1)]       # Pfeile ins Tal
    out += [brett((-1.75 + i * .5, -4.93, .06), (.5, .13, .03), CREME if i % 2 else ROT, fase=0) for i in range(8)]
    # Wartespur: Gummimatte mit drei Spuren und Fussabdrücken
    out += [brett((0, 1.62, -.01), (4.3, 6.6, .08), tk, fase=.04)] + [brett((x, 1.62, .034), (.07, 6.3, .012), "ffd23e", fase=0) for x in (-.88, .92)] + [brett((x, 1.62, .034), (.1, 6.4, .012), CREME, fase=0) for x in (-2.05, 2.05)]
    for i in range(7):
        for s in (-1, 1): out.append(platte([(math.cos(a) * .1, math.sin(a) * .19) for a in (j * math.tau / 7 for j in range(7))], .012, "8ec8ee", (s * .16, -1.0 + i * .9 + .1 * s, .036), (-90, 0, 0), 0))
    # Tor über der Startkante
    for s in (-1, 1):
        out += [lathe([(.17, 0), (.19, .5), (.15, .62), (.13, 3.3), (.17, 3.42)], bl, (s * 1.98, -4.1, -.1), seg=10), lathe([(.2, .28), (.23, .36), (.2, .44)], KAESE, (s * 1.98, -4.1, 0), seg=10), ico((s * 1.98, -4.1, 0), (.21, .3, .17), STEIN, 1, wild=.08)]
        out += [brett((s * 1.98, -4.1, .95 + j * .52), (.3, .3, .24), CREME if j % 2 else ROT, fase=.05) for j in range(4)]
    out += [brett((0, -4.1, 3.62), (4.36, .3, .98), bl, (0, -.6, 0), .1), brett((0, -4.24, 3.64), (3.5, .1, .74), "fff0c4", (0, -.6, 0), .04), brett((0, -3.96, 3.64), (3.5, .1, .74), "fff0c4", (0, -.6, 0), .04)]
    # Roboterkopf obendrauf mit Helm und Antenne
    out += [brett((0, -4.1, 4.5), (1.05, .74, .8), "b8c4d2", fase=.16), brett((0, -4.46, 4.52), (.8, .1, .44), "2f3a50", fase=.05)] + [ico((s * .2, -4.52, 4.54), (.1, .05, .13), "7af0ff", 1, glow=True) for s in (-1, 1)] + [ico((s * .56, -4.1, 4.5), (.12, .18, .18), KAESE, 1) for s in (-1, 1)]
    out += [tube([(.22 * s, -4.5, 4.22 + .02 * abs(s)) for s in (-1, 0, 1)], .03, CREME, 5, 2), lathe([(0, .36), (.3, .32), (.5, .14), (.54, 0), (.66, -.02), (.66, -.08), (0, -.08)], ROT, (0, -4.12, 4.9), (4, 0, 0), 14), stamm((.1, -4.1, 5.2), (.2, -4.1, 5.62), .03, "8c97a6", seg=5), ico((.2, -4.1, 5.68), .1, KAESE, 1, glow=True)]
    # Ampel, hängt am Tor: rot, gelb, grün
    out += [stamm((1.42, -4.24, 3.2), (1.42, -4.24, 2.98), .05, "4a4450", seg=5), brett((1.42, -4.24, 2.42), (.5, .34, 1.16), "3c3a4a", fase=.09)]
    for i, c in enumerate(("ff4a3a", "ffc02e", "4ae06a")): out += [ico((1.42, y, 2.78 - i * .36), (.145, .06, .145), c, 1, glow=True) for y in (-4.42, -4.06)] + [brett((1.42, -4.47, 2.95 - i * .36), (.36, .2, .04), "3c3a4a", (12, 0, 0), .01)]
    # Eckpfosten der Spur mit Käsekugel, ausserhalb der Reihen
    for x, y in ((-2.1, -1.75), (2.1, -1.75), (-2.1, 4.88), (2.1, 4.88)): out += [stamm((x, y, -.2), (x, y, .85), .065, DUNKEL, seg=6), ico((x, y, .92), .12, KAESE, 1)]
    umdrehen(); fertig("kirampe", dist=.5, shade=.32)

def pflaster():
    """Platte 4 x 4 m: Läuferverband, halbe Steine an den Rändern passen an die Nachbarplatte"""
    out = []; n = 6; h = 4 / n; f = .035
    grund = neu([(-2, -2, .035), (2, -2, .035), (2, 2, .035), (-2, 2, .035), (-2, -2, -.35), (2, -2, -.35), (2, 2, -.35), (-2, 2, -.35)], [(0, 1, 2, 3)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)], "a08c74"); out.append(grund)
    for r in range(n):
        y0, y1 = -2 + r * h, -2 + (r + 1) * h; k = 4; b = 4 / k; rand = bunt("cdbfa8", .12)
        kanten = [-2 + i * b for i in range(k + 1)] if r % 2 == 0 else [-2] + [-2 + (i + .5) * b for i in range(k)] + [2]
        for i, (a, e) in enumerate(zip(kanten, kanten[1:])):
            c = rand if r % 2 and i in (0, len(kanten) - 2) else bunt(R.choice(["cdbfa8", "d8c8a8", "bfb4a4", "d4b890"]), .1)
            l, m = (0 if r % 2 and a == -2 else f), (0 if r % 2 and e == 2 else f); q = R.uniform(-.012, .012); w = [R.uniform(0, .03) for _ in range(4)]; z = .075 + q; j = .05
            um = [(a + l + (w[0] if l else 0), y0 + f), (e - m - (w[1] if m else 0), y0 + f), (e - m - (w[2] if m else 0), y1 - f), (a + l + (w[3] if l else 0), y1 - f)]
            ob = [(x + (j if (s in (0, 3) and l) else -j if (s in (1, 2) and m) else 0), y + (j if s < 2 else -j), z) for s, (x, y) in enumerate(um)]
            out.append(neu([(x, y, .03) for x, y in um] + ob, [(4, 5, 6, 7)] + [(s, (s + 1) % 4, 4 + (s + 1) % 4, 4 + s) for s in range(4)], c))
    fertig("pflaster", out, shade=0, winkel=30)

if __name__ == "__main__":
    alle({f.__name__: f for f in (shop, bauhammer, kirampe, pflaster)})
