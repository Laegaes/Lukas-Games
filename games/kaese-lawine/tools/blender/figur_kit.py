"""Helfer für die Menschen (figur.py). Alle Teile sind in Ruhehaltung am fertigen Körper gebaut: Füße z = 0, Blick nach +Y, rechte Seite +X.
Ein Objekt heißt <teil>__<gruppe>; die Gruppe sagt dem Spiel (scripts/looks.gd), an welchen Knochen es hängt.
Farben: Hex = fest, ("G", hex) = leuchtet, ("T" | "S" | "H", stärke) = Farbe des Teils | Haut | Haare. Stärke 1 = genau so, < 1 dunkler, > 1 heller, auch (r, g, b)."""
from kit import *
import numpy as np
CODE = {"L": .9, "T": .8, "S": .7, "H": .6}
PARTS = []

def rgba(s):
    if isinstance(s, str): return rgb(s)
    if s[0] == "G": return rgb(s[1], True)
    m = s[1] if isinstance(s[1], tuple) else (s[1],) * 3
    return (*[max(0, min(1, v / 2)) for v in m], CODE[s[0]])

def tint(o, spec):
    """spec: Farbe oder f(Punkt) -> Farbe (je Ecke)"""
    me = o.data; a = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = a
    mw = o.matrix_world
    c = [rgba(spec(mw @ v.co)) for v in me.vertices] if callable(spec) else [rgba(spec)] * len(me.vertices)
    for l in me.loops: a.data[l.index].color = c[l.vertex_index]
    return o

def faces(o, f):
    """je Fläche eine Farbe: f(Mitte) -> Farbe"""
    tint(o, "ffffff"); a = o.data.color_attributes["Col"]
    for p in o.data.polygons:
        c = rgba(f(o.matrix_world @ p.center))
        for i in p.loop_indices: a.data[i].color = c
    return o

def mk(vs, fs, spec, smooth=True):
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(v) for v in vs], [], fs); me.update()
    o = bpy.data.objects.new("m", me); bpy.context.collection.objects.link(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); bmesh.ops.dissolve_degenerate(bm, edges=bm.edges, dist=1e-5); bm.to_mesh(me); bm.free()
    if smooth: pick(o); bpy.ops.object.shade_smooth()
    if spec is not None: tint(o, spec)
    bpy.context.view_layer.update()
    return o

# Grundformen mit eigenen Farben
def B(p, s, spec, rot=(0, 0, 0), seg=12):
    m = max(s) if hasattr(s, "__len__") else s
    return tint(ball(p, tuple(s) if hasattr(s, "__len__") else s, None, rot, min(seg, 6 if m < .034 else 8 if m < .065 else 10 if m < .11 else 14)), spec)
def X(p, s, spec, rot=(0, 0, 0), bevel=.02, seg=1): return tint(box(p, s, None, rot, bevel, seg), spec)
def C(p, r0, r1, h, spec, rot=(0, 0, 0), seg=12, bevel=.012):
    b = min(bevel, h * .4, max(min(r0, r1), .004) * .5); o = loft([(-h / 2, r0 - b, r0 - b), (-h / 2 + b, r0, r0), (h / 2 - b, r1, r1), (h / 2, r1 - b, r1 - b)], spec, min(seg, 12))
    return move(o, Matrix.Translation(p) @ Euler(_r(rot)).to_matrix().to_4x4())
def R(p, r, t, spec, rot=(0, 0, 0), seg=16, k=6):
    seg, k = max(round(seg * .8), 8), 4 if t < .016 else 5 if t < .03 else k
    bpy.ops.mesh.primitive_torus_add(location=p, rotation=_r(rot), major_radius=r, minor_radius=t, major_segments=seg, minor_segments=k)
    bpy.ops.object.shade_smooth(); return tint(bpy.context.object, spec)
def _r(d): return tuple(math.radians(a) for a in d)

def smooth(ctrl, n):
    """weiche Kurve durch Stützpunkte (Zeilen), n Punkte"""
    c = np.array(ctrl, float); m = len(c)
    if n <= m or m < 3: return [tuple(r) for r in c]
    t = np.zeros(m)
    for i in range(1, m): t[i] = t[i - 1] + max(np.linalg.norm(c[i] - c[i - 1]), 1e-4)
    d = np.gradient(c, t, axis=0); out = []
    for u in np.linspace(0, t[-1], n):
        i = min(max(np.searchsorted(t, u) - 1, 0), m - 2); h = t[i + 1] - t[i]; s = (u - t[i]) / h
        out.append(tuple((2 * s**3 - 3 * s**2 + 1) * c[i] + (s**3 - 2 * s**2 + s) * h * d[i] + (-2 * s**3 + 3 * s**2) * c[i + 1] + (s**3 - s**2) * h * d[i + 1]))
    return out

def loft(rings, spec, seg=16, rows=0, cap=(True, True), fn=None, by_face=False):
    """Schlauch aus Ringen (z, rx, ry[, cx, cy]); fn(Punkt, Winkel, t) verformt; cap = unten, oben zu"""
    rs = [(*r, *([0] * (5 - len(r)))) for r in rings]
    if not by_face and not fn: seg = max(round(seg * .8), 8); rows = round(rows * .8)
    if rows: rs = smooth(rs, rows)
    vs = []
    for i, (z, rx, ry, cx, cy) in enumerate(rs):
        for j in range(seg):
            a = math.tau * j / seg; p = Vector((cx + max(rx, 0) * math.cos(a), cy + max(ry, 0) * math.sin(a), z))
            vs.append(fn(p, a, i / (len(rs) - 1)) if fn else p)
    up = rs[-1][0] >= rs[0][0]
    fs = []
    for i in range(len(rs) - 1):
        for j in range(seg):
            q = [i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j]; fs.append(q if up else q[::-1])
    for k, on, i in ((0, cap[0], 0), (1, cap[1], len(rs) - 1)):
        if on:
            n = len(vs); vs.append(sum((vs[i * seg + j] for j in range(seg)), Vector()) / seg)
            for j in range(seg):
                q = [i * seg + j, i * seg + (j + 1) % seg, n]; fs.append(q if (k == 1) == up else q[::-1])
    o = mk(vs, fs, None if by_face else spec)
    return faces(o, spec) if by_face else o

def T(pts, r, spec, seg=6, n=0, flat=1.0, side=None):
    """Schlauch entlang weicher Punkte mit runden Enden; r Zahl oder Liste; flat < 1 drückt ihn quer zu side platt"""
    rr = r if isinstance(r, (list, tuple)) else [r] * len(pts)
    seg = min(seg, 4 if max(rr) < .013 else 5 if max(rr) < .04 else 6 if max(rr) < .09 else 8); n = max(round((n or len(pts) * 2) * .72), len(pts), 3)
    q = smooth([(*p, k) for p, k in zip(pts, rr)], n); P = [Vector(x[:3]) for x in q]; vs = []; fs = []
    ref = Vector(side) if side else Vector((.13, .31, .94)); ns = None
    for i, p in enumerate(P):
        t = (P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)]).normalized()
        u = (ref - t * ref.dot(t)).normalized() if ns is None or side else (ns - t * ns.dot(t)).normalized(); ns = u; w = t.cross(u)
        for j in range(seg):
            a = math.tau * j / seg; vs.append(p + (u * math.cos(a) * flat + w * math.sin(a)) * max(q[i][3], .0015))
    m = len(P)
    for i in range(m - 1):
        for j in range(seg): fs.append([i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j])
    for i, s in ((0, -1), (m - 1, 1)):
        t = (P[min(i + 1, m - 1)] - P[max(i - 1, 0)]).normalized(); n_ = len(vs); vs.append(P[i] + t * s * q[i][3] * .6)
        for j in range(seg):
            a, b = i * seg + j, i * seg + (j + 1) % seg; fs.append([a, b, n_] if s > 0 else [b, a, n_])
    return mk(vs, fs, spec)

def bvh(o): return BVHTree.FromObject(o, bpy.context.evaluated_depsgraph_get())

def cast(t, p, d, off=0.0):
    h = t.ray_cast(Vector(p), Vector(d))
    assert h[0], ("daneben", p, d)
    n = h[1] if h[1].dot(Vector(d)) < 0 else -h[1]
    return h[0] + n * off, n

def ribbon(path, w, th, spec, closed=False, round_=True):
    """Band auf einer Oberfläche: path = [(Punkt, Normale)], w breit, th dick"""
    vs = []; fs = []; m = len(path)
    for i, (p, n) in enumerate(path):
        a = path[(i + 1) % m if closed else min(i + 1, m - 1)][0]; b = path[(i - 1) % m if closed else max(i - 1, 0)][0]
        s = n.cross((a - b).normalized()).normalized() * w / 2; e = .8 if round_ else 1
        vs += [p - s - n * .006, p - s * e + n * th, p + s * e + n * th, p + s - n * .006]
    k = 4
    for i in range(m if closed else m - 1):
        q = (i + 1) % m
        for j in range(k): fs.append([i * k + j, i * k + (j + 1) % k, q * k + (j + 1) % k, q * k + j])
    if not closed: fs += [[*range(k)][::-1], [(m - 1) * k + j for j in range(k)]]
    o = mk(vs, fs, spec); fix(o); return o

def fix(o):
    bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(o.data); bm.free(); return o

def move(o, m):
    o.data.transform(m @ o.matrix_world); o.matrix_world = Matrix(); bpy.context.view_layer.update(); return o

def cut(o, z, tilt=0.0):
    """alles oberhalb einer (nach vorn ansteigenden) Ebene weg"""
    bm = bmesh.new(); bm.from_mesh(o.data); bm.transform(o.matrix_world); o.matrix_world = Matrix()
    bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z), plane_no=(0, -math.sin(tilt), math.cos(tilt)), clear_outer=True)
    bm.to_mesh(o.data); bm.free(); return o

def shade(o, occ=(), strength=.5, dist=.3, rays=26):
    """Eckenschatten wie kit.ao, aber auch für die umfärbbaren Farben"""
    rnd = random.Random(2); me = o.data; vs, fs = [], []
    for x in (o, *occ):
        n = len(vs); vs += [x.matrix_world @ v.co for v in x.data.vertices]; fs += [[n + i for i in f.vertices] for f in x.data.polygons]
    t = BVHTree.FromPolygons(vs, fs); ds = []
    while len(ds) < rays:
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1)))
        if d.length > .01: ds.append(d.normalized())
    k = []
    for v in me.vertices:
        n = v.normal.normalized() if v.normal.length > 0 else Vector((0, 0, 1)); p = v.co + n * .012; hit = w = 0.0
        for d in ds:
            d = d if d.dot(n) > 0 else -d; c = d.dot(n); w += c; h = t.ray_cast(p, d, dist)
            if h[0]: hit += c * (1 - h[3] / dist)
        k.append(1 - strength * min(hit / max(w, .01) * 1.5, 1))
    a = me.color_attributes["Col"]
    for l in me.loops:
        c = a.data[l.index].color; q = k[l.vertex_index]
        if abs(c[3] - .5) > .04: a.data[l.index].color = (c[0] * q, c[1] * q, c[2] * q, c[3])
    return o

OHNE = ("weste__torso", "rock", "zopf__", "dutt__", "hemd", "pulli", "ringel", "skelett", "tutu", "schlaf__", "propeller", "party", "stroh", "ring", "disco", "krone", "umhang", "ski_")
INNEN = {}                                 # Gruppe -> Körper, in dem man nichts sieht
def aushoehlen(o, k, tief=.006):
    """Flächen weglassen, die ganz im Körper k stecken"""
    t = bvh(k); bm = bmesh.new(); bm.from_mesh(o.data)
    def drin(v): h = t.find_nearest(v.co); return h[0] is not None and (v.co - h[0]).dot(h[1]) < -tief
    d = {v for v in bm.verts if drin(v)}; bmesh.ops.delete(bm, geom=[f for f in bm.faces if all(v in d for v in f.verts)], context="FACES"); bm.to_mesh(o.data); bm.free()

def put(name, *obs, occ=(), s=.5, dist=.3, hohl=None):
    """fertiges Teil: zusammenfügen, Verstecktes weg, schattieren, merken"""
    o = join(*obs); o.name = o.data.name = name; o.data.materials.clear(); g = name.split("__")[1]
    for k in ([INNEN[g]] if g in INNEN and hohl is None else []) + list(hohl or []): aushoehlen(o, k)
    if g != "mouth" and tris(o) > 240:                 # Muster je Fläche nicht anfassen
        q = {"hair": .72, "hat": .74, "shoes": .72, "back": .74, "hand": .8, "body": .75, "face": .8, "kopf": .85, "top": .78, "legs": .8, "bein": .8, "socke": .75}.get(name.split("_")[0], 1)
        if q < 1 and not any(x in name for x in OHNE): mod(o, "DECIMATE", ratio=q)
    shade(o, occ, s, dist); PARTS.append(o); return o
