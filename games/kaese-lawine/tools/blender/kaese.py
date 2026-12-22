"""Käselaib, Radius 1, Achse = X. Die Vertexfarbe ist eine Maske, das Spiel malt Sorte und Rinde darüber (Meshes.cheese):
Rot = Bereich (0 Rinde, 0.25 Siegel, 0.5 Banderole, 1 Teig), Grün = Licht (Rille und Löcher sind dunkler), Blau = wie tief im Loch.
laib = frisch, laib_1 / laib_2 = angeschlagen mit Bissen, laib_k = einfache Fassung für Stapel."""
from fahrt_kit import *
RIND, SEAL, BAND, TEIG = 0.0, 0.25, 0.5, 1.0
PROFILE = [(0, .488), (.35, .49), (.62, .484), (.79, .468), (.835, .45), (.858, .452), (.885, .482), (.93, .487), (.968, .455), (.99, .39), (.998, .31), (1.0, .235), (1.016, .205), (1.018, .1)]

# Löcher auf den Seiten: (Abstand, Winkel in Grad, Radius), auf dem Rand und auf der Lauffläche: (x, Winkel, Radius)
SEITE = [[(.30, 20, .17), (.56, 78, .125), (.52, 142, .2), (.24, 205, .1), (.60, 222, .13), (.50, 300, .18), (.68, 345, .08), (.08, 100, .07)],
         [(.34, 50, .19), (.60, 5, .11), (.58, 110, .14), (.26, 170, .09), (.50, 195, .2), (.63, 262, .1), (.36, 292, .15), (.66, 325, .13)]]
RAND = [(.44, 48, .17), (-.45, 158, .19), (.43, 262, .15), (-.44, 318, .14)]
LAUF = [(-.30, 95, .10), (.31, 176, .12), (-.31, 232, .09), (.30, 338, .10)]
BISSE = [[(.5, 15, .34), (-.42, 200, .36)], [(.5, 15, .38), (-.42, 200, .4), (.44, 112, .4), (-.5, 285, .42), (.5, 235, .3)]]

def rad(r, a, x):
    a = math.radians(a); return (x, r * math.sin(a), r * math.cos(a))

def laib(name, seg=42, holes=True, bisse=(), klein=False):
    prof = PROFILE + [(r, -z) for r, z in reversed(PROFILE)]
    if not holes: prof = [(0, .488), (.80, .468), (.858, .452), (.93, .487), (.985, .40), (1.0, .235), (1.016, .205)]; prof += [(r, -z) for r, z in reversed(prof)]
    body = lathe(prof, None, rot=(0, 90, 0), seg=seg); join(body)
    orig = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get()); smooth = [v.normal.copy() for v in body.data.vertices]; faces = [tuple(f.vertices) for f in body.data.polygons]; pts = [v.co.copy() for v in body.data.vertices]
    cut = []                                        # (Mitte, Radius)
    if holes:
        for j, sd in enumerate((1, -1)):
            for d, a, r in SEITE[j]: cut.append((rad(d, a, sd * (.49 + r * .22)), r * 1.05))
        for x, a, r in RAND: cut.append((rad(.96, a, x), r))
        for x, a, r in LAUF: cut.append((rad(1.03, a, x), r))
    if klein:
        for j, sd in enumerate((1, -1)):
            for d, a, r in SEITE[j][:6]: cut.append((rad(d, a, sd * (.49 + r * .3)), r * 1.05))
    for x, a, r in bisse:                           # ein Biss besteht aus drei Zahnbögen
        for k in (-1, 0, 1): cut.append((rad(1.06, a + k * 17, x), r * (.62 if k else .74)))
    for i, (p, r) in enumerate(cut):
        c = ball(p, r, None, (i * 40, i * 70, 0), seg=(8 if klein else 14) if r > .12 else (6 if klein else 10))
        mod(body, "BOOLEAN", operation="DIFFERENCE", object=c, solver="EXACT"); bpy.data.objects.remove(c)
    mod(body, "TRIANGULATE")
    pick(body); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(62))
    obs = [body]
    me = body.data; a = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = a
    cv = [(Vector(p), r) for p, r in cut]
    nor = [Vector(c.vector) for c in me.corner_normals]
    for poly in me.polygons:
        m = poly.center; r = math.hypot(m.y, m.z); inn = min([(m - p).length - q for p, q in cv] or [1]) < .004 and orig.find_nearest(m)[3] > .002
        zone = TEIG if inn else BAND if abs(m.x) < .2345 and r > .9 else RIND if r > .85 else TEIG
        for li in poly.loop_indices:
            co = me.vertices[me.loops[li].vertex_index].co
            surf = .0
            if not inn:                             # Normalen vom glatten Laib, sonst schmieren die Lochränder über die Fläche
                hit = orig.find_nearest(co); f = faces[hit[2]]; w = [1 / ((pts[i] - hit[0]).length + 1e-4) for i in f]
                nor[li] = sum((smooth[i] * k for i, k in zip(f, w)), Vector()).normalized()
            if inn:                                 # Tiefe unter der ursprünglichen Oberfläche
                surf = min(1, max(0, min(1.0 - math.hypot(co.y, co.z), .5 - abs(co.x)) / .14))
            rr = math.hypot(co.y, co.z); light = 1 - .28 * surf if inn else 1 - .38 * max(0, 1 - abs(rr - .842) / .035) * (abs(co.x) > .42)
            a.data[li].color = (zone, light, max(surf, .04) if inn else 0, 1)
    me.normals_split_custom_set(nor)
    for i in range(5):                              # Siegel mit Kuhkopf auf der Banderole
        ang = i * 72 + 8; g = rad(1.018, ang, 0); rot = (-ang, 0, 0)
        def flach(o, z, zone, dx=0, dy=0, dr=0, sc=(1, 1, 1)):
            o.scale = sc; o.rotation_euler = _r((0, 0, dr)); o.location = (dx, dy, 0); pick(o); bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
            o.rotation_euler = _r((-ang, 0, 0)); o.location = Vector(rad(1.016 + z, ang, 0)); pick(o); bpy.ops.object.transform_apply(location=True, rotation=True)
            c = o.data.color_attributes.get("Col") or o.data.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); o.data.color_attributes.active_color = c
            for d in c.data: d.color = (zone, 1, 0, 1)
            obs.append(o)
        flach(lathe([(0, .02), (.165, .02), (.184, .005), (.184, -.02)], None, seg=14 if holes else 8), 0, SEAL)
        if holes:
            c0 = lambda r, n: cyl((0, 0, 0), r, r * .9, .02, None, seg=n, bevel=0)
            flach(c0(.088, 8), .024, BAND, 0, .01, 22, (.85, 1.05, 1)); flach(c0(.07, 8), .028, BAND, 0, -.07, 22, (1.2, .75, 1))
            for sx in (-1, 1):
                flach(c0(.045, 6), .022, BAND, sx * .105, .045, sx * 14, (1.2, .6, 1)); flach(c0(.04, 3), .022, BAND, sx * .055, .115, sx * 12, (.7, 1.2, 1))
                flach(c0(.021, 5), .036, SEAL, sx * .034, .025); flach(c0(.016, 5), .04, SEAL, sx * .03, -.07)
    o = join(*obs); o.name = o.data.name = name; o.data.materials.clear()
    return o

def _r(t): return tuple(math.radians(x) for x in t)

if __name__ == "__main__":
    reset()
    obs = [laib("laib"), laib("laib_1", bisse=BISSE[0]), laib("laib_2", bisse=BISSE[1]), laib("laib_k", 20, False, klein=True)]
    for o in obs: print(o.name, tris(o))
    export("kaese", obs)
    pack("kaese")
