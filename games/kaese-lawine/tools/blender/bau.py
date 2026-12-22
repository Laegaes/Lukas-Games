"""Bauteile und Blickfänge für das Käse-Imperium: models/bau.glb, ein Netz pro Teil (scripts/buildings.gd, Kit.part).
T1, T2, T3 sind Platzhalterfarben: das Spiel setzt dort eigene Farben ein, die gebackenen Schatten bleiben. Vorne ist -Y."""
from kit import *
import kit
RED, WOOD, HOLZ, CREAM, GREEN, DARK, CHEESE, RIND, HOLE = "c8372c", "8a5a34", "6b4226", "fbf6ea", "2f7a4a", "382e2c", "ffd84e", "ffa52e", "d98f26"
PINK, STEEL, GOLD, STONE, WHITE, SKIN, BLUE = "f0a09c", "aab7c6", "ffcc38", "b9b4ad", "f4f0e8", "f3c7a2", "3d8fd8"
T1, T2, T3 = "ff00ff", "00ffff", "ffff00"
TAU = math.tau
done = []

def paint(o, col, glow=False): return o if col is None else kit.paint(o, col, glow)
def blob(obs, col, *a): return paint(kit.blob(obs, WHITE, *a), col)

def shade(k, t):                      # Platzhalterfarbe t, abgedunkelt auf k (0..1)
    return "".join("%02x" % round(int(t[i:i + 2], 16) * min(k, 1)) for i in (0, 2, 4))

def mix(a, b, t):
    t = max(0, min(1, t)); t = t * t * (3 - 2 * t)
    return "".join("%02x" % round(int(a[i:i + 2], 16) * (1 - t) + int(b[i:i + 2], 16) * t) for i in (0, 2, 4))

def ring(p, r, t, col, rot=(0, 0, 0), seg=16, glow=False):
    bpy.ops.mesh.primitive_torus_add(location=p, rotation=tuple(math.radians(a) for a in rot), major_radius=r, minor_radius=t, major_segments=seg, minor_segments=4 if t < .045 else 6)
    pick(bpy.context.object); bpy.ops.object.shade_smooth(); return paint(bpy.context.object, col, glow)

def grad(o, a, b, z0, z1): return paint(o, lambda p: mix(a, b, (p.z - z0) / (z1 - z0)))

def bx(p, s, col, bevel=0.06, rot=(0, 0, 0), glow=False, seg=1):
    """Kasten mit weich gerundeten Kanten, nur 44 Dreiecke (bevel 0: 12)"""
    if bevel == 0: return box(p, s, col, rot, 0, glow=glow)
    bpy.ops.mesh.primitive_cube_add(size=1, location=p, rotation=tuple(math.radians(a) for a in rot))
    o = bpy.context.object; o.scale = s
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    mod(o, "BEVEL", width=min(bevel, min(s) * 0.45), segments=seg)
    pick(o); bpy.ops.object.shade_smooth(); mod(o, "WEIGHTED_NORMAL", keep_sharp=False, weight=100)
    return paint(o, col, glow)

def cy(p, r0, r1, h, col, rot=(0, 0, 0), seg=14, bevel=0.05, glow=False):
    """p = Mitte. Zylinder mit gerundeter Kante"""
    b = min(bevel, h * 0.4, max(r0, r1) * 0.4)
    pr = [(0, -h / 2), (max(r0 - b, 0.001), -h / 2), (r0, -h / 2 + b), (r1, h / 2 - b), (max(r1 - b, 0.001), h / 2), (0, h / 2)]
    o = lathe(pr, None, p, rot, seg); pick(o); bpy.ops.object.shade_smooth(); mod(o, "WEIGHTED_NORMAL", keep_sharp=False, weight=100)
    return paint(o, col, glow)

def eye(p, r, look=(0, 0), seg=12, lid=None, yaw=0):
    """Grosses Comic-Auge, schaut nach -Y"""
    c, s = math.cos(math.radians(yaw)), math.sin(math.radians(yaw))
    def at(x, y, z): return (p[0] + c * x - s * y, p[1] + s * x + c * y, p[2] + z)
    o = [ball(p, (r, r * .55, r * 1.18), "ffffff", (0, 0, yaw), seg), ball(at(look[0] * r, -r * .32, look[1] * r), (r * .56, r * .34, r * .68), "241a1a", (0, 0, yaw), max(seg - 2, 8)),
        ball(at(look[0] * r + r * .2, -r * .62, look[1] * r + r * .28), r * .17, "ffffff", seg=6)]
    if lid: o.append(lidded(p, r, lid, yaw, seg))
    return o

def lidded(p, r, col, yaw=0, seg=12):
    o = ball(p, (r * 1.08, r * .68, r * 1.26), col, (0, 0, yaw), seg)
    bm = bmesh.new(); bm.from_mesh(o.data)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, r * .3), plane_no=(0, 0.3, 1), clear_inner=True)
    bm.to_mesh(o.data); bm.free(); return paint(o, col)

def cut(o, cutters, col, glow=False):
    """Kugeln herausschneiden, die Schnittfläche bekommt eine eigene Farbe"""
    c = join(*cutters); t = BVHTree.FromObject(c, bpy.context.evaluated_depsgraph_get())
    mod(o, "BOOLEAN", operation="DIFFERENCE", object=c, solver="EXACT"); mod(o, "TRIANGULATE")
    hole = set()
    a = o.data.color_attributes["Col"]
    for f in o.data.polygons:
        q = o.matrix_world @ f.center; h = t.find_nearest(q)
        if h[0] is not None and h[3] < 0.02 and abs((o.matrix_world.to_3x3() @ f.normal).normalized().dot(h[1])) > 0.9:
            hole.add(f.index)
            for i in f.loop_indices: a.data[i].color = rgb(col, glow)
        else:
            for i in f.loop_indices: a.data[i].color = (*a.data[i].color[:3], .8)      # lange Dreiecke: hier keine Eckenschatten
    bpy.data.objects.remove(c)
    bm = bmesh.new(); bm.from_mesh(o.data)
    for e in bm.edges: e.smooth = len({f.index in hole for f in e.link_faces}) < 2      # Lochrand bleibt scharf
    for f in bm.faces: f.smooth = True
    bm.to_mesh(o.data); bm.free(); return mod(o, "WEIGHTED_NORMAL", keep_sharp=True, weight=100)

def paintf(o, fn):
    """Farbe je Fläche (scharfe Streifen) statt je Ecke"""
    paint(o, WHITE); a = o.data.color_attributes["Col"]
    for f in o.data.polygons:
        c = rgb(fn(o.matrix_world @ f.center))
        for i in f.loop_indices: a.data[i].color = c
    return o

def flat(*objs):
    out = []
    for o in objs: out += flat(*o) if isinstance(o, (list, tuple)) else [o]
    return out

def part(name, *objs, k=.42, dist=.5, floor=False, seams=True):
    """Alles zu einem Netz, Schatten backen, für den Export merken"""
    o = join(*flat(*objs)); o.name = o.data.name = name; o.data.materials.clear()
    mod(o, "TRIANGULATE", keep_custom_normals=True)
    if k: ao(o, k, dist, 20, floor)
    for d in o.data.color_attributes["Col"].data:
        if .7 < d.color[3] < .9: d.color = (*d.color[:3], 1)
    done.append(o); return o

def mirror(f): return [f(-1), f(1)]

# --- Käselaib in drei Dicken: T1 Rinde, T2 Anschnitt, T3 Löcher -------------------
def laib(w, col=(T1, T2, T3), seg=16, holes=True, r=1.0, sides=(-1, 1)):
    b = min(.13, w * .3); h = w / 2
    o = lathe([(0, -h), (r - b, -h), (r, -h + b * .8), (r, h - b * .8), (r - b, h), (0, h)], None, seg=seg)
    pick(o); bpy.ops.object.shade_smooth()
    paint(o, lambda p: col[1] if math.hypot(p.x, p.y) < r - b * .6 and abs(p.z) > h * .9 else shade(1.0 if abs(p.z) > h * .5 else .92, col[0]) if col[0] in (T1, T2, T3) else col[0])
    if not holes: return o
    cs = []
    for s in sides:
        for x, y, q in ((.38, .22, .2), (-.42, .18, .15), (.02, -.46, .19), (-.12, .58, .13)):
            cs.append(ball((x * s * r, y * r, s * (h + q * r * .35)), q * r, None, seg=7))
    return cut(o, cs, col[2])

def teile():
    part("laib_flach", laib(.28), dist=.25); part("laib_mittel", laib(.65), dist=.3); part("laib_dick", laib(1.4), dist=.35)
    part("laib_klein", laib(.62, seg=12, sides=(1,)), k=.2, dist=.3)      # für Stapel: Löcher nur oben
    # Fenster: Öffnung 1x1, Ursprung unten Mitte. T2 = Scheibe, T1 = Läden
    def fen():
        o = [bx((0, .0, .5), (1.24, .14, 1.24), CREAM, .07), bx((0, -.045, .5), (.94, .1, .94), T2, 0)]
        o += [bx((0, -.1, .5), (.07, .06, .96), CREAM, 0), bx((0, -.1, .56), (.96, .06, .07), CREAM, 0), bx((0, -.13, -.13), (1.36, .3, .12), CREAM, .04)]
        return o
    part("fenster", fen(), dist=.3)
    fl = [bx((0, -.24, -.02), (1.16, .24, .2), WOOD, .05)]
    for i, c in enumerate(("e8435a", "ffd84e", "ff8ab4", "e8435a")): fl += [ball((-.42 + i * .28, -.26, .13), (.15, .13, .11), "3f8a48", seg=5), ball((-.42 + i * .28, -.32, .22), .11, c, seg=5)]
    def lad(): return [[bx((s * .84, -.05, .5), (.36, .08, 1.12), T1, .03)] + [bx((s * .84, -.1, .5 + z), (.27, .05, .09), shade(.8, T1), 0) for z in (-.32, 0, .32)] for s in (-1, 1)]
    part("fenster_laden", fen(), lad(), dist=.3); part("fenster_blumen", fen(), lad(), fl, dist=.3)
    part("bullauge", ring((0, -.06, 0), .56, .1, CREAM, (90, 0, 0), 16), cy((0, -.02, 0), .5, .5, .1, T2, (90, 0, 0), 16, .02), tube([(-.24, -.09, .12), (-.12, -.09, .27), (.04, -.09, .32)], .035, "ffffff", 4, 2), dist=.3)
    # Tür: Öffnung 1x1, Ursprung unten Mitte. T1 = Türblatt
    def bogen(w, h, d, y, col):
        me = bpy.data.meshes.new("b"); bm = bmesh.new()
        ps = [(-w / 2, 0), (w / 2, 0)] + [(math.cos(a * math.pi / 8) * w / 2, h * .72 + math.sin(a * math.pi / 8) * h * .28) for a in range(9)]
        f = bm.faces.new([bm.verts.new((x, y, z)) for x, z in ps]); e = bmesh.ops.extrude_face_region(bm, geom=[f])
        bmesh.ops.translate(bm, vec=(0, -d, 0), verts=[v for v in e["geom"] if isinstance(v, bmesh.types.BMVert)])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
        o = bpy.data.objects.new("b", me); bpy.context.collection.objects.link(o)
        mod(o, "BEVEL", width=.035, segments=1, limit_method="ANGLE", angle_limit=math.radians(50)); pick(o); bpy.ops.object.shade_smooth(); mod(o, "WEIGHTED_NORMAL", keep_sharp=False, weight=100)
        return paint(o, col)
    t = [bogen(1.22, 1.12, .16, .08, CREAM), bogen(1.0, 1.0, .1, -.04, T1), bx((0, -.15, .46), (.05, .05, .9), shade(.55, T1), .02)]
    for s in (-1, 1): t += [bx((s * .24, -.155, .24), (.34, .05, .34), shade(.82, T1), .03), bx((s * .24, -.155, .62), (.34, .05, .26), shade(.82, T1), .03), ball((s * .08, -.19, .42), .05, GOLD, seg=6)]
    part("tuer", t, dist=.3)
    # Dachziegel: 1 breit, 1 lang (nach -Y), liegt auf z = 0
    me = bpy.data.meshes.new("z"); bm = bmesh.new(); rows = []
    for y, w, z in ((.55, 1.0, .02), (-.25, 1.0, .13), (-.48, .82, .13), (-.6, .36, .1)):
        rows.append([bm.verts.new((x * w * .5, y, z * (1.0 if abs(x) < .9 else .45))) for x in (-1, -.45, .45, 1)])
    low = [bm.verts.new((v.co.x, v.co.y, 0)) for v in rows[-1]]; rows.append(low)
    for a, b in zip(rows, rows[1:]):
        for i in range(3): bm.faces.new((a[i], b[i], b[i + 1], a[i + 1]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if rows and sum(f.normal.z for f in bm.faces) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("z", me); bpy.context.collection.objects.link(o); pick(o); bpy.ops.object.shade_smooth()
    paint(o, lambda p: shade(.72 if p.y > .3 else 1.0 if p.z > .05 else .6, T1)); part("ziegel", o, k=0)
    # Zahnräder: Radius 1 bis zum Zahnfuss, 0.5 dick, liegt in der Wand (Achse Y). T1 = Rad
    for n in (8, 12):
        o = lathe([(.68, -.25), (1.02, -.25), (1.02, .25), (.68, .25), (.68, -.25)], None, seg=16 if n < 10 else 20); pick(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50)); paint(o, T1)
        g = [o]
        for i in range(n):
            a = i * TAU / n; z = bx((math.cos(a) * 1.14, math.sin(a) * 1.14, 0), (.36, 3.3 / n, .46), T1, .09, (0, 0, math.degrees(a)))
            g.append(z)
        for i in range(5):
            a = i * TAU / 5; g.append(bx((math.cos(a) * .46, math.sin(a) * .46, 0), (.56, .17, .34), shade(.88, T1), 0, (0, 0, math.degrees(a))))
        g += [cy((0, 0, 0), .27, .27, .62, GOLD, seg=8)]
        o = join(*g); o.rotation_euler = (math.pi / 2, 0, 0); part("zahnrad%d" % n, o, dist=.35)
    # Laterne: Käseglocke am Haken
    part("laterne", lathe([(0, 0), (.34, 0), (.36, .12), (.26, .2), (.24, .42), (.12, .55), (0, .56)], "4a4048", seg=10), cy((0, 0, 1.95), .1, .075, 3.0, "4a4048", seg=6), ring((0, 0, 1.1), .1, .05, GOLD, seg=8),
        lathe([(0, 3.5), (.26, 3.52), (.4, 3.75), (.4, 4.05), (.3, 4.25), (0, 4.3)], "ffd966", seg=10, glow=True), lathe([(0, 4.75), (.1, 4.62), (.2, 4.42), (.58, 4.2), (.56, 4.12), (0, 4.2)], RED, seg=10),
        ball((0, 0, 4.8), .1, GOLD, seg=6), [bx((math.cos(a) * .4, math.sin(a) * .4, 3.88), (.06, .06, .66), "4a4048", .02, (0, 0, math.degrees(a))) for a in (0, 1.57, 3.14, 4.71)], dist=.4, floor=True)
    # Krone: Radius 1
    kr = [lathe([(.8, 0), (.9, .02), (.92, .2), (1.0, .72), (.9, .72), (.8, .2), (.8, 0)], GOLD, seg=20)]
    for i in range(6):
        a = i * TAU / 6; x, y = math.cos(a) * .95, math.sin(a) * .95
        kr += [cy((x, y, .95), .3, .05, .66, GOLD, seg=6), ball((x * 1.02, y * 1.02, 1.34), .13, ("e8435a", "4ab4e8", "5fc86a")[i % 3], seg=8), ball((math.cos(a + .52) * .97, math.sin(a + .52) * .97, .34), .11, ("ffffff", "e8435a")[i % 2], seg=6)]
    part("krone", kr, dist=.4)
    # Flagge im Wind, 1.5 lang, hängt an x = 0
    me = bpy.data.meshes.new("f"); bm = bmesh.new(); g = []
    for i in range(6):
        u = i / 5; w = .42 - .1 * u if i < 5 else .3
        g.append([bm.verts.new((u * 1.6, math.sin(u * 5.0) * .16 * (.3 + u), z + u * .08)) for z in (-w, 0 if i < 5 else .0, w)])
    g[5][1].co.x -= .35
    for a, b in zip(g, g[1:]):
        for i in range(2): bm.faces.new((a[i], b[i], b[i + 1], a[i + 1]))
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("f", me); bpy.context.collection.objects.link(o); mod(o, "SOLIDIFY", thickness=.07, offset=0); pick(o); bpy.ops.object.shade_smooth_by_angle(angle=.8)
    paint(o, lambda p: shade(.78 + .22 * math.cos(p.x * 5.0 / 1.6 + .6), T1)); part("flagge", o, k=0)
    # Kleinkram
    fa = [grad(lathe([(0, 0), (.4, 0), (.42, .05), (.52, .45), (.52, .65), (.42, 1.05), (.4, 1.1), (.36, 1.04), (0, 1.02)], None, seg=12), HOLZ, WOOD, 0, .8)]
    fa += [ring((0, 0, z), r, .04, "5a5560", seg=12) for z, r in ((.18, .465), (.92, .465))]
    part("fass", fa, floor=True)
    ki = [bx((0, 0, .5), (.95, .95, .95), "b98a52", .04)]
    for s in (-1, 1): ki += [bx((s * .43, 0, .5), (.14, 1.02, 1.02), "9a6a38", .04), bx((0, 0, .5 + s * .42), (.98, 1.0, .15), "a87642", .04)]
    ki.append(bx((0, 0, .5), (.16, 1.04, .84), T1, .04)); part("kiste", ki, dist=.3, k=.3)
    part("heu", grad(lathe([(0, -.75), (.72, -.75), (.86, -.62), (.86, .62), (.72, .75), (0, .75)], None, (0, 0, .86), (0, 90, 0), 14), "c99a34", "f0c850", 0, 1.4), [ring((s * .76, 0, .86), r, .035, "d8a83c", (0, 90, 0), 12) for s in (-1, 1) for r in (.4,)], [ring((x, 0, .86), .87, .03, "8a5a14", (0, 90, 0), 12) for x in (-.35, .35)], floor=True)
    part("milchkanne", lathe([(0, 0), (.44, 0), (.5, .06), (.5, .78), (.3, 1.02), (.3, 1.16), (.4, 1.22), (.4, 1.32), (.12, 1.4), (0, 1.4)], T1, seg=12), ring((0, 0, .7), .5, .035, shade(.7, T1), seg=12), [tube([(s * .48, 0, .62), (s * .68, 0, .72), (s * .6, 0, .95), (s * .34, 0, 1.02)], .045, shade(.7, T1), 4, 2) for s in (-1, 1)], floor=True)
    ku = [grad(lathe([(0, 0), (.5, 0), (.58, .06), (.74, .62), (.82, .66), (.8, .78), (.66, .76), (0, .74)], None, seg=10), HOLZ, WOOD, 0, .7), ring((0, 0, .36), .665, .045, "e8dcc0", seg=10)]
    for i in range(6):
        a = i * TAU / 6; r = .42 if i else 0
        ku.append(ball((math.cos(a) * .4, math.sin(a) * .4, .86), (.3, .3, .2), "4c9c4a", seg=6)); ku.append(ball((math.cos(a + .4) * .42, math.sin(a + .4) * .42, 1.06 + .08 * (i % 2)), .2, (T1, "ffffff", T1, "ffe04a", T1, "ffffff")[i], seg=6))
    ku.append(ball((0, 0, 1.05), (.32, .32, .26), "5fb45a", seg=8)); part("kuebel", ku, floor=True)
    bu = blob([ball((0, 0, .42), (.62, .46, .5), None), ball((-.38, .08, .55), (.42, .4, .4), None), ball((.4, -.06, .5), (.42, .4, .42), None), ball((.05, .05, .78), (.4, .36, .3), None)], "2f7a4a", .1, 4, 90)
    part("busch", paint(bu, lambda p: shade(.6 + .4 * max(0, min(1, p.z)), T1)), k=.3, floor=True)
    sm = [cy((0, 0, 1.4), .07, .07, 2.8, WHITE, seg=6), ball((0, 0, 3.42), .12, GOLD, seg=6)]
    o = lathe([(0, 3.4), (.75, 3.18), (1.35, 2.78), (1.5, 2.55), (1.36, 2.62), (0, 3.2)], None, seg=12); paint(o, lambda p: T1 if int((math.atan2(p.y, p.x) / TAU * 12 + 12.01)) % 2 else CREAM); part("schirm", sm, o, dist=.6)
    part("huetchen", bx((0, 0, .05), (.86, .86, .1), "e86414", .04), grad(cy((0, 0, .55), .32, .09, 1.0, "ff7a1e", seg=10), "ff7a1e", "ff9a4e", 0, 1), cy((0, 0, .58), .245, .18, .26, "ffffff", seg=10), floor=True)
    # Dächer: Kegel und Pagode, Radius/Halbbreite 1, Höhe 1. T1 = Ziegel
    pr = []
    for i in range(6):
        u = i / 6; r0 = (1 - u) ** 1.25 * 1.0 + .03; r1 = (1 - (i + 1) / 6) ** 1.25 + .03
        pr += [(r0 * 1.0, u + .0), (r0 * 1.0, u + .045), ((r0 * .45 + r1 * .55), u + .12)]
    pr = [(0, .04), (.8, .0)] + pr + [(.04, 1.0), (0, 1.04)]
    o = lathe(pr, None, seg=16); paint(o, lambda p: shade(.72 + .28 * (1 - ((p.z * 6 + 6.0) % 1)) if p.z > .02 else .55, T1)); part("kegeldach", o, k=.3, dist=.3)
    o = lathe([(0, .02), (.8, 0), (1, .0), (1, .08), (.58, .42), (.66, .44), (.3, .74), (.36, .76), (.03, 1.04), (0, 1.05)], None, seg=9); paint(o, lambda p: shade(.75 if .3 < p.z < .43 or .6 < p.z < .75 else .55 if p.z < .03 else 1, T1)); part("spitzdach", o, k=.2, dist=.3)
    me = bpy.data.meshes.new("p"); bm = bmesh.new(); g = []
    N = 5
    for lv in range(N):
        u = lv / (N - 1); r = (1 - u) ** 1.6 * .94 + .06; row = []
        for i in range(16):
            sd = i // 4; f = (i % 4) / 4; c0 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][sd]; c1 = [(-1, -1), (1, -1), (1, 1), (-1, 1)][(sd + 1) % 4]
            x, y = c0[0] + (c1[0] - c0[0]) * f, c0[1] + (c1[1] - c0[1]) * f; e = abs(2 * f - 1) ** 3 * (1 - u) ** 3
            row.append(bm.verts.new((x * r * (1 + .06 * e), y * r * (1 + .06 * e), u * .92 + .24 * e + .08)))
        g.append(row)
    for a, b in zip(g, g[1:]):
        for i in range(16): bm.faces.new((a[i], a[(i + 1) % 16], b[(i + 1) % 16], b[i]))
    bm.faces.new(g[-1]); lo = [bm.verts.new((v.co.x * .97, v.co.y * .97, v.co.z - .1)) for v in g[0]]
    for i in range(16): bm.faces.new((lo[i], lo[(i + 1) % 16], g[0][(i + 1) % 16], g[0][i]))
    c = bm.verts.new((0, 0, .2))
    for i in range(16): bm.faces.new((lo[(i + 1) % 16], lo[i], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("p", me); bpy.context.collection.objects.link(o); pick(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40)); paint(o, lambda p: shade(.75 + .25 * max(0, 1 - p.z * .4), T1))
    ec = []
    for sx in (-1, 1):
        for sy in (-1, 1):
            ps = [(sx * r, sy * r, z) for r, z in ((1.04, .36), (.72, .3), (.42, .47), (.16, .78))]
            ec += [tube(ps, .05, shade(.62, T1), 4, 1), ball((sx * 1.05, sy * 1.05, .42), .075, GOLD, seg=6)]
    part("pagode", o, ec, ball((0, 0, 1.06), .12, GOLD, seg=8), dist=.4)
    # Säule: Radius 0.6, Höhe 5.4. T1 = Kapitell
    o = lathe([(.62, .45), (.66, .6), (.6, 1.6), (.52, 4.75), (.6, 4.85)], None, seg=16); g = o.data
    for v in g.vertices:
        if .5 < v.co.z < 4.8:
            i = round(math.atan2(v.co.y, v.co.x) / TAU * 16) % 2
            if i: v.co.x *= .9; v.co.y *= .9
    grad(o, "d8cfc0", WHITE, .4, 2.4)
    part("saeule", o, bx((0, 0, .15), (1.6, 1.6, .3), "ddd4c4", .06), cy((0, 0, .38), .78, .72, .22, WHITE, seg=14), cy((0, 0, 4.92), .62, .8, .2, T1, seg=14), bx((0, 0, 5.2), (1.7, 1.7, .42), T1, .1), dist=.6, floor=True)
    part("glocke", lathe([(0, 0), (.16, -.02), (.34, -.2), (.44, -.75), (.72, -1.08), (.76, -1.2), (.66, -1.2), (0, -.9)], GOLD, seg=14), ball((0, 0, -1.22), .2, "8a5a14", seg=8), ring((0, 0, .06), .12, .05, GOLD, (90, 0, 0), 8), bx((0, -.42, -.55), (.24, .05, .2), "e8a820", .02))
    ha = [grad(cy((0, 0, 2.0), .2, .17, 4.0, None, seg=8), HOLZ, "b07c48", 0, 4), cy((0, 0, 4.25), .95, .95, 2.6, "8b98a8", (0, 90, 0), 12, .2), cy((-1.32, 0, 4.25), 1.02, 1.02, .34, "aab7c6", (0, 90, 0), 12, .1), cy((1.32, 0, 4.25), 1.02, 1.02, .34, RED, (0, 90, 0), 12, .1), ring((0, 0, 4.25), .97, .07, GOLD, (0, 90, 0), 14)]
    ha += [eye((s * .42, -.9, 4.45), .26, (0, -.2), 10) for s in (-1, 1)] + [tube([(-.3, -.97, 3.95), (0, -1.0, 3.82), (.3, -.97, 3.95)], .05, DARK, 4, 3)]
    part("hammer", ha, dist=.6)

# --- Kühe für Bad, Statue und Börse (klein) ---------------------------------------
def kuhklein(bad=False):
    b = blob([ball((0, 0, 1.35), (.6, 1.05, .6), None), ball((0, -.95, 1.75), (.34, .5, .42), None, (-30, 0, 0))], WHITE, .11, 6, 260)
    fl = [patch(b, ball(p, s, None, seg=10), DARK, .015) for p, s in (((.55, -.1, 1.55), (.35, .4, .38)), ((-.5, .6, 1.5), (.36, .4, .4)))]
    h = [ball((0, -1.35, 2.1), (.4, .42, .4), WHITE, seg=10), ball((0, -1.72, 1.92), (.36, .27, .25), PINK, seg=10)]
    for s in (-1, 1):
        h += [ball((s * .14, -1.95, 1.98), (.05, .04, .07), "8a3f42", seg=6), ball((s * .55, -1.25, 2.2), (.28, .08, .14), DARK if s > 0 else WHITE, (0, s * 20, s * 14), 8), tube([(s * .2, -1.25, 2.4), (s * .36, -1.25, 2.54), (s * .36, -1.3, 2.76)], [.08, .06, .02], "f3e6cc", 4, 2)]
        if bad: h += [cy((s * .2, -1.73, 2.24), .19, .19, .08, "5fbf4a", (80, 0, s * 12), 10, .02), cy((s * .2, -1.76, 2.25), .15, .15, .08, "d8f5a8", (80, 0, s * 12), 10, .02)]
        else: h += eye((s * .2, -1.68, 2.24), .13, seg=8, yaw=s * 14)
    if bad: return [b, *fl, *h, ball((0, -1.3, 2.52), (.36, .36, .26), "ff6fa8", seg=10), ball((0, -1.3, 2.76), (.2, .2, .15), "ff8fc0", seg=8)]
    l = [cy((x, y, .48), .15, .17, .96, WHITE, seg=8) for x in (-.34, .34) for y in (-.62, .72)] + [cy((x, y, .1), .19, .18, .2, DARK, seg=8) for x in (-.34, .34) for y in (-.62, .72)]
    return [b, *fl, *h, *l, ball((0, .4, .82), (.3, .32, .22), PINK, seg=8), tube([(0, 1.0, 1.7), (0, 1.3, 1.6), (.05, 1.35, .9)], [.06, .05, .04], WHITE, 4, 3), ball((.05, 1.35, .8), (.1, .1, .2), DARK, seg=6)]
