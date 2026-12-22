"""Alle Tiere. Jedes Tier ist EIN Netz mit Bewegungsdaten in den UVs; bewegt wird es im Spiel von shaders/tier.gdshader.
UV = (Körperteil / 16, Anteil an der Drehung), UV2 = (Fellart, -). Leere Objekte p1, p2 ... sind die Drehpunkte.
Körperteile: 0 Rumpf, 1 Kopf, 2-5 Beine (vl vr hl hr), 6 Schwanz, 7/8 Arm, Flosse oder Ohr links/rechts, 9 Kiefer,
10/11 Augenlid links/rechts, 12/13 Fühler, Mausohr oder Flügel, 14 Glocke, 15 Euter.
Fellart: 0 feste Farbe, 1 Fell mit Flecken, 2 Fell ohne Flecken, 3 Fleckfarbe, 4 Auge. Alle Tiere schauen beim Bauen nach -Y.
Aufruf: python tiere.py [name ...]"""
from kit import *
from mathutils.interpolate import poly_3d_calc

FELL, FLECK = "fbf6ea", "382e2c"
WEISS, PUPILLE = "ffffff", "1c1416"

def ring(p, r, t, col, rot=(0, 0, 0), seg=16, glow=False, fein=5):
    """Wie kit.ring, aber sparsam"""
    bpy.ops.mesh.primitive_torus_add(location=p, rotation=tuple(math.radians(a) for a in rot), major_radius=r, minor_radius=t, major_segments=seg, minor_segments=fein)
    bpy.ops.object.shade_smooth(); return paint(bpy.context.object, col, glow)

def _layer(me, n): return me.uv_layers.get(n) or me.uv_layers.new(name=n)

def teil(o, t, w=1.0, fell=0):
    """Körperteil, Anteil und Fellart eintragen. t darf eine Funktion pos -> (teil, anteil) sein."""
    me = o.data; _layer(me, "UVMap"); _layer(me, "UV2"); a = me.uv_layers["UVMap"]; b = me.uv_layers["UV2"]
    bpy.context.view_layer.update()
    for l in me.loops:
        k, g = t(o.matrix_world @ me.vertices[l.vertex_index].co) if callable(t) else (t, w)
        a.data[l.index].uv = (k / 16, 1 - g); b.data[l.index].uv = (fell / 4, 1)
    return o

def glatt(a, b, x):
    x = max(0.0, min(1.0, (x - a) / (b - a))); return x * x * (3 - 2 * x)

def lid(p, r, h, col, auf=138, seg=12):
    """Halbe Kugelschale über dem Auge, nach hinten geklappt. Zum Blinzeln dreht der Shader sie nach vorn."""
    o = ball((0, 0, 0), r, None, seg=seg); me = o.data; bm = bmesh.new(); bm.from_mesh(me)
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0.0, 0), plane_no=(0, 1, 0), clear_outer=True)
    bm.to_mesh(me); bm.free()
    o.data.transform(Matrix.Rotation(math.radians(-auf), 4, "X")); o.data.transform(Matrix.Diagonal((1, 1, h, 1)))
    o.location = p; bpy.context.view_layer.update()
    return paint(o, col)

def haut(obs, col, voxel, smooth, faces):
    """Wie kit.blob, aber die Normalen kommen vom feinen Körper: wenige Dreiecke, trotzdem glatt"""
    o = join(*obs); o.data.materials.clear()
    mod(o, "REMESH", mode="VOXEL", voxel_size=voxel); mod(o, "SMOOTH", factor=0.6, iterations=smooth)
    me = o.data; me.calc_loop_triangles(); vs = [v.co.copy() for v in me.vertices]; ns = [v.normal.copy() for v in me.vertices]
    fs = [tuple(t.vertices) for t in me.loop_triangles]; bvh = BVHTree.FromPolygons(vs, fs)
    n = len(fs)
    if n > faces: mod(o, "DECIMATE", ratio=faces / n)
    pick(o); bpy.ops.object.shade_smooth(); me = o.data; out = []
    for v in me.vertices:
        q, _, i, _ = bvh.find_nearest(v.co); a, b, c = fs[i]
        wa, wb, wc = poly_3d_calc([vs[a], vs[b], vs[c]], q); out.append((ns[a] * wa + ns[b] * wb + ns[c] * wc).normalized())
    me.normals_split_custom_set_from_vertices(out)
    return paint(o, col)

def auge(p, r, h=1.3, weiss=WEISS, lidfarbe=FELL, fell=2, k=0, seg=12, auf=138):
    """k = 0 links (x < 0), 1 rechts. Pupille und Glanz malt der Shader (Fellart 4), darum kann das Tier überallhin schauen."""
    return [teil(ball(p, (r, r, r * h), weiss, seg=seg), 1, 1, 4), teil(lid(p, r * 1.1, h, lidfarbe, auf, seg), 10 + k, 1, fell)]

def ruhig(o, runden=4):
    """Eckenschatten auf glatten Körpern weichzeichnen, sonst gibt es Streifen"""
    me = o.data; c = me.color_attributes["Col"]; uv = me.uv_layers["UV2"].data; n = len(me.vertices); k = [None] * n
    ls = [l for l in me.loops if .1 < uv[l.index].uv[0] < .4]
    for l in ls: k[l.vertex_index] = c.data[l.index].color[0] / rgb(FELL)[0]
    nb = [[] for _ in range(n)]
    for e in me.edges:
        i, j = e.vertices; nb[i].append(j); nb[j].append(i)
    for _ in range(runden):
        neu = list(k)
        for i in range(n):
            q = [k[j] for j in nb[i] if k[j] is not None]
            if k[i] is not None and q: neu[i] = (k[i] + sum(q) / len(q)) / 2
        k = neu
    f = rgb(FELL)
    for l in ls: c.data[l.index].color = (*[x * k[l.vertex_index] for x in f[:3]], 1)

def fertig(name, gruppen, pivots, dreh=False, shade=.5, dist=.7, floor=True):
    """gruppen: {objektname: [objekte]}; das erste Objekt ist das Tier, weitere sind Zubehör. Alles in eine Datei."""
    obs = []
    for n, g in gruppen.items():
        o = join(*g); o.name = o.data.name = n; o.data.materials.clear(); mod(o, "TRIANGULATE", keep_custom_normals=True); obs.append(o)
    for o in obs: ao(o, shade, dist, floor=floor, others=[] if o is obs[0] else [obs[0]])
    ruhig(obs[0])
    leer = []
    for k, p in pivots.items():
        e = bpy.data.objects.new("p%d" % k, None); bpy.context.collection.objects.link(e); e.location = p; leer.append(e)
    if dreh:
        m = Matrix.Rotation(math.pi, 4, "Z")
        for o in obs: o.data.transform(m)
        for e in leer: e.location = m @ e.location
    speichern(name, obs + leer)
    return obs

def speichern(name, obs):
    pick(*obs)
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name + ".glb")), use_selection=True, export_yup=True, export_apply=True, export_materials="NONE",
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_texcoords=True, export_animations=False, export_skins=False)
    print("MODELL %-10s %s  %d KB" % (name, " ".join("%s:%d" % (o.name, tris(o)) for o in obs if o.type == "MESH"), (OUT / (name + ".glb")).stat().st_size // 1024))

# --- Kuh ---------------------------------------------------------------------
P, P2, HORN, GOLD = "f4a7a2", "d97f80", "e2c893", "ffc52e"
BEINE = {2: (-.34, -.56), 3: (.34, -.56), 4: (-.36, .8), 5: (.36, .8)}

KC, KS = Vector((0, -1.0, 1.75)), 1.16      # der Kopf ist absichtlich zu groß
def kp(p): return tuple(KC + (Vector(p) - KC) * KS)
def gross(o):
    """Kopfteil samt Lage vergrößern"""
    bpy.context.view_layer.update(); o.matrix_world = Matrix.Translation(KC) @ Matrix.Scale(KS, 4) @ Matrix.Translation(-KC) @ o.matrix_world
    bpy.context.view_layer.update(); return o

def kuh_haut(p):
    """Rumpf, Hals und Beine sind eine Haut: je tiefer am Bein, desto mehr dreht sie mit"""
    if p.y < -.62 and p.z > 1.2:
        w = 1 - glatt(-1.14, -.6, p.y - (p.z - 1.75) * .35)
        return (1, w) if w > 0 else (0, 0)
    w = 1 - glatt(.62, 1.02, p.z)
    k = min(BEINE, key=lambda k: (p.x - BEINE[k][0]) ** 2 + (p.y - BEINE[k][1]) ** 2)
    if w > 0 and (Vector((p.x, p.y)) - Vector(BEINE[k])).length < .42: return (k, w)
    return (0, 0)

def kuh(klein=False):
    s = (lambda a, b: b if klein else a)
    f = [ball((0, .2, 1.2), (.66, .84, .58), None), ball((0, -.45, 1.24), (.57, .52, .57), None), ball((0, .7, 1.28), (.6, .46, .55), None),
        ball((0, -.85, 1.55), (.38, .38, .48), None, (-30, 0, 0)), ball((0, 1.0, 1.5), (.24, .2, .2), None)]
    f += [gross(o) for o in (ball((0, -1.28, 2.0), (.46, .41, .41), None), ball((0, -1.4, 1.88), (.38, .36, .3), None))]
    for x, y in BEINE.values():
        f += [cyl((x, y, .6), .175, .25, .92, None, bevel=0), ball((x, y, 1.0), (.27, .3, .32), None), ball((x, y, .2), (.185, .195, .14), None)]
    hk = teil(haut(f, FELL, .04, 7, s(1800, 620)), kuh_haut, fell=1)
    out = [hk]; k = []
    sg = s(14, 8)
    # Euter (Melkroboter und Eimer stehen darauf eingestellt)
    out += [teil(ball((0, .52, .76), (.31, .32, .25), P, seg=sg), 15)]
    for x in (-.12, .12):
        for y in (.41, .64): out += [teil(cyl((x, y, .53), .038, .058, .17, P2, seg=s(8, 5), bevel=0), 15)]
    # Hufe mit Spalt
    for b, (x, y) in BEINE.items():
        out += [teil(lathe([(.15, .27), (.215, .235), (.235, .06), (.215, 0), (0, 0)], "4a3c38", (x, y, 0), seg=s(12, 8)), b)]
        if not klein: out += [teil(ball((x, y - .22, .08), (.018, .035, .1), "241b1a", seg=6), b)]
    # Kopf: Schnauze, Kiefer, Nüstern, Schmunzeln
    k += [teil(ball((0, -1.68, 1.87), (.37, .28, .225), P, (-6, 0, 0), sg), 1), teil(ball((0, -1.62, 1.68), (.27, .24, .125), P2, (-4, 0, 0), s(12, 8)), 9)]
    if not klein: k += [teil(tube([(-.37, -1.72, 1.84), (-.27, -1.86, 1.73), (0, -1.93, 1.68), (.27, -1.86, 1.73), (.37, -1.72, 1.84)], [.012, .02, .02, .02, .012], "8f3f45", seg=4, res=3), 1)]
    for i, x in enumerate((-1, 1)):
        k += [teil(ball((.14 * x, -1.93, 1.94), (.055, .04, .07), "8f3f45", (0, 18 * x, 14 * x), s(8, 6)), 1)]
        if not klein: k += [teil(ball((.4 * x, -1.5, 1.95), (.08, .11, .075), "f8b9ae", seg=8), 1)]
        k += auge((.22 * x, -1.565, 2.2), .145, 1.28, k=i, seg=s(12, 8))
        # Ohren hängen leicht, innen rosa
        k += [teil(ball((.62 * x, -1.24, 2.12), (.26, .07, .135), FLECK, (0, 20 * x, 12 * x), s(12, 8)), 7 + i, 1, 3), teil(ball((.61 * x, -1.285, 2.11), (.19, .05, .088), P, (0, 20 * x, 12 * x), s(8, 6)), 7 + i)]
        k += [teil(tube([(.19 * x, -1.2, 2.32), (.36 * x, -1.2, 2.42), (.42 * x, -1.24, 2.54), (.37 * x, -1.29, 2.64)], [.088, .08, .058, .025], lambda p: "f3e2b8" if p.z < 2.62 else "b98a4e", seg=s(8, 4), res=s(3, 2)), 1)]
    # Haarschopf
    for a, x, z in ((0, 0, 2.44), (-26, -.1, 2.41), (26, .1, 2.41)):
        k += [teil(ball((x, -1.4, z), (.08, .14, .1), FELL, (28, a, 0), s(8, 6)), 1, 1, 2)]
    if not klein:      # Gänseblümchen im Maul
        k += [teil(tube([(.16, -1.82, 1.71), (.34, -1.96, 1.73), (.46, -2.0, 1.82)], .013, "5fa347", seg=4, res=3), 9)]
        k += [teil(ball((.47 + .055 * math.cos(a), -2.0, 1.83 + .055 * math.sin(a)), (.036, .02, .036), "ffffff", seg=6), 9) for a in (0, 1.26, 2.5, 3.8, 5)] + [teil(ball((.47, -2.015, 1.83), .03, GOLD, seg=6), 9)]
    out += [gross(o) for o in k]
    # Halsband mit Glocke
    out += [teil(ring((0, -.98, 1.6), .43, .055, "c8372c", (40, 0, 0), s(20, 12)), 1, .6)]
    out += [teil(lathe([(0, .17), (.08, .16), (.12, .03), (.175, -.12), (.18, -.155), (.12, -.15)], GOLD, (0, -1.35, 1.13), seg=s(14, 8)), 14), teil(ball((0, -1.35, .97), .055, "8a5a14", seg=s(8, 6)), 14)]
    # Schwanz
    out += [teil(tube([(0, 1.09, 1.55), (0, 1.31, 1.56), (0, 1.37, 1.2), (0, 1.35, .92)], [.06, .05, .04, .035], FELL, seg=s(6, 4), res=s(4, 2)), 6, 1, 2), teil(ball((0, 1.35, .8), (.1, .1, .2), FLECK, seg=s(8, 6)), 6, 1, 3)]
    return out

KUH_P = {1: (0, -.78, 1.55), 2: (-.34, -.56, 1.0), 3: (.34, -.56, 1.0), 4: (-.36, .8, 1.0), 5: (.36, .8, 1.0), 6: (0, 1.12, 1.55), 7: kp((-.4, -1.24, 2.16)), 8: kp((.4, -1.24, 2.16)),
    9: kp((0, -1.4, 1.76)), 10: kp((-.22, -1.565, 2.2)), 11: kp((.22, -1.565, 2.2)), 14: (0, -1.34, 1.31), 15: (0, .52, .98)}

def _r(r): return tuple(math.radians(a) for a in r)

def stern(p, r, d, col, rot=(0, 0, 0), glow=False):
    bm = bmesh.new(); me = bpy.data.meshes.new("s")
    v = [bm.verts.new((math.sin(i * math.pi / 5) * r * (1 if i % 2 == 0 else .48), 0, math.cos(i * math.pi / 5) * r * (1 if i % 2 == 0 else .48))) for i in range(10)]
    g = bmesh.ops.extrude_face_region(bm, geom=[bm.faces.new(v)])
    bmesh.ops.translate(bm, vec=(0, d, 0), verts=[x for x in g["geom"] if isinstance(x, bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("s", me); bpy.context.collection.objects.link(o); o.location = p; o.rotation_euler = _r(rot); pick(o)
    mod(o, "BEVEL", width=d * .25, segments=1)
    return paint(o, col, glow)

def k1(*obs): return [teil(gross(o), 1) for o in obs]        # am Kopf
def k0(*obs): return [teil(o, 0) for o in obs]        # am Rumpf

def kuh_zubehoer():
    d = {}
    # Bergkuh: Blumenkranz vom Almabtrieb
    b = [ring((0, -1.28, 2.42), .33, .045, "4f9444", (12, 0, 0), 14)]
    for i in range(9):
        a = i * math.tau / 9; p = Vector((math.cos(a) * .34, -1.28 + math.sin(a) * .34, 2.46 - math.sin(a) * .07)); c = ["ff5c8a", "ffffff", "ffd23a"][i % 3]
        b += [ball(p, (.105, .105, .075), c, seg=8), ball(p + Vector((0, 0, .065)), .04, "ffb52e" if i % 3 else "fff3c0", seg=6)]
    d["berg"] = k1(*b)
    # Turbokuh: Rennbrille auf der Stirn, zwei Raketen auf dem Rücken
    b = [ring((0, -1.3, 2.32), .43, .04, "3a3038", (14, 0, 0), 18)]
    for x in (-.17, .17): b += [cyl((x, -1.67, 2.45), .16, .15, .1, "f4f4f4", (72, 0, 0), 14), cyl((x, -1.71, 2.465), .115, .115, .06, "58c8f0", (72, 0, 0), 12, 0, True)]
    r = [box((0, .3, 1.8), (.5, .5, .12), "4a4048", bevel=.05)]
    for x in (-.27, .27):
        r += [lathe([(0, -.62), (.13, -.42), (.19, -.15), (.19, .35), (.15, .42)], "e8ecf2", (x, .35, 1.98), (-90, 0, 0), 12), lathe([(.195, -.15), (.13, -.42), (0, -.64)], "e0412f", (x, .35, 1.98), (-90, 0, 0), 12),
            cyl((x, .84, 1.98), .15, .2, .16, "4a4048", (-90, 0, 0), 12), cyl((x, 1.06, 1.98), .15, .01, .42, "ff9a2e", (-90, 0, 0), 10, 0, True), box((x + (.2 if x > 0 else -.2), .6, 1.98), (.2, .3, .05), "e0412f", bevel=.02)]
    d["turbo"] = k1(*b) + k0(*r)
    # Edelkuh: Zylinder, Monokel, Fliege
    b = [cyl((.05, -1.25, 2.47), .34, .34, .05, "4a3466", (0, 7, 0), 18), cyl((.09, -1.25, 2.72), .22, .25, .46, "4a3466", (0, 7, 0), 18), cyl((.065, -1.25, 2.56), .235, .235, .1, "e8b0ff", (0, 7, 0), 18, 0),
        ring((.255, -1.72, 2.2), .165, .025, GOLD, (90, 0, 14), 18), tube([(.4, -1.68, 2.12), (.5, -1.6, 1.9), (.42, -1.5, 1.7)], .013, GOLD, 4, 4)]
    b2 = []
    for x in (-1, 1): b2 += [ball((.2 * x, -1.38, 1.33), (.19, .07, .13), "8a5ad0", (0, 14 * x, 0), 10)]
    d["edel"] = k1(*b) + [teil(o, 1, .55) for o in b2]
    # Discokuh: Afro und Sternenbrille
    b = [ball((x, y, z), r, None, seg=10) for x, y, z, r in ((0, -1.2, 2.62, .36), (-.3, -1.2, 2.5, .24), (.3, -1.2, 2.5, .24), (0, -1.05, 2.45, .3), (-.17, -1.25, 2.82, .24), (.17, -1.25, 2.82, .24))]
    b = [blob(b, "b83a9a", .05, 4, 420)] + [stern((x, -1.76, 2.19), .23, .05, "ffe04a", glow=True) for x in (-.23, .23)] + [stern((x, -1.775, 2.19), .15, .04, "3a2a6a") for x in (-.23, .23)]
    b += [ball((.12 + .1 * i, -1.38 - .05 * i, 2.9 - .12 * i), .045, c, seg=6, glow=True) for i, c in enumerate(("58e8ff", "ffe04a", "ff7ad0"))]
    d["disco"] = k1(*b)
    # Goldkuh: Krone
    b = [lathe([(.24, 0), (.27, .16), (.235, .16), (.21, .02)], GOLD, (0, -1.28, 2.41), seg=20), ring((0, -1.28, 2.42), .245, .035, "ffe48a", seg=20)]
    for i in range(7):
        a = i * math.tau / 7; p = Vector((math.sin(a) * .255, -1.28 - math.cos(a) * .255, 2.62))
        b += [cyl(p, .085, .012, .2, GOLD, seg=8, bevel=0), ball(p + Vector((0, 0, .11)), .042, ["ff4a5a", "58c8f0", "7ad860"][i % 3], seg=6, glow=True)]
    d["gold"] = k1(*b)
    # Weltraum und Mond: offener Helm, Rucksack, Antenne
    h = ball((0, -1.36, 2.08), (.66, .62, .62), None, seg=14)
    mod(h, "SOLIDIFY", thickness=.06, offset=-1); c = box((0, -1.96, 2.04), (.98, .98, .86), None, bevel=.2, seg=2)
    mod(h, "BOOLEAN", operation="DIFFERENCE", object=c, solver="EXACT"); bpy.data.objects.remove(c); pick(h); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(40)); paint(h, "eef2f8")
    b = [h, ring((0, -1.05, 1.66), .47, .07, "ff9a2e", (-52, 0, 0), 20), cyl((-.32, -1.24, 2.78), .02, .02, .4, "8a94a8", (0, -12, 0), 6, 0), ball((-.36, -1.24, 3.0), .08, "ff4a4a", seg=8, glow=True)]
    for x in (-1, 1): b += [cyl((.65 * x, -1.32, 2.1), .13, .13, .1, "ff9a2e", (0, 90, 0), 12)]
    r = [box((0, .35, 1.93), (.62, .72, .34), "dfe5ee", bevel=.1, seg=3), box((0, .05, 2.13), (.3, .1, .06), "58c8f0", bevel=.02, glow=True)]
    for x in (-.4, .4): r += [cyl((x, .4, 1.9), .12, .12, .62, "b7c0ca", (90, 0, 0), 12), cyl((x, .74, 1.9), .06, .11, .1, "6a7484", (90, 0, 0), 10, 0)]
    d["raum"] = k1(*b) + k0(*r)
    # Legendenkuh: Einhorn und Flügel
    b = [cyl((0, -1.52, 2.78), .1, .01, .66, "ffe48a", (24, 0, 0), 10, 0, True)] + [ring((0, -1.49 - .062 * i, 2.62 + .14 * i), .085 - .022 * i, .016, "ff8ad0", (24, 0, 0), 10) for i in range(4)]
    f = []
    for x in (-1, 1):
        for i in range(4): f += [teil(ball(((.62 + .19 * i) * x, .02 + .1 * i, 1.86 + .16 * i - .04 * i * i), (.36 - .05 * i, .07, .15 - .012 * i), ["ffffff", "ffe8f6", "e0ecff", "d0f4ff"][i], (0, (-38 + 10 * i) * x, 12 * x), 10), 12 if x < 0 else 13)]
    d["legende"] = k1(*b) + f
    return d

def bau_kuh():
    reset(); g = {"kuh": kuh()}; g.update(kuh_zubehoer())
    fertig("kuh_tier", g, {**KUH_P, 12: (-.45, .05, 1.72), 13: (.45, .05, 1.72)})
    reset(); fertig("kuh_herde", {"kuh": kuh(True)}, KUH_P)

# --- Maus --------------------------------------------------------------------
def bau_maus(klein=False):
    q = (lambda a: max(a // 2, 5)) if klein else (lambda a: a)
    reset(); G, ROSA = "a59fae", "f5a3b4"
    def fellchen(p): return (1, 1 - glatt(.6, .78, 1.38 - p.z)) if p.z > .6 else (0, 0)
    m = [teil(haut([ball((0, .02, .42), (.33, .31, .38), None), ball((0, -.04, .95), (.31, .29, .28), None), ball((0, -.3, .88), (.17, .18, .14), None), ball((0, 0, .7), (.2, .2, .2), None)], G, .04, 5, 230 if klein else 420), fellchen)]
    m += [teil(ball((0, -.49, .91), (.07, .055, .055), "f0788c", seg=q(8)), 9), teil(box((0, -.43, .755), (.09, .03, .09), "fffaf0", bevel=.015, seg=q(1)), 9)]
    for i, x in enumerate((-1, 1)):
        m += [teil(ball((.125 * x, -.29, 1.02), (.062, .05, .085), "15151a", seg=q(10)), 10 + i)] + ([] if klein else [teil(ball((.112 * x, -.335, 1.055), .02, WEISS, seg=6), 10 + i), teil(ball((.2 * x, -.2, .87), (.07, .05, .055), "c0b8c8", seg=6), 1)])
        m += [teil(ball((.31 * x, .02, 1.25), (.24, .06, .24), G, (0, 0, 10 * x), q(12)), 12 + i), teil(ball((.31 * x, -.022, 1.245), (.175, .04, .175), ROSA, (0, 0, 10 * x), q(10)), 12 + i)]
        m += [teil(ball((.17 * x, -.07, .07), (.115, .17, .075), ROSA, seg=q(8)), 2 + i), teil(cyl((.16 * x, 0, .16), .07, .09, .18, G, seg=q(7), bevel=0), 2 + i)]
    m += [teil(tube([(0, .3, .22), (0, .55, .12), (.05, .8, .3), (.02, .82, .62), (-.1, .74, .72)], [.045, .04, .035, .028, .016], ROSA, 4 if klein else 6, 2 if klein else 3), 6)]
    vorn, hoch = [], []
    for i, x in enumerate((-1, 1)):
        vorn += [teil(tube([(.27 * x, -.02, .62), (.4 * x, -.12, .55), (.34 * x, -.34, .54)], [.075, .07, .06], G, 4 if klein else 6, 2 if klein else 3), 7 + i), teil(ball((.33 * x, -.38, .54), .08, ROSA, seg=q(8)), 7 + i)]
        hoch += [teil(tube([(.27 * x, 0, .62), (.5 * x, -.02, .85), (.46 * x, 0, 1.38)], [.075, .07, .06], G, 4 if klein else 6, 2 if klein else 3), 7 + i), teil(ball((.45 * x, 0, 1.42), .085, ROSA, seg=q(8)), 7 + i)]
    B = "3d78c9"
    latz = [teil(lathe([(.2, .02), (.33, .12), (.375, .3), (.36, .46), (.33, .5)], B, seg=q(14)), 0), teil(box((0, -.3, .55), (.3, .06, .2), B, (-8, 0, 0), .025, 1), 0), teil(ball((0, .0, .12), (.3, .28, .12), B, seg=q(10)), 0)]
    for i, x in enumerate((-1, 1)):
        latz += [teil(tube([(.13 * x, -.31, .62), (.19 * x, -.2, .72), (.19 * x, .1, .7), (.14 * x, .3, .5)], .028, B, 4, 3), 0), teil(ball((.17 * x, -.075, .08), (.135, .19, .1), "3a3038", seg=q(8)), 2 + i)] + ([] if klein else [teil(ball((.12 * x, -.345, .61), .03, GOLD, seg=6), 0)])
    helm = [teil(o, 1) for o in (ball((0, .0, 1.13), (.3, .3, .2), "ffffff", seg=q(12)), cyl((0, -.05, 1.13), .34, .33, .05, "ffffff", (4, 0, 0), q(18), 0 if klein else .015), box((0, 0, 1.31), (.07, .4, .07), "ffffff", bevel=0 if klein else .03))]
    laib = [cyl((0, 0, 1.68), .52, .52, .4, "e8952a", seg=q(20), bevel=.06), cyl((0, 0, 1.68), .455, .455, .43, "ffd25a", seg=q(20), bevel=0 if klein else .02)]
    for i in range(6):
        a = i * 2.4 + .5; d = .11 + .055 * i; laib += [cyl((math.cos(a) * d, math.sin(a) * d, 1.68), .045 + .016 * (i % 3), .045 + .016 * (i % 3), .45, "d99a2b", seg=q(8), bevel=0)]
    laib = [teil(o, 14) for o in laib]
    D = "2e2f38"
    maf = [teil(o, 1) for o in (cyl((0, 0, 1.17), .42, .42, .045, D, (-6, 0, 0), 18, .015), cyl((0, .02, 1.31), .29, .23, .28, D, (-6, 0, 0), 14, .05), cyl((0, .005, 1.22), .295, .285, .08, "c8372c", (-6, 0, 0), 14, 0), ball((0, -.02, 1.45), (.07, .16, .05), "24252c", seg=q(8)),
        box((-.13, -.345, 1.02), (.2, .05, .13), "15151a", (0, 0, -6), .03), box((.13, -.345, 1.02), (.2, .05, .13), "15151a", (0, 0, 6), .03), box((0, -.36, 1.045), (.1, .03, .03), "15151a", bevel=.01),
        box((-.17, -.375, 1.05), (.05, .02, .03), "8a90a8", (0, -25, 0), .005), box((.09, -.375, 1.05), (.05, .02, .03), "8a90a8", (0, -25, 0), .005))]
    maf += [teil(lathe([(.16, .06), (.33, .12), (.37, .3), (.345, .5), (.24, .68), (.17, .7)], D, seg=q(14)), 0), teil(box((0, -.325, .52), (.2, .05, .3), "f4f0e6", (-16, 0, 0), .02, 1), 0), teil(box((0, -.36, .47), (.08, .03, .26), "d8402f", (-14, 0, 0), .015, 1), 0), teil(ball((0, -.33, .63), (.055, .04, .045), "d8402f", seg=q(6)), 0)]
    for i, x in enumerate((-1, 1)): maf += [teil(box((.12 * x, -.33, .6), (.1, .04, .2), "3d3f4c", (-14, 0, 24 * x), .015, 1), 0), teil(ball((.17 * x, -.075, .08), (.13, .19, .095), "1a1a20", seg=q(8)), 2 + i)]
    maf += [teil(ball((.18, -.36, .56), (.03, .02, .04), "ff5c8a", seg=q(6)), 0)]
    fertig("maus_klein" if klein else "maus", {"maus": m, "vorn": vorn, "hoch": hoch, "latz": latz, "helm": helm, "laib": laib} if klein else {"maus": m, "vorn": vorn, "hoch": hoch, "latz": latz, "helm": helm, "laib": laib, "mafia": maf},
        {1: (0, 0, .68), 2: (-.16, 0, .26), 3: (.16, 0, .26), 6: (0, .28, .24), 7: (-.27, 0, .62), 8: (.27, 0, .62), 9: (0, -.3, .88), 10: (-.125, -.29, 1.02), 11: (.125, -.29, 1.02), 12: (-.24, .02, 1.08), 13: (.24, .02, 1.08), 14: (0, 0, 1.46)}, shade=.4, dist=.35)

# --- Schaf, Pinguin, Alien ------------------------------------------------------
def bau_schaf():
    reset(); W, D = "fffaf0", "4a4048"
    r = random.Random(4); f = [ball((0, 0, .95), (.5, .66, .48), None)]
    for i in range(26):          # Wolle aus vielen Knubbeln
        z = 1 - 2 * (i + .5) / 26; a = i * 2.4; q = math.sqrt(1 - z * z); f.append(ball((math.cos(a) * q * .46, math.sin(a) * q * .62, .97 + z * .42), r.uniform(.2, .26), None, seg=8))
    s = [teil(haut(f, W, .045, 3, 900), 0)]
    s += [teil(haut([ball((0, -.86, 1.33), (.25, .27, .29), None), ball((0, -1.02, 1.22), (.19, .2, .17), None), ball((0, -.62, 1.2), (.2, .25, .2), None)], D, .04, 5, 260), 1)]
    s += [teil(ball((0, -1.215, 1.27), (.07, .03, .045), "e08a94", seg=8), 1), teil(tube([(-.09, -1.2, 1.15), (0, -1.225, 1.12), (.09, -1.2, 1.15)], .012, "2a2228", 4, 2), 1)]
    for x, y, z, q in ((0, -.82, 1.64, .19), (-.15, -.76, 1.58, .15), (.15, -.76, 1.58, .15), (0, -.95, 1.6, .12)): s += [teil(ball((x, y, z), q, W, seg=8), 1)]
    for i, x in enumerate((-1, 1)):
        s += auge((.13 * x, -1.06, 1.42), .1, 1.25, lidfarbe=D, fell=0, k=i, seg=10)
        s += [teil(ball((.36 * x, -.8, 1.42), (.2, .06, .09), D, (0, 24 * x, 8 * x), 8), 7 + i), teil(ball((.35 * x, -.84, 1.415), (.14, .035, .055), "e08a94", (0, 24 * x, 8 * x), 6), 7 + i)]
    for k, (x, y) in {2: (-.26, -.36), 3: (.26, -.36), 4: (-.26, .38), 5: (.26, .38)}.items(): s += [teil(cyl((x, y, .38), .085, .1, .52, D, seg=8, bevel=0), k), teil(cyl((x, y, .06), .125, .1, .14, "2a2228", seg=8, bevel=.02), k)]
    s += [teil(ball((0, .74, 1.05), (.15, .17, .15), W, seg=8), 6)]
    fertig("schaf", {"schaf": s}, {1: (0, -.6, 1.2), 2: (-.26, -.36, .7), 3: (.26, -.36, .7), 4: (-.26, .38, .7), 5: (.26, .38, .7), 6: (0, .6, 1.02), 7: (-.2, -.8, 1.47), 8: (.2, -.8, 1.47), 10: (-.13, -1.06, 1.42), 11: (.13, -1.06, 1.42)}, shade=.45, dist=.45)

def bau_pinguin():
    reset(); D, O, R = "2e3650", "ff9a2e", "e0412f"
    # weißer Bauch und weißes Gesicht kommen scharf aus dem Shader (Fell = weiß, Fleck = dunkel)
    f = haut([ball((0, .03, .7), (.5, .46, .62), None), ball((0, -.06, .64), (.43, .42, .52), None), ball((0, .02, 1.42), (.4, .38, .38), None), ball((-.13, -.11, 1.46), (.21, .28, .25), None), ball((.13, -.11, 1.46), (.21, .28, .25), None),
        ball((0, .02, 1.1), (.4, .36, .3), None), ball((0, .42, .22), (.14, .22, .1), None)], FELL, .035, 4, 700)
    s = [teil(f, lambda p: (1, glatt(1.05, 1.3, p.z)), fell=1)]
    s += [teil(cyl((0, -.46, 1.41), .12, .02, .26, O, (90, 0, 0), 10, .02), 1), teil(ball((0, -.42, 1.345), (.09, .11, .04), "e07a1a", seg=8), 9)]
    for i, x in enumerate((-1, 1)):
        s += auge((.14 * x, -.325, 1.56), .085, 1.25, lidfarbe=D, fell=0, k=i, seg=10)
        s += [teil(ball((.53 * x, .02, .82), (.09, .2, .4), D, (0, -16 * x, 0), 10), 7 + i), teil(ball((.2 * x, -.14, .06), (.17, .27, .07), O, (0, 0, 8 * x), 10), 2 + i), teil(ball((.29 * x, -.33, 1.4), (.055, .03, .04), "ffb0a8", seg=6), 1)]
    s += [teil(ring((0, .01, 1.13), .4, .085, R, (-4, 0, 0), 16), 1, .3), teil(box((.24, -.42, .9), (.17, .07, .36), R, (-6, 0, 10), .03, 1), 14), teil(box((.265, -.43, .74), (.18, .075, .06), "fffaf0", (-6, 0, 10), .02, 1), 14)]
    for a in (-22, 0, 22): s += [teil(cyl((.06 * math.sin(math.radians(a)) * 2, .03, 1.86), .035, .01, .16, D, (0, a, 0), 5, 0), 1)]
    fertig("pinguin", {"pinguin": s}, {1: (0, 0, 1.15), 2: (-.2, 0, .2), 3: (.2, 0, .2), 7: (-.42, .02, 1.12), 8: (.42, .02, 1.12), 9: (0, -.33, 1.36), 10: (-.14, -.325, 1.56), 11: (.14, -.325, 1.56), 14: (.22, -.38, 1.08)}, shade=.4, dist=.4)

def bau_alien():
    reset(); C, S = "7ae86a", "c8d0e8"
    s = [teil(haut([ball((0, 0, 1.5), (.62, .52, .48), None), ball((0, -.06, 1.24), (.38, .36, .26), None)], C, .045, 4, 520), 1)]
    s += [teil(lathe([(0, .16), (.24, .18), (.33, .3), (.34, .5), (.27, .82), (.2, .98), (0, 1.0)], S, seg=16), 0), teil(ring((0, 0, .98), .22, .06, "7a84a4", seg=14), 0), teil(ring((0, 0, .52), .335, .035, "7a84a4", seg=16), 0)]
    s += [teil(ball((0, -.33, .52), (.1, .05, .09), "ffd23a", seg=8, glow=True), 0), teil(ball((0, -.31, .74), (.075, .04, .075), "ff66e0", seg=8, glow=True), 0), teil(tube([(-.11, -.42, 1.17), (0, -.435, 1.13), (.11, -.42, 1.17)], .016, "2f7a3c", 4, 2), 1)]
    for i, x in enumerate((-1, 1)):
        s += auge((.25 * x, -.36, 1.5), .19, 1.3, weiss="1a1626", lidfarbe="5cc850", fell=0, k=i, seg=12)
        s += [teil(tube([(.25 * x, .02, 1.88), (.32 * x, .02, 2.12), (.42 * x, -.02, 2.32)], [.045, .035, .028], C, 6, 3), 12 + i), teil(ball((.43 * x, -.02, 2.38), .12, "ff66e0", seg=10, glow=True), 12 + i)]
        s += [teil(tube([(.24 * x, 0, .85), (.46 * x, -.04, .72), (.52 * x, -.12, .5)], [.085, .075, .065], S, 6, 3), 7 + i), teil(ball((.53 * x, -.14, .44), .1, C, seg=8), 7 + i)] + [teil(ball((.53 * x + d, -.2, .38), (.04, .045, .055), C, seg=6), 7 + i) for d in (-.05, .05)]
        s += [teil(cyl((.15 * x, 0, .18), .1, .12, .24, S, seg=8, bevel=0), 2 + i), teil(ball((.16 * x, -.05, .08), (.14, .2, .09), "7a84a4", seg=8), 2 + i), teil(ball((.44 * x, -.3, 1.32), (.07, .04, .045), "a8f49a", seg=6), 1)]
    s += [teil(ball((.2, -.28, 1.86), (.09, .06, .05), "5cc850", seg=6), 1), teil(ball((.02, -.2, 1.95), (.06, .06, .04), "5cc850", seg=6), 1)]
    fertig("alien", {"alien": s}, {1: (0, 0, 1.05), 2: (-.15, 0, .3), 3: (.15, 0, .3), 7: (-.24, 0, .85), 8: (.24, 0, .85), 10: (-.25, -.36, 1.5), 11: (.25, -.36, 1.5), 12: (-.25, .02, 1.88), 13: (.25, .02, 1.88)}, shade=.4, dist=.45)

def bau_vogel():
    """Rotkehlchen, 30 cm, sitzt auf den Kühen"""
    reset(); B, O, W = "8a5a34", "ff7a34", "fbf6ea"
    s = [teil(ball((0, .02, .15), (.095, .13, .1), B, (-18, 0, 0), 12), 0), teil(ball((0, -.05, .13), (.075, .085, .082), W, seg=10), 0), teil(ball((0, -.045, .245), (.088, .088, .084), B, seg=12), 1), teil(ball((0, -.075, .21), (.078, .075, .085), O, seg=10), 1)]
    s += [teil(cyl((0, -.155, .245), .024, .004, .07, "ffb52e", (90, 0, 0), 6, 0), 1), teil(box((0, .19, .16), (.06, .15, .02), "6b4226", (22, 0, 0), .008, 1), 6)]
    for i, x in enumerate((-1, 1)):
        s += [teil(ball((.052 * x, -.098, .268), .02, "1a1418", seg=8), 1), teil(ball((.054 * x, -.115, .276), .007, "ffffff", seg=5, glow=True), 1)]
        s += [teil(ball((.092 * x, .04, .16), (.028, .1, .062), "6b4226", (-15, 0, 0), 8), 7 + i), teil(cyl((.035 * x, .01, .04), .009, .009, .09, "ffb52e", seg=5, bevel=0), 2 + i)]
    fertig("vogel", {"vogel": s}, {1: (0, -.02, .2), 2: (-.035, .02, .08), 3: (.035, .02, .08), 6: (0, .12, .15), 7: (-.075, .03, .2), 8: (.075, .03, .2)}, shade=.35, dist=.08)

def bau_herz():
    reset()
    s = [teil(haut([ball((-.075, 0, .06), (.095, .06, .095), None), ball((.075, 0, .06), (.095, .06, .095), None), ball((-.045, 0, -.015), (.085, .055, .12), None, (0, 40, 0)), ball((.045, 0, -.015), (.085, .055, .12), None, (0, -40, 0)), ball((0, 0, -.1), (.035, .04, .05), None)], "ff4a78", .014, 3, 240), 0)]
    fertig("herz", {"herz": s}, {}, shade=.15, dist=.1)

# --- KI-Fahrer: Teile an Knochen, Farbe magenta = Lackfarbe des Roboters --------------
KN = {n: i for i, n in enumerate(["rumpf", "kopf", "armL", "armR", "handL", "handR", "beinL", "beinR", "fussL", "fussR", "rotor", "motor", "feuer", "auge"])}
def bau_robo():
    """UV hier: (Knochen / 16, Anteil), der Rest hängt am Elternknochen. Maße wie der alte Fahrer: Rumpf 0,92 m hoch, Hals 1,34 m"""
    reset(); L, L2, L3, STAHL, DUNKEL, GLAS = "ff00ff", "ff50ff", "b400b4", "c3cddb", "4a5262", "1c2436"
    T = lambda o, n, w=1.0: teil(o, KN[n] if not callable(n) else n, w)
    g = {}
    r = [lathe([(0, .5), (.2, .52), (.32, .6), (.41, .8), (.42, 1.0), (.35, 1.2), (.2, 1.3), (0, 1.32)], L, seg=14), ring((0, 0, .63), .345, .045, DUNKEL, seg=14), cyl((0, 0, 1.32), .13, .13, .12, DUNKEL, seg=10, bevel=0),
        cyl((0, -.395, .99), .185, .175, .07, "fff4d8", (90 - 6, 0, 0), 14, .0), ring((0, -.42, .992), .175, .025, STAHL, (84, 0, 0), 14), box((.035, -.44, 1.03), (.035, .02, .13), "e04030", (0, 35, 0), .008, 1), ball((0, -.44, .99), .028, DUNKEL, seg=6)]
    for x in (-1, 1): r += [ball((.4 * x, 0, 1.12), .135, STAHL, seg=8), ball((.2 * x, -.36, .77), .035, STAHL, seg=6)]
    r += [box((0, .36, .95), (.3, .1, .34), L3, bevel=.04), ball((.1, .42, 1.03), .03, "7aff8a", seg=6, glow=True), ball((-.0, .42, 1.03), .03, "ffd84a", seg=6, glow=True)]
    g["rumpf"] = [T(o, "rumpf") for o in r]
    k = [box((0, 0, 1.63), (.78, .56, .54), STAHL, bevel=.15, seg=2), box((0, -.262, 1.645), (.64, .06, .385), GLAS, bevel=.1, seg=2), cyl((0, 0, 1.63), .115, .115, .9, L, (0, 90, 0), 12, .02), cyl((0, 0, 1.63), .05, .05, .98, DUNKEL, (0, 90, 0), 8, .01)]
    g["kopf"] = [T(o, "kopf") for o in k]
    A, W = "54ffff", "ffc83a"
    def augen(col, h=.15, gross_=1.0, neig=0, mund=0, brau=False):
        o = []
        for x in (-1, 1): q = gross_ if x > 0 else 1; o += [T(ball((.155 * x, -.29, 1.685), (.08 * q, .025, h * .62 * q), col, (0, neig * x, 0), 10, True), "auge")]
        for x in (-1, 1):
            if brau: o += [T(box((.155 * x, -.3, 1.8), (.19, .03, .045), L2, (0, 22 * x, 0), .012, 1), "kopf")]
        return o + [T(tube([(-.11, -.293, 1.53 + mund), (0, -.297, 1.5), (.11, -.293, 1.53 - mund * .3)], .017, col, 4, 2, True), "kopf")]
    g["a_normal"], g["a_wild"], g["a_verpeilt"] = augen(A), augen(W, .16, brau=True, mund=.02), augen(A, .15, 1.45, mund=-.03)
    g["a_angeber"], g["a_muede"], g["a_tanz"] = augen(A, .13, neig=-12, mund=.05), augen(A, .05, mund=-.01), augen("ff8ae0", .15, neig=14, mund=.02)
    for i, x in enumerate((-1, 1)):
        S = "LR"[i]
        arm = lambda p, S=S: (KN["hand" + S], 1 - glatt(.8, 1.0, p.z)) if p.z < 1.0 else (KN["arm" + S], 1)
        a = [T(tube([(.42 * x, 0, 1.12), (.46 * x, 0, 1.0), (.46 * x, 0, .85), (.44 * x, -.01, .68)], .06, STAHL, 6, 2), arm)] + [T(cyl((.455 * x, 0, z), .073, .073, .025, DUNKEL, seg=8, bevel=0), arm) for z in (1.0, .9, .8)]
        a += [T(cyl((.44 * x, 0, .7), .075, .1, .1, L3, (180, 0, 0), 8, 0), "hand" + S), T(ball((.44 * x, -.01, .61), (.095, .1, .1), "fffaf0", seg=8), "hand" + S), T(ball((.37 * x, -.075, .62), (.045, .05, .06), "fffaf0", seg=6), "hand" + S)]
        a += [T(ball((.45 * x, d, .535), (.05, .04, .07), "fffaf0", seg=6), "hand" + S) for d in (-.055, .035)]
        g["arm" + S] = a
        bein = lambda p, S=S: (KN["fuss" + S], 1 - glatt(.24, .4, p.z)) if p.z < .4 else (KN["bein" + S], 1)
        b = [T(tube([(.17 * x, 0, .62), (.18 * x, 0, .45), (.18 * x, 0, .28), (.18 * x, 0, .14)], .075, STAHL, 6, 2), bein)] + [T(cyl((.18 * x, 0, z), .088, .088, .025, DUNKEL, seg=8, bevel=0), bein) for z in (.42, .32)]
        b += [T(ball((.18 * x, -.06, .1), (.15, .23, .125), L3, seg=10), "fuss" + S), T(ball((.18 * x, -.06, .045), (.155, .24, .045), DUNKEL, seg=10), "fuss" + S), T(cyl((.18 * x, .01, .2), .115, .1, .09, L, seg=10, bevel=.02), "fuss" + S)]
        g["bein" + S] = b
    ro = [cyl((0, 0, 2.3), .03, .03, .46, DUNKEL, seg=6, bevel=0), ball((0, 0, 2.55), .07, "e04030", seg=8)]
    for a in range(3): o = ball((0, .46, 2.5), (.11, .42, .025), "ffd84a", (0, 14, 0), 8); o.matrix_world = Matrix.Rotation(a * math.tau / 3, 4, "Z") @ o.matrix_world; ro += [o]
    g["rotor"] = [T(o, "rotor") for o in ro]
    mo, fe = [], []
    for x in (-.17, .17):
        mo += [lathe([(.1, -.3), (.145, -.18), (.15, .15), (.1, .32), (0, .42)], "eef1f6", (x, .5, .95), seg=12), lathe([(.112, .3), (.075, .37), (0, .44)], "e04030", (x, .5, .95), seg=12), ring((x, .5, .95), .148, .02, L, seg=12), cyl((x, .5, .63), .13, .1, .08, DUNKEL, seg=10, bevel=.01)]
        fe += [lathe([(0, .02), (.09, 0), (.125, -.12), (.07, -.4), (0, -.62)], "ff8a1e", (x, .5, .62), seg=8, glow=True), lathe([(0, .03), (.05, 0), (.07, -.12), (0, -.38)], "fff28a", (x, .44, .62), seg=6, glow=True)]
    g["motor"], g["feuer"] = [T(o, "motor") for o in mo], [T(o, "feuer") for o in fe]
    y = 1.9; Z = lambda *o: [T(q, "kopf") for q in o]
    GE = "ffc82a"
    g["helm"] = Z(ball((0, 0, y - .03), (.42, .38, .3), GE, seg=12), cyl((0, -.05, y - .01), .49, .47, .05, GE, seg=16, bevel=.02), box((0, 0, y + .25), (.1, .5, .08), "ffdf70", bevel=.03), box((0, -.4, y + .1), (.16, .05, .1), "fffaf0", (-15, 0, 0), .02), ball((0, -.44, y + .1), .04, "ff5a3a", seg=6, glow=True))
    bz = [Vector(p) for p in ((-.02, 0, .62), (.17, 0, .62), (.07, 0, .38), (.2, 0, .38), (-.08, 0, 0), (0, 0, .27), (-.13, 0, .27))]
    bm = bmesh.new(); me = bpy.data.meshes.new("b"); f = bm.faces.new([bm.verts.new(v * 1.05) for v in bz]); e = bmesh.ops.extrude_face_region(bm, geom=[f]); bmesh.ops.translate(bm, vec=(0, .12, 0), verts=[q for q in e["geom"] if isinstance(q, bmesh.types.BMVert)]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("b", me); bpy.context.collection.objects.link(o); o.location = (0, -.06, y - .02); mod(o, "BEVEL", width=.02, segments=1); paint(o, "ffd91a", True)
    g["blitz"] = Z(o, cyl((0, 0, y), .16, .1, .1, DUNKEL, seg=10, bevel=.02))
    tr = lathe([(.36, 0), (.34, .03), (.08, .3), (.06, .56), (.045, .56)], "a4b0c0", (.05, 0, y - .02), (0, 10, 0), 16)
    g["trichter"] = Z(tr, ring((.05, 0, y - .0), .35, .025, "dfe6ee", (0, 10, 0), 16))
    kr = [lathe([(.27, 0), (.31, .16), (.27, .16), (.24, 0)], "ffd030", (0, 0, y - .01), seg=16), ball((0, 0, y + .06), (.25, .25, .14), "a868d8", seg=10)]
    for i in range(6): a = i * math.tau / 6 + .5; q = Vector((math.sin(a) * .29, -math.cos(a) * .29, y + .24)); kr += [cyl(q, .085, .015, .2, "ffd030", seg=6, bevel=0), ball(q + Vector((0, 0, .11)), .038, "ff5a7a", seg=6, glow=True)]
    g["krone"] = Z(*kr)
    g["muetze"] = Z(ring((0, 0, y), .3, .075, "fffaf0", seg=14), tube([(0, 0, y), (.05, 0, y + .32), (.3, 0, y + .5), (.55, .02, y + .3), (.6, .02, y + .12)], [.3, .24, .16, .09, .05], "8a90d8", 10, 4), ball((.61, .02, y + .06), .11, "fffaf0", seg=8))
    ku = ball((0, 0, y + .36), .25, None, seg=12); bpy.ops.object.shade_flat(); paint(ku, lambda p: ["e8d8ff", "b8f0ff", "ffb8f0", "fff0b8"][int(abs(math.sin(p.x * 91 + p.y * 53 + p.z * 77)) * 3.99)], True)
    g["kugel"] = Z(ku, cyl((0, 0, y + .06), .05, .03, .24, DUNKEL, seg=6, bevel=0), ring((0, 0, y + .36), .255, .025, "f070b8", (20, 0, 0), 14))
    g["toast"] = Z(box((0, 0, y + .03), (.56, .4, .16), "5a6272", bevel=.05), *[o for x, d, c, yy in ((-.02, -.09, "e8ad5a", .2), (.03, .09, "cf8f42", .13)) for o in (box((x, d, y + yy), (.34, .075, .3), "a8662a", (0, 6 if d < 0 else -7, 0), .03), box((x, d, y + yy + .005), (.27, .085, .23), c, (0, 6 if d < 0 else -7, 0), .03))])
    g["brille"] = Z(box((0, 0, y - .04), (.82, .6, .1), "5a3820", bevel=.04), *[o for x in (-.17, .17) for o in (cyl((x, -.3, y + .03), .16, .15, .1, "e8d8b8", (68, 0, 0), 14, .02), cyl((x, -.335, y + .045), .115, .11, .06, "9fe4ff", (68, 0, 0), 12, .01, True))])
    g["dutt"] = Z(ball((0, .04, y - .04), (.41, .33, .19), "f0ecf4", seg=14), ball((0, .06, y + .23), (.2, .19, .17), "f0ecf4", seg=12), ring((0, .06, y + .13), .13, .035, "e05070", seg=12), cyl((0, .06, y + .26), .02, .02, .66, "e05070", (0, 70, 0), 6, 0), ball((.33, .06, y + .38), .045, "ffd84a", seg=6), *[ball((x, -.18, y + .02), (.12, .1, .09), "f0ecf4", seg=8) for x in (-.2, 0, .2)])
    pi = ball((0, .0, y + .12), (.56, .2, .24), "2c3142", seg=14)
    g["pirat"] = Z(pi, cyl((0, 0, y), .4, .34, .12, "2c3142", seg=14, bevel=.03), tube([(-.55, -.06, y + .14), (-.3, -.17, y + .26), (0, -.2, y + .31), (.3, -.17, y + .26), (.55, -.06, y + .14)], .025, "ffd030", 4, 3), ball((0, -.195, y + .15), (.085, .04, .08), "fffaf0", seg=8), box((0, -.2, y + .06), (.08, .04, .05), "fffaf0", bevel=.01, seg=1), box((.155, -.31, 1.69), (.21, .035, .2), "15161c", bevel=.05), box((.0, -.29, 1.79), (.74, .04, .035), "15161c", (0, 14, 0), .01, 1))
    g["antenne"] = Z(*[o for x, c in ((-.18, "ff5a50"), (.18, "6aff80")) for o in (tube([(x, 0, y - .02), (x * 1.1, 0, y + .2), (x * 1.6, 0, y + .36)], .025, DUNKEL, 6, 2), ball((x * 1.65, 0, y + .42), .1, c, seg=10, glow=True), cyl((x, 0, y), .07, .05, .06, L3, seg=8, bevel=.01))])
    P0 = {"rumpf": (0, 0, .92), "kopf": (0, 0, 1.34), "armL": (-.42, 0, 1.12), "armR": (.42, 0, 1.12), "handL": (-.46, 0, .9), "handR": (.46, 0, .9), "beinL": (-.17, 0, .59), "beinR": (.17, 0, .59), "fussL": (-.18, 0, .33), "fussR": (.18, 0, .33), "rotor": (0, 0, 2.1), "motor": (0, .46, .97), "feuer": (0, .5, .62), "auge": (0, -.29, 1.685)}
    fertig("robo", g, {KN[n]: p for n, p in P0.items()}, dreh=True, shade=.4, dist=.3)

def bau_melkrobo():
    """Steht neben der Kuh (Euter bei x = 0, y = 0.6 im Bau). Teile: koerper fest, arm pumpt, rad dreht sich"""
    reset(); X, Y, W, D, B = 1.55, .6, "eef1f6", "4a4458", "3d8fd8"
    k = [lathe([(0, 0), (.42, .02), (.46, .1), (.44, .24), (.34, .3)], D, (X, Y, 0), seg=16), lathe([(.3, .28), (.38, .36), (.41, .7), (.37, 1.12), (.24, 1.28), (0, 1.3)], W, (X, Y, 0), seg=18), ring((X, Y, .5), .4, .035, B, seg=18), cyl((X, Y, 1.34), .12, .12, .14, D, seg=10, bevel=0)]
    k += [box((X, Y, 1.72), (.72, .72, .58), W, bevel=.17, seg=3), ball((X, Y, 1.98), (.3, .3, .1), B, seg=12), cyl((X, Y, 2.14), .025, .025, .3, D, seg=6, bevel=0)]
    for x, y in ((-.19, 0), (.02, 0), (.21, 0)): k += [ball((X + x, Y + .02, 2.0), (.13, .15, .11), "fff3da", seg=8)]            # Melkerhäubchen
    # Gesicht schräg zur Kuh und nach vorn
    m = Matrix.Translation((X, Y, 0)) @ Matrix.Rotation(math.radians(-42), 4, "Z") @ Matrix.Translation((-X, -Y, 0))
    f = [box((X, Y - .4, 1.72), (.52, .06, .36), "1c2436", bevel=.08, seg=3)] + [ball((X + x, Y - .435, 1.76), (.065, .025, .09), "54ffff", seg=10, glow=True) for x in (-.12, .12)] + [tube([(X - .1, Y - .437, 1.63), (X, Y - .44, 1.595), (X + .1, Y - .437, 1.63)], .016, "54ffff", 4, 2, True)]
    f += [ball((X + x, Y - .4, .98), (.13, .05, .085), "e04a4a", (0, 14 * (1 if x > 0 else -1), 0), 8) for x in (-.11, .11)] + [ball((X, Y - .42, .98), .05, "c8372c", seg=6), box((X, Y - .38, .72), (.34, .06, .24), "fffaf0", bevel=.03)]
    for o in f: o.matrix_world = m @ o.matrix_world
    bpy.context.view_layer.update(); k += f
    k += [tube([(X - .3, Y - .15, 1.0), (.95, Y - .3, 1.12), (.6, Y - .25, .62), (.2, Y - .12, .36)], .045, B, 6, 3)]        # Milchschlauch
    a = [tube([(1.25, Y - .12, .72), (.9, Y - .14, .5), (.25, Y - .07, .33)], .07, "a8b2c0", 6, 3), ball((1.2, Y - .12, .7), .13, D, seg=10), lathe([(0, 0), (.27, .01), (.3, .05), (.27, .1), (0, .1)], D, (.0, Y - .07, .28), seg=14)]
    for x in (-.12, .12):
        for y in (.41, .64): a += [lathe([(.05, 0), (.065, .05), (.075, .2), (.085, .23), (.06, .23)], "bfe8ff", (x, y, .36), seg=8), ring((x, y, .58), .07, .018, B, seg=8)]
    r = [ring((X, Y + .47, 1.0), .24, .05, "ffb52e", (90, 0, 0), 14), cyl((X, Y + .45, 1.0), .07, .07, .14, D, (90, 0, 0), 8, .01)] + [box((X, Y + .47, 1.0), (.46, .04, .06), "ffb52e", (0, 60 * i, 0), .015, 1) for i in range(3)]
    fertig("melkrobo", {"koerper": [teil(o, 0) for o in k], "arm": [teil(o, 0) for o in a], "rad": [teil(o, 0) for o in r]}, {}, shade=.45, dist=.4)

def bau_ente():
    reset(); E = "ffd62e"
    o = [haut([ball((0, .05, .13), (.27, .34, .19), None), ball((0, .33, .24), (.1, .14, .08), None, (35, 0, 0)), ball((0, -.13, .45), (.2, .2, .2), None), ball((0, -.1, .3), (.14, .14, .14), None)], E, .025, 4, 420), ball((0, -.35, .42), (.1, .1, .035), "ff7a1e", seg=8), ball((0, -.33, .395), (.08, .08, .03), "e0600e", seg=8)]
    for x in (-1, 1): o += [ball((.25 * x, .08, .18), (.06, .19, .11), "ffc41a", (12, 0, 10 * x), 8), ball((.1 * x, -.285, .51), (.05, .035, .06), "ffffff", seg=8), ball((.105 * x, -.312, .51), (.03, .02, .04), PUPILLE, seg=6)]
    o += [box((0, -.13, .665), (.24, .24, .02), "2a2a34", (0, 0, 20), .005, 1), cyl((0, -.13, .64), .1, .11, .06, "2a2a34", seg=8, bevel=0), tube([(0, -.13, .68), (.13, -.17, .68), (.16, -.18, .56)], .012, "ffc52e", 4, 2)]      # sie ist eigentlich Anwältin
    fertig("ente", {"ente": [teil(q, 0) for q in o]}, {}, dreh=True, shade=.35, dist=.25)

BAU = {"kuh": bau_kuh, "robo": bau_robo, "melkrobo": bau_melkrobo, "ente": bau_ente, "maus_klein": lambda: bau_maus(True), "maus": bau_maus, "schaf": bau_schaf, "pinguin": bau_pinguin, "alien": bau_alien, "vogel": bau_vogel, "herz": bau_herz}
if __name__ == "__main__":
    for n in [a for a in sys.argv[1:] if a in BAU] or list(BAU): BAU[n]()
