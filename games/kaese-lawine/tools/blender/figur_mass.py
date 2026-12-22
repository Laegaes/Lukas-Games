"""Maße der Figur und Helfer, die sie kennen: Rumpfringe, Kopfschale, Strähnen, Bänder um den Körper."""
from figur_kit import *
W, K, GOLD, LEDER, ROT, STAHL = "f7f3e8", "2f2826", "ffc52e", "7a4a28", "d23c2e", "aeb8c2"
S, H, F = ("S", 1), ("H", 1), ("T", 1)
def t_(m): return ("T", m)
def h_(m): return ("H", m)
def s_(m): return ("S", m)
def V(*a): return Vector(a)
def ss(a, b, x):
    x = max(0, min(1, (x - a) / (b - a))); return x * x * (3 - 2 * x)
def lin(tab, x):
    for (a, u), (b, v) in zip(tab, tab[1:]):
        if x <= b: return u + (v - u) * max(0, (x - a) / (b - a))
    return tab[-1][1]
def cs(a): return math.cos(a), math.sin(a)
def umlauf(n, k=0.0): return [math.tau * (i + k) / n for i in range(n)]

TOR = smooth([(.72, .215, .175, 0, 0), (.80, .25, .2, 0, .002), (.90, .268, .222, 0, .014), (1.0, .262, .218, 0, .014), (1.11, .25, .2, 0, .006), (1.2, .232, .172, 0, 0), (1.27, .185, .14, 0, 0), (1.315, .115, .1, 0, 0), (1.335, .085, .085, 0, 0)], 80)
def tor(z0, z1, off=0.0, rows=10):
    """Rumpfringe von z0 bis z1, off nach außen (Zahl oder f(z))"""
    out = []
    for i in range(rows):
        z = z0 + (z1 - z0) * i / (rows - 1); r = min(TOR, key=lambda q: abs(q[0] - z)); o = off(z) if callable(off) else off
        out.append((z, r[1] + o, r[2] + o, r[3], r[4]))
    return out

def hp(d, th=0.0):
    c = 1 + .075 * math.exp(-((d.z + .38) / .34) ** 2)
    return V(d.x * .385 * c, d.y * .36 * (1 + .03 * math.exp(-((d.z + .4) / .3) ** 2)), 1.74 + d.z * (.385 if d.z > 0 else .37)) + d * th
def dr(az, el):
    """Richtung: az 0 = vorn, + = rechts (Grad), el = Höhe"""
    a, e = math.radians(az), math.radians(el); return V(math.sin(a) * math.cos(e), math.cos(a) * math.cos(e), math.sin(e))
def skull(th, spec, seg=24, rings=14, lo=-88, hi=88, keep=-.018):
    """Schale um den Kopf, Dicke th(az, el); wo sie negativ ist, taucht sie weich in den Kopf ab"""
    vs = []; ts = []; fs = []
    for i in range(rings + 1):
        e = lo + (hi - lo) * i / rings
        for j in range(seg):
            a = -180 + 360 * j / seg; k = th(a, e) if callable(th) else th; vs.append(hp(dr(a, e), k)); ts.append(k)
    for i in range(rings):
        for j in range(seg):
            q = [i * seg + j, i * seg + (j + 1) % seg, (i + 1) * seg + (j + 1) % seg, (i + 1) * seg + j]
            if max(ts[x] for x in q) > keep: fs.append(q[::-1])
    for i in (0, rings):
        if max(ts[i * seg:(i + 1) * seg]) > keep:
            n = len(vs); vs.append(sum(vs[i * seg:(i + 1) * seg], Vector()) / seg)
            for j in range(seg):
                q = [i * seg + j, i * seg + (j + 1) % seg, n]; fs.append(q if i == 0 else q[::-1])
    return mk(vs, fs, spec)
def lock(dirs, r, off, spec, seg=6, n=0, flat=.55):
    """dicke Haarsträhne über den Kopf: dirs = [(az, el[, Abstand])]"""
    return T([hp(dr(d[0], d[1]), d[2] if len(d) > 2 else off) for d in dirs], r, spec, seg, n, flat, sum((dr(d[0], d[1]) for d in dirs), Vector()).normalized())

HL, HT = 1.955, math.radians(9)            # Hutlinie, steigt nach vorn leicht an
HM = Matrix.Translation((0, -.012, HL)) @ Matrix.Rotation(HT, 4, "X")
OBEN = 2.075                               # Auflage für kleine Hüte
EX, EZ, EY = .137, 1.755, .312             # Augen
MZ, MK, MW, MD = 1.545, 3.0, .115, .1      # Mund: Lippenlinie = MZ + MK x², Breite, Öffnung

reset()
head0 = skull(0, S, 32, 20); body0 = loft(tor(.72, 1.335, 0, 16), S, 28); hb, tb = bvh(head0), bvh(body0); INNEN.update(head=head0, torso=body0, hips=body0)
def fp(x, z, off=0.0): return cast(hb, (x, 3, z), (0, -1, 0), off)
def tp(x, z, off=0.0, back=False): return cast(tb, (x, -3 if back else 3, z), (0, 1 if back else -1, 0), off)
def reifen(z, off, n=22, a0=0, a1=360):
    """Weg waagrecht um den Rumpf (Grad, 0 = rechts, 90 = vorn)"""
    return [cast(tb, (2 * c, 2 * s, z), (-c, -s, 0), off) for c, s in [cs(math.radians(a0 + (a1 - a0) * i / n)) for i in range(n if a1 - a0 == 360 else n + 1)]]
def wrap(x, a0, a1, off, n=14, c=1.02):
    """Weg um den Rumpf in der Ebene x: 0 = vorn, 90 = oben, 180 = hinten"""
    return [cast(tb, (x, 2 * k, c + 2 * s), (0, -k, -s), off) for k, s in [cs(math.radians(a0 + (a1 - a0) * i / n)) for i in range(n + 1)]]
def stirnband(z, w, th, spec, tilt=0.0, a0=0, a1=360, n=24, dip=0.0):
    q = []
    for i in range(n if a1 - a0 == 360 else n + 1):
        a = math.radians(a0 + (a1 - a0) * i / n); d = V(math.sin(a), math.cos(a), 0)
        q.append(cast(hb, (d.x * 2, d.y * 2, z + math.tan(tilt) * d.x * .38 + dip * (1 - d.y) / 2), -d, .004))
    return ribbon(q, w, th, spec, a1 - a0 == 360)
def out(o):
    """Fläche nach außen drehen (offene Tücher): Normale soll von der Körperachse weg zeigen"""
    n = sum((p.normal.dot(V(p.center.x, p.center.y, 0)) for p in o.data.polygons))
    if n < 0: o.data.flip_normals()
    return o
def innen(o, spec, k=.97, dz=.003):
    """zweite Haut für die Innenseite, damit man nicht hindurchsieht"""
    pick(o); bpy.ops.object.duplicate(); d = bpy.context.object; d.data.flip_normals(); tint(d, spec)
    for v in d.data.vertices: v.co = V(v.co.x * k, v.co.y * k, v.co.z + dz)
    return d
def grid(rows, spec):
    """Tuch aus Punktreihen"""
    n = len(rows[0]); vs = [p for r in rows for p in r]
    return mk(vs, [[j * n + i, j * n + i + 1, (j + 1) * n + i + 1, (j + 1) * n + i] for j in range(len(rows) - 1) for i in range(n - 1)], spec)
def spiegel(f): return [q for x in (-1, 1) for q in (lambda r: r if isinstance(r, (list, tuple)) else [r])(f(x))]
