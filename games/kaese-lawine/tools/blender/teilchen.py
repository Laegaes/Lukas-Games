"""Kleine Netze für Splitter, Staub, Konfetti ... Weiß mit Graustufen, die Farbe gibt das Spiel. Größe etwa 1, siehe Teilchen in main.gd."""
from fahrt_kit import *

def zack(n, r0, r1, dick, col="ffffff", glow=False):
    """Flacher Stern mit n Zacken"""
    vs = [(math.cos(i * math.pi / n + 1.571) * (r0 if i % 2 == 0 else r1), 0, math.sin(i * math.pi / n + 1.571) * (r0 if i % 2 == 0 else r1)) for i in range(2 * n)]
    me = bpy.data.meshes.new("z"); k = 2 * n; me.from_pydata(vs + [(0, -dick, 0), (0, dick, 0)], [], [(i, (i + 1) % k, k) for i in range(k)] + [((i + 1) % k, i, k + 1) for i in range(k)]); me.update()
    o = bpy.data.objects.new("z", me); bpy.context.collection.objects.link(o); pick(o)
    if o.data.polygons[0].normal.y > 0: o.data.flip_normals()
    return paint(o, col, glow)

if __name__ == "__main__":
    reset(); rnd = random.Random(8)
    o = ball((0, 0, 0), (.5, .42, .4), None, seg=8)
    for v in o.data.vertices: v.co *= 1 + rnd.uniform(-.18, .16)
    paintf(o, lambda p: "c8b088" if (p.x > .28 or p.z > .33) else "ffffff"); done("krume", 0)
    ecke((0, 0, 0), 1.0, rind="b8b8b8", teig="ffffff"); done("ecke", 0)
    o = grid(lambda u, v: ((u - .5) * 1.5, .05 * math.sin(u * 5), (v - .5) * (.34 - .18 * abs(u - .4))), 3, 1, None, .14)
    for v in o.data.vertices: v.co.z += rnd.uniform(-.05, .05); v.co.x += rnd.uniform(-.1, .1)
    paintf(o, lambda p: "ffffff" if abs(p.z) < .1 else "d8c0a0"); done("holz", 0)
    grid(lambda u, v: ((u - .5) * 1.1, .12 * math.sin(u * 3.1), (v - .5) * .56 * math.sin(math.pi * min(.98, .04 + u * .96)) ** .8 + abs(v - .5) * .1), 5, 2, lambda p: "ffffff" if abs(p.z) < .06 else "dcdcdc", .04); done("blatt", 0)
    for i in range(3): grid(lambda u, v: ((i - 1) * .16 + (i - 1) * .22 * u * u + (v - .5) * .14 * (1 - u), .1 * i * u, u * (.9 - .15 * (i % 2)) - .4), 3, 1, "ffffff", .03)
    done("gras", 0)
    for a in (0, 60, 120): box((0, 0, 0), (1.0, .12, .13), "ffffff", (0, a, 0), bevel=0)
    for i in range(6): a = math.radians(i * 60); box((math.cos(a) * .33, 0, math.sin(a) * .33), (.09, .1, .28), "e8f2ff", (0, -i * 60, 0), bevel=0)
    done("flocke", 0)
    cyl((0, 0, .22), .22, .02, .56, "ffffff", seg=5, bevel=0); cyl((0, 0, -.2), .02, .22, .28, "c8dcf0", seg=5, bevel=0); done("kristall", 0)
    lathe([(0, -.32), (.2, -.26), (.28, -.06), (.2, .16), (.07, .38), (0, .52)], lambda p: mix("d0d0d0", "ffffff", p.z + .5), seg=8); done("tropfen", 0)
    grid(lambda u, v: ((u - .5) * .9, .18 * math.sin(u * 6), (v - .5) * .34), 5, 1, "ffffff", .03); done("konfetti", 0)
    zack(5, .5, .24, .16, "ffffff", True); done("stern", 0)
    for p, r in (((0, 0, 0), .36), ((.3, .05, -.06), .24), ((-.28, -.04, -.08), .26), ((.04, -.1, .2), .25)): ball(p, r, grad("d2d2d2", "ffffff", -.3, .3), seg=7)
    done("wolke", 0)
    a = zack(11, .5, .27, .05, "ff9a2a", True); b = zack(11, .39, .2, .06, "ffe24a", True); c = zack(9, .24, .13, .07, "fffbe0", True); b.location.y = -.03; c.location.y = -.06; done("knall", 0)
    zack(2, .6, .1, .1, "ffffff", True); done("funke", 0)
    lathe([(0, -.3), (.2, -.22), (.27, -.02), (.18, .26), (.05, .5), (0, .62)], lambda p: "ffffff", seg=7, glow=True); done("flamme", 0)
    o = ball((0, 0, 0), (.42, .36, .34), None, seg=6)
    for v in o.data.vertices: v.co *= 1 + rnd.uniform(-.16, .16)
    pick(o); bpy.ops.object.shade_flat(); paintf(o, lambda p: "ffffff" if p.z > 0 else "c0c0c0"); done("stein", 0)
    cyl((0, 0, 0), .4, .4, .12, "ffffff", (90, 0, 0), 10, .03, True); done("muenze", 0)
    grid(lambda u, v: ((u - .5) * 1.2, .2 * u * u, (v - .5) * .36 * math.sin(math.pi * min(.97, .1 + u * .87)) ** .5), 5, 2, lambda p: "c8c8c8" if abs(p.z) < .03 else "ffffff", .03); done("feder", 0)
    lathe([(0, -.5), (.012, -.2), (.02, .15), (0, .5)], "ffffff", rot=(90, 0, 0), seg=4, glow=True); done("strich", 0)
    export("teilchen", DONE)
    pack("teilchen")
