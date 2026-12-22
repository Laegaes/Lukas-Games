"""Der Blickfang jedes Gebäudes: baut models/bau.glb (Kleinteile aus bau.py plus Köpfe, Rakete, Lok, Kolben ...). Aufruf: python blick.py"""
from bau import *

def G(x, y, z): return (x, -z, y)     # Spielkoordinaten (y oben, z nach vorn)

def horn(s, pts, r, col="efdcae"): return tube([G(s * x, y, z) for x, y, z in pts], r, col, 8, 3)

def smile(p, w, d, r, col=DARK, depth=0):
    return tube([G(p[0] - w, p[1], p[2] - depth), G(p[0] - w * .5, p[1] - d * .8, p[2]), G(p[0], p[1] - d, p[2] + depth * .3), G(p[0] + w * .5, p[1] - d * .8, p[2]), G(p[0] + w, p[1], p[2] - depth)], r, col, 4, 3)

def kuhkopf():
    """Kuhotel: q = 1, Ursprung = Kopfmitte. T1 = Hörner"""
    hd = blob([ball(G(0, .5, .1), (2.45, 1.7, 2.5), None), ball(G(0, -.4, .7), (1.95, 1.5, 1.6), None)], WHITE, .28, 5, 600)
    o = [hd, patch(hd, ball(G(1.5, 1.5, .9), (1.3, 1.5, 1.45), None, seg=14), DARK, .04), patch(hd, ball(G(-1.7, -.9, .5), (.8, 1.0, .8), None, seg=12), DARK, .04)]
    o += [grad(ball(G(0, -.95, 1.35), (2.15, 1.5, 1.25), None, seg=20), "d97f80", "f8b4ae", -2.0, -.2)]
    for s in (-1, 1):
        o += [ball(G(s * .78, -.62, 2.72), (.3, .16, .4), "8a3f42", (0, s * 14, 0), 10), eye(G(s * 1.02, 1.15, 1.45), .72, (-s * .12, -.1), 16, lid=DARK if s > 0 else "efe6d8", yaw=s * 16)]
        o += [ball(G(s * 3.05, 1.25, 0), (1.35, .42, .68), DARK if s > 0 else WHITE, (0, s * 16, 0), 12), ball(G(s * 3.05, 1.2, .3), (1.0, .22, .42), PINK, (0, s * 16, 0), 10)]
        o.append(horn(s, [(1.45, 2.3, 0), (2.5, 2.7, 0), (3.0, 3.4, .1), (2.75, 4.5, .3)], [.58, .5, .38, .06], T1))
        o.append(tube([G(s * .45, 2.05, 1.75), G(s * 1.0, 2.35, 1.7), G(s * 1.6, 2.15, 1.4)], .12, DARK, 4, 2))
    o += [ball(G(0, 2.85, .4), (.95, .7, .5), "f3e6cc", seg=10), ball(G(.35, 2.95, .75), (.5, .5, .45), "f3e6cc", seg=8), ball(G(-.4, 2.75, .85), (.45, .45, .5), "f3e6cc", seg=8)]
    o += [ring(G(0, -2.35, .3), 1.45, .17, RED, (0, 0, 0), 18)]
    part("kuhkopf", o, dist=1.0, k=.2)
    # Zunge: Rampe von der Tür bis z = 4.6, Breite 2.4
    z = [bx(G(0, .16, 1.3), (2.4, 4.6, .26), "ff6f86", .12, seg=2), cy(G(0, .16, 3.55), 1.2, 1.2, .26, "ff6f86", seg=20, bevel=.12), bx(G(0, .3, 1.5), (.16, 4.2, .06), "e0506c", .03)]
    z += [ball(G(x, .3, y), (.12, .12, .05), "ff9aac", seg=6) for x, y in ((-.7, .3), (.6, 1.0), (-.6, 1.9), (.75, 2.6), (-.35, 3.2), (.3, 3.9))]
    part("zunge", z, floor=True, dist=.4)
    # Euter-Tank: Ursprung Boden Mitte
    e = [grad(ball(G(0, 4.0, 0), (2.1, 2.1, 1.8), None, seg=18), "e88a90", "ffc0ba", 2.3, 5.4), ring(G(0, 4.15, 0), 2.08, .13, WHITE, seg=20)]
    e += [cy(G(sx * 1.35, 1.7, sz * 1.35), .2, .16, 3.4, STEEL, seg=8) for sx in (-1, 1) for sz in (-1, 1)] + [cy(G(sx * 1.35, .1, sz * 1.35), .36, .3, .22, "6b6470", seg=8) for sx in (-1, 1) for sz in (-1, 1)]
    for s in (-1, 1): e += [cy(G(s * .75, 2.05, .2), .2, .34, .95, "e07a84", seg=10, bevel=.12), ball(G(s * .75, 1.2, .2), .13, "ffffff", seg=8)]
    e += [cy(G(0, 5.95, 0), .5, .42, .5, STEEL, seg=12), ball(G(0, 6.25, 0), .24, RED, seg=8), smile((0, 3.75, 2.0), .55, .3, .07)] + [eye(G(s * .55, 4.45, 1.85), .32, seg=10, yaw=s * 14) for s in (-1, 1)]
    part("euter", e, floor=True, dist=.9)

def molkerei():
    # Flasche r = 1, h = 3.7 (wird auf Mass gestreckt). T1 = Deckel und Etikett
    o = [grad(lathe([(0, 0), (.86, 0), (1, .14), (1, 2.1), (.93, 2.4), (.5, 2.95), (.42, 3.1), (.42, 3.35), (0, 3.35)], None, seg=20), "dfe6f2", "fdfcf6", 0, 1.8)]
    o += [lathe([(.98, .62), (1.05, .68), (1.05, 1.98), (.98, 2.04)], T1, seg=20), lathe([(0, 3.32), (.52, 3.32), (.58, 3.4), (.55, 3.62), (.48, 3.7), (0, 3.7)], T1, seg=14), ring((0, 0, 3.12), .46, .05, "c8d8ea", seg=12)]
    o += [ball(G(0, 1.4, .82), (.62, .34, .56), WHITE, seg=14), ball(G(0, 1.18, .98), (.46, .26, .26), PINK, seg=12)]
    for s in (-1, 1):
        o += [ball(G(s * .15, 1.22, 1.23), (.05, .03, .07), "8a3f42", seg=6), eye(G(s * .24, 1.58, 1.08), .15, seg=8, yaw=s * 14), ball(G(s * .66, 1.72, .78), (.24, .1, .12), DARK if s > 0 else WHITE, (0, s * 20, 0), 8)]
        o.append(horn(s, [(.22, 1.85, .9), (.38, 1.98, .9), (.36, 2.2, .92)], [.08, .06, .02]))
    o.append(tube([(-.62, -.72, 2.2), (-.42, -.6, 2.6), (-.3, -.42, 2.85)], .05, "ffffff", 4, 2))
    part("flasche", o, floor=True, dist=.5)
    j = [grad(lathe([(0, -1.2), (1.4, -1.2), (1.55, -1.05), (1.55, 1.1), (1.4, 1.5), (.92, 2.0), (.92, 2.25), (1.2, 2.6), (1.12, 2.68), (.95, 2.5), (0, 2.45)], None, seg=20), "8b98a8", "c4d0dc", -1, 1.6), lathe([(1.55, -.6), (1.62, -.55), (1.62, .05), (1.55, .1)], BLUE, seg=20), cy((0, 0, 2.5), .98, .98, .1, "fffaf0", seg=16)]
    j += [tube([(-1.45, 0, 1.15), (-2.35, 0, 1.2), (-2.5, 0, .3), (-2.2, 0, -.5), (-1.45, 0, -.5)], .2, "7b8898", 8, 3), tube([(.85, 0, 2.55), (1.35, 0, 2.62), (1.55, 0, 2.45)], [.35, .28, .16], "c4d0dc", 8, 2)]
    j += [eye(G(s * .55, .75, 1.42), .3, (.1, -.1), 10, yaw=s * 18) for s in (-1, 1)] + [smile((0, .42, 1.6), .45, .3, .06, depth=.08)]
    part("kanne", j, dist=.6)

def oma():
    """Windmühle: Oma Resi pustet. Ursprung = Kinnhöhe (y im Spiel)"""
    f = blob([ball(G(0, .9, 0), (2.55, 2.45, 2.45), None), ball(G(0, .1, .5), (2.0, 1.8, 1.4), None), ball(G(-1.35, .25, 1.55), (.95, .85, .95), None), ball(G(1.35, .25, 1.55), (.95, .85, .95), None)], SKIN, .26, 4, 700)
    paint(f, lambda p: mix(SKIN, "f0918a", 1.25 - min(math.hypot(abs(p.x) - 1.45, p.z - .25), 9) * 1.0) if p.y < -1.2 else SKIN)
    gr = blob([ball(G(0, 2.1, -.65), (2.65, 2.4, 2.1), None), ball(G(0, 3.0, .7), (1.7, 1.1, .75), None), ball(G(-2.1, 1.6, -.2), (.7, 1.3, 1.1), None), ball(G(2.1, 1.6, -.2), (.7, 1.3, 1.1), None)], "dcdce6", .26, 4, 500)
    o = [f, gr, ball(G(0, 4.4, -.7), (1.25, 1.2, 1.05), "dcdce6", seg=14), tube([G(-.8, 4.1, .2), G(0, 4.6, .45), G(.8, 4.1, .2)], .1, "b8b8c8", 4, 3), ring(G(0, 3.55, -.7), .95, .16, RED, seg=14), tube([G(-1.6, 5.0, -.5), G(1.6, 4.0, -.6)], .1, HOLZ, 6, 1), ball(G(-1.6, 5.0, -.5), .2, CHEESE, seg=8), ball(G(1.6, 4.0, -.6), .2, CHEESE, seg=8)]
    o += [ball(G(0, 1.05, 2.55), (.42, .4, .4), "eeb08c", seg=12), ring(G(0, .2, 2.78), .36, .17, "d8707a", (90, 0, 0), 14), cy(G(0, .2, 2.72), .3, .3, .2, "6a2a30", (90, 0, 0), 12)]
    for s in (-1, 1):
        o += [eye(G(s * .85, 1.75, 2.08), .42, (-s * .25, -.35), 12, lid="eab890", yaw=s * 14), ring(G(s * .88, 1.72, 2.42), .6, .075, "8a5a14", (90, 0, s * 14), 18), tube([G(s * 1.5, 1.8, 2.25), G(s * 2.1, 1.9, 1.3), G(s * 2.45, 1.8, .2)], .06, "8a5a14", 4, 2)]
        o += [tube([G(s * .5, 2.62, 2.2), G(s * .95, 2.75, 2.15), G(s * 1.4, 2.5, 1.95)], .13, "c4c4d2", 6, 2), ball(G(s * 2.5, .95, .1), (.3, .45, .55), SKIN, seg=8), ball(G(s * 2.55, .35, .15), .2, GOLD, seg=8)]
    o.append(tube([G(-.3, 1.72, 2.5), G(0, 1.82, 2.6), G(.3, 1.72, 2.5)], .06, "8a5a14", 4, 2))
    part("oma", o, dist=1.0, k=.36)
    # Flügel: Käseecke, Radius 1, zeigt nach oben (Achse Y)
    me = bpy.data.meshes.new("e"); bm = bmesh.new()
    ps = [(-.02, .1), (.02, .1), (.21, .9), (.17, 1.0), (-.17, 1.0), (-.21, .9)]
    f_ = bm.faces.new([bm.verts.new((x, .04, z)) for x, z in ps]); e = bmesh.ops.extrude_face_region(bm, geom=[f_]); bmesh.ops.translate(bm, vec=(0, -.08, 0), verts=[v for v in e["geom"] if isinstance(v, bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    k = bpy.data.objects.new("e", me); bpy.context.collection.objects.link(k); mod(k, "BEVEL", width=.014, segments=1); pick(k); bpy.ops.object.shade_smooth(); mod(k, "WEIGHTED_NORMAL", keep_sharp=False, weight=100)
    paint(k, lambda p: RIND if p.z > .9 else CHEESE)
    cut(k, [ball((x, y, z), r, None, seg=8) for x, z, r in ((-.07, .78, .055), (.08, .66, .05), (-.01, .5, .04), (.09, .85, .035)) for y in (-.055, .055)], HOLE)
    part("fluegel", k, tube([(0, 0, 0), (0, 0, .95)], .022, HOLZ, 4, 1), k=.35, dist=.1)

def fahrschule():
    # Kopf 7.5 x 6 x 5.5, Ursprung Boden Mitte
    b = bx(G(0, 3.1, 0), (7.5, 5.5, 5.8), None, .8, seg=2); grad(b, "6f84a4", "a4b8d2", 0, 6)
    o = [b, bx(G(0, .55, 0), (8.0, 6.0, .9), "5a6478", .2), bx(G(0, 4.0, 2.6), (6.3, .5, 2.4), "2c2c40", .3, seg=2)]
    for s in (-1, 1):
        o += [cy(G(s * 1.55, 4.1, 2.9), .82, .82, .16, "40f0ff", (90, 0, 0), 18, .05, True), cy(G(s * 1.55 - .1 * s, 4.0, 3.0), .36, .36, .14, "1c2036", (90, 0, 0), 12), ball(G(s * 1.55 + .25, 4.4, 3.06), .15, "ffffff", seg=8, glow=True)]
        o += [cy(G(s * 4.05, 3.6, 0), 1.15, 1.0, .75, RED, (0, s * 90, 0), 16, .15), cy(G(s * 4.45, 3.6, 0), .5, .38, .5, GOLD, (0, s * 90, 0), 12, .1), tube([G(s * .8, 5.5, 2.95), G(s * 1.5, 5.75, 2.95), G(s * 2.3, 5.45 + .1 * s, 2.95)], .14, "40485c", 6, 2)]
    o += [bx(G((i - 2) * .75, 2.42, 2.75), (.55, .3, .45), "ffe28a" if i % 2 else "ffd052", .1, glow=True) for i in (0, 1, 3, 4)]
    part("fahrkopf", o, floor=True, dist=1.0)
    part("lschild", bx(G(0, 1.5, 0), (3.6, .5, 3.0), WHITE, .25, seg=2), [x for s in (-1, 1) for x in (bx(G(-.55 * s, 1.55, .3 * s), (.6, .16, 2.0), RED, .07), bx(G(.2 * s, .85, .3 * s), (1.9, .16, .6), RED, .07))], [ball(G(sx * 1.45, sy, .27), .12, GOLD, seg=6) for sx in (-1, 1) for sy in (.35, 2.65)])
    c = [laib(.62, (RIND, CHEESE, HOLE), 14, sides=(1,)), ]
    c[0].location = (0, 0, .92); c[0].scale = (1.12, 1.12, 1.0)
    c += [bx(G(0, 1.5, .3), (.72, .5, .66), STEEL, .12), bx(G(0, 2.2, .3), (.98, .8, .74), "c4d0dc", .2, seg=2), bx(G(0, 2.22, -.1), (.76, .1, .4), "2c2c40", .06), ring(G(0, 1.62, -.42), .34, .07, DARK, (60, 0, 0), 8), cy(G(0, 2.75, .3), .04, .04, .4, DARK, seg=5), ball(G(0, 3.0, .3), .13, RED, seg=8, glow=True), bx(G(0, .75, -1.12), (1.3, .14, .22), STEEL, .06)]
    for s in (-1, 1): c += [cy(G(s * .19, 2.24, -.17), .13, .13, .06, "40f0ff", (90, 0, 0), 10, .02, True), tube([G(s * .38, 1.6, .25), G(s * .6, 1.5, -.1), G(s * .3, 1.62, -.38)], .08, STEEL, 4, 1), ball(G(s * .5, .98, -1.02), .14, "ffe28a", seg=8, glow=True)]
    for sx in (-1, 1):
        for sz in (-1, 1): c += [cy(G(sx * .82, .42, sz * .72), .42, .42, .36, DARK, (0, 90, 0), 10, .1), cyl(G(sx * .98, .42, sz * .72), .2, .2, .12, "d8d4e0", (0, 90, 0), 6, 0)]
    part("fahrauto", c, dist=.5, floor=True)

def keller():
    # Nase: q = 1, Ursprung auf dem Scheitel des Gewölbes, Vorderseite +z
    n = blob([ball(G(0, 1.1, 1.9), (1.75, 1.8, 1.9), None), ball(G(0, 3.0, .9), (1.0, 1.1, 1.9), None), ball(G(-1.45, .65, 1.7), (1.05, 1.1, .9), None), ball(G(1.45, .65, 1.7), (1.05, 1.1, .9), None)], None, .22, 5, 700)
    paint(n, lambda p: mix("e88a6a", SKIN, (p.z - .2) / 2.2 + max(0, p.y + 1.5) * .3))
    o = [n]
    for s in (-1, 1): o += [ball(G(s * .82, .2, 3.05), (.5, .5, .4), "7a4030", seg=12), tube([G(s * .8, .15, 3.4), G(s * .9, -.2, 3.75), G(s * 1.05, -.1, 3.9)], .045, "5a3a30", 4, 2)]
    o.append(ball(G(.75, 2.1, 3.0), .2, "c8705a", seg=8))
    for s in (-1, 1): o += [bx(G(s * 1.2, 3.9, 1.35), (.5, 1.05, 4.6), "e0a850", .16, (0, -s * 14, 0), seg=2), bx(G(s * 1.36, 3.6, 1.95), (.5, .12, 1.3), "b97f30", .05, (0, -s * 14, 0))]
    o += [ring(G(0, 3.95, 1.4), 1.02, .13, "8b98a8", (90, 0, 0), 14), ring(G(0, 3.95, 1.15), 1.02, .13, "8b98a8", (90, 0, 0), 14)]
    part("nase", o, dist=.9)
    # Tresortür r = 1, Achse +z, Tiefe 0.16
    t = [lathe([(0, 0), (1.12, 0), (1.12, .08), (1.04, .14), (.9, .14), (.86, .08), (.8, .08), (.76, .2), (.3, .24), (0, .24)], None, seg=20)]; paint(t[0], lambda p: "7b8898" if math.hypot(p.x, p.y) > .85 else "aebbc9")
    for i in range(8): a = i * TAU / 8 + .39; t.append(ball((math.cos(a) * .97, math.sin(a) * .97, .14), .07, GOLD, seg=8))
    for i in range(3): a = i * TAU / 3 + .5; t.append(bx((math.cos(a) * .72, math.sin(a) * .72, .24), (.4, .14, .08), "8b98a8", .03, (0, 0, math.degrees(a))))
    o = join(*flat(t)); o.rotation_euler = (math.pi / 2, 0, 0); part("tresor", o, dist=.3)
    w = [ring((0, 0, 0), 1, .15, GOLD, (90, 0, 0), 18), cy((0, -.05, 0), .26, .22, .4, "e8a820", (90, 0, 0), 10)]
    for i in range(3): w.append(bx((0, 0, 0), (2.5, .14, .16), GOLD, .06, (0, i * 60, 0)))
    for i in range(6): a = i * TAU / 6; w.append(ball((math.cos(a) * 1.3, 0, math.sin(a) * 1.3), .17, RED, seg=8))
    part("tresorrad", w, dist=.3)

def seilbahn():
    # Gondel: Ursprung = Seil, Laib hängt darunter, fährt nach -z
    l = laib(1.18, (RIND, CHEESE, HOLE), 16); l.rotation_euler = (0, math.pi / 2, 0); l.location = (0, 0, -2.95); l.scale = (1.46, 1.46, 1.46)
    g = [l, bx((0, 0, -.85), (.16, .2, 1.7), "5a5560", .06), bx((0, 0, -.05), (.3, .9, .28), RED, .1), [cy((0, s * .32, .08), .15, .15, .2, GOLD, (0, 90, 0), 10) for s in (-1, 1)]]
    g += [bx((0, 0, -2.62), (1.98, 1.7, .86), "8fd8f0", .16, glow=True), bx((0, 0, -2.62), (2.02, .12, .9), RIND, .05), bx((0, 0, -4.42), (2.0, 2.3, .34), RED, .12), [bx((s * .95, 0, -4.05), (.1, 2.2, .1), CREAM, .04) for s in (-1, 1)], bx((0, 0, -1.55), (.9, 1.2, .16), RED, .06)]
    part("gondel", g, dist=.5)
    r = [ring((0, 0, 0), 1.7, .17, CHEESE, seg=22), cy((0, 0, 0), .4, .4, .5, RED, seg=12)] + [bx((0, 0, 0), (3.3, .3, .18), STEEL, .06, (0, 0, i * 60)) for i in range(3)]
    part("seilrad", r, dist=.4)

def fabrik():
    # Tor als Gesicht: Öffnung 4.6 x 3.8, Ursprung Boden Mitte, Wand bei z = 0
    o = [bx(G(0, 1.9, -.05), (4.7, .4, 3.8), "2a2230", .1), bx(G(0, 4.2, .15), (6.2, .9, 1.0), RED, .3, seg=2), [bx(G(s * 2.75, 1.95, .15), (.9, .9, 3.9), RED, .25) for s in (-1, 1)]]
    o += [bx(G((i - 2.5) * .78, 3.55, .3), (.62, .3, .6), "fff6e0", .12) for i in range(6)]
    for s in (-1, 1): o += [eye(G(s * 1.35, 5.3, .3), .82, (0, -.35), 14, lid=RED), bx(G(s * 1.45, 6.5, .55), (1.5, .24, .32), "5a2020", .1, (0, s * 12, 0)), ball(G(s * 2.75, 4.15, .5), .3, "ffd052", seg=10, glow=True)]
    part("maultor", o, dist=.8)
    f = [grad(lathe([(0, 0), (1.7, 0), (1.9, .2), (1.9, 5.0), (1.75, 5.7), (1.2, 6.25), (.45, 6.5), (0, 6.5)], None, seg=20), "8493a3", "c4d0dc", 0, 5), lathe([(1.9, 1.5), (1.98, 1.58), (1.98, 3.4), (1.9, 3.48)], "ffc83a", seg=20, glow=True)]
    f += [ring((0, 0, z), 1.94, .09, "6f7d8d", seg=20) for z in (.6, 4.4)] + [bx(G(.1, 3.35, 1.9), (.36, .22, .9), "ffc83a", .12, glow=True), bx(G(-.6, 3.45, 1.87), (.3, .22, .7), "ffc83a", .12, glow=True), bx(G(.75, 3.45, 1.8), (.3, .22, .6), "ffc83a", .12, glow=True)]
    part("fonduetank", f, dist=.6, floor=True)
    s = [cy((0, 0, 1.6), .28, .28, 2.2, "c4d0dc", seg=10), grad(cy((0, 0, .3), .95, .72, .62, None, seg=16, bevel=.12), "8a2018", RED, 0, .5), ring((0, 0, .62), .5, .09, GOLD, seg=14)] + eye(G(-.3, .38, .82), .19, seg=8) + eye(G(.3, .38, .82), .19, seg=8)
    part("stempel_gross", s, dist=.4)

def boerse():
    # Münze: Achse z, Radius 1.9, mit Kuhkopf als Relief auf beiden Seiten
    m = [lathe([(0, -.2), (1.55, -.2), (1.62, -.3), (1.85, -.3), (1.92, -.2), (1.92, .2), (1.85, .3), (1.62, .3), (1.55, .2), (0, .2)], None, (0, 0, 0), (90, 0, 0), 24)]; paint(m[0], lambda p: "f0b428" if math.hypot(p.x, p.z) < 1.58 else GOLD)
    for s in (-1, 1):
        y = .2 * s
        m += [ball((0, y, .1), (.72, .16, .8), "ffdc6a", seg=12), ball((0, y * 1.5, -.35), (.62, .16, .4), "ffe89a", seg=12)] + [ball((x * .85, y, .4), (.4, .1, .2), "ffdc6a", (0, x * 20, 0), 8) for x in (-1, 1)] + [ball((x * .28, y * 1.95, .3), .1, "8a5a14", seg=6) for x in (-1, 1)] + [ball((x * .22, y * 2.2, -.35), .08, "8a5a14", seg=6) for x in (-1, 1)] + [tube([(x * .4, y, .8), (x * .75, y, .95), (x * .7, y, 1.25)], [.13, .1, .04], "ffdc6a", 4, 2) for x in (-1, 1)]
    part("muenze", m, dist=.3)
    # Goldene Börsenkuh im Angriff, Sockel oben = 0, schaut nach +z
    b = blob([ball(G(0, 1.75, -.35), (.85, 1.2, .82), None), ball(G(0, 1.95, .65), (.95, .8, .95), None), ball(G(0, 1.55, 1.45), (.55, .6, .55), None), ball(G(0, 1.25, 1.85), (.42, .4, .36), None)], None, .13, 5, 700)
    c = [grad(b, "d08a1a", GOLD, .6, 2.2)]
    for x, z, dz in ((-.5, .8, .35), (.5, .8, -.1), (-.45, -1.0, -.35), (.45, -1.0, .1)): c += [tube([G(x, 1.5, z), G(x * 1.1, .8, z + dz * .5), G(x * 1.1, .12, z + dz)], [.3, .2, .17], "e8a820", 8, 2), cy(G(x * 1.1, .1, z + dz), .24, .2, .2, "a86a10", seg=8)]
    for s in (-1, 1): c += [horn(s, [(.4, 1.95, 1.4), (.95, 2.0, 1.5), (1.15, 2.2, 1.75), (1.05, 2.45, 2.0)], [.16, .13, .09, .02], "fff0b0"), ball(G(s * .7, 1.75, 1.2), (.32, .12, .15), "e8a820", (0, s * 20, 0), 8), ball(G(s * .26, 1.7, 1.93), .09, "5a3208", seg=6), ball(G(s * .16, 1.25, 2.2), .07, "8a5210", seg=6), tube([G(s * .1, 1.78, 1.98), G(s * .42, 1.95, 1.9)], .06, "a86a10", 4, 1)]
    c += [tube([G(0, 2.1, -1.45), G(0, 2.7, -1.9), G(.3, 3.0, -1.6)], [.09, .07, .05], "e8a820", 6, 3), ball(G(.35, 3.05, -1.5), (.16, .22, .16), "a86a10", seg=8), ring(G(0, 1.05, 2.25), .14, .035, "fff0b0", (90, 0, 0), 10)]
    part("boersenkuh", c, dist=.6, floor=True)

def wellness():
    # Kopf der Badekuh, q = 1, Ursprung Kopfmitte
    h = blob([ball(G(0, .05, 0), (1.72, 1.6, 1.78), None), ball(G(0, -.4, .7), (1.35, 1.1, 1.1), None)], WHITE, .2, 5, 450)
    o = [h, patch(h, ball(G(1.1, .9, .5), (.9, 1.2, 1.0), None, seg=12), DARK, .03), grad(ball(G(0, -.62, 1.25), (1.42, 1.0, .88), None, seg=16), "d97f80", "f8b4ae", -1.4, 0)]
    for s in (-1, 1):
        o += [ball(G(s * .5, -.4, 2.15), (.18, .1, .24), "8a3f42", seg=8), cy(G(s * .72, .6, 1.66), .58, .58, .2, "4aa83a", (82, 0, s * 14), 16, .06), cy(G(s * .74, .61, 1.75), .47, .47, .2, "d8f5a8", (82, 0, s * 14), 14, .05)]
        o += [cy(G(s * .74 + math.cos(a) * .22, .61 + math.sin(a) * .22, 1.86), .05, .05, .06, "b4dc78", (82, 0, s * 14), 5, 0) for a in (.5, 1.75, 3.0, 4.3, 5.5)]
        o += [ball(G(s * 2.05, .45, 0), (.95, .3, .45), DARK if s > 0 else WHITE, (0, s * 18, 0), 10), ball(G(s * 2.05, .42, .2), (.68, .16, .28), PINK, (0, s * 18, 0), 8), horn(s, [(1.15, 1.35, -.1), (1.55, 1.6, -.1), (1.6, 2.3, 0)], [.34, .27, .05])]
    t = lathe([(1.28, 1.1), (1.42, 1.4), (1.3, 1.75), (1.0, 2.2), (.75, 2.45), (.62, 2.75), (.3, 2.95), (0, 2.98)], None, seg=16); paint(t, lambda p: "ff6fa8" if int((math.atan2(p.y, p.x) + p.z * 1.6) * 2.2 + 40) % 2 else "ff9ac6")
    o += [t, smile((0, -.95, 2.02), .5, .22, .06, "8a3f42", .12)]
    part("badekopf", o, dist=.8, k=.36)
    w = [grad(lathe([(0, .3), (3.0, .3), (3.45, .5), (3.95, 2.2), (4.05, 2.85), (4.3, 2.98), (4.25, 3.2), (3.95, 3.2), (3.8, 2.75), (0, 2.75)], None, seg=28), "d8d4dc", "fdfaf4", .2, 2.0), lathe([(3.72, 1.35), (3.9, 1.4), (4.02, 1.95), (3.86, 2.0)], "ff8ab4", seg=28)]
    for i in range(4):
        a = i * TAU / 4 + .78; w += [ball((math.cos(a) * 3.3, math.sin(a) * 3.3, .4), (.62, .62, .5), GOLD, seg=10)]
    for i in range(14):
        a = i * TAU / 14; r = .72 + .2 * (i % 3); w.append(ball((math.cos(a) * 3.05, math.sin(a) * 3.05, 3.0 + (i % 3) * .15), r, "ffffff" if i % 4 else "ffd8ea", seg=10))
    for i in range(5): a = -2.4 + i * .42; w.append(ball((math.cos(a) * 4.0, math.sin(a) * 4.0, 2.5 - (i % 2) * .6), .3 + .1 * (i % 2), "ffffff", seg=8))
    w += [tube([(3.9, 1.2, 3.0), (4.1, 1.3, 4.2), (3.4, 1.05, 4.5), (2.9, .9, 4.1)], .2, GOLD, 8, 3), [ball((3.95, 1.25 + s * .5, 3.5), .24, ("e8435a", "3d8fd8")[s > 0], seg=8) for s in (-1, 1)]]
    part("wanne", w, dist=1.0, floor=True)
    d = blob([ball(G(0, .85, 0), (1.75, 2.1, 1.25), None), ball(G(0, 1.6, -1.6), (.7, .8, .55), None), ball(G(0, 2.45, .85), (1.2, 1.2, 1.18), None)], None, .2, 5, 650)
    d = [grad(d, "f0a818", "ffdc3a", -.2, 1.6), blob([ball(G(0, 2.2, 1.95), (.75, .6, .2), None), ball(G(0, 2.05, 2.1), (.6, .5, .16), None)], "ff7a1e", .1, 3, 160)]
    for s in (-1, 1): d += [eye(G(s * .48, 2.75, 1.78), .24, seg=10, yaw=s * 18), ball(G(s * 1.55, 1.05, -.25), (.35, 1.05, .65), "f8c020", (12, 0, 0), 10)]
    d += [ball(G(.1, 3.65, .7), (.2, .35, .3), "ffdc3a", (40, 0, 0), 8)]
    part("ente", d, dist=.7)

def schilder():
    """Bautafel wie auf dem Hof: Pfosten, Bretter (T1), Schindeldach (T2). Von beiden Seiten gleich schön. Laib mit Helm für den Dachfirst"""
    o = [[cyl(G(s * 3.05, 1.95, 0), .24, .2, 3.9, HOLZ, seg=8, bevel=0), cyl(G(s * 3.05, .14, 0), .42, .34, .3, "a89c8c", seg=7, bevel=0)] for s in (-1, 1)]
    for i in range(4): o.append(bx(G(0, 1.82 + i * .62, 0), (6.3 + .16 * (i % 2), .17, .59), shade((.95, 1, .9, .97)[i], T1), .05, (0, (.5, -.4, .3, -.5)[i], 0)))
    o += [bx(G(0, y, 0), (6.7, .3, .16), WOOD, .04) for y in (1.46, 4.04)]
    for s in (-1, 1):
        for r in range(2):
            for i in range(9): o.append(bx(G(-3.2 + i * .8, 4.5 - r * .27, s * (.17 + r * .36)), (.76, .5, .09), shade((.95, 1, .86)[(i + r) % 3], T2), 0, (-s * 36, 0, 0)))
        o.append(cyl(G(s * 3.05, 4.1, 0), .16, .16, .3, HOLZ, seg=6, bevel=0))
    o.append(cyl(G(0, 4.62, 0), .1, .1, 7.3, HOLZ, (0, 90, 0), 6, 0))
    part("bautafel", o, k=.12, dist=.4)
    d = [cy(G(0, 0, 0), .95, .95, .42, RIND, (90, 0, 0), 18, .1)]
    for s in (-1, 1):
        d.append(cy(G(0, 0, s * .2), .8, .8, .1, CHEESE, (90, 0, 0), 18, .02))
        f = [q for e in (-1, 1) for q in flat(eye(G(e * .3, .12, .3), .21, (-e * .1, -.1), 10))] + [tube([G(-.34, -.22, .28), G(0, -.42, .3), G(.34, -.22, .28)], .05, DARK, 5, 4)] + [ball(G(x, y, .25), (r, .04, r), HOLE, seg=7) for x, y, r in ((-.6, -.2, .11), (.56, -.36, .13), (.1, -.62, .1))]
        j = join(*f)
        if s < 0: j.rotation_euler = (0, 0, math.pi)
        d.append(j)
    d += [grad(lathe([(0, .62), (.6, .5), (.8, .1), (1.02, .02), (1.02, -.06), (0, -.06)], None, G(0, .56, 0), seg=14), "f08a1e", "ffb03a", .5, 1.2), bx(G(0, 1.02, 0), (.16, 1.0, .3), "ffe9b0", .05)]
    part("helmlaib", d, k=.25)

def bahnhof():
    # Lok fährt nach -z, Schienen bei y = 0
    e = [bx(G(0, .72, .25), (1.95, 4.3, .4), "4a4048", .1), lathe([(0, -1.4), (.8, -1.4), (.92, -1.25), (.92, 1.2), (.86, 1.35), (0, 1.4)], None, G(0, 1.7, -.55), (90, 0, 0), 18)]
    paint(e[1], lambda p: mix("a02820", RED, (p.z - 1.0) / 1.2)); e += [ring(G(0, 1.7, z), .93, .07, GOLD, (90, 0, 0), 18) for z in (-1.55, -.5, .55)]
    face = [cy(G(0, 1.7, 1.98), .78, .78, .16, CHEESE, (90, 0, 0), 16), [ball(G(x, y, 2.05), r, HOLE, seg=8) for x, y, r in ((-.52, 1.5, .1), (.5, 2.15, .08), (.56, 1.62, .07), (-.45, 2.22, .06))], [tube([G(0, 1.44, 2.1), G(s * .25, 1.4, 2.16), G(s * .5, 1.52, 2.06)], [.09, .11, .03], HOLZ, 6, 3) for s in (-1, 1)], [eye(G(s * .3, 1.95, 2.04), .27, (0, 0), 10) for s in (-1, 1)], ball(G(0, 1.62, 2.14), .17, RED, seg=10)]
    face = join(*flat(face)); face.rotation_euler = (0, 0, math.pi); e.append(face)          # Gesicht nach -z
    e += [bx(G(0, 1.75, 1.55), (2.05, 1.65, 1.9), RED, .15), bx(G(0, 2.2, 1.55), (2.1, 1.05, .75), "ffdf8a", .08, glow=True), bx(G(0, 2.2, 1.55), (2.14, .14, .8), "a02820", .04), bx(G(0, 2.9, 1.55), (2.5, 2.2, .26), CHEESE, .12, seg=2), bx(G(0, 1.1, 2.45), (1.7, .3, .5), GOLD, .08)]
    e += [lathe([(0, 0), (.27, 0), (.25, .6), (.55, 1.1), (.55, 1.25), (.4, 1.22), (0, 1.0)], "4a4048", G(0, 2.45, -1.25), seg=14), ring(G(0, 3.68, -1.25), .52, .06, GOLD, seg=14), lathe([(0, 0), (.3, 0), (.3, .22), (.2, .42), (0, .46)], GOLD, G(0, 2.55, -.2), seg=12)]
    me = [bx(G(s * .5, .38, -2.35), (1.2, .5, .16), CHEESE, .05, (28, 0, s * 26)) for s in (-1, 1)]; e += me
    for s in (-1, 1):
        for z in (-1.35, -.1, 1.45): e += [cy(G(s * .98, .52, z), .53, .53, .2, GOLD, (0, 90, 0), 14, .05), cy(G(s * 1.05, .52, z), .36, .36, .16, "a02820", (0, 90, 0), 10, .04)]
        e.append(bx(G(s * 1.18, .5, -.1), (.1, 2.9, .14), "d8dce4", .04))
    part("lok", e, dist=.5, floor=True)
    w = [bx(G(0, .68, 0), (1.9, 3.7, .32), "4a4048", .08), bx(G(0, 1.2, 0), (2.05, 3.65, .75), "3d7fd0", .12), [bx(G(s * 1.03, 1.2, z), (.08, .16, .7), GOLD, 0) for s in (-1, 1) for z in (-1.2, 0, 1.2)]]
    for i in range(3):
        l = laib(.8, (RIND, CHEESE, HOLE), 12, i != 1, sides=(-1,) if i == 2 else (1,)); l.rotation_euler = (math.pi / 2, 0, 0); l.scale = (.92, .92, .92); l.location = G(0, 1.85, (i - 1) * 1.12); w.append(l)
    for s in (-1, 1):
        for z in (-1.1, 1.1): w += [cy(G(s * .96, .46, z), .46, .46, .2, STEEL, (0, 90, 0), 10, .05), cyl(G(s * 1.04, .46, z), .2, .2, .14, "5a6478", (0, 90, 0), 6, 0)]
    part("waggon", w, dist=.5, floor=True)

def labor():
    # Kolben q = 1, Boden y = 0. Der Schleim lebt
    g = lathe([(0, .02), (4.4, .02), (4.9, .25), (5.0, .8), (4.55, 2.2), (3.75, 3.9), (0, 3.95)], None, seg=24)
    paint(g, lambda p: mix("4ad83a", "a8ff5a", p.z / 3.8), True)
    c = lathe([(3.75, 3.9), (3.2, 4.6), (1.75, 7.4), (1.42, 8.1), (1.4, 11.0), (1.72, 11.2), (1.74, 11.45), (1.5, 11.5), (1.3, 11.2), (0, 11.0)], None, seg=22)
    paint(c, lambda p: mix("a8e0f4", "e4f8ff", (p.z - 4) / 6))
    o = [g, c, tube([(-3.0, -1.55, 4.3), (-2.0, -1.15, 6.4), (-1.35, -.75, 7.8)], .14, "ffffff", 4, 2)]
    for s in (-1, 1): o += [eye(G(s * 1.3, 3.15, 3.72), .95, (-s * .15, 0), 16)]
    o += [smile((0, 2.1, 4.52), 1.3, .55, .14, "1c5a1a", .5), bx(G(.42, 1.62, 4.72), (.34, .16, .34), "ffffff", .06)]
    for i in range(9):
        a = i * 2.4 + .4; z = .7 + (i % 4) * .8; r = 4.95 - z * .32
        if abs(math.sin(a) + 1) < .35: continue
        o.append(ball((math.cos(a) * r, math.sin(a) * r, z), .3 + .13 * (i % 3), "d8ff9a", seg=8, glow=True))
    for i in range(5): z = 4.7 + i * .72; o.append(bx((0, -(3.12 - (z - 4.7) * .52), z), (1.6 - (i % 2) * .6, .2, .17), RED, .06))
    part("kolben", o, dist=1.2, k=.4)
    r = [lathe([(0, .0), (.4, .05), (.72, .35), (.8, .8), (.8, 3.1), (0, 3.15)], T1, seg=12), lathe([(.8, 3.1), (.8, 4.75), (.98, 4.85), (.98, 5.0), (.8, 5.0), (.7, 4.7), (0, 3.4)], "e0f6ff", seg=12), tube([(-.5, -.66, 3.4), (-.5, -.66, 1.0)], .06, "ffffff", 4, 1)]
    part("reagenz", r, dist=.5)

def roboter():
    # Kopf mit Kochmütze q = 1, Ursprung Hals
    b = bx(G(0, 3.3, 0), (6.6, 5.0, 4.4), None, .8, seg=2); grad(b, "8b98a8", "d0dae4", 1.1, 5)
    o = [cy(G(0, .6, 0), 1.4, 1.15, 1.2, "4a4656", seg=14), [ring(G(0, .3 + i * .35, 0), 1.35, .12, "6a6676", seg=14) for i in range(3)], b, bx(G(0, 3.75, 2.4), (5.6, .5, 1.95), "2c2c40", .35, seg=2)]
    for s in (-1, 1):
        o += [cy(G(s * 1.35, 3.75, 2.66), .8, .8, .14, "40f0ff", (90, 0, 0), 18, .05, True), cy(G(s * 1.25, 3.68, 2.75), .34, .34, .12, "1c2036", (90, 0, 0), 12), ball(G(s * 1.35 + .28, 4.05, 2.8), .16, "ffffff", seg=8, glow=True)]
        o += [cy(G(s * 3.45, 3.3, 0), 1.05, .9, .75, RED, (0, s * 90, 0), 16, .15), cy(G(s * 3.9, 3.3, 0), .4, .3, .4, GOLD, (0, s * 90, 0), 10, .08)]
    o += [bx(G((i - 2) * .82, 1.85 + abs(i - 2) * .1, 2.55), (.64, .26, .6), "ffe28a", .1, glow=True) for i in range(5)]
    o += [lathe([(2.25, 5.45), (2.35, 5.5), (2.3, 6.4), (2.2, 6.5)], WHITE, seg=20)]
    m = blob([ball(G(math.cos(i * TAU / 6) * 1.5, 7.2, math.sin(i * TAU / 6) * 1.5), 1.35, None) for i in range(6)] + [ball(G(0, 7.7, 0), 1.8, None), cy(G(0, 6.5, 0), 2.1, 2.1, .8, None, seg=16)], None, .28, 4, 450)
    o.append(grad(m, "d8d4dc", "fdfaf4", 6.2, 7.6)); part("robokopf", o, dist=1.0, k=.4)
    # Greifer mit Kochlöffel-Hand: Handfläche im Ursprung
    h = [ball((0, 0, 0), .8, STEEL, seg=12)] + [tube([(math.cos(a) * .5, math.sin(a) * .5, 0), (math.cos(a) * .95, math.sin(a) * .95, -.5), (math.cos(a) * .4, math.sin(a) * .4, -1.1)], [.28, .26, .18], "8b98a8", 6, 2) for a in (.5, 2.6, 4.7)]
    part("robohand", h, dist=.6)

def tempel():
    # Der Grosse Laib, q = 1, Ursprung Mitte, schaut nach +z
    l = laib(.78, (RIND, CHEESE, HOLE), 24); l.rotation_euler = (math.pi / 2, 0, 0); g = [l]
    # Gesichtsfläche glatt vor die Löcher
    g += [ball(G(0, .02, .3), (.72, .2, .62), "ffe07a", seg=18)]
    f = .5
    for s in (-1, 1):
        g += [tube([G(s * .3 - .17, .16, f), G(s * .3 - .09, .06, f + .02), G(s * .3 + .09, .06, f + .02), G(s * .3 + .17, .16, f - .01)], .032, DARK, 4, 3), tube([G(s * .16, .36, f - .03), G(s * .3, .42, f - .04), G(s * .46, .34, f - .08)], .035, HOLE, 4, 2), ball(G(s * .5, -.1, f - .06), (.12, .05, .08), "ff9a80", seg=10)]
        g += [tube([G(s * .92, -.18, 0), G(s * 1.2, -.62, .3), G(s * .95, -.86, .62), G(s * .62, -.8, .68)], [.13, .12, .1, .09], SKIN, 8, 3), ball(G(s * .58, -.78, .7), (.13, .12, .1), SKIN, seg=10), ring(G(s * .58, -.7, .74), .07, .025, SKIN, (90, 0, 0), 8), ring(G(s * .82, -.83, .66), .11, .035, GOLD, (0, 90, 0), 10)]
        g += [ball(G(s * .5, -.98, .34), (.52, .38, .2), "ff9a3a", seg=12), ball(G(s * .16, -1.0, .62), (.24, .13, .1), SKIN, seg=8), ball(G(s * .98, .16, 0), (.12, .16, .26), SKIN, seg=8), ball(G(s * 1.0, -.12, .02), .06, GOLD, seg=6)]
    g += [tube([G(-.17, -.24, f), G(0, -.32, f + .02), G(.17, -.24, f)], .03, "a8402f", 4, 3), ball(G(0, .5, f - .08), .06, "ff4a5a", seg=8, glow=True), ball(G(0, 1.08, 0), (.2, .2, .15), HOLZ, seg=10), ring(G(0, 1.0, 0), .19, .04, GOLD, seg=10), ball(G(0, -.72, .1), (.62, .4, .3), "ff9a3a", seg=12)]
    part("grosser_laib", g, dist=.4, k=.1)
    k = ball((0, 0, .0), (1.25, 1.0, .35), None, seg=18); grad(k, "a83a68", "e8709c", -.3, .2)
    part("kissen", k, tube([(math.cos(i * TAU / 16) * 1.24, math.sin(i * TAU / 16) * .99, 0) for i in range(17)], .05, GOLD, 4, 1), [ball((sx * .9, sy * .72, 0), .09, GOLD, seg=6) for sx in (-1, 1) for sy in (-1, 1)], dist=.4)

def rakete():
    # r = 1, h = 7 (wird gestreckt), Boden 0
    b = lathe([(0, 0), (.62, 0), (.74, .25), (.95, .9), (1.02, 2.2), (1.0, 4.15), (.86, 5.1), (.6, 5.95), (.3, 6.6), (.08, 6.95), (0, 7.0)], None, seg=20)
    paintf(b, lambda p: RED if p.z > 5.95 else CHEESE if p.z > 4.15 else "d8d4dc" if p.z < .3 else "fdfaf4")
    b = cut(b, [ball((math.cos(i * 2.4) * .98, math.sin(i * 2.4) * .98, 4.45 + .16 * i), .2 - .015 * i, None, seg=8) for i in range(7)], HOLE)
    o = [b, ring((0, 0, 4.15), 1.0, .07, RED, seg=20), ring((0, 0, .95), .98, .08, RED, seg=20), lathe([(0, -.35), (.62, -.35), (.5, .0), (0, .02)], "4a4048", seg=14), lathe([(0, -.3), (.5, -.36), (.5, -.3), (0, -.2)], "ff9a3a", seg=12, glow=True)]
    part("raketenrumpf", o, dist=.6)
    me = bpy.data.meshes.new("e"); bm = bmesh.new()       # Flosse: Wurzel bei x = 0, zeigt nach +x
    ps = [(0, 0), (.62, -.55), (.82, -.5), (.78, .1), (.5, .9), (0, 1.5)]
    f_ = bm.faces.new([bm.verts.new((x, .1, z)) for x, z in ps]); e = bmesh.ops.extrude_face_region(bm, geom=[f_]); bmesh.ops.translate(bm, vec=(0, -.2, 0), verts=[v for v in e["geom"] if isinstance(v, bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    k = bpy.data.objects.new("e", me); bpy.context.collection.objects.link(k); mod(k, "BEVEL", width=.07, segments=1); pick(k); bpy.ops.object.shade_smooth(); mod(k, "WEIGHTED_NORMAL", keep_sharp=False, weight=100)
    part("flosse", grad(k, "8a2018", RED, -.5, .6), k=.3)
    bo = lathe([(0, 0), (.5, 0), (.5, 3.0), (.38, 3.6), (.12, 4.0), (0, 4.02)], None, seg=12); paintf(bo, lambda p: RED if p.z > 3.0 else T1)
    part("booster", bo, lathe([(0, -.35), (.45, -.35), (.32, 0), (0, 0)], "4a4048", seg=10), ring((0, 0, .5), .5, .05, "ffffff", seg=12), ring((0, 0, 2.4), .5, .05, "ffffff", seg=12))
    # Bullauge mit Maus: Radius 0.45, Achse +z
    m = [ring((0, 0, 0), .47, .1, "aab7c6", (90, 0, 0), 16), ball((0, .1, 0), (.45, .2, .45), "8fd8f0", seg=12, glow=True), ball((0, -.1, -.08), (.27, .16, .25), "a8a2b0", seg=10), ball((0, -.27, -.12), .06, "e87a8a", seg=6)]
    for s in (-1, 1): m += [ball((s * .22, -.06, .16), (.14, .06, .14), PINK, seg=8), ball((s * .1, -.24, -.02), .045, "241a1a", seg=6)]
    part("mausfenster", m, dist=.2)
    s = [lathe([(0, 1.5), (.3, 1.55), (.35, 1.9), (1.2, 2.25), (2.05, 3.1), (2.12, 3.05), (1.35, 2.05), (.4, 1.6)], CHEESE, seg=18)]
    s[0].rotation_euler = (math.radians(28), 0, 0); s[0].location = (0, .8, .2)
    s += [cy((0, 0, .8), .3, .2, 1.6, STEEL, seg=8), tube([(0, 0, 1.9), (0, -1.35, 3.45)], .07, STEEL, 5, 1), ball((0, -1.4, 3.5), .24, "ff5a4a", seg=8, glow=True)]
    part("schuessel", s, dist=.5)
    mo = ball((0, 0, 0), 3.3, "f8dc84", seg=20)
    cs = [ball((math.cos(i * 2.4) * 3.0 * math.sqrt(1 - (i / 4.5 - 1) ** 2 * .8), math.sin(i * 2.4) * 3.0 * math.sqrt(1 - (i / 4.5 - 1) ** 2 * .8), (i / 4.5 - 1) * 2.7), .95 - .1 * (i % 4), None, seg=10) for i in range(10) if i not in (1, 6)]
    mo = cut(mo, cs, "d8b04a"); mm = [mo] + [eye(G(s * .95, .6, 2.95), .55, (0, -.1), 12, lid="f0cc68", yaw=s * 18) for s in (-1, 1)] + [smile((0, -.45, 3.22), .8, .45, .11, "8a5a14", .25)] + [ball(G(s * 1.75, -.35, 2.65), (.4, .16, .28), "ffa07a", (0, 0, s * 34), 8) for s in (-1, 1)]
    mm += [tube([(0, 0, 3.2), (0, 0, 5.3)], .08, DARK, 5, 1), ring((0, 0, 3.4), .3, .1, STEEL, (90, 0, 0), 10)]
    part("mond", mm, dist=1.0, k=.4)

def denkmal():
    # Tor-Laib steht als Rad; Kuh reitet den Laib: Laib-Radius 1.6, Ursprung Laibmitte. Alles Gold
    l = laib(.62, ("f0b428", "ffdc6a", "c8860f"), 22); l.rotation_euler = (math.pi / 2, 0, 0); l.scale = (1.6, 1.6, 1.6)
    c = kuhklein(); j = join(*flat(c)); j.rotation_euler = (math.radians(-8), 0, math.radians(90)); j.location = (0, 0, 1.25); pick(j); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    a = j.data.color_attributes["Col"]
    for d in a.data:
        v = max(d.color[:3]); q = (1.0, .8, .22) if v > .7 else (.74, .47, .08); d.color = (*q, 1)
    fl = tube([(-.3, .2, 2.9), (.3, .2, 3.4), (.55, .25, 4.0)], .05, "8a5a14", 4, 1)
    part("denkmal", l, j, dist=.8, k=.4)

def alles():
    kuhkopf(); molkerei(); oma(); fahrschule(); keller(); seilbahn(); fabrik(); boerse(); wellness(); bahnhof(); labor(); roboter(); tempel(); rakete(); denkmal(); schilder()

if __name__ == "__main__":
    reset(); teile(); part("kuh_klein", kuhklein(), floor=True); part("kuh_bad", kuhklein(True)); alles()
    for o in done: print("  %-16s %5d" % (o.name, tris(o)))
    export("bau", done)
