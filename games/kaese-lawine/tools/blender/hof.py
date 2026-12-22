"""Der Hof am Start: Alphütte, Stall, Kessel, Presse, Eimer, Schemel, Rampe und alles, was dort herumsteht."""
from weltkit import *
ENDE = "f0cc94"            # Hirnholz

def fenster(p, b=1.1, h=1.0, rot=0, laden=True, glut="ffd56e"):
    obs = [brett((0, .02, 0), (b, .1, h), glut, fase=0, glow=True)]
    for x in (-1, 1): obs.append(brett((x * b / 2, -.03, 0), (.14, .2, h + .22), bunt(CREME, .05), (0, R.uniform(-3, 3), 0), .04))
    for z in (-1, 1): obs.append(brett((0, -.04, z * h / 2), (b + .26, .22, .14), bunt(CREME, .05), (0, R.uniform(-3, 3), 0), .04))
    obs += [brett((0, -.04, 0), (.07, .1, h), CREME, fase=.02), brett((0, -.04, .04), (b, .1, .07), CREME, fase=.02)]
    if laden:
        for x in (-1, 1):
            q = x * (b / 2 + .33); w = R.uniform(-4, 4)
            obs += [brett((q, -.03, 0), (.46, .12, h + .16), bunt("d8483a", .05), (0, w, 0), .05), platte(herz(.28), .07, "ffe9b8", (q, -.09, .08), (0, w, 0), .015)]
    obs.append(geranien((0, -.24, -h / 2 - .24), b + .35, n=4))
    return stelle(obs, p, rot)

def huette():
    out = [brett((0, 0, 2.35), (7.3, 6.3, 4.2), dunkler(HOLZ, .35), fase=0), brett((0, 0, .35), (7.8, 6.8, 1.3), "b8ac98", fase=.12)]
    for i in range(30):                                   # Feldsteine rundum
        u = i / 30 * 28; seite = int(u // 7); v = u % 7 - 3.4
        x, y = [(v * 1.12, -3.42), (3.92, v), (-v * 1.12, 3.42), (-3.92, -v)][seite]
        if seite == 0 and abs(x) < 1.1: continue
        out.append(ico((x, y, R.choice([.2, .62, .78])), (R.uniform(.38, .55), R.uniform(.38, .5), R.uniform(.24, .34)), bunt(R.choice(["c8beac", "b0a89c", "d8ccb0"]), .08), 1, wild=.08))
    for i in range(6):                                    # Blockbau, Enden stehen an den Ecken über
        z = 1.22 + i * .56; c = lambda: bunt(HOLZ, .14)
        for s in (-1, 1):
            e = R.uniform(.3, .5); out.append(stamm((-4 - e, s * 3.3, z), (4 + e, s * 3.3, z), .31, c(), ende=ENDE))
            e = R.uniform(.3, .5); out.append(stamm((s * 3.75, -3.5 - e, z + .28), (s * 3.75, 3.5 + e, z + .28), .31, c(), ende=ENDE))
    dach = lambda x: 4.0 + (1 - abs(x) / 4.75) * 3.55
    for s in (-1, 1):                                     # Giebelbretter
        for i in range(9):
            x0, x1 = -4.05 + i * .9, -4.05 + (i + 1) * .9 - .03; u = 4.25 - R.uniform(0, .14)
            um = [(x0, u), (x1, u), (x1, max(dach(x1) - .1, u + .05))] + ([(0, dach(0) - .1)] if x0 < 0 < x1 else []) + [(x0, max(dach(x0) - .1, u + .05))]
            out.append(platte([(a * -s, b) for a, b in um], .22, bunt(HELL, .12), (0, s * 3.42, 0), (0, 0, 0 if s < 0 else 180), .04))
    for s in (-1, 1):                                     # Dach
        w = math.degrees(math.atan2(3.55, 4.75)) * s
        out.append(brett((s * 2.38, 0, 5.72), (5.75, 8.3, .16), DUNKEL, (0, w, 0), .03))
        out += schindeln((0, 7.62), (s * 4.72, 4.08), -4.22, 4.22, 6, 9, ROT, .17)
        for y in (-4.2, 4.2): out.append(brett((s * 2.36, y, 5.78), (5.95, .16, .42), bunt(HELL, .06), (0, w, 0), .05))
        out.append(ico((s * 4.75, -4.3, 4.0), (.26, .12, .26), bunt(HELL, .06), 2))
        for x in (1.2, 3.0): out.append(stamm((s * x, -4.1, dach(x) - .42), (s * x, 4.1, dach(x) - .42), .17, DUNKEL, ende=ENDE, seg=7))
        out.append(brett((s * .3, -4.24, 7.95), (.95, .16, .26), HELL, (0, -40 * s, 0), .05))
    out.append(stamm((0, -4.4, 7.72), (0, 4.4, 7.72), .2, dunkler(ROT, .15), seg=8, ende=ENDE))
    # Tür mit Bogen
    um = [(-.92, 0), (.92, 0), (.92, 2.0), (.62, 2.6), (0, 2.85), (-.62, 2.6), (-.92, 2.0)]
    out.append(platte([(x * 1.24, z * 1.09) for x, z in um], .5, DUNKEL, (0, -3.5, .25), fase=.06))
    for i in range(5):
        x = -.74 + i * .37; h = 2.45 - abs(x) * .55; out.append(brett((x, -3.82, .3 + h / 2), (.35, .1, h), bunt("5aa09a", .12), fase=.03))
    for z in (.75, 2.0): out.append(brett((-.2, -3.9, z), (1.2, .07, .14), "5a4a46", fase=.03))
    out += [ring((.62, -3.95, 1.4), .11, .03, KAESE, (90, 0, 0), 10), platte(herz(.46), .1, "ffd56e", (0, -3.88, 2.3), fase=.02, glow=True)]
    for z, b, t in ((.02, 2.7, 1.5), (.2, 2.2, 1.0)): out.append(brett((0, -3.75, z), (b, t, .26), bunt("c8beac", .05), fase=.07, wild=.04))
    out += [fenster((-2.42, -3.62, 2.75), .92), fenster((2.42, -3.62, 2.75), .92), fenster((4.1, .3, 2.75), 1.2, rot=90), fenster((-4.1, .3, 2.75), 1.2, rot=-90), fenster((0, 3.66, 2.75), 1.4, rot=180)]
    # Käselaib als Hausschild im Giebel, darunter die Kuhglocke
    out += [platte(kreis(.82, 18), .3, KAESE, (0, -3.62, 5.75), fase=.09), ring((0, -3.7, 5.75), .84, .09, "e08a1e", (90, 0, 0), 18)]
    out += [platte(kreis(r, 9), .05, "e59a1c", (x, -3.79, 5.75 + z), fase=.01) for x, z, r in ((-.32, .28, .2), (.3, .34, .13), (.36, -.22, .2), (-.2, -.36, .14), (.02, .02, .1))]
    out += [stamm((-.95, -3.7, 4.55), (.95, -3.7, 4.55), .1, DUNKEL, seg=6), lathe([(0, .3), (.13, .28), (.17, .05), (.27, -.12), (.27, -.16), (0, -.14)], KAESE, (0, -3.95, 4.15), seg=12), ico((0, -3.95, 3.98), .07, "a8701e", 1), stamm((0, -3.6, 4.5), (0, -4.0, 4.5), .05, DUNKEL, seg=5)]
    out += [stamm((1.62, -3.4, 4.1), (1.62, -4.15, 4.3), .055, "5a4a46", seg=5)] + laterne((1.62, -4.08, 4.28), 1.3)
    # Kamin mit schiefer Haube
    for i in range(5): out.append(brett((2.5 + R.uniform(-.05, .05), 1.2 + R.uniform(-.05, .05), 5.6 + i * .52), (1.05, 1.05, .55), bunt("c4b8a4", .1), (0, 0, R.uniform(-6, 6)), .12, .04))
    out += [brett((2.5, 1.2, 8.05), (1.3, 1.3, .2), "a89c8c", (4, -3, 5), .06), brett((2.5, 1.2, 8.18), (.8, .8, .06), "4c3e3a", fase=0), brett((2.53, 1.2, 8.55), (1.4, 1.3, .16), bunt(ROT), (0, 9, 4), .06)]
    for x in (-.45, .45): out.append(brett((2.5 + x, 1.2, 8.3), (.12, .9, .35), "a89c8c", fase=.02))
    # Brennholz rechts, Bank mit Käse und Kaffeetasse links
    for i in range(11):
        r = i % 4; h = i // 4; y = 1.7 + r * .42 - (h % 2) * .1
        out.append(stamm((4.1, y, .2 + h * .38), (4.95 + R.uniform(-.08, .08), y, .2 + h * .38), .2, bunt(DUNKEL, .15), seg=7, ende=bunt(ENDE, .08)))
    out += [brett((-2.7, -4.0, .62), (2.0, .6, .13), bunt(HOLZ), (0, 2, 0), .05), brett((-3.4, -4.0, .28), (.14, .5, .6), DUNKEL, (0, 8, 0), .04), brett((-2.0, -4.0, .28), (.14, .5, .6), DUNKEL, (0, -8, 0), .04),
        cyl((-3.1, -4.0, .86), .3, .3, .28, KAESE, seg=14, bevel=.06), cyl((-2.3, -4.05, .8), .11, .13, .24, "5a8ad0", seg=10, bevel=.02), ring((-2.16, -4.05, .8), .07, .025, "5a8ad0", (90, 0, 0), 8)]
    def bieg(v):                                          # Schieflage: bauchig, First hängt durch, alles kippt leicht
        z = v.z; v.x += .12 * math.sin(z * .75) + z * .022; v.y += .06 * math.sin(z * .9 + 1) + .02 * v.x * math.sin(z)
        if z > 3.8: v.z -= .42 * (1 - (v.y / 4.3) ** 2) * min((z - 3.8) / 3, 1) - .02 * v.x
        return v
    fertig("huette", out, bieg, lambda p: .86 + .14 * min(p.z / 2.5, 1), dist=1.0, shade=.4)

def kanne(p=(0, 0, 0), k=1.0, col="4f94e4", seg=14):
    """Milchkanne, Radius .5, Höhe 1.5 (k = 1)"""
    b = "d3dbe4"
    obs = [lathe([(0, 0), (.44, 0), (.5, .06), (.5, .82), (.46, .98), (.3, 1.16), (.29, 1.22)], b, seg=seg), lathe([(.3, 1.19), (.4, 1.22), (.41, 1.33), (.3, 1.42), (.09, 1.45), (.08, 1.5), (0, 1.52)], col, seg=seg)]
    for z in (.24, .74): obs.append(lathe([(.49, z - .05), (.535, z), (.49, z + .05)], col, seg=seg))
    for s in (-1, 1): obs.append(tube([(s * .43, 0, 1.0), (s * .6, 0, 1.06), (s * .6, 0, .78), (s * .49, 0, .72)], .04, "9aa6b4", 4, 3))
    return stelle(obs, p, 0, k)

def stall():
    st = "f0d068"; out = []
    um = [(math.cos(a) * 2.35 * R.uniform(.92, 1.05), math.sin(a) * 1.95 * R.uniform(.92, 1.05)) for a in (i * math.tau / 18 for i in range(18))]
    out.append(platte(um, .16, st, (0, 0, .05), (-90, 0, 0), .07))
    for i in range(26):
        a = R.uniform(0, math.tau); d = R.uniform(.5, 1.0)
        out.append(brett((math.cos(a) * 2.2 * d, math.sin(a) * 1.8 * d, .14), (.6, .06, .04), bunt("f8e08a", .2), (R.uniform(-14, 14), R.uniform(-14, 14), R.uniform(0, 180)), 0))
    for x in (-2.2, 2.2):                                 # krumme Pfosten mit Streben
        for y in (-1.9, 1.9):
            k = R.uniform(-.1, .1); out.append(tube([(x + k * 2, y, -.15), (x - k, y + k, 1.0), (x + k, y, 2.1), (x, y, 3.05)], [.2, .16, .15, .17], bunt(DUNKEL, .1), 7, 2))
            out += [stamm((x, y, 2.0), (x * .62, y, 2.95), .09, bunt(HOLZ), seg=6), ico((x + k * 2, y, 0), (.32, .32, .16), "b8b0a4", 1, wild=.1)]
        out.append(stamm((x, -2.25, 2.95), (x, 2.25, 2.95), .16, bunt(DUNKEL, .1), seg=7, ende=ENDE))
    for y in (-1.9, 1.9): out.append(stamm((-2.45, y, 2.92), (2.45, y, 2.92), .15, bunt(DUNKEL, .1), seg=7, ende=ENDE, bauch=.06))
    for i in range(8):                                    # Rückwand aus schiefen Brettern
        h = R.uniform(2.35, 2.7); out.append(brett((-2.02 + i * .577, 2.0, h / 2), (.54, .13, h), bunt(HOLZ, .16), (0, R.uniform(-2, 2), 0), .05))
    out += [brett((0, 1.88, .7), (4.4, .1, .22), DUNKEL, (0, 1, 0), .03), brett((0, 1.88, 1.9), (4.4, .1, .22), DUNKEL, (0, -1.5, 0), .03)]
    for s in (-1, 1):
        w = 23.5 * s
        out.append(brett((s * 1.27, 0, 3.36), (2.8, 4.45, .12), DUNKEL, (0, w, 0), .03)); out += schindeln((0, 3.96), (s * 2.6, 2.83), -2.27, 2.27, 4, 6, ROT, .14)
        for y in (-2.26, 2.26): out.append(brett((s * 1.27, y, 3.42), (2.95, .13, .28), bunt(HELL, .06), (0, w, 0), .04))
    out.append(stamm((0, -2.4, 4.0), (0, 2.4, 4.0), .13, dunkler(ROT, .15), seg=7, ende=ENDE))
    # Schild mit Herz, Laterne, Heu, Milchkannen, Gabel
    out += [platte([(-.75, -.28), (.7, -.33), (.78, .28), (-.7, .33)], .1, HELL, (0, -2.33, 3.14), fase=.04), platte(herz(.44), .08, ROT, (0, -2.39, 3.14), fase=.02)]
    for x in (-.48, .48):                                 # Blümchen auf dem Schild
        out += [ico((x + math.cos(a) * .09, -2.4, 3.14 + math.sin(a) * .09), (.055, .03, .055), "ffffff", 1) for a in (0, 1.26, 2.51, 3.77, 5.03)] + [ico((x, -2.42, 3.14), (.05, .04, .05), KAESE, 1)]
    out += laterne((-1.75, -2.05, 2.86), 1.15)
    for p, s in (((-1.55, 1.25, .3), (.75, .6, .55)), ((-.9, 1.5, .22), (.6, .42, .38)), ((-1.7, .6, .15), (.45, .5, .3))): out.append(ico(p, s, bunt(st, .1), 2, wild=.09))
    out += [kanne((1.72, 1.3, .08), .62), kanne((1.15, 1.5, .08), .5, "f0604c")]
    out += [stamm((-.35, 1.78, .1), (-.62, 1.7, 2.1), .045, HELL, seg=5), brett((-.62, 1.7, 2.1), (.36, .06, .06), "9aa2ac", fase=.01)] + [stamm((-.62 + x, 1.7, 2.1), (-.66 + x * 1.2, 1.68, 2.55), .028, "9aa2ac", seg=4) for x in (-.13, 0, .13)]
    def bieg(v):
        if v.z > .4: v.x += .05 * math.sin(v.z * 1.4) + (v.z - .4) * .03
        if v.z > 2.6: v.z -= .16 * (1 - (v.y / 2.3) ** 2) * min(v.z - 2.6, 1)
        return v
    fertig("stall", out, bieg, dist=.8, shade=.38)

def kessel():
    kup = "e08a4c"
    pot = lathe([(0, .42), (.45, .44), (.86, .66), (1.02, .95), (1.0, 1.25), (.93, 1.44), (1.0, 1.54), (1.09, 1.6), (1.08, 1.66), (.97, 1.65)], None, seg=28); paint(pot, lambda p: mix("9a4c30", heller(kup, .1), (p.z - .4) / .9))
    out = [pot, lathe([(.97, 1.65), (.9, 1.5), (.93, 1.25), (.9, 1.0), (0, .98)], "7a4028", seg=28), lathe([(1.03, .92), (1.07, .98), (1.03, 1.04)], heller(kup, .35), seg=28)]
    out[1].data.flip_normals()
    for i in range(14): a = i * math.tau / 14; out.append(ico((math.cos(a) * .99, math.sin(a) * .99, 1.3), .05, "ffdca8", 1))
    for s in (-1, 1): out += [ring((s * 1.14, 0, 1.2), .19, .05, "b86a40", (90, 0, 0), 10), ico((s * .99, 0, 1.36), (.12, .16, .1), "b86a40", 1)]
    for i in range(3):                                    # drei krumme Eisenbeine
        a = i * math.tau / 3 + .5; c, s = math.cos(a), math.sin(a); out.append(tube([(c * .7, s * .7, .72), (c * .95, s * .95, .5), (c * .82, s * .82, .02)], [.07, .08, .1], "5a4a46", 6, 3))
    for i in range(10):                                   # Steinring
        a = i * math.tau / 10 + .2; r = 1.02 + R.uniform(-.04, .06); out.append(ico((math.cos(a) * r, math.sin(a) * r, .1), (R.uniform(.24, .32), R.uniform(.22, .28), R.uniform(.17, .24)), bunt(R.choice(["b8b0a8", "a09ea4", "cfc2ae"]), .1), 1, (0, 0, R.uniform(0, 90)), wild=.1))
    for i in range(5): a = i * math.tau / 5; out.append(stamm((math.cos(a) * .8, math.sin(a) * .8, .1), (math.cos(a) * .1, math.sin(a) * .1, .26), .1, bunt("70483a", .1), seg=6, ende=ENDE))
    out.append(ico((0, 0, .06), (.62, .62, .12), "ff7a1e", 2, glow=True, wild=.12))
    fertig("kessel", out, dist=.6)

def flammen():                                            # flackert im Spiel über die Höhe
    out = []
    for i in range(7):
        a = i * math.tau / 6; r = .5 if i < 6 else 0; h = R.uniform(.4, .62) if i < 6 else .42; x, y = math.cos(a) * r, math.sin(a) * r
        for k, c in ((1, "ff7a18"), (.62, "ffd23e")):
            out.append(lathe([(0, 0), (.13 * k, .07 * h), (.15 * k, .25 * h), (.08 * k, .62 * h * k), (0, h * k)], c, (x * (1.14 if k < 1 else 1), y * (1.14 if k < 1 else 1), 0), (R.uniform(-8, 8), R.uniform(-8, 8), 0), 7, True))
    fertig("flammen", out, shade=0)

def loeffel():
    """Rührkelle: Drehpunkt = Kesselmitte, Höhe 0 = 1.35 über Boden"""
    um = [(.02, -.32), (.36, -.32), (.42, -.22), (.42, .02), (.3, .12), (.08, .12), (-.04, .02), (-.04, -.22)]
    out = [platte(um, .1, HELL, fase=.03), tube([(.2, 0, -.05), (.3, .02, .6), (.52, -.02, 1.2), (.65, 0, 1.68)], [.075, .08, .07, .085], HELL, 8, 4), ball((.66, 0, 1.74), .15, "d8483a", seg=12)]
    out += [ring((x, 0, z), .1, .03, c, (0, 14, 0), 10) for x, z, c in ((.6, 1.46, CREME), (.575, 1.39, "d8483a"), (.55, 1.32, CREME))]
    fertig("loeffel", out, floor=False)

def milch():                                              # Milchspiegel mit Sahnewirbel, Radius .95
    out = [lathe([(.95, -.03), (.93, .02), (.6, .015), (0, .0)], "fff2d0", seg=28)]
    for k in range(3):
        pts = [(math.cos(k * 2.094 + t * .55) * (.14 + t * .115), math.sin(k * 2.094 + t * .55) * (.14 + t * .115), .015) for t in range(7)]
        out.append(biege(tube(pts, [.02, .05, .07, .07, .06, .04, .015], ["ffe4a0", "ffffff", "ffffff"][k], 4, 2), lambda v: Vector((v.x, v.y, .015 + (v.z - .015) * .45))))
    for i in range(9): a, r = R.uniform(0, 6.28), R.uniform(.55, .86); out.append(ico((math.cos(a) * r, math.sin(a) * r, .015), (.05, .05, .03), "ffffff", 1))
    fertig("milch", out, shade=0)

def fass(p, r, h, col):
    x, y, z = p; out = []; n = 9
    for i in range(n):
        a = i * math.tau / n; q = 2 * math.pi * r / n * 1.03
        out.append(brett((x + math.cos(a) * r, y + math.sin(a) * r, z + h / 2), (.06, q, h * R.uniform(.96, 1.05)), bunt(col, .1), (0, 9, math.degrees(a)), .02))
    out += [lathe([(r + .02, z + h * k), (r + .055, z + h * (k + .06)), (r + .03, z + h * (k + .12))], "8e98a4", (x, y, 0), seg=14) for k in (.2, .68)]
    return out + [cyl((x, y, z + h * .86), r * .98, r * .98, .05, "f4f0dc", seg=n, bevel=0)]

def tisch(x0, x1, y):
    out = [brett(((x0 + x1) / 2, y + (i - 1) * .36, .4), (x1 - x0 + R.uniform(-.1, .1), .34, .1), bunt(HELL, .1), (0, R.uniform(-.6, .6), 0), .035) for i in range(3)]
    for x in (x0 + .22, x1 - .22):
        out.append(brett((x, y, .32), (.14, 1.1, .1), DUNKEL, fase=.03)); out += [stamm((x, y + s * .4, .33), (x + (.05 if x > (x0 + x1) / 2 else -.05), y + s * .5, 0), .07, DUNKEL, seg=6) for s in (-1, 1)]
    return out

def presse():
    st = "d6dee6"; out = []
    for x in (-.95, .95):                                 # Rahmen
        out += [brett((x, 0, .13), (.42, 1.8, .26), bunt(DUNKEL, .08), fase=.08), brett((x, 0, 1.25), (.32, .36, 2.3), bunt(HOLZ, .05), (0, R.uniform(-1.5, 1.5), 0), .07)]
        out += [stamm((x, y * .75, .25), (x, y * .12, .95), .08, bunt(HOLZ), seg=6) for y in (-1, 1)] + [ico((x, -.2, z), (.06, .04, .06), "f0d480", 1) for z in (1.0, 2.0)]
    out += [brett((0, 0, .38), (2.25, 1.5, .28), bunt(HOLZ, .05), fase=.08), brett((0, 0, 2.32), (2.55, .5, .42), bunt(HOLZ, .05), (0, 1.5, 0), .1)] + [platte(herz(.3), .08, "d8483a", (x, -.27, 2.34), fase=.02) for x in (-.72, .72)]
    out += [lathe([(0, .52), (.76, .52), (.8, .58), (.8, .72), (.74, .72), (.72, .64), (0, .63)], st, seg=24), brett((0, -.88, .55), (.34, .42, .08), st, (14, 0, 0), .03)] + [brett((x, -.88, .6), (.05, .42, .12), st, (14, 0, 0), .01) for x in (-.16, .16)]
    out += [lathe([(.17, 2.08), (.3, 2.1), (.3, 2.2)], "7c8696", seg=12), lathe([(.3, 2.5), (.28, 2.62), (.16, 2.64)], "7c8696", seg=12)]
    out += fass((0, -1.24, 0), .3, .34, HOLZ) + tisch(-2.98, -1.18, -.1)
    out += [brett((-2.7, -.66, .33), (.42, .05, .3), CREME, fase=.02), brett((-2.7, -.5, .47), (.42, .36, .03), CREME, fase=.01)]       # Käsetuch
    fertig("presse", out, dist=.5, shade=.35)

def kaesetisch():                                         # hier warten die fertigen Laibe, Tischfläche 0.45
    fertig("kaesetisch", tisch(1.0, 3.92, -.5) + [platte([(-.3, -.12), (.3, -.14), (.32, .13), (-.3, .14)], .05, CREME, (2.45, -1.06, .36), (0, 2, 0), .02), platte([(-.1, -.06), (.1, -.06), (.1, .07)], .04, KAESE, (2.35, -1.09, .36), fase=.01), brett((2.55, -1.09, .36), (.16, .03, .03), DUNKEL, fase=0)], dist=.5)

def pressplatte():                                        # mit Gewindespindel
    out = [lathe([(0, -.1), (.58, -.1), (.63, -.05), (.63, .07), (.58, .11), (0, .11)], HELL, seg=22), ring((0, 0, 0), .63, .035, "7c8696", seg=22), lathe([(.24, .1), (.24, .2), (.13, .26)], "7c8696", seg=12)]
    out.append(lathe([(0, .2)] + [(.12 if i % 2 else .085, .22 + i * .075) for i in range(18)] + [(0, 1.56)], "c4ced8", seg=10)); fertig("pressplatte", out, floor=False)

def hebel():
    out = [stamm((0, -.28, 0), (0, .28, 0), .21, "7c8696", seg=12), stamm((0, -.34, 0), (0, .34, 0), .09, "f0d480", seg=8), tube([(0, 0, 0), (.6, 0, .05), (1.3, 0, -.03), (1.95, 0, .02)], [.12, .085, .08, .09], HELL, 8, 3), ball((2.02, 0, .02), .19, "d8483a", seg=14)]
    out += [ring((x, 0, 0), .09, .03, CREME, (0, 90, 0), 10) for x in (1.6, 1.72)]
    fertig("hebel", out, floor=False)

def eimer():
    out = []; n = 11                                      # Holzeimer, oben .3, unten .22, Höhe .42
    for i in range(n):
        h = .42 + R.uniform(-.015, .02); o = brett((0, 0, 0), (.045, .165, h), bunt("d8a468", .12), fase=.015); biege(o, lambda v: Vector((v.x + .255 + v.z * .1, v.y * (.93 + v.z * .5), v.z + h / 2)))
        o.rotation_euler = (0, 0, i * math.tau / n); out.append(o)
    out += [lathe([(.262, .06), (.285, .09), (.275, .13)], "8e98a4", seg=16), lathe([(.292, .29), (.317, .32), (.305, .36)], "8e98a4", seg=16), cyl((0, 0, .035), .23, .23, .05, "a8744a", seg=12, bevel=0)]
    out += [tube([(-.32, 0, .37), (-.34, 0, .55), (-.2, 0, .74), (.2, 0, .74), (.34, 0, .55), (.32, 0, .37)], .018, "6a625e", 4, 3), stamm((-.1, 0, .69), (.1, 0, .69), .035, HELL, seg=7)] + [ico((s * .32, 0, .37), .045, "6a625e", 1) for s in (-1, 1)]
    fertig("eimer", out, dist=.3)

def schemel():
    out = [lathe([(0, .33), (.27, .33), (.31, .36), (.31, .4), (.27, .43), (0, .42)], HELL, seg=16), platte(herz(.26), .02, "d8483a", (0, 0, .425), (-90, 0, 0), .005)]
    for i in range(3): a = i * math.tau / 3 + .5; out.append(stamm((math.cos(a) * .16, math.sin(a) * .16, .36), (math.cos(a) * .27, math.sin(a) * .27, 0), .05, DUNKEL, .06, 7))
    fertig("schemel", out, dist=.3)

def strahl():                                             # Milchbogen von (0,0,0) nach (1,0,0), wird im Spiel gestreckt
    pts = [(i / 6, 0, .5 * (i / 6) * (1 - i / 6)) for i in range(7)]
    fertig("strahl", [tube(pts, [.012, .028, .034, .036, .04, .045, .05], "ffffff", 6, 2)] + [ico((x, y, z), r, "ffffff", 1) for x, y, z, r in ((.45, .05, .2, .025), (.7, -.05, .16, .03), (.85, .06, .1, .022))], shade=0)

def guss():                                               # Schwall aus dem Eimer, Mitte = 0, Höhe .95
    fertig("guss", [lathe([(0, .5), (.09, .46), (.12, .3), (.085, 0), (.1, -.3), (.17, -.44), (.3, -.48), (0, -.5)], "ffffff", seg=10)] + [ico((math.cos(a) * .3, math.sin(a) * .3, -.36 + .1 * (i % 2)), .05, "ffffff", 1) for i, a in enumerate((0, 1.2, 2.5, 3.8, 5.0))], shade=0)

def rampe():
    """Startrampe: flache Bohlen im Gras (Laib rollt darüber), Pfosten mit Wimpeln."""
    out = [brett((R.uniform(-.06, .06), 1.6 - i * .52, .0), (3.0 + R.uniform(-.2, .2), .49, .1), bunt(HELL, .13), (0, 0, R.uniform(-1.5, 1.5)), .03) for i in range(7)]
    for k in range(2): out += [brett((s * .42, .75 - k * 1.1, .055), (1.1, .26, .02), "fff8ea", (0, 0, -36 * s), 0) for s in (-1, 1)]        # Pfeile Richtung Tal (+Y)
    for s in (-1, 1):
        h = 2.5 if s > 0 else .85                         # links nur ein Stummel, dahinter steht das Bauschild
        out += [stamm((s * 1.62, -1.9, .1), (s * 1.62, 1.9, .1), .13, bunt(DUNKEL), seg=7, ende=ENDE), tube([(s * 1.95, 1.7, -.2), (s * 1.9, 1.75, h * .5), (s * 2.02, 1.7, h)], [.11, .09, .08], HELL, 7, 2), ico((s * 2.02, 1.7, h + .06), .15, KAESE, 2)]
        if s > 0: out += [platte([(0, .17), (0, -.17), (s * .62, 0)], .05, [ROT, CREME, KAESE][j], (s * 2.02, 1.7, 2.28 - j * .38), (0, 6 * s * j, 0), .015) for j in range(3)]
    fertig("rampe", out, dist=.4)

def palette():
    """Rost unter dem Käselager, Mitte = 0. 4.35 breit, 2.3 tief"""
    out = [brett((0, -1.0 + i * .4, .0), (4.35 + R.uniform(-.12, .12), .36, .1), bunt(HOLZ, .14), (0, 0, R.uniform(-.8, .8)), .03) for i in range(6)]
    out += [stamm((x, y, -.3), (x, y, .72), .09, DUNKEL, seg=7, ende=ENDE) for x in (-2.18, 2.18) for y in (-1.15, 1.15)]
    fertig("palette", out, dist=.4)

def trittstein():
    fertig("trittstein", [platte([(math.cos(a) * R.uniform(.42, .5), math.sin(a) * R.uniform(.3, .36)) for a in (i * math.tau / 9 for i in range(9))], .16, "c8beac", (0, 0, .0), (-90, 0, 0), .05)], shade=0)

def leine():
    """Wäscheleine: Lederhose, Riesensocken, ein Hemd (waesche.glb, Drehpunkt = Leine). 5.4 m breit"""
    out = []
    for s in (-1, 1): out += [stamm((s * 2.7, 0, -.3), (s * 2.55, 0, 2.6), .09, DUNKEL, .07, 7, ENDE), stamm((s * 2.58, -.45, 2.42), (s * 2.58, .45, 2.42), .05, DUNKEL, seg=6)]
    zug = lambda x: 2.42 - .22 * (1 - (x / 2.6) ** 2)
    out.append(tube([(x, 0, zug(x)) for x in (-2.58, -1.3, 0, 1.3, 2.58)], .02, CREME, 4, 3))
    fertig("leine", out, shade=.3, dist=.4); reset(); out = []
    lh = [(-.36, 0), (.36, 0), (.4, -.75), (.08, -.78), (0, -.42), (-.08, -.78), (-.4, -.75)]
    out += [platte(lh, .1, "8a5a38", (-1.7, 0, zug(-1.7) - .28), fase=.03), platte([(-.12, -.05), (.12, -.05), (.12, -.3), (-.12, -.3)], .13, "a8744a", (-1.7, 0, zug(-1.7) - .28), fase=.02)] + [brett((-1.7 + s * .2, 0, zug(-1.7) - .13), (.08, .06, .34), "8a5a38", (0, 6 * s, 0), .02) for s in (-1, 1)] + [platte(herz(.17), .15, KAESE, (-1.7, 0, zug(-1.7) - .46), fase=.01)]
    hemd = [(-.32, 0), (-.12, .04), (.12, .04), (.32, 0), (.66, -.28), (.5, -.48), (.32, -.32), (.34, -.95), (-.34, -.95), (-.32, -.32), (-.5, -.48), (-.66, -.28)]
    out += [platte(hemd, .08, "f4f0e8", (-.45, 0, zug(-.45) - .03), fase=.025)] + [brett((-.45, 0, zug(0) - .2 - i * .17), (.62, .1, .06), "e8606a", fase=.01) for i in (1, 2, 3)]
    for x, c in ((.55, "e8483e"), (1.15, "e8483e"), (1.85, "5a8ae0")):               # Riesensocken, einer ist einsam
        z = zug(x) - .02; out += [platte([(-.15, 0), (.15, 0), (.15, -.62), (.42, -.72), (.46, -.9), (.36, -.98), (-.08, -.98), (-.17, -.85)], .13, c, (x, 0, z), fase=.04), brett((x, 0, z - .1), (.33, .16, .12), CREME, fase=.03), brett((x, 0, z - .34), (.32, .15, .07), KAESE, fase=.02), ico((x + .4, 0, z - .85), (.09, .085, .1), CREME, 1)]
    out += [brett((x, -.02, zug(x) + .02), (.05, .13, .16), HELL, fase=.01) for x in (-1.98, -1.42, -.72, -.18, .45, 1.05, 1.75)]
    for o in out: o.location.z -= 2.4
    fertig("waesche", out, shade=.3, dist=.4, floor=False)    # schaukelt im Spiel um die Leine

def garten():
    """Bauerngarten neben der Hütte: Sonnenblumen, Kohl, Vogelscheuche-Käse. Weht mit"""
    out = [brett((0, 0, .02), (3.6, 1.7, .2), "8a5c40", fase=.08)] + [stamm((-1.8, s * .88, .1), (1.8, s * .88, .1), .1, bunt(HOLZ), seg=6, ende=ENDE) for s in (-1, 1)] + [stamm((s * 1.82, -.9, .1), (s * 1.82, .9, .1), .1, bunt(HOLZ), seg=6, ende=ENDE) for s in (-1, 1)]
    for x, h in ((-1.45, 2.2), (-.85, 1.8), (1.4, 2.35)):       # Sonnenblumen mit Käsegesicht
        out.append(tube([(x, .4, 0), (x + .05, .4, h * .6), (x, .3, h)], [.05, .045, .04], "5a9a40", 5, 2)); out += [ico((x + s * .2, .36, h * (.4 + .12 * s)), (.22, .06, .1), "6cb04a", 1, (0, -30 * s, 0)) for s in (-1, 1)]
        out += [ico((x + math.cos(a) * .27, .2, h + math.sin(a) * .27), (.13, .04, .08), "ffcf2e", 1, (0, -math.degrees(a), 0)) for a in (i * math.tau / 9 for i in range(9))] + [platte(kreis(.2, 10), .1, "9a6230", (x, .2, h), fase=.03)]
    for i in range(5): x = -1.35 + i * .66; out += [ico((x, -.42, .22), (.27, .25, .2), "6cb04a" if i % 2 else "8a5aa8", 1, wild=.1), ico((x, -.42, .32), (.17, .16, .14), "a4d878" if i % 2 else "b88ad0", 1)]
    out += [stamm((.35, .3, 0), (.35, .3, 1.35), .06, DUNKEL, seg=6), stamm((-.2, .3, 1.0), (.9, .3, 1.05), .05, DUNKEL, seg=6), platte([(-.3, 0), (.3, 0), (.44, -.62), (-.44, -.62)], .3, "5a8ae0", (.35, .3, 1.12), fase=.05), platte(kreis(.3, 14), .26, KAESE, (.35, .24, 1.45), fase=.06), cyl((.35, .28, 1.72), .42, .4, .06, "6a4a38", seg=10, bevel=.02), cyl((.35, .28, 1.86), .25, .2, .26, "6a4a38", (0, 6, 0), 10, .04)]
    out += [ico((.35 + s * .1, .09, 1.5), .045, "3a2a28", 1) for s in (-1, 1)] + [brett((.35, .09, 1.36), (.2, .03, .04), "3a2a28", (0, 8, 0), 0)]
    fertig("garten", out, dist=.5, shade=.4)

def bienen():                                             # Bienenkorb-Haus: drei bunte Kästen unterm Dach
    out = [brett((0, .1, .45), (2.5, .8, .12), HOLZ, fase=.04)] + [stamm((x, y, -.2), (x, y, .45), .07, DUNKEL, seg=6) for x in (-1.1, 1.1) for y in (-.2, .4)]
    for i, c in enumerate(("f0b83a", "5a9aa2", "e0604c")): x = -.8 + i * .8; out += [brett((x, .1, .9), (.7, .7, .78), c, fase=.06), brett((x, -.27, .66), (.36, .1, .07), "4a3430", fase=.01), brett((x, -.32, .58), (.5, .16, .04), HELL, fase=.01), platte(kreis(.13, 6), .06, CREME, (x, -.26, 1.02), fase=.01), brett((x, .06, 1.36), (.84, .9, .12), bunt(ROT), (-6, 0, R.uniform(-3, 3)), .03)]
    fertig("bienen", out, dist=.4); reset(); out = []
    for a, r, z in ((0, 1.1, .1), (2.2, .8, .45), (4.3, 1.35, -.15)):        # drei dicke Bienen, kreisen im Spiel
        b = [ico((0, 0, 0), (.13, .1, .1), KAESE, 2), ico((.1, 0, .02), (.075, .075, .075), "4a3430", 1)] + [cyl((x, 0, 0), .1, .1, .035, "4a3430", (0, 90, 0), 8, 0) for x in (-.05, .03)] + [ico((-.01, s * .09, .11), (.05, .09, .015), "eaf6ff", 1, (s * -25, 0, 0)) for s in (-1, 1)] + [ico((.15, s * .04, .05), .022, "ffffff", 1) for s in (-1, 1)]
        out.append(stelle(b, (math.cos(a) * r, math.sin(a) * r, z), math.degrees(a) - 90))
    fertig("biene", out, shade=0)

def brunnen():
    st = "c4bcb0"; out = [lathe([(0, .1), (1.42, .1), (1.45, .62), (0, .62)], "8ad0ee", seg=20)]
    for z in (.18, .5): out += [brett((math.cos(a) * 1.58, math.sin(a) * 1.58, z), (.32, .62, .31), bunt(st, .12), (0, 0, math.degrees(a)), .07, .02) for a in ((i + (z > .3) * .5) * math.tau / 16 for i in range(16))]
    out += [brett((math.cos(a) * 1.58, math.sin(a) * 1.58, .74), (.44, .8, .13), bunt("d8d0c0", .08), (0, 0, math.degrees(a)), .04) for a in (i * math.tau / 12 for i in range(12))]
    out[0].data.transform(Matrix.Translation((0, 0, .06)))
    out += [stamm((1.62, 0, 0), (1.5, 0, 2.1), .19, DUNKEL, .15, 8, ENDE), stamm((1.55, 0, 1.55), (.85, 0, 1.42), .08, "8e98a4", seg=8), tube([(.85, 0, 1.42), (.68, 0, 1.36), (.6, 0, 1.0), (.58, 0, .66)], [.06, .06, .06, .1], "bfeaff", 6, 2), ring((.58, 0, .69), .2, .03, "ffffff", seg=10), ring((.58, 0, .69), .38, .02, "e8f8ff", seg=12)]
    out += [brett((1.5, 0, 2.16), (.6, .6, .1), ROT, (0, -6, 0), .04), ico((1.5, 0, 2.3), .1, KAESE, 1), geranien((-1.6, 0, .92), .7, -90, n=3, tief=.26)]
    fertig("brunnen", out, dist=.5)

def ente():
    g = "ffd84a"; out = [blob([ball((0, .05, .14), (.25, .33, .19), None), ball((0, .32, .26), (.1, .13, .09), None), ball((0, -.14, .44), (.19, .19, .18), None)], g, .04, 4, 420), ico((0, -.35, .4), (.1, .1, .035), "ff8a2e", 1), ico((0, -.33, .365), (.08, .08, .03), "f0701e", 1)]
    for s in (-1, 1): out += [ico((s * .09, -.28, .5), .05, "ffffff", 1), ico((s * .09, -.32, .5), .028, "2c1c20", 1), ico((s * .22, .1, .2), (.05, .17, .09), "ffc62e", 1, (12, 0, 0))]
    out += [platte([(-.12, .05), (0, 0), (.12, .05), (.12, -.05), (0, 0), (-.12, -.05)], .04, "d8483a", (0, -.27, .3), fase=.004)]
    fertig("ente", out, dist=.25, shade=.3)

def klo():
    out = [brett((0, .05, 1.4), (1.7, 1.6, 2.7), "6a4a38", fase=0)]        # Öffnung nach -Y; im Spiel gedreht
    for s in (-1, 1): out += [brett((s * .97, -.62 + i * .4, 1.42), (.12, .38, 2.85), bunt(HOLZ, .15), (R.uniform(-1.5, 1.5), 0, 0), .04) for i in range(5)]
    out += [brett((-.8 + i * .4, 1.0, 1.42), (.38, .12, 2.85), bunt(HOLZ, .15), (0, R.uniform(-1.5, 1.5), 0), .04) for i in range(5)] + [brett((s * .84, -.93, 1.42), (.3, .16, 2.85), bunt(HOLZ, .1), fase=.05) for s in (-1, 1)] + [brett((0, -.93, 2.72), (1.7, .16, .34), bunt(HOLZ, .1), (0, 2, 0), .05)]
    o = join(*schindeln((-1.2, 3.42), (1.22, 2.92), -1.3, 1.25, 3, 4, ROT, .13)); out += [o, brett((0, 0, 3.12), (2.5, 2.4, .1), DUNKEL, (0, 11.7, 0), .03)]
    out += [stamm((-.6, .7, 3.2), (-.6, .7, 3.95), .09, "9aa2ac", seg=7), cyl((-.6, .7, 4.02), .2, .05, .14, "9aa2ac", seg=8, bevel=0), brett((0, -1.15, .06), (1.5, .6, .16), "c8beac", fase=.05), platte([(-.5, -.12), (.5, -.14), (.52, .12), (-.5, .14)], .06, HELL, (0, -1.05, 2.72), (0, 2, 0), .02), brett((-.15, -1.1, 2.72), (.34, .03, .05), DUNKEL, (0, 2, 0), 0), brett((.2, -1.1, 2.73), (.2, .03, .05), DUNKEL, (0, 2, 0), 0)]
    fertig("klo", out, lambda v: Vector((v.x + .05 * v.z + .05 * math.sin(v.z * 1.5), v.y, v.z)), dist=.6)

def klotuer():                                            # Drehpunkt Mitte, Blatt in der Ebene X = 0 wie vorher
    out = [brett((0, -.45 + i * .3, 1.4), (.1, .29, 2.5 + R.uniform(-.05, .05)), bunt(HELL, .12), fase=.03) for i in range(4)] + [brett((-.07, 0, z), (.07, 1.15, .16), DUNKEL, fase=.03) for z in (.6, 1.6)]
    h = platte(herz(.42), .08, "4a3430", fase=.01); h.rotation_euler = grad(0, 0, -90); h.location = (-.06, 0, 2.05); out += [h, ico((-.12, -.42, 1.2), .07, KAESE, 1)]
    fertig("klotuer", out, dist=.3)

def schild():                                             # Tafel 2.7 x 1.4, Mitte 2.2 m, Schrift kommt im Spiel auf beide Seiten nach +Y
    out = [tube([(0, .05, -.25), (.05, .05, .9), (-.02, .05, 1.8)], [.15, .11, .11], DUNKEL, 7, 2), ico((0, .05, 0), (.28, .28, .16), STEIN, 1, wild=.1)]
    out += [brett((R.uniform(-.05, .05), 0, 1.74 + i * .46), (2.75 + R.uniform(-.1, .1), .12, .45), bunt(HELL, .05), (0, 0, 0), .04) for i in range(3)] + [ico((x, y, z), (.05, .03, .05), "8a7468", 1) for x in (-1.22, 1.22) for z in (1.74, 2.66) for y in (-.07, .07)]
    out += [ico((1.2, 0, 2.95), (.16, .13, .11), "5aa84a", 1), ico((1.05, -.03, 3.0), (.07, .07, .07), "ff7a8a", 1), ico((1.22, .02, 3.05), (.08, .08, .08), "ff7a8a", 1)]
    out += [ico((-.9, 0, 3.0), (.17, .12, .12), "f0604c", 1), ico((-.76, 0, 3.13), .09, "f0604c", 1), brett((-.66, 0, 3.13), (.08, .04, .04), KAESE, fase=0), brett((-1.09, 0, 3.02), (.16, .07, .03), "a83a34", (0, 25, 0), 0)]        # Spatz
    fertig("schild", out, shade=.3, dist=.4)

def bauschild():
    """Lockt mit der nächsten Maschine: Bauplan im Holzrahmen. Tafel 3.1 x 1.7, Mitte 1.85 m, Schrift und Balken kommen im Spiel davor"""
    b = "3f74c4"; out = [brett((0, .02, 1.85), (3.0, .1, 1.62), b, fase=.03)]
    out += [brett((-1.2 + i * .4, -.034, 1.85), (.018, .012, 1.5), "6c9ae0", fase=0) for i in range(7)] + [brett((0, -.034, 1.4 + i * .3), (2.8, .012, .018), "6c9ae0", fase=0) for i in range(5)]
    for s in (-1, 1): out += [tube([(s * 1.2, .16, -.3), (s * 1.15, .14, .9), (s * 1.22, .14, 2.9)], [.15, .11, .1], DUNKEL, 7, 2), brett((s * 1.52, -.02, 1.85), (.17, .24, 1.9), bunt(HELL, .06), (0, s * 1.2, 0), .05), ico((s * 1.2, .1, 0), (.27, .26, .15), STEIN, 1, wild=.1), ico((s * 1.52, -.16, 2.68), (.05, .03, .05), "8a7468", 1), ico((s * 1.52, -.16, 1.03), (.05, .03, .05), "8a7468", 1)]
    out += [brett((0, -.02, z), (3.3, .24, .17), bunt(HELL, .06), (0, w, 0), .05) for z, w in ((2.7, .8), (1.0, -.8))] + [brett((0, -.045, 1.32), (2.74, .02, .32), "22386a", fase=0)]
    # Obendrauf: Bauhelm und gekreuzte Werkzeuge
    out += [stamm((-.75, .02, 2.72), (.3, .02, 3.28), .045, HOLZ, seg=6), brett((.33, .02, 3.3), (.2, .16, .42), "9aa6b4", (0, 28, 0), .04), stamm((.75, .06, 2.72), (-.25, .06, 3.22), .045, HOLZ, seg=6), brett((-.36, .06, 3.28), (.3, .05, .26), "9aa6b4", (0, -28, 0), .02)]
    out += [lathe([(0, .3), (.17, .27), (.27, .13), (.29, 0), (.4, -.01), (.4, -.05), (0, -.05)], KAESE, (1.05, 0, 2.86), (0, 5, 0), 12), brett((1.05, -.02, 3.1), (.07, .5, .1), "ffdc6a", (0, 5, 0), .03)]
    # Absperrhütchen und Schaufel
    out += [brett((-1.75, -.42, .03), (.44, .44, .07), "e86a2a", fase=.03), lathe([(.17, 0), (.05, .55), (0, .56)], "f0742e", (-1.75, -.42, .06), seg=10), lathe([(.135, .2), (.105, .33)], CREME, (-1.75, -.43, .06), seg=10)]
    out += laterne((-1.68, -.16, 2.5), .85)
    fertig("bauschild", out, dist=.4, shade=.35)

def paket():                                              # Postpaket, Ursprung = Boden des Pakets. 0.7 x 0.45 x 0.5
    out = [brett((0, 0, .225), (.7, .5, .45), "dcab70", fase=.05), brett((0, 0, .228), (.13, .52, .47), ROT, fase=.02), brett((0, 0, .228), (.72, .12, .47), ROT, fase=.02)]
    for s in (-1, 1): out += [ring((s * .1, 0, .52), .085, .032, ROT, (90, 0, 0), 9), brett((s * .13, -.04, .47), (.16, .07, .025), ROT, (0, s * 12, s * 25), .01)]
    out += [ico((0, 0, .49), .05, "e8606a", 1), brett((.2, -.26, .32), (.14, .02, .12), CREME, fase=0), platte(herz(.08), .02, ROT, (.2, -.275, .325), fase=0), brett((-.2, -.26, .14), (.18, .02, .1), CREME, (0, 6, 0), 0)]
    out += [platte(kreis(.05, 8), .02, "6a4a3a", (x, -.262, z), fase=0) for x, z in ((-.25, .36), (.29, .1))]     # Luftlöcher. Warum Luftlöcher?
    fertig("paket", out, floor=False, shade=.25)

def stumpf():                                             # Konferenztisch der Mäuse-Mafia, mit Blatt und Käsewürfeln
    out = [lathe([(.95, -.05), (.74, .12), (.68, .55)], DUNKEL, seg=12), lathe([(.68, .55), (.66, .6), (.5, .61), (.3, .6), (0, .6)], "eac48c", seg=12), ring((0, 0, .6), .45, .02, "c89562", seg=14), ring((0, 0, .6), .24, .02, "c89562", seg=12)]
    out += [brett((x, y, .63), (.2, .28, .02), "fffaf0", (0, 0, a), 0) for x, y, a in ((-.3, -.2, 20), (-.12, -.25, -8))] + [brett((.25, .1 + .17 * i, .68), (.15, .15, .15), KAESE, (0, 0, 20 * i), .02) for i in range(2)] + [platte([(-.1, 0), (.1, 0), (.1, .08)], .14, KAESE, (.1, -.35, .61), fase=.01)]
    fertig("stumpf", out, dist=.4)

def ufo():
    st = "b4bed0"; out = [lathe([(0, -.55), (1.4, -.62), (3.0, -.3), (4.0, 0), (3.7, .22), (2.4, .5), (1.75, .72)], st, seg=28), lathe([(1.7, .7), (1.8, .85), (1.62, .95)], KAESE, seg=24), lathe([(1.65, .8), (1.55, 1.5), (1.05, 2.1), (.4, 2.38), (0, 2.42)], "8df0ff", seg=20, glow=True), lathe([(0, -.78), (.9, -.74), (1.2, -.6)], "e8fff0", seg=20, glow=True)]
    for i in range(10): a = i * math.tau / 10; out += [ico((math.cos(a) * 3.35, math.sin(a) * 3.35, -.24), (.27, .27, .2), "ffe94a" if i % 2 else "ff5ad0", 1, glow=True)]
    out += [stamm((0, 0, 2.4), (.15, 0, 3.0), .05, st, seg=5), ico((.15, 0, 3.05), .16, "ff5a5a", 1, glow=True), platte(herz(.9), .1, KAESE, (0, -3.0, .4), (-62, 0, 0), .02)]
    fertig("ufo", out, floor=False, shade=.35)

def schrank():
    """Kleiderschrank, bauchig und bemalt; ein Socken guckt raus"""
    b = "5a9aa2"; out = [brett((0, .02, 1.42), (2.35, .82, 2.45), HOLZ, fase=.12), brett((0, -.02, 2.72), (2.66, 1.05, .2), DUNKEL, fase=.08), brett((0, -.02, .2), (2.55, 1.0, .22), DUNKEL, fase=.08)]
    out += [platte([(-1.2, 0), (1.2, 0), (.9, .22), (.4, .28), (0, .42), (-.4, .28), (-.9, .22)], .5, HOLZ, (0, 0, 2.8), fase=.06), platte(herz(.36), .1, "d8483a", (0, -.27, 2.98), fase=.02)]
    for s in (-1, 1):
        out += [brett((s * .56, -.42, 1.45), (1.04, .12, 2.2), b, fase=.05), brett((s * .56, -.49, 1.95), (.74, .06, .85), heller(b, .35), fase=.04), brett((s * .56, -.49, .9), (.74, .06, .75), heller(b, .35), fase=.04), ball((s * .13, -.55, 1.42), .075, KAESE, seg=10)]
        for z, k in ((1.95, 1), (.9, .8)):                # Bauernmalerei
            out.append(ico((s * .56, -.53, z), (.09 * k, .04, .09 * k), KAESE, 1))
            for i in range(6): a = i * math.tau / 6; out.append(ico((s * .56 + math.cos(a) * .15 * k, -.525, z + math.sin(a) * .15 * k), (.085 * k, .03, .085 * k), "f05a6a" if z > 1.5 else "ffffff", 1))
            out += [ico((s * .56 + t * .24 * k, -.52, z - .24 * k), (.12 * k, .025, .05 * k), "8cc04a", 1, (0, 40 * t, 0)) for t in (-1, 1)]
        out += [ico((s * 1.0, y, .06), (.15, .15, .12), DUNKEL, 1) for y in (-.35, .35)]
    out += [brett((.02, -.5, .5), (.15, .1, .42), "f05a6a", (0, 6, 0), .04), brett((.07, -.56, .3), (.28, .13, .13), "f05a6a", (0, 6, 0), .05), brett((.02, -.52, .6), (.16, .1, .07), CREME, (0, 6, 0), .02)]
    out += [cyl((-.75, .05, 2.92), .32, .34, .24, "e06a5a", seg=14, bevel=.04), cyl((-.75, .05, 3.06), .36, .36, .08, CREME, seg=14, bevel=.02)]
    fertig("schrank", out, lambda v: Vector((v.x * (1 + .06 * math.sin(v.z * 1.15)) + .025 * v.z, v.y, v.z)), dist=.4)

def kaesomat():
    r, d, g = "e04048", "8a3040", "ffc52e"; stern = lambda q: [(math.cos(math.pi / 2 + k * math.pi / 5) * (q if k % 2 == 0 else q * .45), math.sin(math.pi / 2 + k * math.pi / 5) * (q if k % 2 == 0 else q * .45)) for k in range(10)]
    out = [brett((0, .02, .14), (2.5, 1.5, .28), d, fase=.08), brett((0, 0, 1.6), (2.2, 1.2, 2.75), r, fase=.22), brett((0, -.02, 2.98), (2.34, 1.3, .2), g, fase=.08), brett((0, -.58, 1.98), (2.0, .14, 1.12), g, fase=.07), brett((0, -.63, 1.98), (1.76, .1, .88), "3c3454", fase=.03)]
    for i, c in enumerate(("4aa2ff", "ffb01e", "b86aff")):               # Walzen: Herz, Käse, Stern
        x = (i - 1) * .56; out += [brett((x, -.67, 1.98), (.5, .06, .74), CREME, fase=.03), platte(kreis(.2, 14), .05, c, (x, -.71, 1.98), fase=.02, glow=True), platte([herz(.2), [(-.12, -.07), (.13, -.07), (.13, .02), (-.12, .1)], stern(.13)][i], .04, "fffbe8", (x, -.735, 1.98), fase=.006)]
    out += [brett((0, -.6, 1.24), (1.5, .3, .16), g, (14, 0, 0), .05), brett((-.4, -.74, 1.28), (.2, .1, .08), "4ad86a", (14, 0, 0), .03, glow=True), brett((0, -.74, 1.28), (.2, .1, .08), "ff5a5a", (14, 0, 0), .03, glow=True), brett((.42, -.735, 1.3), (.26, .03, .05), "3c3454", (14, 0, 0), 0)]
    out += [brett((0, -.62, .72), (1.4, .14, .56), g, fase=.06), brett((0, -.66, .72), (1.2, .1, .38), "4a2434", fase=.03), brett((0, -.74, .54), (1.3, .34, .08), g, fase=.03), cyl((.25, -.74, .64), .17, .17, .12, g, seg=12, bevel=.03), cyl((-.2, -.72, .62), .13, .13, .09, "ffe48a", seg=12, bevel=.03)]
    out += [ico((s * .99, -.6, .5 + i * .42), .085, "ffe67a" if (i + (s > 0)) % 2 else "ff8a5a", 1, glow=True) for s in (-1, 1) for i in range(6)]
    out += [lathe([(0, 0), (.16, 0), (.16, .16), (0, .16)], "9aa6b4", (1.12, 0, 1.4), (0, 90, 0), 12), tube([(1.24, 0, 1.4), (1.36, 0, 1.7), (1.34, 0, 2.35)], .055, "dfe6ee", 6, 3), ball((1.34, 0, 2.45), .2, "ff4a3a", seg=12)]
    kz = 3.72                                             # grosser Käselaib obendrauf, grinst
    out += [brett((0, .05, 3.12), (.8, .5, .16), d, fase=.05), platte(kreis(.72, 20), .42, g, (0, 0, kz), fase=.1), ring((0, 0, kz), .73, .06, "e08a1e", (90, 0, 0), 20)]
    out += [platte(kreis(q, 9), .05, "e59a1c", (x, -.225, kz + z), fase=.01) for x, z, q in ((-.45, .3, .11), (.1, .52, .1), (.5, .05, .1), (-.5, -.2, .09), (.42, -.4, .08))]
    for s in (-1, 1): out += [ball((s * .2, -.2, kz + .12), (.13, .08, .16), "ffffff", seg=12), ball((s * .18, -.265, kz + .1), (.065, .04, .085), "2c1c20", seg=8), ball((s * .16, -.3, kz + .14), .022, "ffffff", seg=6)]
    out += [platte([(-.32, -.12), (-.18, -.2), (0, -.24), (.18, -.2), (.32, -.12), (.2, -.36), (0, -.43), (-.2, -.36)], .06, "8a3040", (0, -.21, kz), fase=.015), brett((0, -.245, kz - .265), (.2, .03, .07), "ffffff", fase=.01)]
    fertig("kaesomat", out, lambda v: Vector((v.x + .03 * math.sin(v.z * 1.3), v.y, v.z)), dist=.4)

def tafel():
    """Bergkarte: die vier Berge als Relief, Dächlein drüber"""
    out = []
    for s in (-1, 1): out += [tube([(s * 1.36, .02, -.25), (s * 1.3, .02, 1.0), (s * 1.38, .02, 2.75)], [.15, .12, .12], bunt(DUNKEL), 7, 2), ico((s * 1.36, 0, 0), (.27, .27, .15), STEIN, 1, wild=.1)]
    out += [brett((0, .02, 1.23 + i * .42), (3.05 + R.uniform(-.1, .1), .13, .4), bunt(HELL, .1), (0, R.uniform(-.8, .8), 0), .04) for i in range(4)]
    out.append(platte([(-1.32, -.66), (1.3, -.7), (1.34, .68), (-1.3, .7)], .05, "bfe3f5", (0, -.08, 1.86), fase=.015))
    def berg(x, b, h, c, spitze, y=-.13):
        return [platte([(-b, 0), (b, 0), (b * .45, h * .55), (b * .2, h * .8), (0, h), (-b * .3, h * .72), (-b * .55, h * .45)], .08, c, (x, y, 1.24), fase=.025), platte([(-b * .3, h * .70), (-b * .1, h * .62), (b * .05, h * .7), (b * .2, h * .6), (b * .22, h * .8), (0, h * 1.03), (-b * .18, h * .88)], .09, spitze, (x, y - .01, 1.24), fase=.02)]
    out += berg(-.88, .5, .85, "72b855", "a4e07a") + berg(-.12, .55, 1.12, "a9c4de", "ffffff", -.12) + berg(.68, .52, .9, "8a5a60", "ff8a2e")
    out += [platte(kreis(.2, 12), .05, "ffe27a", (1.03, -.12, 2.32), fase=.02, glow=True), ico((.7, -.16, 2.22), (.13, .04, .08), "9a8a90", 1), ico((.82, -.16, 2.3), (.1, .04, .07), "b8aab0", 1)]
    out += [ico((-1.05 + i * .28, -.18, 1.32 + .1 * math.sin(i * 1.4)), (.035, .02, .035), ROT, 1) for i in range(7)] + [brett((1.0, -.17, 1.38), (.24, .04, .06), ROT, (0, a, 0), .01) for a in (45, -45)]
    for s in (-1, 1): o = join(*schindeln((0, 2.98), (s * .42, 2.72), -1.72, 1.72, 2, 7, ROT, .09)); o.data.transform(Matrix.Rotation(math.radians(90), 4, "Z")); out.append(o)
    out += [stamm((-1.78, 0, 2.99), (1.78, 0, 2.99), .07, dunkler(ROT, .15), seg=6, ende=ENDE)] + laterne((-1.62, -.1, 2.62), .7)
    fertig("tafel", out, dist=.4)

def marktstand():
    """Dachstreifen in der Schlüsselfarbe, Meshes.stall(farbe) färbt sie ein. Größe 4 x 1.6, Dach 4.6 x 2.8"""
    out = [brett((0, 0, .58), (3.9, 1.45, 1.1), HOLZ, fase=.06), brett((0, -.02, 1.16), (4.2, 1.75, .13), HELL, fase=.05)] + [brett((-1.65 + i * .55, -.76, .58), (.5, .1, 1.05), bunt(HOLZ, .15), (0, R.uniform(-1.5, 1.5), 0), .04) for i in range(7)]
    for x in (-1.95, 1.95): out += [tube([(x, y, -.1), (x * 1.01, y, h * .5), (x, y, h)], .085, bunt(DUNKEL), 6, 2) for y, h in ((.75, 3.3), (-.72, 2.95))]
    for i in range(8):                                    # Markise mit Volants
        x = -2.02 + i * .577; prof = [(1.2, 3.6), (.3, 3.52), (-.8, 3.3), (-1.55, 2.98), (-1.62, 2.72)]; vs = []
        for a, b in prof: vs += [(x - .29, a, b), (x, a, b + .03), (x + .29, a, b)]
        vs += [(x - .2, -1.62, 2.58), (x, -1.62, 2.52), (x + .2, -1.62, 2.58)]; n = len(vs); vs += [(u, v + .01, w - .07) for u, v, w in vs]; fs = []
        for j in range(5):
            for q in (0, 1): k = j * 3 + q; fs += [(k, k + 1, k + 4, k + 3), (n + k, n + k + 1, n + k + 4, n + k + 3)]
            fs += [(j * 3, j * 3 + 3, n + j * 3 + 3, n + j * 3), (j * 3 + 2, j * 3 + 5, n + j * 3 + 5, n + j * 3 + 2)]
        out.append(neu(vs, fs + [(15, 16, n + 16, n + 15), (16, 17, n + 17, n + 16), (0, 1, n + 1, n), (1, 2, n + 2, n + 1)], SCHLUESSEL if i % 2 == 0 else CREME))
    for i in range(5):                                    # Auslage
        x = -1.55 + i * .72; c = ["ffc52e", "ffe08a", "f08a2e", "ffd25a", "e8503c"][i]; out.append(cyl((x, .15, 1.38), .3, .3, .28, c, seg=14, bevel=.06))
        if i % 2 == 0: out.append(cyl((x + .06, .15, 1.63), .25, .25, .22, heller(c, .3), seg=14, bevel=.05))
    out += [platte([(-.22, 0), (.24, 0), (.24, .24)], .24, "ffd24a", (-1.3 + i * .85, -.5, 1.23), (0, 0, R.uniform(-25, 25)), .03) for i in range(4)]
    out += [platte([(-.6, -.22), (.62, -.24), (.58, .24), (-.62, .22)], .08, "4c5c50", (0, -.88, .62), (0, 3, 0), .03), platte(herz(.24), .05, CREME, (-.32, -.94, .62), fase=.01), brett((.18, -.94, .7), (.5, .03, .06), CREME, (0, 3, 0), 0), brett((.14, -.94, .55), (.4, .03, .05), CREME, (0, 3, 0), 0)]
    fertig("marktstand", out, dist=.5)

if __name__ == "__main__":
    alle({f.__name__: f for f in (huette, stall, kessel, flammen, loeffel, milch, presse, kaesetisch, pressplatte, hebel, eimer, schemel, strahl, guss, rampe, palette, trittstein, leine, garten, bienen, brunnen, ente, klo, klotuer, schild, bauschild, paket, stumpf, ufo, schrank, kaesomat, tafel, marktstand)})
