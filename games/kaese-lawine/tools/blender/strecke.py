"""Alles, was auf der Piste steht: Marktstand, Kiste, Tore, Pfützen, Häuser, Traktor, Zapfen, Meteor ... (Props.parts, Meshes.gate, coin, stall)
Vorne = -Y (im Spiel +Z). Endung _tuch / _tint = weiß, das Spiel färbt je Berg."""
from fahrt_kit import *
W, D, C, G, R, HO, HD = "fbf6ea", "382e2c", "fff2dc", "ffc52e", "c8372c", "8a5a34", "6b4226"
HL = "c98d52"

def stand():
    for i in range(5): box((-1.28 + i * .64, -.62, .5), (.6, .12, .92), HL if i % 2 else "b97a48", bevel=.04)
    box((0, .02, .5), (3.1, 1.2, .94), "9a6238", bevel=.05); box((0, 0, 1.06), (3.5, 1.56, .14), "e2b87e", bevel=.06)
    for x in (-1.5, 1.5): cyl((x, .55, 1.5), .1, .085, 3.0, HD, seg=8); cyl((x, .55, .12), .16, .13, .24, HO, seg=8)
    rad_käse((-1.2, -.08, 1.13), .36, .3, "e0412f", "ffd25a"); rad_käse((-1.2, -.08, 1.43), .27, .24, "d99a2b", "ffe9a0", seg=14)
    rad_käse((-.42, .16, 1.13), .32, .28, "4f74b8", "fbf3d9")
    ecke((.34, -.1, 1.27), .62, (0, 0, 20)); ecke((.95, -.18, 1.25), .5, (0, 0, -35), "d99a2b", "ffe07a")
    box((1.35, .2, 1.32), (.34, .34, .36), "cfd6de", bevel=.06); cyl((1.35, .2, 1.56), .24, .2, .06, "e8edf2", seg=12)      # Waage
    box((-.42, -.76, .62), (.8, .05, .42), "3a4438", bevel=.03); schrift("KÄSE", .26, (-.42, -.8, .62), W, .008)
    for i in range(0, 5): _stripe(i, C if i % 2 else None)
    done("stand")
    for i in (0, 2, 4): _stripe(i, "ffffff")
    done("stand_tuch", 0)

def _stripe(i, col):
    if col is None: return
    x = (i - 2) * .74; a = math.radians(16)
    def f(u, v):
        b = .06 * math.sin(math.pi * u)
        if v <= .8: t = 1 - v / .8 * 2; return (x + (u - .5) * .74, -.1 + t * math.cos(a) * .94, 2.86 + t * math.sin(a) * .94 + b)
        k = (v - .8) / .2; return (x + (u - .5) * .74, -1.0 - .03 * k, 2.6 + b - k * (.12 + .16 * math.sin(math.pi * u)))
    grid(f, 3, 7, col, .05)

def kiste():
    box((0, 0, .34), (.98, .76, .6), HD, bevel=0)
    for z in (.13, .38, .62): box((0, 0, z), (1.12, .92, .17), HL if z != .38 else "b97a48", bevel=.03)
    for x in (-.51, .51):
        for y in (-.41, .41): box((x, y, .36), (.13, .13, .74), HO, bevel=0)
    for i, (x, y, z, c) in enumerate([(-.33, -.2, .8, "e8402c"), (.02, -.22, .83, "ffb03a"), (.34, -.18, .8, "8fcf4a"), (-.3, .2, .8, "ffb03a"), (.05, .2, .84, "e8402c"), (.36, .2, .79, "e8402c")]):
        ball((x, y, z), (.2, .2, .17), c, seg=8)
        if i % 2 == 0: ball((x + .05, y, z + .17), (.09, .04, .025), "4c9a3c", (0, -20, 30), 5)
    done("kiste")

def fahne():
    mast(0, 0, -.05, 3.55, .1, .075, (W, "ff86a8"), 6, 8); ball((0, 0, 3.55), .15, G, seg=10); cyl((0, 0, .06), .24, .16, .24, HO, seg=10)
    tuch(.05, 3.0, 1.3, .86, ("ff3f6e", C, "ff3f6e"), .13)
    done("fahne", .2, .3)

def kegel():
    lathe([(0, 0), (.36, .0), (.41, .07), (.43, .4), (.42, .78), (.34, 1.05), (.225, 1.26), (.19, 1.42), (.225, 1.58), (.255, 1.72), (.22, 1.87), (.1, 1.96), (0, 1.97)],
        lambda p: mix("e8e0d0", "fffdf6", p.z), seg=16)
    lathe([(.43, .74), (.448, .76), (.44, .9), (.415, .92)], "e0412f", seg=16); lathe([(.215, 1.31), (.225, 1.34), (.21, 1.43), (.195, 1.45)], "e0412f", seg=14)
    augen(0, -.2, 1.68, .075, .09, (0, -.15), n=8); ball((0, -.25, 1.55), (.035, .02, .045), "5a2a28", seg=8)      # erschrocken
    done("kegel", .35)

def gate():
    for x in (-3.2, 3.2):
        mast(x, 0, .3, 4.7, .27, .27, ("ff86a8", "ff5c8a"), 8, 12); lathe([(.44, -.25), (.42, .12), (.3, .32)], "e8386e", (x, 0, 0), seg=12)
        for z in (1.0, 2.2, 3.4): ring((x, 0, z), .27, .05, W, (0, 14, 0), 14)
        ball((x, 0, 5.95), .22, G, seg=12)
    grid(lambda u, v: ((u - .5) * 6.9, 0, 4.78 + v * 1.2 + .1 * math.sin(math.pi * u)), 14, 3, lambda p: C, .4)
    for s in (0, 1): tube([(-3.4, 0, 4.76 + s * 1.2), (-1.7, 0, 4.83 + s * 1.2), (0, 0, 4.87 + s * 1.2), (1.7, 0, 4.83 + s * 1.2), (3.4, 0, 4.76 + s * 1.2)], .11, "ff5c8a", seg=8, res=4)
    for y, r in ((-.23, (90, 0, 0)), (.23, (90, 0, 180))): schrift("WERT x1,4", .95, (0, y, 5.42), "e8386e", .04, r)
    for x in (-2.95, 2.95): ecke((x, -.05, 4.42), .5, (0, 0, 0))
    done("gate", .2, .3)

def coin():
    lathe([(0, .05), (.5, .05), (.53, .11), (.62, .12), (.69, .07), (.7, 0), (.69, -.07), (.62, -.12), (.53, -.11), (.5, -.05), (0, -.05)], None, rot=(90, 0, 0), seg=22)
    o = bpy.context.object; paint(o, lambda p: "ffbe22", True); a = o.data.color_attributes["Col"]
    for l in o.data.loops:
        q = o.data.vertices[l.vertex_index].co
        if math.hypot(q.x, q.y) < .515: a.data[l.index].color = rgb("ffe07a")
    for s in (-1, 1):                              # Käseecke eingeprägt
        t = cyl((-.02, s * .07, .02), .36, .33, .1, "ff9a1e", (90, 0, 0), 3, 0); t.rotation_euler = (math.radians(90), math.radians(-90), 0)
        for x, z, r in ((-.12, .1, .065), (-.08, -.12, .08), (.1, 0, .055)): ball((x, s * .125, z), (r, .015, r), "fff0a0", seg=6)
    done("coin", 0)

def _schild(c, name, boese):
    tube([(0, 0, -.2), (.03, .02, 1.2), (0, 0, 2.7)], [.17, .15, .14], HD, seg=8, res=3); ball((0, -.02, -.02), (.42, .36, .2), "6fae4a" if not boese else "8b8f98", seg=10)
    box((0, 0, 3.2), (3.0, .16, 1.5), mix(c, "201010", .25), bevel=.07, seg=2); box((0, -.05, 3.2), (2.76, .16, 1.26), c, bevel=.06)
    for x in (-1.32, 1.32):
        for z in (2.62, 3.78): ball((x, -.1, z), (.06, .04, .06), G, seg=8)
    if boese:
        ball((0, -.13, 3.32), (.5, .17, .44), W, seg=14); box((0, -.15, 2.88), (.54, .24, .34), W, bevel=.09)
        for x in (-.19, .19): ball((x, -.25, 3.3), (.14, .07, .16), "2b2224", (0, 0, 0), 10)
        ball((-.15, -.3, 3.32), .035, "ff5a3a", seg=6, glow=True); ball((.23, -.3, 3.32), .035, "ff5a3a", seg=6, glow=True)
        ball((0, -.28, 3.12), (.05, .04, .07), "2b2224", seg=8)
        for x in (-.13, 0, .13): box((x, -.28, 2.84), (.03, .03, .2), "8a8078", bevel=0)
        for s in (-1, 1): tube([(s * .55, -.12, 3.0), (s * 1.0, -.12, 2.86)], .06, W, seg=8, res=2); [ball((s * 1.05, -.12, 2.86 + d), .085, W, seg=8) for d in (-.06, .06)]
    else:
        tube([(-.62, -.17, 3.24), (-.2, -.17, 2.84)], .13, W, seg=8, res=1); tube([(-.2, -.17, 2.84), (.62, -.17, 3.66)], .13, W, seg=8, res=1); [ball((x, -.17, z), .13, W, seg=8) for x, z in ((-.62, 3.24), (-.2, 2.84), (.62, 3.66))]
        for s in (-1, 1): ball((s * 1.05, -.12, 2.95), (.1, .04, .1), "ff6a8a", seg=8); ball((s * 1.05, -.15, 2.95), .04, G, seg=6)
    done(name)

def ring_():
    n = 40
    o = ring((0, 0, 0), 2.8, .27, None, (90, 0, 0), n); paint(o, lambda p: mix("ffb41e", "ffd84a", .5 + .5 * math.sin(math.atan2(p.z, p.x) * 16)), True)
    for i in range(8):
        a = i * math.tau / 8; p = (math.cos(a) * 2.79, -.2, math.sin(a) * 2.79)
        if i % 2: ball(p, (.29, .2, .29), "ff6a90", seg=12, glow=True); ball((p[0] - .08, -.38, p[2] + .1), .06, "ffffff", seg=6)
        else:
            s = cyl((p[0], -.24, p[2]), .3, .22, .14, "fff6c8", (90, 0, 0), 5, .02); s.rotation_euler = (math.radians(90), a, 0)
    done("ring", 0)

def flagge():
    for s in (-1, 1):
        mast(3.3 * s, 0, .1, 4.0, .13, .11, ("3a8ae8", W), 7, 8); lathe([(.24, -.1), (.2, .12), (.13, .2)], "2f6fc0", (3.3 * s, 0, 0), seg=8); ball((3.3 * s, 0, 4.08), .15, G, seg=8)
        tuch(3.36 * s, 3.2, 1.48 * s, 1.55, (("1e78f0", True), C, ("1e78f0", True)), .16, 1.2)
    for i in range(9): box((-2.88 + i * .72, 0, .07), (.5, .42, .08), "5ab4ff", bevel=.03, glow=True)
    done("flagge", 0)

def _fenster(x, z, y, w=1.1, h=1.05, laden="4f8a4a", rahmen=W):
    box((x, y, z), (w, .1, h), "ffd978", bevel=.03, glow=True); box((x, y - .05, z), (.07, .07, h), rahmen, bevel=0); box((x, y - .05, z), (w, .07, .07), rahmen, bevel=0)
    for dx, dz, sx, sz in ((0, h / 2, w + .2, .12), (0, -h / 2, w + .2, .12), (-w / 2, 0, .12, h), (w / 2, 0, .12, h)): box((x + dx, y - .04, z + dz), (sx, .12, sz), rahmen, bevel=.03)
    if laden:
        for s in (-1, 1): box((x + s * (w / 2 + .27), y - .04, z), (.4, .08, h), laden, bevel=.03); ball((x + s * (w / 2 + .27), y - .09, z + .1), (.08, .02, .08), W, seg=6)

def _kasten(x, z, y, n=4):
    box((x, y - .16, z), (1.5, .34, .3), HO, bevel=.06)
    for i in range(n): ball((x - .54 + i * 1.08 / (n - 1), y - .22, z + .24), (.2, .17, .17), ("ff4a6a", "ffd23a", "ff7ab0")[i % 3], seg=8); ball((x - .4 + i * .36, y - .3, z + .12), (.15, .1, .09), "4c9a3c", seg=6)

def _dach(c, dz=0, sag=.12, w=7.4, d=6.6, h=3.2, z0=4.12, thick=.34):
    for s in (-1, 1):
        def f(u, v): x = s * w / 2 * u; return (x, (v - .5) * d, z0 + dz + h * (1 - u) - sag * math.sin(math.pi * u) * 1.6 + .02)
        grid(f, 7, 1, lambda p: mix(c, "401010", .22 * (int((abs(p.x) + .01) * 2.1) % 2)), thick)
        for k in range(6): tube([(s * w / 2 * (k + .7) / 6.2, y * d, f((k + .7) / 6.2, 0)[2] + .17) for y in (-.5, 0, .5)], .09, mix(c, "2a0808", .18), seg=6, res=2)
    tube([(0, -d / 2 - .05, z0 + h + .16), (0, d / 2 + .05, z0 + h + .16)], .2, mix(c, "2a0808", .3), seg=8, res=2)

def haus():
    box((0, 0, .35), (6.2, 5.6, 1.3), "a8a298", bevel=.12); paint(box((0, 0, 2.4), (6.0, 5.4, 3.6), None, bevel=.1), grad("e0cfb0", "fbf1dc", .6, 3.4))
    for x, z, s in ((-2.7, .5, .4), (-1.4, .75, .32), (1.6, .45, .42), (2.6, .8, .3), (-2.1, .2, .3), (2.2, .1, .3)): ball((x, -2.78, z), (s, .1, s * .6), ("bdb7ab", "948e86")[int(x * 10) % 2], seg=8)
    g = grid(lambda u, v: ((u - .5) * 6.0 * (1 - v), -2.66, 4.1 + v * 2.85), 8, 4, HL, .2); grid(lambda u, v: ((u - .5) * 6.0 * (1 - v), 2.66, 4.1 + v * 2.85), 2, 2, HL, .2)
    _dach("b8402f", d=6.6)
    for s in (-1, 1): tube([(s * 3.6, -3.32, 4.0), (0, -3.32, 7.15)], .15, HD, seg=6, res=2); box((s * 2.9, -2.72, 2.4), (.22, .14, 3.4), HO, bevel=.04)
    box((0, -2.74, 4.12), (6.1, .18, .24), HO, bevel=.05)
    box((0, -2.72, 1.42), (1.4, .14, 2.4), HD, bevel=.05); box((0, -2.8, 1.42), (1.16, .12, 2.15), "3f7f86", bevel=.05); ball((.4, -2.89, 1.35), .08, G, seg=8)
    ball((0, -2.87, 2.0), (.24, .05, .24), "ffd978", seg=10, glow=True); box((0, -3.0, .16), (1.7, .6, .22), "8b8680", bevel=.06)
    for x in (-1.95, 1.95): _fenster(x, 2.6, -2.72); _kasten(x, 1.86, -2.72)
    _fenster(0, 5.2, -2.78, .8, .8, None); ecke((0, -3.0, 6.1), .6, (90, 0, 0))
    box((1.9, 1.2, 6.5), (.9, .9, 1.8), "8b8f98", bevel=.08); box((1.9, 1.2, 7.35), (1.08, 1.08, .2), "6f737c", bevel=.05)
    ball((-1.05, -3.05, 1.98 + .28), (.17, .13, .18), "e88a3a", seg=10)                    # Katze am Fenster
    for s in (-1, 1): cyl((-1.05 + s * .09, -3.05, 2.45), .06, .005, .12, "e88a3a", seg=4, bevel=0); ball((-1.05 + s * .06, -3.17, 2.29), .025, "221a1c", seg=6)
    done("haus_0", .32, .5)

def iglu():
    o = lathe([(3.98, -.3), (4.02, 0), (3.95, 1.0), (3.55, 2.1), (2.8, 3.1), (1.7, 3.85), (.6, 4.17), (0, 4.2)], lambda p: mix("b8d2ea", "f6fbff", p.z / 2.6), seg=28)
    for k, (r, z) in enumerate(((3.98, .95), (3.6, 2.0), (2.75, 3.12), (1.6, 3.9))): ring((0, 0, z), r + .02, .045, "9fc0de", seg=28)
    for k, (r0, z0, r1, z1, n) in enumerate(((4.02, 0, 3.98, .95, 12), (3.99, .95, 3.6, 2.0, 11), (3.6, 2.0, 2.75, 3.12, 9), (2.75, 3.12, 1.6, 3.9, 6))):
        for i in range(n):
            a = (i + (k % 2) * .5) * math.tau / n
            if abs(math.sin(a) + 1) > .12 or k > 1: tube([(math.cos(a) * r0, math.sin(a) * r0, z0), (math.cos(a) * (r0 + r1) * .515, math.sin(a) * (r0 + r1) * .515, (z0 + z1) / 2), (math.cos(a) * r1, math.sin(a) * r1, z1)], .04, "9fc0de", seg=4, res=2)
    lathe([(1.25, 0), (1.3, .08), (1.66, .1), (1.75, 0), (1.72, -1.6)], lambda p: mix("c4dcf0", "f6fbff", (p.z + .5) / 2.5), (0, -4.95, .55), (90, 0, 0), 20)
    cyl((0, -4.6, .55), 1.27, 1.27, .1, "ffb84a", (90, 0, 0), 20, 0, True)
    ball((0, .0, 4.1), (1.5, 1.4, .35), "ffffff", seg=14)
    for s in (-1, 1): ball((s * 1.9, -4.7, -.05), (.7, .6, .4), "ffffff", seg=10); tube([(s * 2.0, -4.6, .1), (s * 2.05, -4.6, 1.9)], .06, HO, seg=6, res=1); ball((s * 2.05, -4.6, 2.05), (.2, .2, .25), "ffd24a", seg=8, glow=True)
    for i in range(5): cyl((-1.2 + i * .6, -4.98, 2.08 - abs(i - 2) * .16), .01, .09, .5 - (i % 2) * .15, "bfe8ff", seg=6, bevel=0)      # Zapfen am Eingang
    ball((2.2, -3.0, 2.35), (.28, .14, .5), "6fb0e0", (30, 0, 35), 10); cyl((2.25, -3.05, 2.95), .3, .02, .3, "6fb0e0", (0, 180, 0), 4, 0)  # Fisch hängt zum Trocknen
    done("haus_1", .35, 1.0)

def vulkanhaus():
    box((0, 0, .35), (6.2, 5.6, 1.3), "4c3a40", bevel=.12); paint(box((0, 0, 2.4), (6.0, 5.4, 3.6), None, bevel=.1), grad("8a5c58", "b98078", .6, 3.4))
    for x, z, s in ((-2.7, .5, .4), (-1.4, .75, .32), (1.6, .45, .42), (2.6, .8, .3)): ball((x, -2.78, z), (s, .1, s * .6), "35282e", seg=8)
    grid(lambda u, v: ((u - .5) * 6.0 * (1 - v), -2.66, 4.1 + v * 2.85), 8, 4, "b0644a", .2); grid(lambda u, v: ((u - .5) * 6.0 * (1 - v), 2.66, 4.1 + v * 2.85), 2, 2, "8a4a34", .2)
    _dach("a8361e", d=6.6)
    for s in (-1, 1): tube([(s * 3.6, -3.32, 4.0), (0, -3.32, 7.15)], .15, "2f2226", seg=6, res=2); tube([(s * 2.7, -2.8, .1), (s * 2.95, -2.82, 1.6), (s * 2.6, -2.8, 2.6), (s * 2.85, -2.8, 3.8)], .05, "ff8a2a", seg=5, res=3, glow=True)
    box((0, -2.74, 4.12), (6.1, .18, .24), "2f2226", bevel=.05)
    box((0, -2.72, 1.42), (1.4, .14, 2.4), "2f2226", bevel=.05); box((0, -2.8, 1.42), (1.16, .12, 2.15), "c8322a", bevel=.05); ball((.4, -2.89, 1.35), .08, G, seg=8)
    for x in (-1.95, 1.95): _fenster(x, 2.6, -2.72, laden=None, rahmen="3a2a2e"); box((x, -2.88, 1.86), (1.5, .34, .3), "3a2a2e", bevel=.06); [cyl((x - .45 + i * .45, -2.94, 2.18), .13, .01, .42, ("ff7a1e", "ffc83a")[i % 2], seg=6, bevel=0, glow=True) for i in range(3)]
    lathe([(.7, 0), (.62, .2), (.5, 1.1), (.62, 1.5), (.5, 1.52), (.42, 1.3), (0, 1.28)], lambda p: "ffb03a" if math.hypot(p.x - 1.9, p.y - 1.2) < .45 else "4a3a42", (1.9, 1.2, 5.9), seg=12)
    ball((1.9, 1.2, 7.2), (.42, .42, .1), "ffb03a", seg=10, glow=True)
    cyl((0, -3.1, 5.4), .5, .62, .5, R, seg=14); cyl((0, -3.1, 5.66), .54, .54, .04, "ffd24a", seg=14, bevel=0, glow=True); tube([(0, -3.6, 5.5), (0, -4.0, 5.7)], .07, D, seg=6, res=1)     # Fonduetopf als Wirtshausschild
    done("haus_2", .32, .5)

def kuppel():
    lathe([(4.15, -.3), (4.15, .7), (4.0, .92), (3.78, .95), (3.7, 1.7), (3.25, 2.75), (2.4, 3.6), (1.2, 4.12), (0, 4.24)], lambda p: "7a84a4" if p.z < .93 else mix("b8c2d8", "eef2fa", (p.z - .8) / 2.4), seg=30)
    for i in range(10): a = i * math.tau / 10 + .31; ball((math.cos(a) * 4.13, math.sin(a) * 4.13, .3), .13, G, seg=8)
    for i in range(5): a = i * math.tau / 5 + .3; tube([(math.cos(a) * r, math.sin(a) * r, z) for r, z in ((3.78, 1.0), (3.6, 2.1), (2.75, 3.38), (1.3, 4.14), (.2, 4.28))], .07, "8a94b0", seg=6, res=3)
    box((0, -3.72, 1.2), (1.9, .6, 2.5), "8a94b0", bevel=.18); box((0, -3.98, 1.15), (1.35, .2, 2.0), "4a3a8a", bevel=.1); ball((0, -4.06, 1.6), (.38, .07, .38), "8df0ff", seg=12, glow=True)
    for s in (-1, 1): ball((s * 2.2, -2.65, 2.45), (.68, .5, .68), "7a84a4", (0, 0, s * 38), 14); ball((s * 2.3, -2.86, 2.5), (.52, .4, .52), "74f0ff", (0, 0, s * 38), 12, True)
    tube([(0, 0, 4.2), (0, 0, 6.0)], .06, "8a94b0", seg=6, res=1); ball((0, 0, 6.2), .25, "ff4a4a", seg=10, glow=True); lathe([(0, 0), (.4, .06), (.75, .25), (.72, .3), (.38, .14), (0, .08)], W, (.3, -.1, 5.1), (0, 55, 0), 14); ball((.62, -.1, 5.34), .09, "ff4a4a", seg=6, glow=True)
    rad_käse((-3.1, -3.1, -.05), .8, .6, "d99a2b", "ffe07a"); done("haus_3", .4, 1.0)

def wimpel():
    for x in (-17.5, 17.5):
        mast(x, 0, .3, 9.9, .27, .17, (HO, HL), 12, 8); lathe([(.46, -1.0), (.42, .1), (.29, .34)], HD, (x, 0, 0), seg=8); ball((x, 0, 10.05), .38, G, seg=10)
    h = lambda u: 7.9 + 2.0 * u * u
    tube([(u * 17.5 / 8, 0, h(u / 8)) for u in range(-8, 9)], .055, "fff6dc", seg=4, res=2)
    cs = ("e0412f", "ffd23a", "3b82c4", "4aa35a", "fff8ea")
    for i in range(25):
        u = (i - 12) / 12.5; z = h(u)
        if i == 12: ecke((0, -.05, z - .75), 1.5, (90, 0, 0)); continue
        o = grid(lambda a, v: (u * 17.5 + (a - .5) * 1.0 * (1 - v) ** .8, .1 * math.sin(v * 3 + i), z - .02 - v * 1.12), 2, 3, cs[i % 5], .09)
    done("wimpel", 0)

def boost():
    box((0, 0, 0), (4.6, 5.0, .1), "23344f", bevel=.045, seg=2)
    for s in (-1, 1): box((s * 2.14, 0, .05), (.2, 4.6, .1), "3f5f8c", bevel=.04); [ball((s * 2.14, -1.9 + i * .95, .1), (.075, .075, .04), "fff27a", seg=6, glow=True) for i in range(5)]
    for i, c in enumerate(("1fd8ff", "62f4ff", "d8ffff")):
        y0 = -1.95 + i * 1.5
        me = grid(lambda u, v: ((u - .5) * 3.6, y0 + (1 - abs(u - .5) * 2) * 1.05 + v * (.75 - .12 * abs(u - .5) * 2), .085), 8, 1, c, .07, True)
    done("boost", 0)

def pfuetzen():
    pfuetze(2.75, [(.35, .05, "6b4c30", 0), (.72, .035, "5c4128", 0), (.92, .05, "6b4c30", 0), (1.0, .02, "7d5a3a", 0), (1.08, -.12, "7d5a3a", 0)], seed=3)
    for x, y, r in ((.9, -.5, .42), (-.9, .6, .3), (.1, 1.3, .22), (-1.2, -.9, .2)): pfuetze(r, [(.6, .13, "9a7450", 0), (1, .05, "77563a", 0)], 12, seed=int(r * 90), p=(x, y))
    for x, y, r in ((3.0, 1.0, .3), (-2.6, -1.9, .36), (2.2, -2.3, .24), (-3.0, .9, .2)): ball((x, y, 0), (r, r * .85, .09), "6b4c30", seg=10)
    ball((-.3, -.2, .1), .2, "8a6644", seg=10); ball((-.36, -.27, .24), .04, "d8b890", seg=6)      # Blase
    done("matsch", 0)
    pfuetze(2.45, [(.3, .06, "fff0a0", 1), (.62, .05, "ffc83a", 1), (.9, .04, "ff7a14", 1), (1.02, .06, "d8420e", 1)], seed=5, amp=.08)
    rnd = random.Random(4)
    for i in range(15): a = i * math.tau / 15; r = 2.62 + .25 * rnd.random(); s = .36 + .2 * rnd.random(); ball((math.cos(a) * r, math.sin(a) * r, .02), (s, s * .8, .2 + .16 * rnd.random()), ("3a2a30", "4a363e")[i % 2], (0, 0, i * 50), 7)
    for x, y, r in ((.6, -.8, .3), (-.9, .4, .24), (.9, .9, .18)): ball((x, y, .08), (r, r, r * .6), "ffe27a", seg=10, glow=True)
    done("lava", 0)
    pfuetze(3.45, [(.4, .05, "bdeeff", 0), (.75, .05, "9adcf8", 0), (.9, .045, "74c4ee", 0), (.95, .1, "ffffff", 0), (1.03, .09, "f2faff", 0), (1.1, -.15, "dcecf8", 0)], 36, 1.36, 8, .07)
    for i in range(5): box((-1.7 + i * .8, (i % 2) * 1.8 - .8, .06), (.09, 1.8 - (i % 3) * .5, .03), "f4fdff", (0, 0, -24 + (i % 2) * 9), bevel=0)
    ball((.3, -1.0, .055), (.62, .3, .025), "ff9a4a", (0, 0, 25), 10); cyl((-.42, -1.33, .055), .3, .3, .03, "ff9a4a", (0, 0, 85), 3, 0); ball((.62, -.8, .08), (.09, .09, .02), "fffdf6", seg=8); ball((.64, -.8, .095), (.045, .045, .02), D, seg=6)    # eingefrorener Fisch
    done("eis", 0)

def trampolin():
    for i in range(12):
        a0, a1 = i * math.tau / 12, (i + 1) * math.tau / 12
        tube([(math.cos(a0 + (a1 - a0) * k / 3) * 2.32, math.sin(a0 + (a1 - a0) * k / 3) * 2.32, .27) for k in range(4)], .24, ("ff4ab4", "ffe0f2")[i % 2], seg=8, res=2, glow=i % 2 == 0)
    lathe([(0, .24), (.7, .2), (1.6, .22), (2.2, .27)], lambda p: mix("4a3a8a", "2f2260", math.hypot(p.x, p.y) / 2), seg=24)
    ring((0, 0, .25), 1.35, .07, "7dfff0", seg=24, glow=True)
    for s in (-1, 1): ball((s * .42, .28, .24), (.16, .24, .05), "7dfff0", seg=10, glow=True)                 # lacht den Springer an
    tube([(math.cos(math.radians(a)) * .8, math.sin(math.radians(a)) * .75, .25) for a in (200, 235, 270, 305, 340)], .075, "7dfff0", seg=6, res=3, glow=True)
    for i in range(6): a = i * math.tau / 6 + .26; tube([(math.cos(a) * 2.34, math.sin(a) * 2.34, .15), (math.cos(a) * 2.4, math.sin(a) * 2.4, -.3)], .1, "cfd6de", seg=6, res=1)
    done("trampolin", 0)

def schlund():
    lathe([(1.62, -.15), (1.5, .1), (1.18, .4), (1.02, .56), (.86, .56), (.78, .42)], lambda p: mix("d8d8d8", "ffffff", p.z + .3), seg=14)
    for i in range(6): a = i * 1.05; ball((math.cos(a) * 1.42, math.sin(a) * 1.42, .02), (.36, .3, .26), "e4e4e4", (0, 0, i * 40), 7)
    done("schlund_tint", .3, .5); cyl((0, 0, .47), .86, .86, .06, "ffcc40", seg=14, bevel=0, glow=True)
    for i in range(3): a = i * 2.1 + .6; tube([(math.cos(a) * .85, math.sin(a) * .85, .56), (math.cos(a) * 1.08, math.sin(a) * 1.08, .53), (math.cos(a + .1) * 1.36, math.sin(a + .1) * 1.36, .25)], [.13, .12, .16], "ff9a2a", seg=6, res=3, glow=True)
    done("schlund", 0)

def geysir():
    lathe([(.62, 0), (.44, .5), (.42, 2.0), (.5, 3.4), (.72, 4.4), (1.05, 5.1), (1.1, 5.55), (.85, 5.95), (.4, 6.2), (0, 6.25)], lambda p: mix("ff9a1e", "fff0a0", p.z / 6), seg=16, glow=True)
    for i in range(7):
        a = i * math.tau / 7; r = 1.15 + .2 * (i % 2); z = 4.75 - (i % 3) * .35
        tube([(math.cos(a) * .7, math.sin(a) * .7, 5.5), (math.cos(a) * r, math.sin(a) * r, 5.45), (math.cos(a) * (r + .12), math.sin(a) * (r + .12), z)], [.32, .27, .2], "ffd24a", seg=8, res=3, glow=True)
    for i in range(3): a = i * 2.1; tube([(math.cos(a + k * .6) * .5, math.sin(a + k * .6) * .5, .4 + k * 1.1) for k in range(4)], [.12, .1, .09, .06], "ffe88a", seg=6, res=3, glow=True)
    done("geysir", 0)

def saeule():
    for r0, r1, h, x, y, z, c, rz in ((.98, .9, 1.3, 0, 0, .5, "4a3a42", 0), (.88, .8, 1.15, .02, .03, 1.75, "54424c", 14), (.76, .52, 1.15, .06, 0, 2.95, "5e4a54", 34)):
        cyl((x, y, z), r0, r1, h, c, (0, 0, rz), 7, .1)
    for r, z in ((.86, 1.16), (.76, 2.34)): cyl((.01, .02, z), r, r, .14, "ff7a1e", seg=10, bevel=.03, glow=True)
    for s in (-1, 1): ball((s * .3 + .03, -.68, 2.0), (.17, .14, .13), "ffc83a", (0, s * 20, 0), 8, True); box((s * .31 + .03, -.75, 2.2), (.44, .2, .12), "33262c", (0, s * 20, 0), .04)
    ball((.03, -.76, 1.62), (.34, .1, .11), "ff8a1e", seg=10, glow=True); [box((.03 + dx, -.86, 1.67), (.09, .06, .11), "5e4a54", bevel=.02) for dx in (-.17, 0, .17)]
    for i in range(5): a = i * 1.26 + .4; ball((math.cos(a) * .92, math.sin(a) * .92, -.05), (.28, .24, .2), "3a2c33", seg=7)
    done("saeule", .45)

def traktor():
    T = "d8402e"
    box((0, -.95, 1.42), (1.05, 1.75, .85), T, bevel=.2, seg=3); box((0, .75, 1.12), (1.4, 1.5, .42), "a82c22", bevel=.12); box((0, -.6, .85), (.6, 2.2, .4), D, bevel=.08)
    for s in (-1, 1): box((s * .92, .8, 2.06), (.52, 1.5, .14), T, bevel=.07); box((s * .92, .1, 1.72), (.52, .14, .75), T, (-12, 0, 0), .07)
    for s in (-1, 1):
        for r, w, y, x in ((1.0, .46, .8, 1.0), (.6, .36, -1.3, .86)):
            lathe([(0, -.1), (r * .5, -.1), (r * .56, .12 * r), (r * .9, .2 * r + .06), (r, .1), (r, -.1), (r * .9, -.24 * r - .02), (0, -.24 * r - .02)], None, (x * s, y, r), (0, 90 * s, 0), 18); o = bpy.context.object
            paint(o, lambda p: "2b2628" if math.hypot(p.y - y, p.z - r) > r * .53 else "ffd23a"); ball((x * s + s * .02, y, r), (.12, r * .2, r * .2), "e8a01e", seg=8)
            for k in range(9): a = k * math.tau / 9; box((x * s, y + math.cos(a) * r * .97, r + math.sin(a) * r * .97), (w, r * .16, r * .12), "3c3436", (math.degrees(a) - 90, 0, 0), .02)
    augen(0, -1.78, 1.55, .21, .27, (0, .1)); box((0, -1.82, 1.18), (.72, .12, .16), "ffe8b0", bevel=.05); [box((x, -1.89, 1.18), (.035, .03, .16), D, bevel=0) for x in (-.2, 0, .2)]
    for x in (-.68, .68):
        for y in (.05, 1.35): cyl((x, y, 2.35), .055, .055, 1.35, D, seg=6, bevel=0)
    box((0, .7, 3.0), (1.62, 1.62, .13), C, bevel=.06); box((0, .7, 3.045), (.5, 1.64, .06), T, bevel=.02)
    lathe([(.09, 0), (.1, .5), (.14, .55), (.13, .85), (.07, .86)], D, (.34, -1.2, 1.8), seg=8)
    ball((0, .78, 1.9), (.34, .28, .42), "3f6fb8", seg=12); ball((0, .72, 2.4), (.27, .26, .28), "f2c39a", seg=12); augen(0, .5, 2.44, .06, .09); ball((0, .46, 2.35), (.07, .07, .06), "e89a7a", seg=8); tube([(-.14, .47, 2.28), (0, .43, 2.24), (.14, .47, 2.28)], .035, "8a5a34", seg=6, res=2)
    lathe([(.4, 0), (.42, .03), (.24, .07), (.22, .24), (0, .27)], "ffe27a", (0, .74, 2.56), seg=14); ring((0, .2, 1.95), .22, .035, D, (60, 0, 0), 12)
    for s in (-1, 1): tube([(s * .3, .68, 2.05), (s * .4, .4, 1.95), (s * .2, .24, 1.98)], .08, "3f6fb8", seg=6, res=2)
    done("traktor", .45)

def zapfen():
    for p, r, h, rot, a, b in (((0, 0, 1.95), .78, 4.55, (-4, 0, 3), "4fb4ee", "d8f6ff"), ((.72, -.2, 1.25), .5, 2.95, (0, 14, 30), "6cc4f4", "ecfbff"), ((-.68, -.25, 1.08), .48, 2.5, (0, -16, 10), "5cbcf0", "e0f8ff"), ((.08, -.78, .68), .36, 1.7, (-18, 0, 0), "8ad4f8", "ffffff"), ((-.2, .75, .9), .42, 2.1, (16, 6, 0), "5cbcf0", "e0f8ff")):
        o = cyl(p, r, r * .13, h, None, tuple(-x if k == 2 else x for k, x in enumerate(rot)), 6, .06); pick(o); paint(o, grad(a, b, -.1, p[2] + h * .5))
    pfuetze(1.12, [(.5, .36, "ffffff", 0), (.85, .26, "f4faff", 0), (1.0, .06, "d4e6f6", 0), (1.06, -.38, "c4daee", 0)], 18, 1, 4, .1)
    done("zapfen", .3)

def meteor():
    o = blob([ball((0, 0, .95), (1.4, 1.3, 1.25), None), ball((.55, -.3, 1.5), (.75, .7, .6), None), ball((-.6, .1, .75), (.8, .8, .8), None), ball((.2, .5, 1.7), (.6, .6, .55), None)], "6a5a78", .13, 4, 900)
    rnd = random.Random(2); cr = [(Vector(p).normalized(), s) for p, s in (((.7, -.7, .55), .3), ((-.7, -.75, .2), .36), ((.05, -.95, -.05), .27), ((.1, -.45, .9), .26), ((-.55, -.5, .75), .2), ((.9, .3, .2), .3), ((-.9, .5, .2), .3), ((.2, .9, .3), .34))]
    ce = Vector((0, 0, .95))
    for v in o.data.vertices:
        d = (v.co - ce).normalized(); k = min((d - c).length / s for c, s in cr); v.co += (v.co - ce) * (-.14 * max(0, 1 - k) + .05 * math.exp(-((k - 1.15) * 4) ** 2))
    paint(o, "6a5a78"); a = o.data.color_attributes["Col"]
    for l in o.data.loops:
        d = (o.data.vertices[l.vertex_index].co - ce).normalized(); k = min((d - c).length / s for c, s in cr)
        a.data[l.index].color = rgb("ffd23a", True) if k < .45 else rgb("ff7a1e", True) if k < .85 else rgb(mix("4a3c58", "7e6c90", d.z * .5 + .5))
    pfuetze(2.45, [(.66, .02, "a8904a", 0), (.76, .3, "e2c678", 0), (.88, .3, "d8ba68", 0), (1.0, -.2, "c4a554", 0)], 26, 1, 6, .06)
    for x, y, h, c in ((-.5, .1, 1.0, "ff8a1e"), (0, .2, 1.25, "ffc83a"), (.5, .1, .9, "ff8a1e"), (.2, .5, .8, "ffa52a")): tube([(x, y, 1.95), (x * 1.15, y + .08, 2.2 + h * .3), (x * .8 + .08, y + .2, 1.9 + h)], [.26, .2, .02], c, seg=6, res=3, glow=True)
    done("meteor", .4)

def brocken():
    o = ball((0, 0, 0), 3.05, None, seg=20); rnd = random.Random(3)
    ds = [Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1))).normalized() for _ in range(9)]; hs = [Vector(d).normalized() for d in ((1, .4, .3), (-.8, .7, .2), (.1, -.6, .9), (-.3, .2, -1), (.4, .9, -.5), (-.6, -.7, -.3), (.7, -.7, .1), (-.2, .1, 1))]
    for v in o.data.vertices: d = v.co.normalized(); v.co *= 1 + .06 * sum(math.exp(-(d - c).length_squared * 6) for c in ds)
    for i, h in enumerate(hs):
        r = .62 + .2 * (i % 3); c = ball(h * 3.25, r, None, seg=12); mod(o, "BOOLEAN", operation="DIFFERENCE", object=c, solver="EXACT"); bpy.data.objects.remove(c)
    mod(o, "TRIANGULATE"); pick(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    paint(o, lambda p: "ffffff"); a = o.data.color_attributes["Col"]
    for poly in o.data.polygons:
        inn = any(all(abs((o.data.vertices[v].co - h * 3.25).length - .62 - .2 * (i % 3)) < .05 for v in poly.vertices) for i, h in enumerate(hs))
        for li in poly.loop_indices: a.data[li].color = rgb(mix("b88a5a", "e8c89a", (o.data.vertices[o.data.loops[li].vertex_index].co.length - 2.4) / .7) if inn else "ffffff")
    done("brocken_tint", 0)

def markt():
    box((0, 0, .62), (3.9, 1.5, 1.15), "b97a48", bevel=.08); [box((-1.6 + i * .8, -.78, .6), (.72, .1, 1.0), HL if i % 2 else "a86f3c", bevel=.04) for i in range(5)]
    box((0, -.05, 1.24), (4.3, 1.8, .16), "e2b87e", bevel=.06)
    for x in (-1.9, 1.9): cyl((x, .7, 1.75), .13, .11, 3.5, HO, seg=8); cyl((x, -.95, 2.7), .07, .07, 1.0, HO, (-35, 0, 0), 6, 0)
    rad_käse((-1.4, -.1, 1.32), .5, .4, "e0412f", "ffd25a"); rad_käse((-1.4, -.1, 1.72), .4, .34, "d99a2b", "ffe9a0"); rad_käse((-1.35, -.1, 2.06), .28, .26, "4f74b8", "fbf3d9", seg=12)
    ecke((-.35, -.2, 1.5), .75, (0, 0, 15)); ecke((.5, -.1, 1.48), .65, (0, 0, -25), "a81f1f", "ff9a2e"); box((1.35, -.05, 1.44), (.8, .8, .24), HO, bevel=.05); [ball((1.15 + (i % 2) * .4, -.25 + i // 2 * .38, 1.62), .19, ("e8402c", "8fcf4a")[i % 2], seg=8) for i in range(4)]
    def st(i, col):
        x = (i - 3) * .66
        def f(u, v):
            b = .06 * math.sin(math.pi * u)
            if v <= .8: t = 1 - v / .8 * 2; return (x + (u - .5) * .66, -.2 + t * 1.38, 3.42 + t * .3 + b)
            k = (v - .8) / .2; return (x + (u - .5) * .66, -1.6 - .03 * k, 3.12 + b - k * (.15 + .16 * math.sin(math.pi * u)))
        grid(f, 4, 7, col, .06)
    for i in (1, 3, 5): st(i, C)
    done("markt", .45)
    for i in (0, 2, 4, 6): st(i, "ffffff")
    done("markt_tuch", 0)

def ziel():
    """Zielbogen quer über das Tal, Mitte in der Piste, Pfosten bei x = +-15.2"""
    for s in (-1, 1):
        x = s * 15.2
        for k in range(4): rad_käse((x, 0, -1.6 + k * 1.75), 1.45 - k * .1, 1.75, ("e0412f", "d99a2b", "4f74b8", "e0412f")[k], "ffe07a", seg=20)
        mast(x, 0, 5.3, 9.1, .42, .34, ("e0412f", C), 7); ball((x, 0, 9.35), .5, G, seg=12)
        paintf(grid(lambda u, v: (x + s * (.3 + 2.6 * u), .3 * u ** .7 * math.sin(u * 8 + v), 7.65 + v * 1.5 - .15 * u * u), 6, 4, None, .06), lambda p: "2f2a30" if (int((p.x - x) * s / .434 + .3) + int((p.z - 7.6) / .375)) % 2 else W)
    def f(u, v): return ((u - .5) * 29.6, 0, 6.35 + v * 2.2 + 1.3 * math.sin(math.pi * u) - .0)
    grid(f, 32, 4, C, .5); o = bpy.context.object; a = o.data.color_attributes["Col"]
    for poly in o.data.polygons:
        u = (poly.center.x + 14.8) / 29.6; v = (poly.center.z - 6.35 - 1.3 * math.sin(math.pi * u)) / 2.2; edge = v < .25 or v > .75
        k = int(u * 32) + (0 if v < .5 else 1); col = "2f2a30" if edge and k % 2 else W if edge else "e0412f"
        for li in poly.loop_indices: a.data[li].color = rgb(col)
    schrift("Z I E L", 1.5, (0, -.3, 8.72), W, .08); schrift("Z I E L", 1.5, (0, .3, 8.72), W, .08, (90, 0, 180))
    for s in (-1, 1): ecke((s * 4.4, -.35, 8.45), 1.5, (90, 0, s * -8)); augen(s * 9.6, -.3, 7.95, .5, .5, (s * -.25, -.25))
    done("ziel", 0)

if __name__ == "__main__":
    reset()
    only = sys.argv[1:]
    stand(); kiste(); fahne(); kegel(); gate(); coin(); _schild("3fae4a", "pfeil_gut", False); _schild("e0412f", "pfeil_boese", True); ring_(); flagge(); haus(); iglu(); vulkanhaus(); kuppel()
    wimpel(); boost(); pfuetzen(); trampolin(); schlund(); geysir(); saeule(); traktor(); zapfen(); meteor(); brocken(); markt(); ziel()
    export("strecke", DONE)
    pack("strecke")
