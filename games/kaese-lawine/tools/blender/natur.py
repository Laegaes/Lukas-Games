"""Natur auf den vier Bergen (0 Sommeralm, 1 Eiszapfenberg, 2 Fondue-Vulkan, 3 Mond): Bäume, Felsen, Gras, Blumen, Wolken, Bergketten
und die kleinen Hindernisse. Alles steht massenhaft herum, darum kleine Netze."""
from weltkit import *
from mathutils import noise
FARBE2 = "00ffff"          # zweite Schlüsselfarbe (Blüten), Meshes.tinted

# --- Bäume -----------------------------------------------------------------
def tannenrock(z, r, h, innen, rand, deck=None, n=10, haengen=.28, schief=(0, 0), glut=None):
    """Ein Stockwerk Zweige: gezackter, hängender Saum mit hellen Spitzen; deck = Schnee obendrauf"""
    vs, fs, cs = [], [], []; a0 = R.uniform(0, 1); sx, sy = schief
    rows = [(.12, h, 0), (.5, h * .56, 0), (.84, h * .17, 2), (1, 0, 1), (.42, h * .16, 0)]
    for k, (q, hh, zack) in enumerate(rows):
        for i in range(n):
            a = a0 + i * math.tau / n; s = 1.0 if i % 2 == 0 else [.97, .80, .86][zack]; s *= R.uniform(.95, 1.05)
            vs.append((math.cos(a) * r * q * s + sx * (hh / h), math.sin(a) * r * q * s + sy * (hh / h), z + hh - (haengen * r * [0, .5, .22][zack] if i % 2 == 0 else 0)))
            cs.append([deck or mix(innen, rand, .15), deck or mix(innen, rand, .35), deck or mix(innen, rand, .7), glut or rand, dunkler(innen, .3)][k])
    for k in range(4): fs += [(k * n + i, k * n + (i + 1) % n, (k + 1) * n + (i + 1) % n, (k + 1) * n + i) for i in range(n)]
    fs.append(tuple(range(n)))
    o = neu(vs, fs, innen); a = o.data.color_attributes["Col"]
    for l in o.data.loops: a.data[l.index].color = rgb(cs[l.vertex_index], glow=bool(glut) and l.vertex_index // n == 3)
    if deck:                                              # Schnee liegt oben, darunter schaut das Grün hervor
        for f in o.data.polygons:
            if min(f.vertices) // n == 2:
                for l in f.loop_indices: a.data[l].color = rgb(rand if o.data.loops[l].vertex_index // n == 3 else mix(innen, rand, .5))
    return o

def tanne(name, leaf, stammfarbe, stufen, rmax, hoch, deck=None, glut=None, krumm=.25, n=10, extra=None):
    out = [stamm((0, 0, -.6), (0, 0, 2.0), .42, stammfarbe, .28, 7)]; z = 1.35; dz = (hoch - 1.35) / stufen
    for i in range(stufen):
        u = i / max(stufen - 1, 1); r = rmax * (1 - u * .68); q = krumm * u * u
        out.append(tannenrock(z, r, dz * (1.75 if i < stufen - 1 else 1.0), mix(leaf[0], leaf[1], u), mix(leaf[1], leaf[2], .45 + u * .5), deck, n, schief=(q * .7, 0), glut=glut)); z += dz
    if extra: out += extra()
    fertig(name, out, lambda v: Vector((v.x + krumm * .16 * max(v.z - 3, 0) ** 1.5, v.y, v.z)), shade=.45, dist=.9, winkel=75)

def baum0a(): tanne("baum0a", ("37874c", "46a05a", "7ec86a"), "9a683e", 4, 2.1, 6.9)
def baum0b(): tanne("baum0b", ("2f7d50", "3e9660", "6cc07a"), "8a5c38", 3, 2.2, 5.6, krumm=-.2)
def baum0c():                                             # Laubbaum. Trägt Käse.
    krone = blob([ball((0, 0, 4.3), (1.75, 1.7, 1.5), None, seg=12), ball((1.0, .3, 3.7), (1.15, 1.1, .95), None, seg=12), ball((-1.05, -.2, 3.8), (1.15, 1.1, 1.0), None, seg=12), ball((.2, -.2, 5.3), (1.15, 1.1, 1.05), None, seg=12)], None or "5cae4a", .3, 4, 260)
    paint(krone, lambda p: mix("3f9446", "a0d860", (p.z - 2.9) / 3.2 + .12 * noise.noise(p * 1.3)))
    out = [krone, tube([(0, 0, -.6), (.1, 0, 1.2), (-.08, 0, 2.4), (0, 0, 3.6)], [.42, .27, .24, .2], "9a683e", 7, 2), stamm((0, 0, 1.9), (.75, .1, 3.2), .13, "9a683e", .08, 5)]
    for x, y, z in ((1.35, -1.15, 3.35), (-1.5, -.95, 3.4), (.1, 1.75, 3.6), (-.2, -1.55, 3.0), (1.9, .7, 3.2)): out += [platte(kreis(.24, 8), .22, KAESE, (x, y, z), (0, 0, R.uniform(0, 90)), .04)]
    fertig("baum0c", out, shade=.45, dist=1.2, winkel=75)

SCHNEE = "f6fbff"
def baum1a(): tanne("baum1a", ("3f7a74", "5a9a94", "86bcb8"), "7a5c46", 4, 2.1, 6.9, deck=SCHNEE)
def baum1b(): tanne("baum1b", ("4a8680", "68a8a0", "9accc8"), "7a5c46", 3, 1.9, 5.4, deck=SCHNEE, krumm=.55)
def baum1c():                                             # kahl, auf jedem Ast ein Schneepolster
    b = "8a6a54"; out = [tube([(0, 0, -.6), (.12, 0, 1.6), (-.1, .05, 3.4), (.15, 0, 5.4)], [.4, .28, .2, .06], b, 7, 2)]
    for a, z, l in ((.3, 2.0, 1.5), (2.5, 2.5, 1.6), (4.4, 3.0, 1.35), (1.4, 3.5, 1.2), (3.4, 4.1, .9), (5.4, 4.3, .8)):
        c, s = math.cos(a), math.sin(a); p = lambda t, h: (c * l * t, s * l * t, z + h)
        out += [tube([p(0, 0), p(.55, .3), p(1, .95)], [.13, .1, .05], b, 5, 2), ico(p(.62, .55), (.42, .3, .16), SCHNEE, 1, (0, -35, math.degrees(a))), ico(p(1, 1.0), (.26, .24, .2), SCHNEE, 1)]
    out += [ico((.15, 0, 5.45), (.24, .24, .3), SCHNEE, 1), ico((0, 0, .02), (1.0, .9, .3), SCHNEE, 1, wild=.08)]
    fertig("baum1c", out, shade=.4, winkel=75)

def baum2a(): tanne("baum2a", ("54343c", "7a4038", "a8503a"), "4a3434", 4, 2.0, 6.7, glut="ff8a2a", krumm=.35)
def baum2b():                                             # verkohlt, glüht aus den Ritzen
    k = "5a4244"; out = [tube([(0, 0, -.6), (.15, 0, 1.4), (-.12, 0, 3.2), (.35, 0, 5.2), (.2, 0, 6.2)], [.52, .36, .28, .15, .03], k, 7, 3)]
    for a, z, l, h in ((.4, 2.1, 1.3, 1.1), (3.3, 2.8, 1.5, 1.3), (1.9, 3.7, 1.0, .9), (5.0, 3.9, .9, 1.0)):
        c, s = math.cos(a), math.sin(a); out += [tube([(0, 0, z), (c * l * .7, s * l * .7, z + h * .3), (c * l, s * l, z + h)], [.17, .11, .03], k, 5, 2), ico((c * l, s * l, z + h), .13, "ffb03a", 1, glow=True)]
    for a, z in ((-1.5, .7), (-1.3, 1.9), (-1.8, 3.0), (1.4, 1.2), (1.8, 2.5), (.1, 1.5), (3.0, 1.0)):
        r = .4 - z * .045; out.append(brett((math.cos(a) * r, math.sin(a) * r, z), (.1, .1, .62), "ff7a22", (R.uniform(-14, 14), R.uniform(-14, 14), 45), 0, glow=True))
    out += [ico((0, 0, 0), (.95, .9, .28), "6a5054", 1, wild=.1)]
    fertig("baum2b", out, shade=.35, winkel=75)
def baum2c():                                             # Feuerbusch: Blätter wie Flammen
    out = [stamm((0, 0, -.5), (0, 0, 2.0), .3, "5a4040", .2, 6)]
    for i in range(9):
        a = i * 2.4; r = .75 * (i > 0) * (.6 + .4 * (i % 2)); h = 3.0 - .22 * i; z = 1.3 + .12 * (i % 3)
        out.append(lathe([(0, 0), (.42, h * .22), (.4, h * .45), (.16, h * .8), (0, h)], None, (math.cos(a) * r, math.sin(a) * r, z), (-22 * math.sin(a) * (i > 0), 22 * math.cos(a) * (i > 0), 0), 6)); b, t = z, z + h; paint(out[-1], lambda p, b=b, t=t: mix("a83a2c", "ffb83e", (p.z - b) / (t - b)))
    fertig("baum2c", out, shade=.45, winkel=75)

def baum3a():                                             # Mondpilz
    out = [tube([(0, 0, -.6), (.2, 0, 1.2), (-.1, 0, 2.8), (.1, 0, 4.4)], [.55, .36, .3, .42], "d8c8f8", 8, 3)]
    hut = lathe([(0, 6.3), (.8, 6.15), (1.6, 5.6), (2.05, 4.7), (1.95, 4.35), (1.5, 4.45), (.4, 4.6)], None, (.1, 0, 0), seg=14); paint(hut, lambda p: "e0ccff" if p.z < 4.65 and math.hypot(p.x, p.y) < 1.8 else mix("7a58e0", "b494ff", (p.z - 4.2) / 2)); out.append(hut)
    for a, z, r, q in ((-1.4, 5.35, 1.72, .3), (.1, 5.7, 1.4, .24), (1.7, 5.3, 1.76, .3), (3.1, 5.5, 1.6, .26), (4.3, 6.0, 1.0, .2), (-.6, 4.85, 1.98, .2), (2.4, 4.9, 1.97, .2)): out.append(ico((.1 + math.cos(a) * r, math.sin(a) * r, z), (q, q, q * .8), "8dffe8", 1, glow=True))
    for x, y, h in ((.9, -.5, .8), (-.8, -.6, .55)): out += [stamm((x, y, -.2), (x, y, h), .1, "d8c8f8", seg=5), lathe([(0, h + .3), (.3, h + .1), (.32, h - .05), (0, h)], "9a78f0", (x, y, 0), seg=7)]
    fertig("baum3a", out, shade=.4, winkel=65)
def baum3b():                                             # Lockenbaum
    out = []; rnd = [(0, 6.4, .34, 1.0), (2.1, 5.0, .28, .8), (4.2, 4.2, .26, .75)]
    for a, h, r, q in rnd:
        c, s = math.cos(a), math.sin(a); d = .0 if a == 0 else .35
        pts = [(c * d, s * d, -.6), (c * (d + .25), s * (d + .25), h * .5), (c * (d + .4), s * (d + .4), h * .82)] + [(c * (d + .4 + q * (.75 - .75 * math.cos(t)) * (1 - t / 11)), s * (d + .4 + q * (.75 - .75 * math.cos(t)) * (1 - t / 11)), h * .85 + q * .95 * math.sin(t) * (1 - t / 11)) for t in (.8, 1.6, 2.4, 3.2, 4.0, 4.8, 5.6)]
        t = tube(pts, [r, r * .85, r * .75, r * .7, r * .62, r * .55, r * .48, r * .42, r * .35, r * .3], None, 6, 2); paint(t, lambda p, h=h: mix("6a4cd0", "c4a4ff", p.z / h)); out += [t, ico(pts[-1], .2, "ff8ae8", 1, glow=True)]
    fertig("baum3b", out, shade=.4, winkel=75)
def baum3c():                                             # Kugelkaktus mit Antennen
    out = [lathe([(0, 0), (.6, .02), (.95, .6), (.9, 1.3), (.5, 1.8), (.62, 2.1), (.8, 2.7), (.62, 3.3), (.32, 3.6), (.42, 3.85), (.5, 4.2), (.3, 4.6), (0, 4.7)], None, seg=10)]; paint(out[0], lambda p: mix("7a5ce0", "b89cff", p.z / 4.7 + .25 * math.cos(math.atan2(p.y, p.x) * 5)))
    for i, (a, z, l) in enumerate(((-.9, 4.55, 1.1), (.9, 4.55, 1.3), (2.6, 4.5, .9))): c, s = math.cos(a) * .55, math.sin(a) * .55; out += [tube([(c * .2, s * .2, z), (c, s, z + l * .6), (c * 1.7, s * 1.7, z + l)], [.06, .045, .035], "c4a4ff", 5, 2), ico((c * 1.7, s * 1.7, z + l), .19, ["ffe66a", "8dffe8", "ff8ae8"][i], 1, glow=True)]
    for a, z, r in ((-1.5, 1.0, .95), (.2, 1.5, .8), (1.8, .9, .96), (3.5, 1.3, .9), (-1.2, 2.7, .8), (.9, 2.5, .76), (3.0, 2.8, .8), (-1.6, 4.1, .5)): out.append(ico((math.cos(a) * r, math.sin(a) * r, z), .13, "ffe9ff", 1))
    fertig("baum3c", out, shade=.4, winkel=65)

# --- Felsen ----------------------------------------------------------------
def fels(i, stein, decke, zusatz=None, kante=.62):
    out = []
    for p, s, r in (((0, 0, .55), (1.42, 1.35, 1.35), 20), ((1.15, -.5, .2), (.82, .85, .8), 70), ((-1.0, -.75, -.05), (.5, .5, .5), 10)):
        o = ico(p, s, stein, 2 if s[0] > 1 else 1, (0, 0, r))
        for v in o.data.vertices: q = noise.noise(v.co * 1.5 / s[0] + Vector((i * 7.1, 3, 1))); v.co *= .97 + .3 * q
        a = o.data.color_attributes["Col"]
        for f in o.data.polygons:
            c = decke if decke and f.normal.z > kante and s[0] > .6 else bunt(stein, .1)
            for l in f.loop_indices: a.data[l].color = rgb(c)
        out.append(o)
    if zusatz: out += zusatz()
    fertig("fels%d" % i, out, shade=.5, winkel=28)
def fels0(): fels(0, "a4a8b2", "7cc05a", lambda: [ico((x, y, z), .1, c, 1) for x, y, z, c in ((.3, -.5, 1.86), (-.35, -.2, 1.98), (.1, .4, 1.96)) for c in ("ffffff",)] if False else [])
def fels1(): fels(1, "a4bcd4", SCHNEE, kante=.35)
def fels2(): fels(2, "6e5660", None, lambda: [tube([Vector(p) * 1.03 for p in pts], .06, "ff8a26", 4, 2, True) for pts in ([(-1.0, -.8, 1.2), (-.4, -1.15, .9), (.1, -1.15, 1.2), (.5, -.75, 1.6)], [(-.35, -1.2, .9), (-.3, -1.25, .3), (-.6, -1.1, -.1)], [(.9, .7, 1.2), (.3, 1.15, 1.0), (-.4, 1.1, 1.3)])])
def fels3():                                              # Mondkäse, reif
    fels(3, "e8c058", None, lambda: [ico(p, s, "b8842e", 1) for p, s in (((-.55, -1.05, .95), (.26, .16, .26)), ((.25, -1.2, .55), (.18, .12, .18)), ((.35, -.75, 1.6), (.24, .2, .16)), ((-.9, .35, 1.35), (.2, .22, .2)), ((.6, .95, 1.1), (.26, .18, .24)), ((-.2, 1.2, .7), (.2, .12, .2)), ((-.2, -.05, 1.93), (.26, .24, .1)), ((1.4, -1.05, .5), (.18, .16, .18)))], 9)

# --- Kleine Hindernisse ----------------------------------------------------
def zaun():
    out = []
    for x in (-1.4, 1.4): k = R.uniform(-.05, .05); out += [stamm((x, 0, -.2), (x + k, 0, 1.22), .14, bunt(HOLZ), .12, 7), ico((x + k, 0, 1.24), (.15, .15, .1), ENDE_, 1)]
    for z, w in ((.48, 2), (.98, -2.5)): out.append(brett((0, -.08, z), (3.0, .1, .26), bunt(HELL, .06), (0, w, 0), .04))
    out += [ico((x, -.15, z), (.045, .03, .045), "8a7a70", 1) for x in (-1.36, 1.36) for z in (.5, 1.0)]
    fertig("zaun", out, shade=.4)
ENDE_ = "f0cc94"

def heu0():                                               # Rundballen mit Spirale, Achse = X
    o = lathe([(0, -.80), (.8, -.84), (.97, -.76), (1.0, -.5), (.97, 0), (1.0, .5), (.97, .76), (.8, .84), (0, .80)], None, (0, 0, .95), (0, 90, 0), 18); paint(o, lambda p: bunt("f2c850", .1)); out = [o]
    for s in (-1, 1): out.append(biege(tube([(s * .83, math.cos(t) * (.12 + t * .055), .95 + math.sin(t) * (.12 + t * .055)) for t in (i * .9 for i in range(14))], .06, "c8962c", 4, 1), lambda v, s=s: Vector((s * .82 + (v.x - s * .83) * .5, v.y, v.z))))
    for x in (-.42, .42): out.append(lathe([(.985, x - .05), (1.025, x), (.985, x + .05)], "fff2d0", (0, 0, .95), (0, 90, 0), 18))
    for i in range(14): a = R.uniform(-.3, 3.4); out.append(brett((R.uniform(-.7, .7), math.cos(a) * 1.02, .95 + math.sin(a) * 1.02), (.34, .035, .035), "ffe28a", (R.uniform(0, 90), R.uniform(-30, 30), R.uniform(0, 180)), 0))
    fertig("heu0", out, shade=.45)
def heu1():                                               # Schneemann
    w = "f4faff"; out = [ico((0, 0, .62), (.8, .78, .74), w, 2), ico((0, 0, 1.52), (.57, .56, .54), w, 2), ico((0, 0, 2.17), (.42, .41, .39), w, 2)]
    out += [lathe([(.075, 0), (.05, .22), (0, .46)], "ff9434", (0, -.36, 2.16), (80, 0, 0), 7), cyl((.03, 0, 2.5), .46, .46, .07, "4a4454", (0, 5, 0), 12, .02), cyl((.05, 0, 2.7), .28, .32, .36, "4a4454", (0, 5, 0), 12, .03), cyl((.04, 0, 2.57), .3, .3, .09, ROT, (0, 5, 0), 12, 0)]
    for x in (-.15, .15): out += [ico((x, -.36, 2.28), (.07, .05, .085), "3a3440", 1), ico((x - .02, -.405, 2.31), .02, "ffffff", 1)]
    out += [ico((math.sin(a) * .22, -.36 + abs(a) * .03, 2.13 - math.cos(a) * .16), .03, "3a3440", 1) for a in (-.9, -.45, 0, .45, .9)] + [ico((0, -.55 - .0 * z, z), .055, "3a3440", 1) for z in (1.4, 1.64)]
    out += [ring((0, 0, 1.87), .37, .1, "e8483e", (6, 0, 0), 12), brett((.22, -.5, 1.62), (.17, .09, .5), "e8483e", (12, 6, 0), .04), brett((.24, -.58, 1.42), (.18, .1, .08), CREME, (12, 6, 0), .02)]
    for s in (-1, 1): out += [tube([(s * .45, 0, 1.6), (s * .8, -.05, 1.78), (s * 1.0, -.1, 2.1)], [.045, .04, .03], "8a6a54", 5, 2), stamm((s * .86, -.07, 1.86), (s * 1.08, -.05, 1.9), .025, "8a6a54", seg=4)]
    fertig("heu1", out, shade=.35, winkel=70)
def heu2():                                               # Fonduetopf auf dem Rechaud
    c = "e0443a"; out = [lathe([(0, .3), (.6, .3), (.9, .55), (1.0, .85), (.97, 1.15), (1.02, 1.2), (1.0, 1.26), (.92, 1.24)], c, seg=20), lathe([(.93, 1.2), (.6, 1.24), (0, 1.25)], "ffc93a", seg=20, glow=True), tube([(.95, 0, .95), (1.4, 0, 1.12), (1.8, 0, 1.12)], [.13, .1, .12], "5a4646", 7, 2)]
    out += [platte(herz(.5), .06, CREME, (0, -.985, .8), (-14, 0, 0), .02)]
    for a, z in ((-.7, .62), (-2.2, .78), (.8, .7), (2.4, .56)): out += [ico((math.cos(a) * .99, math.sin(a) * .99, (z + 1.15) / 2), (.1, .1, (1.25 - z) / 2), "ffd24a", 1, glow=True)]          # Käse läuft über
    for a in (.6, 2.7, 4.8): out.append(stamm((math.cos(a) * .55, math.sin(a) * .55, .35), (math.cos(a) * .8, math.sin(a) * .8, 0), .07, "5a4646", seg=5))
    out += [lathe([(0, 0), (.22, .06), (.12, .22), (0, .34)], "ffb02a", seg=6, glow=True), brett((-.25, .1, 1.36), (.32, .32, .28), "e8b46a", (20, 25, 30), .06), stamm((-.25, .1, 1.45), (-.75, .3, 2.05), .03, "c4ccd6", seg=5), stamm((-.75, .3, 2.05), (-.92, .37, 2.25), .06, "4a8ae0", seg=6)]
    fertig("heu2", out, shade=.45)
def heu3():                                               # Mondfähre
    out = [lathe([(.0, .62), (.55, .62), (.82, .85), (.82, 1.3), (.6, 1.6), (.0, 1.6)], "f0f4fa", seg=8), lathe([(.55, .6), (.86, .84), (.86, 1.0), (.83, 1.0)], KAESE, seg=8), ico((0, 0, 1.75), (.55, .55, .5), "8df0ff", 2, glow=True), lathe([(.5, 1.56), (.62, 1.6), (.6, 1.72), (.52, 1.72)], "a8b4c8", seg=12), lathe([(.2, .62), (.32, .4), (.24, .42)], "7c8696", seg=8)]
    for i in range(4): a = i * math.pi / 2 + math.pi / 4; c, s = math.cos(a), math.sin(a); out += [stamm((c * .7, s * .7, .95), (c * 1.02, s * 1.02, .08), .055, "ffd25a", seg=5), lathe([(0, -.05), (.2, -.05), (.18, .06), (0, .1)], "a8b4c8", (c * 1.02, s * 1.02, .03), seg=7)]
    out += [stamm((.3, .2, 2.1), (.42, .28, 2.5), .025, "a8b4c8", seg=4), ico((.42, .28, 2.52), .08, "ff5a5a", 1, glow=True), brett((0, -.8, 1.1), (.5, .06, .3), "d8483a", (0, 0, 0), .02), brett((0, -.83, 1.1), (.3, .04, .1), "ffffff", fase=.01)]
    fertig("heu3", out, shade=.4)
def dose():
    import hof; out = [hof.kanne(seg=12)]; out.append(platte(herz(.3), .06, CREME, (0, -.5, .5), fase=.015)); fertig("kanne", out, shade=.45)
def muenze():                                             # Käsetaler: leuchtet, Käseecke drauf
    out = [lathe([(0, -.05), (.52, -.05), (.55, -.11), (.66, -.12), (.7, -.06), (.7, .06), (.66, .12), (.55, .11), (.52, .05), (0, .05)], "ffb82a", (0, 0, 0), (90, 0, 0), 20), ring((0, 0, 0), .63, .1, "ffd23e", (90, 0, 0), 20, True)]
    for s in (-1, 1): out += [platte([(-.34, -.2), (.34, -.2), (.34, .02), (-.3, .2)], .07, "fff0a0", (0, s * .07, 0), (0, 0, 0 if s < 0 else 180), .02)] + [ico((x, s * .105, z), (r, .02, r), "f0a01e", 1) for x, z, r in ((-.1, -.05, .07), (.17, .02, .05), (.12, -.13, .04))]
    fertig("muenze", out, shade=0)
def tor():
    out = []
    for s in (-1, 1):
        for i in range(8): out.append(cyl((s * 3.2, 0, -.05 + i * .66), .27, .27, .66, "ff6a92" if i % 2 else CREME, seg=10, bevel=0))
        out += [ball((s * 3.2, 0, 5.5), .42, KAESE, seg=12), cyl((s * 3.2, 0, 0), .5, .4, .4, "b8b0a4", seg=10)]
    um = [(-3.1, 4.5), (-1.6, 4.85), (0, 4.97), (1.6, 4.85), (3.1, 4.5), (3.1, 5.6), (1.6, 5.95), (0, 6.07), (-1.6, 5.95), (-3.1, 5.6)]
    out += [platte(um, .3, "fff8ea", fase=.06)] + [platte(herz(.5), .4, "ff6a92", (x, 0, 5.3 + .22 * (1 - abs(x) / 2.2)), fase=.03) for x in (-2.2, 0, 2.2)] + [platte(kreis(.26, 10), .4, KAESE, (x, 0, 5.42), fase=.03) for x in (-1.1, 1.1)]
    fertig("tor", out, shade=.4)

# --- Gras und Blumen (Schlüsselfarben: ff00ff = Halme, 00ffff = Blüten) -----
def halm(x, y, h, dx, dy, b=.05, col=SCHLUESSEL):
    vs = [(x + math.cos(a) * b, y + math.sin(a) * b * .6, 0) for a in (.3, 2.4, 4.5)] + [(x + dx * .35 + math.cos(a) * b * .75, y + dy * .35 + math.sin(a) * b * .5, h * .58) for a in (.3, 2.4, 4.5)] + [(x + dx, y + dy, h)]
    o = neu(vs, [(i, (i + 1) % 3, 3 + (i + 1) % 3, 3 + i) for i in range(3)] + [(3 + i, 3 + (i + 1) % 3, 6) for i in range(3)], col); a = o.data.color_attributes["Col"]; c = rgb(col)
    for l in o.data.loops: k = [.78, .95, 1.0][min(l.vertex_index // 3, 2)]; a.data[l.index].color = (c[0] * k, c[1] * k, c[2] * k, 1)
    return o
def bueschel(n=5, h=.46): return [halm(R.uniform(-.14, .14), R.uniform(-.1, .1), h * R.uniform(.65, 1.1), (i - (n - 1) / 2) * .1 + R.uniform(-.05, .05), R.uniform(-.1, .1)) for i in range(n)]
def bluete(p, r, n, col, mitte, heben=.25):
    vs, fs = [Vector(p)], []; x, y, z = p
    for i in range(n):
        a = i * math.tau / n; w = math.pi / n * .82; k = len(vs)
        vs += [Vector((x + math.cos(a - w) * r * .62, y + math.sin(a - w) * r * .62, z + r * heben)), Vector((x + math.cos(a) * r, y + math.sin(a) * r, z + r * heben * .8)), Vector((x + math.cos(a + w) * r * .62, y + math.sin(a + w) * r * .62, z + r * heben))]
        fs += [(0, k, k + 1), (0, k + 1, k + 2)]
    me = bpy.data.meshes.new("b"); me.from_pydata([tuple(v) for v in vs] * 2, [], fs + [tuple(len(vs) + i for i in f[::-1]) for f in fs]); o = bpy.data.objects.new("b", me); bpy.context.collection.objects.link(o); pick(o); paint(o, col)
    return [o, ico((x, y, z + .03), (r * .32, r * .32, r * .26), mitte, 1)]
def gras(): fertig("gras", bueschel(6, .5), shade=0, winkel=80)
def blume_stern(): fertig("blume_stern", bueschel(3, .34) + [halm(0, 0, .58, .05, -.02, .03)] + bluete((.05, -.02, .56), .2, 7, FARBE2, KAESE) + [halm(.1, .05, .42, .16, .05, .03)] + bluete((.26, .1, .4), .15, 6, FARBE2, KAESE), shade=0, winkel=80)
def blume_busch(): fertig("blume_busch", [ico((0, 0, .16), (.26, .24, .2), SCHLUESSEL, 1, wild=.1)] + [ico((math.cos(a) * r, math.sin(a) * r, z), q * .85, FARBE2, 1) for a, r, z, q in ((0, .16, .32, .1), (1.3, .17, .28, .09), (2.5, .14, .35, .11), (3.8, .18, .29, .09), (5.0, .15, .33, .1), (0, 0, .42, .1))], shade=0, winkel=180)
def blume_glocke(): fertig("blume_glocke", bueschel(3, .3) + [halm(x * .3, 0, h - .05, x * .7, y, .03) for x, y, h in ((.12, .04, .5), (-.12, .0, .42))] + [lathe([(.02, 0), (.05, .08), (.12, .19), (.08, .17), (0, .1)], FARBE2, (x * 1.0, y, h - .08), (12, x * 120, 0), 6) for x, y, h in ((.12, .04, .5), (-.12, 0, .42))], shade=0, winkel=80)

# --- Himmel und Ferne ------------------------------------------------------
def wolke(i, teile):
    o = blob([ball(p, s, None, seg=12) for p, s in teile], "ffffff", 1.0, 3, 420); o.data.transform(Matrix.Diagonal((1, 1, .8, 1))); lo = min(v.co.z for v in o.data.vertices); hi = max(v.co.z for v in o.data.vertices)
    for v in o.data.vertices: v.co.z = max(v.co.z, lo + (hi - lo) * .22)       # flacher Bauch
    c = SCHLUESSEL; a = o.data.color_attributes["Col"]
    for l in o.data.loops: k = .80 + .2 * min((o.data.vertices[l.vertex_index].co.z - lo) / (hi - lo) * 1.5, 1); a.data[l.index].color = (k, 0, k, 1)
    fertig("wolke%d" % i, [o], shade=0, winkel=180)
def wolke0(): wolke(0, [((-13, 0, 0), (6, 5, 4)), ((-5, 1, 2), (8, 6.5, 6.5)), ((4, -1, 3.2), (8, 7, 7.5)), ((12, 0, 0), (6.5, 5, 4.5)), ((0, -3, 0), (9, 5, 4))])
def wolke1(): wolke(1, [((-7, 0, 0), (6, 5, 4.2)), ((1, 0, 2.6), (7.5, 6, 6.5)), ((9, 1, .5), (6, 5, 4.6))])

def puff(): fertig("puff", [ico(p, s, SCHLUESSEL, 1) for p, s in (((0, 0, 0), .5), ((.38, .1, .1), .36), ((-.36, .12, -.05), .38), ((.05, -.34, .16), .34))], shade=0, winkel=180)       # Rauch und Dampf

def kette(i, fels_, wiese, gipfel, form, grenze, zusatz=None):
    """Bergkette für den Horizont: 420 m breit, bis 120 m hoch, schaut nach -Y"""
    n, m = 48, 8; vs, cs = [], []
    for k in range(m + 1):
        for j in range(n + 1):
            x = (j / n - .5) * 460; u = k / m; h = form(x); z = h * u ** 1.25 * (1 + .16 * noise.noise(Vector((x * .05, u * 5, i * 9)))) - 6
            y = 60 * u + 14 * noise.noise(Vector((x * .03, u * 4, i * 5 + 2))) * (1 - u * .5); vs.append((x + 5 * noise.noise(Vector((x, u * 9, 1))), y, z))
            g = grenze(x, h); cs.append(gipfel if z > g + 7 * noise.noise(Vector((x * .09, z * .1, 0))) and h > g * 1.08 else mix(wiese, fels_, (z - 14) / 26 + .4 * noise.noise(Vector((x * .06, u * 3, 4)))))
    fs = [(k * (n + 1) + j, k * (n + 1) + j + 1, (k + 1) * (n + 1) + j + 1, (k + 1) * (n + 1) + j) for k in range(m) for j in range(n)]
    o = neu(vs, fs, fels_); a = o.data.color_attributes["Col"]
    if o.data.polygons[n * 3].normal.y > 0: o.data.flip_normals()
    for f in o.data.polygons:                             # je Fläche eine Farbe: klare Kanten wie gemalt
        c = cs[max(f.vertices)] if gipfel in [cs[v] for v in f.vertices] and sum(cs[v] == gipfel for v in f.vertices) >= 2 else mix(cs[f.vertices[0]], cs[f.vertices[2]], .5) if gipfel not in (cs[f.vertices[0]], cs[f.vertices[2]]) else fels_
        for l in f.loop_indices: a.data[l].color = rgb(c)
    baum = BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get())
    vorn = lambda x, z: (baum.ray_cast(Vector((x, -300, z)), Vector((0, 1, 0)))[0] or Vector((x, 55, z)))      # Punkt auf der Vorderseite
    fertig("kette%d" % i, [o] + (zusatz(vorn) if zusatz else []), shade=0, winkel=42)
def zacken(spitzen): return lambda x: max(18 + 8 * noise.noise(Vector((x * .02, 0, 0))), *[h * max(1 - abs(x - p) / b, 0) ** .9 for p, h, b in spitzen])
def kette0(): kette(0, "a4a4ac", "6cb458", "fbfdff", zacken([(-170, 78, 70), (-95, 105, 75), (-20, 68, 60), (48, 122, 85), (125, 82, 65), (190, 98, 70)]), lambda x, h: 58)
def kette1(): kette(1, "8aa4c0", "c4d6e8", "ffffff", zacken([(-185, 95, 45), (-130, 70, 40), (-85, 120, 50), (-30, 85, 38), (25, 130, 52), (80, 88, 40), (130, 112, 48), (190, 90, 45)]), lambda x, h: 34)
def kette2():                                             # der grosse Vulkan, läuft gerade über
    def form(x): h = zacken([(-190, 60, 60), (-110, 48, 50), (120, 52, 55), (190, 68, 60)])(x); return max(h, min(132 * max(1 - abs(x) / 115, 0) ** 1.35 * 1.1, 104))
    def lava(vorn):
        out = [ico((0, 62, 101), (19, 12, 6), "ffc23a", 2, glow=True)]
        for pts in ([(-9, 100), (-14, 84), (-10, 66), (-22, 48), (-18, 30), (-28, 12)], [(8, 100), (15, 86), (12, 70), (26, 54), (30, 38)], [(-1, 100), (2, 88), (-3, 74), (3, 60)], [(-24, 60), (-36, 46), (-40, 30)]):
            q = [vorn(x, z) for x, z in pts]; n = len(q)
            for k, c, dy in ((1.0, "ff6a1a", 0), (.5, "ffd046", -1.6)): out.append(tube([p + Vector((0, dy, 0)) for p in q], [5.5 * k * (1 - .92 * (j / (n - 1)) ** 2) for j in range(n)], c, 5, 3, True))
        return out + [ico((x, 66, z), s, c, 2, wild=.06) for x, z, s, c in ((-4, 114, 12, "8a6a70"), (10, 128, 16, "9a7a80"), (-8, 146, 20, "a88a90"), (14, 162, 18, "b89aa0"))]
    kette(2, "6a5058", "7a5a5c", "8a4a40", form, lambda x, h: 84, lava)
def kette3():                                             # Mondkäse mit Löchern
    rnd = [(-175, 22, 14), (-120, 40, 10), (-60, 26, 13), (-25, 60, 9), (20, 34, 15), (70, 20, 10), (105, 52, 11), (165, 30, 14)]
    f = zacken([(-150, 58, 90), (-30, 88, 95), (100, 74, 85), (200, 50, 60)])
    kette(3, "d8b050", "e8cc78", "fff0b0", f, lambda x, h: 62, lambda vorn: [ico(vorn(x, z * .62), (r * .8, 3.5, r * .65), "b08632", 2) for x, z, r in rnd])

if __name__ == "__main__":
    alle({n: f for n, f in list(globals().items()) if n in "baum0a baum0b baum0c baum1a baum1b baum1c baum2a baum2b baum2c baum3a baum3b baum3c fels0 fels1 fels2 fels3 zaun heu0 heu1 heu2 heu3 dose muenze tor gras blume_stern blume_busch blume_glocke wolke0 wolke1 puff kette0 kette1 kette2 kette3".split()})
