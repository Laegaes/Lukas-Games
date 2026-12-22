"""Zusätzliche Helfer für Hof und Natur: krumme Bretter, Schindeldächer, Geranien, Laternen, Abschluss mit weichen Fasen."""
from kit import *
R = random.Random(7)
HOLZ, DUNKEL, HELL, ROT, CREME, KAESE, STEIN = "c89562", "9a6a48", "ecc48c", "c8372c", "fbf6ea", "ffc52e", "a8a094"
SCHLUESSEL = "ff00ff"      # wird im Spiel durch eine Farbe ersetzt (Meshes.tinted)

def mix(a, b, t):
    a, b = [[int(h[i:i + 2], 16) for i in (0, 2, 4)] for h in (a, b)]; t = max(0, min(1, t))
    return "%02x%02x%02x" % tuple(round(x + (y - x) * t) for x, y in zip(a, b))
def dunkler(c, t): return mix(c, "2c1a1c", t)
def heller(c, t): return mix(c, "fff4d8", t)
def bunt(c, t=0.1):        # jedes Brett ein bisschen anders
    k = R.uniform(-t, t); return heller(c, k) if k > 0 else dunkler(c, -k)
def grad(*a): return tuple(math.radians(x) for x in a)

def neu(vs, fs, col, glow=False):
    me = bpy.data.meshes.new("n"); me.from_pydata([tuple(v) for v in vs], [], fs); me.update()
    o = bpy.data.objects.new("n", me); bpy.context.collection.objects.link(o); pick(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    return paint(o, col, glow)

def ico(p, s, col, sub=1, rot=(0, 0, 0), glow=False, wild=0.0):
    s = (s, s, s) if isinstance(s, (int, float)) else s
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=sub, radius=1, location=p, rotation=grad(*rot))
    o = bpy.context.object; o.scale = s
    if wild:
        for v in o.data.vertices: v.co *= 1 + R.uniform(-wild, wild)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    return paint(o, col, glow)

def brett(p, s, col, rot=(0, 0, 0), fase=0.05, wild=0.0, glow=False):
    """Kiste mit einer Fase, optional krumm. Billig (44 Dreiecke), wird durch fertig() weich."""
    bpy.ops.mesh.primitive_cube_add(size=1, location=p, rotation=grad(*rot))
    o = bpy.context.object; o.scale = s; bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if wild:
        for v in o.data.vertices: v.co += Vector((R.uniform(-wild, wild), R.uniform(-wild, wild), R.uniform(-wild, wild)))
    if fase > 0: mod(o, "BEVEL", width=min(fase, min(s) * 0.42), segments=1)
    return paint(o, col, glow)

def stamm(p, q, r, col, r2=None, seg=8, ende=None, bauch=0.0):
    """Rundholz von p nach q, Enden auf Wunsch mit hellem Hirnholz"""
    p, q = Vector(p), Vector(q); d = q - p; r2 = r if r2 is None else r2
    m = d.to_track_quat("Z", "Y").to_matrix(); vs, fs = [], []; n = 3 if bauch else 2
    for i in range(n):
        u = i / (n - 1); rr = r + (r2 - r) * u; c = p + d * u + Vector((0, 0, -bauch if i == 1 and n == 3 else 0))
        vs += [c + m @ Vector((math.cos(a * math.tau / seg) * rr, math.sin(a * math.tau / seg) * rr, 0)) for a in range(seg)]
    for i in range(n - 1): fs += [(i * seg + a, i * seg + (a + 1) % seg, (i + 1) * seg + (a + 1) % seg, (i + 1) * seg + a) for a in range(seg)]
    o = neu(vs, fs + [tuple(range(seg)), tuple(range((n - 1) * seg, n * seg))], col)
    if ende:
        a = o.data.color_attributes["Col"]
        for f in list(o.data.polygons)[-2:]:
            for l in f.loop_indices: a.data[l].color = rgb(ende)
    return o

def platte(umriss, tiefe, col, p=(0, 0, 0), rot=(0, 0, 0), fase=0.03, glow=False):
    """Umriss [(x, z), ...] in der Ebene Y=0, tiefe dick, Vorderkante (nach -Y) gefast"""
    n = len(umriss)
    if sum(umriss[i - 1][0] * umriss[i][1] - umriss[i][0] * umriss[i - 1][1] for i in range(n)) < 0: umriss = umriss[::-1]
    def rand(y, f):
        out = []
        for i, (x, z) in enumerate(umriss):
            t = (Vector(umriss[(i + 1) % n]) - Vector(umriss[i - 1])).normalized(); out.append((x - t.y * f, y, z + t.x * f))
        return out
    h = tiefe / 2; vs = rand(-h, fase) + rand(-h + fase, 0) + rand(h, 0); fs = [tuple(range(n)), tuple(range(2 * n, 3 * n))]
    for k in (0, n): fs += [(k + i, k + (i + 1) % n, k + n + (i + 1) % n, k + n + i) for i in range(n)]
    o = neu(vs, fs, col, glow); o.location = p; o.rotation_euler = grad(*rot)
    return o

def kreis(r, n=12): return [(math.cos(i * math.tau / n) * r, math.sin(i * math.tau / n) * r) for i in range(n)]
def herz(g=1.0, n=10):     # g = Breite
    return [(g / 32 * 16 * math.sin(t) ** 3, g / 32 * (13 * math.cos(t) - 5 * math.cos(2 * t) - 2 * math.cos(3 * t) - math.cos(4 * t))) for t in (i * math.tau / n for i in range(n))]

def schindeln(first, traufe, y0, y1, reihen, spalten, col, dick=0.13):
    """Eine Dachseite mit dicken Zungen-Schindeln. first/traufe = (x, z) oben/unten, y0..y1 = Länge des Dachs"""
    A, B = Vector((first[0], 0, first[1])), Vector((traufe[0], 0, traufe[1])); run = B - A; L = run.length; t = run / L
    nn = Vector((0, 1, 0)).cross(t); nn = nn if nn.z > 0 else -nn
    out = []; w = (y1 - y0) / spalten; h = L / reihen
    for r in range(reihen):
        off = 0.5 * (r % 2)
        for c in range(spalten + r % 2):
            a = max(y0, y0 + (c - off) * w); b = min(y1, y0 + (c - off + 1) * w); m = (a + b) / 2; hw = (b - a) / 2 - 0.012; le = h * R.uniform(1.1, 1.24)
            top = A + t * (r * h - (0.1 if r else 0)); lift = dick * R.uniform(0.9, 1.2); f = 0.045
            um = [(-hw, 0), (-hw, le * 0.74), (-hw * 0.6, le * 0.96), (hw * 0.6, le * 0.96), (hw, le * 0.74), (hw, 0)]
            P = lambda u, v, z: top + Vector((0, m + u, 0)) + t * v + nn * z
            kipp = lambda v: 0.02 + lift * (0.25 + 0.75 * v / le)
            vs = [P(u * (1 - f / hw), max(v - f, 0), kipp(v)) for u, v in um] + [P(u, v, kipp(v) - f) for u, v in um] + [P(u, v, -0.04) for u, v in um]
            n = len(um); fs = [tuple(range(n))]
            for q in (0, n): fs += [(q + i, q + i + 1, q + n + i + 1, q + n + i) for i in range(n - 1)]
            out.append(neu(vs, fs, bunt(col, 0.15)))
    # offene Netze: Aussenseite richtig herum
    for o in out:
        if o.data.polygons[0].normal.dot(nn) < 0: o.data.flip_normals()
    return out

def geranien(p, breite, rot=0, col="f0343e", n=4, tief=0.3):
    """Blumenkasten mit üppigen Geranien, Blick nach -Y (rot dreht um Z)"""
    obs = [brett((0, 0, 0), (breite, tief, tief * 0.85), bunt(HOLZ), fase=.04)]
    for i in range(n):
        x = (i - (n - 1) / 2) * breite / n
        obs.append(ico((x, -.03, tief * .55), (breite / n * .62, tief * .62, tief * .55), bunt("5aa84a", .12), 1, wild=.1))
        for k in range(3):
            obs.append(ico((x + R.uniform(-.4, .4) * breite / n, -tief * R.uniform(.2, .8), tief * R.uniform(.6, 1.15)), R.uniform(.09, .13) * (tief / .3), bunt([col, "ff7a8a", col][k], .06), 1))
    return stelle(obs, p, rot)

def laterne(p, k=1.0, glut="ffd76a"):
    """Hängende Laterne, p = Aufhängung"""
    x, y, z = p; e = "5a4a46"
    return [ring((x, y, z - .06 * k), .06 * k, .018 * k, e, (90, 0, 0), 8), cyl((x, y, z - .17 * k), .17 * k, .04 * k, .13 * k, e, seg=6, bevel=0), cyl((x, y, z - .38 * k), .1 * k, .13 * k, .3 * k, glut, seg=6, bevel=0, glow=True),
        cyl((x, y, z - .55 * k), .15 * k, .15 * k, .06 * k, e, seg=6, bevel=0)] + [stamm((x + math.cos(a) * .14 * k, y + math.sin(a) * .14 * k, z - .22 * k), (x + math.cos(a) * .12 * k, y + math.sin(a) * .12 * k, z - .54 * k), .016 * k, e, seg=4) for a in (.52, 2.62, 4.71)]

def stelle(obs, p, rot=0, k=1.0):
    """Gruppe drehen (Grad um Z), skalieren und verschieben"""
    o = join(*obs); o.data.transform(Matrix.Translation(Vector(p)) @ Matrix.Rotation(math.radians(rot), 4, "Z") @ Matrix.Scale(k, 4))
    return o

def biege(o, f):
    """Raum verbiegen: f(Vector) -> Vector. Macht aus geraden Häusern Trickfilmhäuser."""
    for v in o.data.vertices: v.co = f(v.co.copy())
    return o

def ton(o, f):
    """Farben mit f(pos) -> Faktor malen (z. B. unten dunkler), leuchtende Teile bleiben"""
    a = o.data.color_attributes["Col"]
    for l in o.data.loops:
        c = a.data[l.index].color
        if c[3] > .9: k = f(o.data.vertices[l.vertex_index].co); a.data[l.index].color = (min(c[0] * k, 1), min(c[1] * k, 1), min(c[2] * k, 1), 1)

def fertig(name, obs=None, bieg=None, tone=None, shade=0.5, dist=0.8, floor=True, winkel=50):
    obs = list(obs or [o for o in bpy.data.objects if o.type == "MESH"])
    o = join(*obs); o.name = o.data.name = name; o.data.materials.clear()
    if bieg: biege(o, bieg)
    pick(o); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(winkel), keep_sharp_edges=False)
    mod(o, "WEIGHTED_NORMAL", weight=70, keep_sharp=True)
    mod(o, "TRIANGULATE", keep_custom_normals=True)
    if tone: ton(o, tone)
    if shade: ao(o, shade, dist, floor=floor)
    export(name, [o])
    lo = [min(v.co[i] for v in o.data.vertices) for i in range(3)]; hi = [max(v.co[i] for v in o.data.vertices) for i in range(3)]
    print("   Spielmaße x %.2f..%.2f  y %.2f..%.2f  z %.2f..%.2f" % (lo[0], hi[0], lo[2], hi[2], -hi[1], -lo[1]))
    return o

def alle(bau):
    """python datei.py [name ...]: nur diese oder alle bauen"""
    for n, f in bau.items():
        if len(sys.argv) < 2 or n in sys.argv[1:]: R.seed(7); reset(); f()
