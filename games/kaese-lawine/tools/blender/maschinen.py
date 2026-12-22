"""Maschinen der Fabrik: models/maschinen.glb, ein Netz pro starrem Teil (scripts/works.gd). Was sich bewegt, ist ein eigenes Teil. Aufruf: python maschinen.py"""
from bau import *
from blick import G, smile
RAIL, GREY = "ffd84e", "565266"

def presse():
    """Dampfpresse, Ursprung Boden Mitte, Gesicht nach -z im Spiel. Band läuft unter dem Stempel durch"""
    f = [bx(G(0, .3, 0), (2.7, 2.2, .5), "8a8078", .14), bx(G(0, .56, 0), (2.4, 1.95, .14), "a39a8e", .05)]
    for x in (-.98, .98):
        for z in (-.78, .78): f += [cy(G(x, 1.75, z), .17, .15, 2.6, "9aa7b6", seg=10), ring(G(x, .68, z), .2, .06, GOLD, seg=10), ring(G(x, 2.72, z), .2, .06, GOLD, seg=10)]
    part("presse_fuss", f, floor=True)
    # Kopf: Ursprung y = 3.3. Gesicht zunächst nach +z gebaut, dann gedreht
    b = bx(G(0, 0, 0), (2.7, 2.15, 1.15), None, .34, seg=2); grad(b, "98241c", "e04434", -.5, .5)
    h = [b, bx(G(0, -.48, 0), (2.8, 2.25, .2), GOLD, .08), [ball(G(sx * 1.18, .1 + .28 * sy, 1.0), .07, GOLD, seg=6) for sx in (-1, 1) for sy in (-1, 1)]]
    for s in (-1, 1): h += [eye(G(s * .45, .2, 1.02), .34, (-s * .15, -.45), 14, lid="b02c22"), bx(G(s * .47, .72, 1.06), (.62, .16, .15), "5a1a14", .05, (0, s * 14, 0)), ball(G(s * .95, -.12, .98), (.22, .1, .15), "ff8a70", seg=8)]
    h += [bx(G(0, -.24, 1.04), (1.0, .16, .26), "4a1410", .07), [bx(G(x, -.2, 1.11), (.19, .08, .14), "fff6e0", .03) for x in (-.33, -.11, .11, .33)]]
    h += [grad(lathe([(0, .5), (.55, .5), (.62, .7), (1.0, 1.3), (1.08, 1.32), (1.08, 1.42), (.94, 1.42), (.9, 1.3), (0, 1.22)], None, seg=16), "8493a3", "ccd6e0", .5, 1.3), blob([ball((x, y, 1.32), .42, None) for x, y in ((-.3, 0), (.25, .25), (.2, -.3))], "fdfaf0", .12, 2, 120)]
    h += [lathe([(.2, 0), (.2, 1.15), (.36, 1.6), (.38, 1.78), (.3, 1.82), (.24, 1.6), (0, 1.5)], "4a4048", G(.98, .45, -.25), seg=12), ring(G(.98, 1.35, -.25), .24, .05, GOLD, seg=10)]
    h += [cy(G(-1.42, .1, .3), .26, .26, .14, CREAM, (0, 90, 0), 12), ring(G(-1.48, .1, .3), .27, .05, GOLD, (0, 90, 0), 12), bx(G(-1.52, .16, .34), (.04, .05, .2), RED, 0, (40, 0, 0))]
    o = join(*flat(h)); o.rotation_euler = (0, 0, math.pi); part("presse_kopf", o, dist=.5)
    s = [cy(G(0, 2.6, 0), .26, .26, 1.3, "d8e0e8", seg=10), ring(G(0, 2.14, 0), .32, .1, RED, seg=12), cy(G(0, 1.98, 0), .8, .98, .36, GOLD, seg=18, bevel=.1), [bx(G(math.cos(a) * .55, 2.18, math.sin(a) * .55), (.5, .14, .12), "e8a820", .04, (0, 0, -math.degrees(a))) for a in (0, 2.1, 4.2)]]
    part("presse_stempel", s, dist=.4)
    r = [ring((0, 0, 0), .86, .13, "4a4048", (0, 90, 0), 18), cy((0, 0, 0), .2, .2, .34, GOLD, (0, 90, 0), 8)] + [bx((0, 0, 0), (.1, .16, 1.65), RAIL, .04, (i * 60, 0, 0)) for i in range(3)] + [ball((.12, .62, 0), .13, RED, seg=8)]
    part("schwungrad", r, dist=.3)

def stempel():
    """Stempelgerüst über dem Band (Band läuft in x), T1 = Lack. Gesicht nach -z"""
    g = [[bx(G(0, 1.55, s), (.52, .32, 3.1), T1, .1) for s in (-1.02, 1.02)], [bx(G(0, .12, s), (.8, .5, .24), "6b6470", .08) for s in (-1.02, 1.02)], bx(G(0, 3.35, 0), (1.35, 2.55, 1.05), T1, .28, seg=2), bx(G(0, 3.95, 0), (1.55, 2.75, .22), CREAM, .1)]
    f = [bx(G(0, 3.35, 1.27), (.95, .1, .66), "2c2c40", .1)] + [cy(G(s * .23, 3.42, 1.33), .15, .15, .06, "ffe28a", (90, 0, 0), 8, .01, True) for s in (-1, 1)] + [bx(G(0, 3.12, 1.33), (.46, .06, .09), "ffe28a", 0, glow=True)]
    o = join(*f); o.rotation_euler = (0, 0, math.pi); part("stempel_geruest", g, o, floor=True)
    k = [cy(G(0, 2.55, 0), .15, .15, 1.3, "d8e0e8", seg=8), cy(G(0, 2.1, 0), .5, .56, .3, RED, seg=12, bevel=.1), cy(G(0, 1.94, 0), .46, .46, .08, "8a2018", seg=12, bevel=.02)]
    part("stempel_kolben", k, k=.4)

def wachs():
    """Wachsbad mit drei Walzen, Band in x"""
    g = [[bx(G(0, 1.0, s), (3.5, .24, 2.0), "9aa7b6", .09) for s in (-1.02, 1.02)], bx(G(0, 2.78, 0), (3.75, 2.45, .5), "c03038", .18, seg=2), bx(G(0, 2.5, 0), (3.85, 2.55, .12), GOLD, .05)]
    for i in range(3):
        x = (i - 1) * 1.1; g += [lathe([(0, 0), (.36, 0), (.34, .3), (.18, .5), (.13, .85), (.0, .92)], "e85a5a", G(x, 3.0, 0), seg=8)]
        g += [bx(G(x - .3, 2.2, -1.14), (.18, .1, .4), "ff6a6a", 0), bx(G(x + .15, 2.05, -1.14), (.2, .1, .66), "ff6a6a", 0), cy(G(x, 1.95, -1.13), .16, .16, .1, GOLD, (90, 0, 0), 6, 0)] if i != 1 else [cy(G(x, 1.95, -1.13), .16, .16, .1, GOLD, (90, 0, 0), 6, 0)]
    part("wachsbad", g, floor=True, dist=.4)
    w = [cy((0, 0, 0), .42, .42, 1.8, "f06060", (90, 0, 0), 8, .06)] + [bx((math.cos(a) * .45, 0, math.sin(a) * .45), (.18, 1.7, .16), "ffd0c0", 0, (0, -math.degrees(a), 0)) for a in (i * TAU / 6 for i in range(6))]
    part("walze", w, k=.4, dist=.2)

def packer():
    """Packmaschine als riesiges Geschenk mit Gesicht (nach -z), Band läuft in x hindurch. T1 = Papier"""
    g = [bx(G(0, 2.6, 0), (3.4, 2.35, 1.7), T1, .3, seg=2), [bx(G(0, .95, s), (3.4, .32, 1.8), shade(.85, T1), .1) for s in (-1.02, 1.02)], bx(G(0, 2.6, 0), (.56, 2.45, 1.78), RED, .08), bx(G(0, 2.6, 0), (3.48, .5, 1.78), RED, .08)]
    for s in (-1, 1):
        g += [bx(G(s * 1.7, 1.42, 0), (.16, 1.75, .85), "2c2430", .05), [bx(G(s * 1.8, 1.52, z), (.05, .3, .6), "7a7088", 0) for z in (-.5, 0, .5)]]
        g += [ball(G(s * .55, 3.92, 0), (.58, .34, .4), RED, (0, -s * 18, 0), 8), ball(G(s * .62, 3.92, -.1), (.3, .3, .2), "8a2018", (0, -s * 18, 0), 6), bx(G(s * .5, 3.52, -.5), (.3, .7, .1), RED, .04, (0, 0, s * 25))]
    g += [ball(G(0, 3.85, 0), .28, "a02820", seg=6)]
    f = join(*flat([eye(G(s * .85, 2.75, 1.2), .3, (-s * .3, -.2), 8) for s in (-1, 1)])); f.rotation_euler = (0, 0, math.pi); g.append(f)
    part("packer", g, floor=True, dist=.6)

def trichter():
    b = [[cy(G(x, 1.15, z), .13, .11, 2.3, "9aa7b6", seg=6) for x in (-.72, .72) for z in (-.72, .72)], grad(lathe([(0, 1.75), (.45, 1.75), (.5, 1.95), (.62, 2.3), (1.4, 3.25), (1.52, 3.3), (1.52, 3.48), (1.32, 3.48), (1.28, 3.3), (0, 3.28)], None, seg=12), "2a62a8", "5aa8ec", 1.8, 3.3), ring(G(0, 3.48, 0), 1.44, .09, CREAM, seg=12), bx(G(0, 1.35, 0), (1.15, 1.15, 1.0), "2f6cb0", .14)]
    b += [ball(G(math.cos(a) * .7, 3.26, math.sin(a) * .7), .34, "fdfaf0", seg=6) for a in (0, 2.1, 4.2)] + [ball(G(0, 3.32, 0), .42, "fdfaf0", seg=8)]
    part("trichter", b, floor=True, dist=.5)
    r = [bx(G(0, 3.62, 0), (2.3, .2, .14), RAIL, .05, (0, 0, i * 60)) for i in range(3)] + [cy(G(0, 3.7, 0), .22, .22, .3, RED, seg=8)]
    part("ruehrer", r, k=.3)

def arm():
    """Greifarm, T1 = Lack, greift nach +z (Spiel)"""
    part("arm_sockel", cy(G(0, .25, 0), .68, .5, .5, GREY, seg=14, bevel=.1), [ball(G(math.cos(a) * .52, .42, math.sin(a) * .52), .07, GOLD, seg=6) for a in (0, 1.57, 3.14, 4.71)], floor=True)
    a = [cy(G(0, .78, 0), .46, .42, .56, T1, seg=12, bevel=.1), tube([G(0, .95, 0), G(0, 1.9, .2), G(0, 2.9, .7)], [.3, .26, .22], T1, 8, 3), ball(G(0, 2.9, .7), .34, GREY, seg=10), cy(G(0, 2.9, .7), .18, .18, .74, GOLD, (0, 90, 0), 8), tube([G(0, 2.9, .7), G(0, 2.95, 1.5), G(0, 2.6, 2.2)], [.22, .2, .16], T1, 8, 3)]
    a += [tube([G(.28, 1.1, 0), G(.42, 2.0, -.15), G(.3, 2.85, .5)], .05, DARK, 4, 3), cy(G(0, 2.42, 2.2), .2, .24, .36, GREY, seg=10), bx(G(0, 2.2, 2.2), (1.05, .34, .16), "9aa7b6", .06)]
    for s in (-1, 1): a += [tube([G(s * .46, 2.18, 2.2), G(s * .56, 1.9, 2.2), G(s * .46, 1.58, 2.2)], .08, "9aa7b6", 6, 2), eye(G(s * .17, 3.12, .98), .15, seg=8)]
    part("arm", a, dist=.5)

def hamsterrad():
    r = [ring((0, s * .42, 0), 1.4, .08, RAIL, (90, 0, 0), 20) for s in (-1, 1)] + [bx((math.cos(a) * 1.4, 0, math.sin(a) * 1.4), (.1, .84, .3), "b07c48", 0, (0, -math.degrees(a), 0)) for a in (i * TAU / 14 for i in range(14))]
    r += [bx((0, -.44, 0), (2.75, .07, .1), "9aa7b6", 0, (0, i * 60, 0)) for i in range(3)] + [cy((0, -.46, 0), .2, .2, .16, RED, (90, 0, 0), 8)]
    part("hamsterrad", r, k=.35, dist=.3)

def leitung():
    # Pumpe mit Gesicht auf dem Scheitel, Handrad dreht sich; Schauglas-Fuss und -Haube
    p = [ball((0, 0, 0), .5, "aab7c6", seg=14), ring((0, 0, 0), .5, .07, GOLD, seg=14), cy((0, 0, .5), .1, .1, .5, "8b98a8", seg=6)]
    f = join(*flat([eye(G(s * .18, .12, .42), .14, seg=8, yaw=s * 14) for s in (-1, 1)] + [smile((0, -.1, .49), .14, .08, .03)])); f.rotation_euler = (0, 0, math.pi); part("pumpe", p, f, dist=.3)
    part("handrad", ring((0, 0, 0), .44, .08, RED, seg=16), cy((0, 0, 0), .12, .12, .16, GOLD, seg=8), [bx((0, 0, 0), (.84, .09, .08), RED, .03, (0, 0, i * 60)) for i in range(3)], k=.3)
    part("glasfuss", cy(G(0, .15, 0), .88, .78, .3, "5a4a48", seg=16, bevel=.08), ring(G(0, .32, 0), .68, .07, GOLD, seg=16), floor=True)
    h = [ring(G(0, 2.28, 0), .68, .08, GOLD, seg=16), lathe([(0, 2.28), (.74, 2.28), (.78, 2.42), (.5, 2.72), (.28, 2.85), (.26, 3.0), (0, 3.0)], "b8c4d0", seg=16)] + [cy(G(math.cos(a) * .74, 1.3, math.sin(a) * .74), .055, .055, 2.0, GOLD, seg=6) for a in (.8, 2.37, 3.94, 5.5)] + [bx(G(.0, .55 + i * .35, -.66), (.24 if i % 2 else .38, .05, .05), DARK, 0) for i in range(5)]
    part("glashaube", h, k=.3)

def senn():
    """Rührkranz um den Kessel, Ursprung = Kesselmitte. Steg und Galgen stehen, Drehkreuz dreht sich"""
    g = []
    for i in range(12):
        a = i * TAU / 12; g.append(bx((math.cos(a) * 1.68, math.sin(a) * 1.68, .8), (.76, .9, .14), ("b07c48", "c08a54")[i % 2], .04, (0, 0, math.degrees(a))))
        if i % 2: g.append(cy((math.cos(a) * 1.92, math.sin(a) * 1.92, .37), .1, .08, .74, HOLZ, seg=6))
    for s in (-1, 1): g += [cy(G(s * 2.1, 1.75, 0), .16, .12, 3.5, CREAM, seg=8), ball(G(s * 2.1, 3.72, 0), .17, GOLD, seg=8), tube([G(s * 2.1, 2.7, 0), G(s * 1.9, 3.2, 0), G(s * 1.4, 3.4, 0)], .07, HOLZ, 6, 2)]
    g += [bx(G(0, 3.5, 0), (4.6, .3, .26), CREAM, .1), [ring((math.cos(a) * 2.02, math.sin(a) * 2.02, .82), .07, .03, GOLD, seg=6) for a in (.26, 1.8, 3.4, 5.0)]]
    part("senn_steg", g, floor=True, dist=.4)
    d = [cy(G(0, 2.2, 0), .11, .11, 2.6, "aab7c6", seg=8), bx(G(0, 1.52, 0), (1.7, .12, .44), "b07c48", .05), bx(G(0, 1.52, 0), (.12, 1.7, .44), "a06c3c", .05), ring(G(0, 1.68, 0), .3, .09, RED, seg=12)]
    part("senn_kreuz", d, k=.35)

def band():
    # Bandkopf: Umlenkrolle am Ende, Band läuft in z (Spiel), Breite 1 -> wird gestreckt. T1 = Holm
    b = [cyl((0, 0, -.12), .19, .19, 1.0, "3a3644", (0, 90, 0), 8, 0), [cy((s * .55, 0, -.05), .28, .28, .15, T1, (0, 90, 0), 8, .05) for s in (-1, 1)]]
    part("bandkopf", b, k=.3, dist=.2)
    # Aufzugdach und Korb, T1 = Lack
    part("aufzugdach", bx(G(0, .1, 0), (2.15, 2.15, .24), shade(.8, T1), .09), bx(G(0, .5, 0), (1.3, 1.3, .6), CREAM, .12), [cy(G(0, .5, s * .67), .24, .24, .08, "ffe28a", (90, 0, 0), 10, .02, True) for s in (-1, 1)], k=.3)
    part("korb", bx(G(0, .06, 0), (1.3, 1.3, .12), "9aa7b6", .04), [bx(G(s * .6, .16, 0), (.09, 1.25, .2), RED, 0) for s in (-1, 1)], k=.25)
    z = [cyl((0, 0, 0), .98, .98, .5, T1, (90, 0, 0), 12, 0), cyl((0, 0, 0), .5, .5, .62, GOLD, (90, 0, 0), 8, 0)] + [box((math.cos(a) * 1.1, 0, math.sin(a) * 1.1), (.34, .46, .36), T1, (0, -math.degrees(a), 0), 0) for a in (i * TAU / 8 for i in range(8))]
    part("zahnrad_klein", z, k=.3)
    # Weiche: Drehteller
    part("teller", cy(G(0, 0, 0), 1.2, 1.15, .34, RED, seg=18, bevel=.08), ring(G(0, .17, 0), .95, .05, CREAM, seg=18), k=.3)
    # Ampel mit Schirm: Lampe selbst macht der Shader
    part("ampel", cy(G(0, -.22, 0), .3, .26, .2, "4a4048", seg=8, bevel=.04), k=0)
    # Dampfpfeife und Wolke
    w = blob([ball((0, 0, 0), .62, None), ball((.45, .1, .12), .42, None), ball((-.42, -.12, .1), .45, None), ball((.05, .2, .42), .42, None)], "ffffff", .16, 2, 130); part("wolke", w, k=0)
    # Kiste mit Schleife, Laib fürs Band (Farbe macht der Shader)
    # Beide liegen zu Hunderten auf den Bändern: unten offen, so wenig Dreiecke wie möglich
    s = lathe([(.55, -.21), (.58, .12), (.5, .21), (0, .21)], "ffffff", seg=11); part("bandlaib", s, k=0)
    part("bandlaib_fern", lathe([(.56, -.21), (.56, .21), (0, .21)], "ffffff", seg=7), k=0); part("bandkiste_fern", box((0, 0, .15), (1, 1, .72), "ffffff", (0, 0, 0), 0), k=0)
    k = [bx((0, 0, .15), (1.0, 1.0, .72), "ffffff", .06), [box((s * .16, 0, .57), (.26, .14, .14), "ffffff", (0, -s * 30, 0), 0) for s in (-1, 1)]]; part("bandkiste", k, k=0)
    # Stützenfuss
    part("stuetze", bx(G(0, .14, 0), (1, 1, .28), "8f867a", .06), floor=True, k=.3)

if __name__ == "__main__":
    reset(); presse(); stempel(); wachs(); packer(); trichter(); arm(); hamsterrad(); leitung(); senn(); band()
    for o in done: print("  %-16s %5d" % (o.name, tris(o)))
    export("maschinen", done)
