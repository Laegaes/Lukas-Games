"""Unterkäsingen, das Dorf am Ende der Abfahrt -> models/dorf.glb (viele kleine Netze, scripts/dorf.gd legt sie zusammen).
Vorn ist -Y (im Spiel +Z, zur Piste). Platzhalter, die shaders/dorf.gdshader je Haus umfärbt: Pink = Wand, Türkis = Dach, Grün 00ff00 = Läden und Stoffe.
Teile eines Hauses: <typ> steht immer, <typ>_zu solange der Laden dicht ist, <typ>_auf danach (Licht und offene Läden), <typ>_blum = Blumen."""
from fahrt_kit import *

WAND, DACH, LADEN = "ff00ff", "00ffff", "00ff00"
HO, HL, HD = "6b4226", "a8713f", "4a2e1e"
STEIN, STEIN2, C, G = "9d968c", "857e76", "fbf0dc", "ffc52e"
GLAS, LICHT = "4a5a70", "ffd070"

def netz(vs, fs, col, glatt=False):
    me = bpy.data.meshes.new("n"); me.from_pydata(vs, [], fs); me.update()
    if len(fs) > 3: bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("n", me); bpy.context.collection.objects.link(o); pick(o)
    if glatt: bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    return paint(o, col) if col is not None else o

def prisma(pts, a, b, col, achse="y"):
    """Umriss [(quer, hoch), ...] von a bis b ausziehen. achse y: Umriss in x/z, achse x: Umriss in y/z"""
    n = len(pts); f = (lambda p, t: (p[0], t, p[1])) if achse == "y" else (lambda p, t: (t, p[0], p[1]))
    return netz([f(p, a) for p in pts] + [f(p, b) for p in pts], [tuple(range(n)), tuple(range(n, 2 * n))] + [(i, (i + 1) % n, n + (i + 1) % n, n + i) for i in range(n)], col)

def klotz(p, s, col, glow=False): return box(p, s, col, bevel=0, glow=glow)

def okta(p, r, col, glow=False):
    x, y, z = p; rz = r if isinstance(r, (int, float)) else r[1]; r = r if isinstance(r, (int, float)) else r[0]
    return paint(netz([(x + r, y, z), (x, y + r, z), (x - r, y, z), (x, y - r, z), (x, y, z + rz), (x, y, z - rz)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4), (1, 0, 5), (2, 1, 5), (3, 2, 5), (0, 3, 5)], None), col, glow)

def reif(p, r, t, col, rot=(0, 0, 0), seg=16):
    """Ring mit vier Kanten statt acht"""
    bpy.ops.mesh.primitive_torus_add(location=p, rotation=kit._rot(rot), major_radius=r, minor_radius=t, major_segments=seg, minor_segments=4)
    return paint(bpy.context.object, col)

def knospe(p, r, col):
    x, y, z = p; return netz([(x + r, y, z), (x, y + r, z), (x - r, y, z), (x, y - r, z), (x, y, z + r)], [(0, 1, 4), (1, 2, 4), (2, 3, 4), (3, 0, 4)], col)

class Haus:
    """Maße einer Seite: ort(seite, u, z, vor) = Punkt auf der Wand, mass(seite, breit, tief, hoch) = Kantenlängen"""
    def __init__(s, w, d): s.w, s.d = w, d
    def ort(s, f, u, z, vor=0): return {"f": (u, -s.d / 2 - vor, z), "l": (-s.w / 2 - vor, -u, z), "r": (s.w / 2 + vor, u, z)}[f]
    def mass(s, f, b, t, h): return (b, t, h) if f == "f" else (t, b, h)
    def platte(s, f, u, z, b, h, col, vor=.05, dick=.12, glow=False): 
        o = klotz(s.ort(f, u, z, vor), s.mass(f, b, dick, h), col, glow); innen = {"f": Vector((0, 1, 0)), "l": Vector((1, 0, 0)), "r": Vector((-1, 0, 0))}[f]
        bm = bmesh.new(); bm.from_mesh(o.data); bmesh.ops.delete(bm, geom=[q for q in bm.faces if q.normal.dot(innen) > .9], context="FACES"); bm.to_mesh(o.data); bm.free()      # Rückseite sieht niemand
        return o

def dach(w, d, h, rise, giebel, ov=.75, reihen=4, first="5a2a22"):
    """Satteldach mit Ziegelreihen und Giebelwand. giebel: First läuft nach vorn, sonst quer"""
    b, t = (w, d) if giebel else (d, w); ax = "y" if giebel else "x"
    k = rise / (b / 2)
    prisma([(-b / 2, h - .05), (b / 2, h - .05), (0, h + rise)], -t / 2 + .02, t / 2 - .02, WAND, ax)
    for s in (-1, 1):
        ob = []; x0 = b / 2 + ov
        for i in range(reihen):
            a, e = x0 * (1 - i / reihen), x0 * (1 - (i + 1) / reihen); kick = .16 if i == 0 else 0
            ob += [(s * a, h + (b / 2 - a) * k + .46 + kick), (s * e, h + (b / 2 - e) * k + .30)]
        o = prisma(ob + [(0, h + rise + .02), (s * x0, h - ov * k + .12)], -t / 2 - ov, t / 2 + ov, None, ax)
        paintf(o, lambda p: mix("00cccc", DACH, (p.z - h) / max(rise, 1)))
        for y in (-t / 2 - ov, t / 2 + ov)[:1 if giebel else 2]:          # Ortgang aus Holz
            prisma([(0, h + rise + .5), (s * (x0 + .05), h - ov * k + .5), (s * (x0 + .05), h - ov * k), (0, h + rise - .02)], y - .1, y + .1, HL, ax)
    prisma([(-.22, h + rise + .3), (0, h + rise + .62), (.22, h + rise + .3)], -t / 2 - ov - .05, t / 2 + ov + .05, "009a9a", ax)

def kamin(x, y, z, h=1.9): klotz((x, y, z), (.85, .85, h), "a8674e"); klotz((x, y, z + h / 2), (1.05, 1.05, .22), STEIN2); klotz((x, y, z + h / 2 + .14), (.55, .55, .1), "2f2626")

def tuer(H, u, z=1.7, b=1.3, h=2.3, col=LADEN):
    H.platte("f", u, z, b + .4, h + .3, HD, .04, .14); H.platte("f", u, z - .05, b, h, col, .12, .1); H.platte("f", u, z + h * .22, b * .5, h * .25, LICHT, .16, .08); okta(H.ort("f", u + b * .32, z - .2, .22), .09, G)
    klotz(H.ort("f", u, .35, .5), (b + .7, 1.1, .7), STEIN); klotz(H.ort("f", u, .12, 1.0), (b + 1.1, 1.0, .5), STEIN2)

def haus(name, w, d, h, rise, giebel, fenster, extra=None, wand2=None, z2=None, tuer_u=0.0, kam=(1.8, 1.2)):
    """fenster: [(Seite, u, z, breit, hoch), ...]"""
    H = Haus(w, d)
    klotz((0, 0, -1.2), (w + .3, d + .3, 3.8), STEIN)
    paint(klotz((0, 0, (h + .6) / 2), (w, d, h - .6), None), lambda p: "d800d8" if p.z < 1 else WAND)
    if wand2: klotz((0, 0, (h + z2) / 2), (w + .16, d + .16, h - z2), wand2); klotz((0, 0, z2), (w + .4, d + .4, .22), HO)
    dach(w, d, h, rise, giebel)
    kk = rise / ((w if giebel else d) / 2); kx, ky = kam; kamin(kx, ky, h + rise - abs(kx if giebel else ky) * kk + .7)
    for f, u, z, b, hh in fenster: H.platte(f, u, z, b + .3, hh + .3, C, .05); H.platte(f, u, z, b, hh, GLAS, .1, .1); H.platte(f, u, z, .1, hh, C, .13, .1)
    tuer(H, tuer_u)
    if extra: extra(H)
    done(name, .26, .7)
    for f, u, z, b, hh in fenster:
        H.platte(f, u, z, b + .16, hh + .12, LADEN, .2, .1); H.platte(f, u, z, .06, hh + .12, "007000", .22, .1)
        H.platte(f, u, z, b, .12, "00a800", .25, .06)
    done(name + "_zu", 0)
    for f, u, z, b, hh in fenster:
        H.platte(f, u, z, b, hh, LICHT, .13, .06, True); H.platte(f, u, z, .1, hh, C, .16, .08); H.platte(f, u, z, b, .09, C, .16, .08)
        for q in (-1, 1): H.platte(f, u + q * (b * .75 + .16), z, b * .5, hh + .16, LADEN, .12, .1)
    done(name + "_auf", 0)
    for f, u, z, b, hh in fenster:
        if f != "f": continue
        x, y, zz = H.ort(f, u, z - hh / 2 - .22, .34); klotz((x, y, zz), (b + .5, .42, .3), HL); paint(klotz((x, y, zz + .2), (b + .4, .46, .2), None), "3f8a3a")
        for i in range(4): knospe((x + (i - 1.5) * (b + .3) / 4, y - .1 - .08 * (i % 2), zz + .28 + .06 * (i % 2)), .24, ("ff4a5c", "ff8ab4", "fff0f0", "ffb03a")[(i + int(u * 3)) % 4])
    done(name + "_blum", 0)

def balkon(H, z, b, t=1.1):
    y = -H.d / 2 - t / 2; klotz((0, y, z), (b, t, .18), HO); klotz((0, y - t / 2 + .08, z + .95), (b, .16, .18), HL)
    for i in range(int(b / .75) + 1): klotz((-b / 2 + .1 + i * (b - .2) / int(b / .75), y - t / 2 + .08, z + .48), (.26, .09, .8), HL)
    for s in (-1, 1): klotz((s * (b / 2 - .1), y, z + .95), (.16, t, .16), HL); klotz((s * (b / 2 - .4), y + .2, z - .45), (.2, t * .7, .2), HO)

def balken(a, b, y, dick=.26, tief=.12):
    """Schräger oder gerader Balken auf der Vorderwand von (x, z) nach (x, z)"""
    dx, dz = b[0] - a[0], b[1] - a[1]; L = math.hypot(dx, dz); nx, nz = -dz / L * dick / 2, dx / L * dick / 2
    return prisma([(a[0] + nx, a[1] + nz), (b[0] + nx, b[1] + nz), (b[0] - nx, b[1] - nz), (a[0] - nx, a[1] - nz)], y - tief, y + .02, HO)

def haeuser():
    def chalet(H):
        balkon(H, 3.55, 8.6); klotz((0, -H.d / 2 - .1, 7.2), (.24, .2, 2.2), HO); klotz((0, -H.d / 2 - .1, 6.35), (5.6, .2, .24), HO)
        ball((0, -H.d / 2 - .14, 7.45), (.55, .12, .55), G, seg=10); [okta((x, -H.d / 2 - .25, z), (.1, .1), "c8862a") for x, z in ((-.2, 7.6), (.2, 7.35), (0, 7.2))]
    haus("chalet", 9.6, 8.4, 6.1, 2.9, True, [("f", -3.0, 2.1, 1.3, 1.4), ("f", 3.0, 2.1, 1.3, 1.4), ("f", -3.1, 4.95, 1.1, 1.3), ("f", 0, 4.95, 1.3, 1.5), ("f", 3.1, 4.95, 1.1, 1.3), ("l", -2, 2.1, 1.1, 1.3), ("l", 2, 4.9, 1.1, 1.2), ("r", -2, 4.9, 1.1, 1.2), ("r", 2, 2.1, 1.1, 1.3)], chalet, HL, 3.4, kam=(2.4, 1.5))

    def fach(H):
        y = -H.d / 2; w = H.w / 2
        for z in (3.3, 6.4): klotz((0, y - .05, z), (H.w + .3, .3, .32), HO); klotz((0, 0, z), (H.w + .22, H.d - .3, .3), HO)
        for x in (-w + .12, w - .12): klotz((x, y - .05, 3.6), (.3, .22, 5.8), HO)
        for s in (-1, 1): balken((s * 1.0, 3.45), (s * 1.0, 6.3), y); balken((s * (w - .25), 3.5), (s * (w - 1.0), 6.3), y); balken((s * 2.6, 6.55), (s * .9, 9.5), y, .24); balken((s * 1.05, .7), (s * 1.05, 3.3), y)
        balken((0, 9.2), (0, 11.3), y); balken((-1.75, 9.0), (1.75, 9.0), y)
        for f in "lr":
            for u in (-3.2, 0, 3.2): H.platte(f, u, 4.8, .28, 3.0, HO, .04, .1)
    haus("fach", 7.6, 8.4, 6.4, 5.4, True, [("f", -2.4, 2.1, 1.1, 1.4), ("f", 2.4, 2.1, 1.1, 1.4), ("f", -2.0, 4.9, 1.0, 1.4), ("f", 0, 4.9, 1.0, 1.4), ("f", 2.0, 4.9, 1.0, 1.4), ("f", 0, 7.7, 1.1, 1.4), ("l", -1.6, 4.9, 1.0, 1.3), ("l", 1.6, 2.1, 1.0, 1.3), ("r", 1.6, 4.9, 1.0, 1.3), ("r", -1.6, 2.1, 1.0, 1.3)], fach, kam=(1.9, 1.6))

    def gauben(H):
        for x in (-2.7, 2.7):
            y = -H.d / 2 + .2; klotz((x, y + .9, 6.5), (1.7, 2.6, 1.7), WAND); prisma([(x - 1.25, 7.2), (x, 8.35), (x + 1.25, 7.2)], y - .7, y + 2.9, "00e4e4"); prisma([(x - 1.35, 7.1), (x, 8.45), (x + 1.35, 7.1), (x, 8.1)], y - .82, y - .62, HL)
            klotz((x, y - .43, 6.55), (1.1, .1, 1.1), C); klotz((x, y - .47, 6.55), (.85, .1, .85), LICHT)
        klotz((0, -H.d / 2 - .06, 3.35), (H.w + .2, .2, .24), C)
        for x in (-H.w / 2, H.w / 2): klotz((x, -H.d / 2, 2.9), (.5, .3, 4.6), C)
    haus("traufe", 10.4, 7.2, 5.4, 4.2, False, [("f", -3.6, 2.0, 1.2, 1.5), ("f", 3.6, 2.0, 1.2, 1.5), ("f", -3.6, 4.4, 1.1, 1.2), ("f", -1.2, 4.4, 1.1, 1.2), ("f", 1.2, 4.4, 1.1, 1.2), ("f", 3.6, 4.4, 1.1, 1.2), ("l", 0, 4.4, 1.1, 1.3), ("l", 0, 6.9, .9, 1.0), ("r", 0, 4.4, 1.1, 1.3), ("r", 0, 6.9, .9, 1.0)], gauben, kam=(3.4, 1.0))

    def turm(H):
        x, y = -H.w / 2 + .3, -H.d / 2 + .3
        lathe([(1.75, -2.5), (1.75, .8), (1.6, .8), (1.6, 8.0), (1.95, 8.1)], lambda p: STEIN if p.z < .9 else WAND, (x, y, 0), seg=12)
        lathe([(2.35, 7.9), (2.2, 8.2), (1.3, 9.9), (.45, 12.2), (0, 13.0)], lambda p: mix("00c4c4", DACH, (p.z - 8) / 4), (x, y, 0), seg=12); ball((x, y, 13.1), .3, G, seg=8)
        for z in (2.6, 4.9, 7.0): klotz((x - .1, y - 1.58, z), (1.0, .2, 1.3), C); klotz((x - .1, y - 1.66, z), (.75, .16, 1.05), LICHT if z > 6 else GLAS)
        balken((.3, 3.4), (3.9, 3.4), -H.d / 2); balken((1.1, 8.9), (-1.1, 8.9), -H.d / 2)
    haus("eck", 8.2, 8.0, 5.9, 4.6, True, [("f", -.2, 4.7, 1.1, 1.4), ("f", 2.5, 4.7, 1.1, 1.4), ("f", 2.6, 2.1, 1.2, 1.4), ("f", .4, 7.3, 1.0, 1.3), ("l", 2, 2.1, 1.1, 1.3), ("r", -2, 4.7, 1.1, 1.3), ("r", 2, 4.7, 1.1, 1.3), ("r", 0, 2.1, 1.1, 1.3)], turm, tuer_u=.3, kam=(2.0, 1.6))

    def treppe(H):                                      # Treppengiebel, bunt und schmal
        y = -H.d / 2
        for i in range(5): b = H.w + .5 - i * 1.45; klotz((0, y, 8.3 + i * .95), (b, .55, 1.05), WAND); klotz((0, y, 8.86 + i * .95), (b + .16, .75, .16), C)
        for z in (3.4, 5.9): klotz((0, y - .06, z), (H.w + .2, .24, .22), C)
        ecke((0, y - .3, 10.6), .9, (90, 0, 0))
    haus("schmal", 6.4, 8.6, 8.0, 4.4, True, [("f", -1.9, 2.1, 1.0, 1.4), ("f", 1.9, 2.1, 1.0, 1.4), ("f", -1.6, 4.7, 1.0, 1.4), ("f", 1.6, 4.7, 1.0, 1.4), ("f", -1.6, 7.2, 1.0, 1.4), ("f", 0, 7.2, 1.0, 1.4), ("f", 1.6, 7.2, 1.0, 1.4), ("l", -2, 5.0, 1.0, 1.3), ("l", 2, 5.0, 1.0, 1.3), ("r", -2, 5.0, 1.0, 1.3), ("r", 2, 5.0, 1.0, 1.3)], treppe, kam=(1.6, 2))

    def stadl(H):                                       # Scheune mit Heu
        y = -H.d / 2
        for i in range(9): klotz((-4.4 + i * 1.1, y - .06, 4.3), (.14, .16, 2.6), HO)
        klotz((2.9, y - .08, 1.9), (3.0, .2, 2.9), HD); [balken((2.9 - 1.3, .6), (2.9 + 1.3, 3.2), y - .16, .24), balken((2.9 + 1.3, .6), (2.9 - 1.3, 3.2), y - .16, .24)]
        klotz((0, y - .1, 6.4), (1.9, .2, 1.7), "2f2320"); ball((0, y - .1, 5.9), (1.0, .5, .55), "e8c04a", seg=8)
        lathe([(.12, 0), (.12, .7), (0, .7)], HO, (-4.4, y - 1.2, 0), seg=6); cyl((-3.6, y - .9, .75), .7, .7, 1.3, "e8c04a", (90, 0, 0), 10, .08)
    haus("stadl", 10.2, 8.0, 5.2, 3.4, True, [("f", -3.4, 2.1, 1.1, 1.2), ("l", -2, 3.9, 1.1, 1.1), ("l", 2, 3.9, 1.1, 1.1), ("r", -2, 3.9, 1.1, 1.1), ("r", 2, 3.9, 1.1, 1.1)], stadl, "8a5a34", 1.9, tuer_u=-1.4, kam=(3.0, 2.0))

def markise(b, z, y, col=LADEN, n=7):
    for i in range(n):
        x = (i - (n - 1) / 2) * b / n; grid(lambda u, v: (x + (u - .5) * b / n, y - 1.7 * v, z - .75 * v - (.0 if v < .99 else .0)), 1, 2, col if i % 2 == 0 else C, .1); prisma([(x - b / n / 2, z - .7), (x + b / n / 2, z - .7), (x + b / n / 4, z - 1.12), (x - b / n / 4, z - 1.12)], y - 1.76, y - 1.68, col if i % 2 == 0 else C)

def laeden():
    # Zusätze zu Häusern, Ursprung = Hausmitte. Bäcker: "traufe" (d 7.2), Wirt: "chalet" (d 8.4), Laden: "schmal" (d 8.6)
    y = -3.6
    markise(4.6, 3.35, y - .15); tube([(0, y, 5.9), (0, y - 1.5, 6.0)], .08, HD, seg=6, res=1)
    klotz((0, y - 1.2, 4.95), (.1, 2.2, 2.2), HD)
    for yy, z, r in ((-.42, 5.15, .4), (.42, 5.15, .4), (0, 4.62, .34)): ring((0, y - 1.2 + yy, z), r, .17, "e09a40", (0, 90, 0), 10)      # Breze
    for x in (-3.4, 3.4):                                # Brote in der Auslage
        klotz((x, y - .75, 1.0), (2.2, .9, .25), HL); klotz((x, y - .75, .4), (1.9, .7, 1.0), HO)
        for i in range(3): ball((x - .65 + i * .65, y - .8, 1.28), (.3, .4, .22), ("d98a36", "b8682a", "e8a850")[i], seg=8)
    done("baecker", .3)
    y = -4.2
    klotz((0, y - 1.9, 5.5), (.12, 2.0, 1.9), HD); klotz((0, y - 1.6, 6.6), (.12, 3.0, .14), HD)
    cyl((0, y - 1.9, 5.35), .46, .46, 1.0, "ffb83a", seg=10); cyl((0, y - 1.9, 5.95), .52, .46, .3, "fffaf0", seg=10); ring((0, y - 2.45, 5.35), .3, .08, "ffd98a", (0, 90, 0), 8)
    for x in (-3.4, 3.4):                                # Tische mit Sonnenschirm
        klotz((x, y - 3.2, .85), (2.3, .95, .12), HL); klotz((x, y - 3.2, .4), (.3, .5, .8), HO)
        for q in (-.85, .85): klotz((x, y - 3.2 + q, .5), (2.3, .36, .1), HL); [klotz((x + e, y - 3.2 + q, .24), (.14, .3, .48), HO) for e in (-.8, .8)]
        cyl((x, y - 3.2, 1.7), .06, .06, 2.4, HO, seg=6, bevel=0); paintf(cyl((x, y - 3.2, 3.0), 1.75, .06, .75, None, seg=8, bevel=0), lambda p: LADEN if int((math.atan2(p.y - y + 3.2, p.x - x) + 9) / (math.pi / 4)) % 2 else C)
        for e in (-.6, .1, .7): cyl((x + e, y - 3.2, 1.08), .13, .13, .3, "ffc23a", seg=6, bevel=0); okta((x + e, y - 3.2, 1.28), (.15, .08), "ffffff")
    done("wirt", .3)
    y = -4.3
    markise(6.0, 3.4, y - .15, n=9)
    for i, x in enumerate((-2.0, 2.0)):
        klotz((x, y - .9, .5), (1.7, 1.0, .9), HL)
        for j in range(4): ball((x - .5 + (j % 2) * .9, y - 1.1 + (j // 2) * .45, 1.05), .27, (("e8402c", "ff9a2e"), ("8fcf4a", "ffd83d"))[i][j % 2], seg=6)
    ball((0, y - .35, 4.6), (.9, .16, .9), G, seg=12); [okta((x, y - .5, z), (.16, .16), "c8862a") for x, z in ((-.35, 4.8), (.3, 4.9), (.1, 4.3))]
    done("laden", .3)

def uhr(x, y, z, r):
    """Zifferblatt nach vorn"""
    cyl((x, y, z), r * 1.14, r * 1.14, .3, G, (90, 0, 0), 20, 0); cyl((x, y - .12, z), r, r, .16, "fffaf0", (90, 0, 0), 20, 0)
    for i in range(12): a = i * math.tau / 12; klotz((x + math.sin(a) * r * .82, y - .22, z + math.cos(a) * r * .82), (.14 * r, .06, .14 * r) if i % 3 else (.2 * r, .06, .2 * r), "382e2c")

def kirche():
    H = Haus(9, 15)
    klotz((0, 2, -1.2), (9.5, 15.4, 4.0), STEIN); klotz((0, 2, 4.0), (9, 15, 7), WAND)
    n = set(bpy.data.objects); dach(9, 15, 7.4, 6.0, True, .6, 5)
    for o in set(bpy.data.objects) - n: o.location.y += 2
    for s in (-1, 1):
        for y in (-3.2, .8, 4.8):
            klotz((s * 4.5, y, 4.2), (.2, 1.7, 3.4), STEIN); klotz((s * 4.56, y, 4.2), (.2, 1.3, 3.0), LICHT, True); cyl((s * 4.5, y, 5.8), .85, .85, .22, STEIN, (0, 90, 0), 10, 0); klotz((s * 4.75, y + 2, 2.6), (.8, .8, 5.4), STEIN)
    y0 = -7.2                                            # Turm vor dem Schiff
    klotz((0, y0, -1.2), (6.4, 6.4, 4.0), STEIN); paint(klotz((0, y0, 8.6), (5.8, 5.8, 16), None), lambda p: "dc00dc" if p.z < 2 else WAND)
    for z in (6.8, 11.6, 16.6): klotz((0, y0, z), (6.2, 6.2, .34), STEIN)
    for sx in (-1, 1):
        for sy in (-1, 1): klotz((sx * 2.8, y0 + sy * 2.8, 8.6), (.6, .6, 16), C)
    klotz((0, y0 - 2.95, 2.3), (2.6, .3, 3.6), STEIN); cyl((0, y0 - 2.95, 4.1), 1.3, 1.3, .3, STEIN, (90, 0, 0), 12, 0); klotz((0, y0 - 3.05, 2.2), (2.0, .3, 3.2), HO); cyl((0, y0 - 3.05, 3.8), 1.0, 1.0, .3, HO, (90, 0, 0), 12, 0); klotz((0, y0 - 3.5, .3), (3.6, 1.6, .6), STEIN2)
    for a in range(4):                                   # Schallfenster
        x, y = math.sin(a * math.pi / 2), -math.cos(a * math.pi / 2); sz = (1.7, .2, 2.4) if a % 2 == 0 else (.2, 1.7, 2.4)
        klotz((x * 2.92, y0 + y * 2.92, 14.7), sz, "3a2e34")
        for z in (14.0, 14.7, 15.4): klotz((x * 3.0, y0 + y * 3.0, z), tuple(v if v != 2.4 else .18 for v in sz), HL)
    klotz((0, y0 - 2.95, 8.4), (1.0, .2, 1.5), LICHT, True); uhr(0, y0 - 3.0, 11.0 - .9, 1.75)
    lathe([(4.0, 16.6), (3.9, 17.0), (2.7, 17.9), (2.0, 18.6), (2.1, 19.2), (2.75, 20.2), (2.7, 21.2), (1.9, 22.2), (.9, 23.0), (.4, 24.0), (.18, 25.4), (0, 25.4)], lambda p: mix("009c9c", DACH, (p.z - 16) / 6), (0, y0, 0), seg=16)      # Zwiebelturm
    ball((0, y0, 25.6), .42, G, seg=10); tube([(0, y0, 25.6), (0, y0, 27.0)], .08, G, seg=5, res=1); ecke((0, y0, 27.3), 1.5, (90, 0, 90))      # Wetterkäse
    done("kirche", .25, 1.0)

def zeiger(name, lang, breit):
    prisma([(-breit, -.25), (breit, -.25), (breit * .7, lang * .8), (0, lang), (-breit * .7, lang * .8)], -.05, .05, "382e2c"); done(name, 0)

def rathaus():
    H = Haus(14, 9)
    klotz((0, 0, -1.2), (14.4, 9.4, 3.8), STEIN); klotz((0, 0, 4.9), (14, 9, 8.6), WAND); dach(14, 9, 9.2, 4.8, False, .7, 5)
    y = -4.5
    klotz((0, y - .1, 11.0), (5.6, .8, 4.2), WAND); klotz((0, y + 1.6, 10.5), (5.4, 3.4, 4.4), WAND); prisma([(-3.3, 13.0), (0, 16.4), (3.3, 13.0)], y - .7, y + 4.2, "00e0e0"); prisma([(-2.7, 13.0), (0, 15.7), (2.7, 13.0)], y - .82, y - .6, WAND); prisma([(-3.5, 12.9), (0, 16.6), (3.5, 12.9), (0, 15.9)], y - 1.0, y - .8, C)
    uhr(0, y - .55, 11.4, 1.6)
    for z in (4.2, 7.0, 9.1): klotz((0, y - .1, z), (14.4, .4, .3), C)
    for i in range(5):                                   # Lauben im Erdgeschoss
        x = (i - 2) * 2.7; klotz((x, y - .08, 2.0), (1.9, .2, 2.6), "4a3a3a" if i != 2 else HO); cyl((x, y - .08, 3.25), .95, .95, .2, "4a3a3a" if i != 2 else HO, (90, 0, 0), 10, 0)
    for i in range(6): cyl(((i - 2.5) * 2.7, y - .35, 2.1), .32, .28, 3.9, C, seg=8, bevel=0)
    fs = [("f", (i - 2.5) * 2.3, 5.6, 1.2, 1.6) for i in range(6)] + [("f", x, 8.1, 1.1, 1.1) for x in (-5.7, -3.6, 3.6, 5.7)] + [(s, u, 5.6, 1.2, 1.6) for s in "lr" for u in (-2.4, 0, 2.4)]
    for f, u, z, b, hh in fs: H.platte(f, u, z, b + .3, hh + .3, C, .05); H.platte(f, u, z, b, hh, GLAS, .1, .1); H.platte(f, u, z, .1, hh, C, .13, .1)
    klotz((0, .3, 14.6), (2.2, 2.2, 2.6), WAND); lathe([(1.9, 15.8), (1.3, 16.6), (.9, 17.6), (.15, 19.2), (0, 19.2)], lambda p: DACH, (0, .3, 0), seg=8); ball((0, .3, 19.4), .3, G, seg=8)
    klotz((0, y - 1.4, .2), (5, 2.2, .7), STEIN2)
    done("rathaus", .25, .8)
    for f, u, z, b, hh in fs: H.platte(f, u, z, b + .16, hh + .12, LADEN, .2, .1); H.platte(f, u, z, .06, hh + .12, "007000", .22, .1)
    done("rathaus_zu", 0)
    for f, u, z, b, hh in fs:
        H.platte(f, u, z, b, hh, LICHT, .13, .06, True); H.platte(f, u, z, .1, hh, C, .16, .08)
        if f == "f" and z < 6: [H.platte(f, u + q * .85, z, .42, hh + .16, LADEN, .12, .1) for q in (-1, 1)]
    done("rathaus_auf", 0)
    for f, u, z, b, hh in fs[:6]:
        x, yy, zz = H.ort(f, u, z - 1.1, .4); klotz((x, yy, zz), (1.7, .44, .3), HL); klotz((x, yy, zz + .2), (1.6, .46, .2), "3f8a3a")
        for i in range(4): knospe((x + (i - 1.5) * .4, yy - .12, zz + .28), .24, ("ff4a5c", "ffc52e")[i % 2])
    for s in (-1, 1): tube([(s * 6.4, y - .2, 8.0), (s * 6.4, y - 2.4, 9.6)], .08, HO, seg=5, res=1)
    done("rathaus_blum", 0)
    for s in (-1, 1): grid(lambda u, v: (s * 6.4 + .1 * math.sin(v * 5), y - .5 - 1.8 * u, 8.15 + 1.35 * u - 3.4 * v), 2, 6, (LADEN, C)[s > 0], .06)
    done("rathaus_fahne", 0)

def arm(s, von, bis, y, col, hand, r=.095):
    (x0, z0), (x1, z1) = von, bis; dx, dz = x1 - x0, z1 - z0; L = math.hypot(dx, dz); nx, nz = -dz / L * r, dx / L * r
    o = prisma([(s * (x0 + nx), z0 + nz), (s * (x1 + nx), z1 + nz), (s * (x1 - nx), z1 - nz), (s * (x0 - nx), z0 - nz)], y - r, y + r * 1.4, col); okta((s * x1, y, z1), r * 1.45, hand)
    return o

def person(name, rock, hut, haar="6b4226", bart=False):
    """Leute von Unterkäsingen, 1,75 m. Pink = Jacke oder Kleid, Türkis = Hut, Grün = Schürze oder Hose"""
    if rock: lathe([(.46, .22), (.5, .3), (.3, .85), (.3, 1.05), (.2, 1.22), (0, 1.24)], lambda p: WAND if p.z > .3 else C, seg=7); prisma([(-.2, .9), (.2, .9), (.3, .34), (-.3, .34)], -.5, -.36, LADEN)
    else: lathe([(.3, .5), (.36, .7), (.36, 1.0), (.2, 1.22), (0, 1.24)], lambda p: LADEN if p.z < .8 else WAND, seg=7); [klotz((s * .15, 0, .4), (.22, .26, .4), LADEN) for s in (-1, 1)]; [klotz((s * .15, -.02, .28), (.17, .2, .3), "f4ede0") for s in (-1, 1)]
    for s in (-1, 1): klotz((s * .16, -.07, .08), (.24, .4, .16), HD)
    ball((0, 0, 1.48), (.36, .34, .34), "f6c39c", seg=8); ball((0, .07, 1.56), (.38, .35, .33), haar, seg=7); okta((0, -.36, 1.44), .08, "ee9a78")
    for s in (-1, 1): okta((s * .14, -.325, 1.54), (.055, .09), "221a1c")
    if bart: ball((0, -.2, 1.3), (.26, .2, .2), "f0ece4", seg=7)
    if hut == "tirol": cyl((0, .02, 1.76), .5, .46, .07, DACH, seg=8, bevel=0); cyl((0, .02, 1.94), .32, .2, .34, DACH, seg=6, bevel=0); okta((.28, .05, 2.05), (.06, .24), "fbf6ea")
    if hut == "tuch": ball((0, .06, 1.6), (.4, .38, .33), DACH, seg=8)
    if hut == "koch": cyl((0, .02, 1.83), .3, .3, .2, "fffaf0", seg=8, bevel=0); ball((0, .02, 2.03), (.4, .4, .2), "fffaf0", seg=8)
    if hut == "zopf": [ball((s * .36, .05, 1.36), (.1, .1, .2), haar, seg=6) for s in (-1, 1)]; ball((0, .12, 1.88), (.17, .17, .13), haar, seg=6)
    done(name, .3, .5)
    for s in (-1, 1): arm(s, (.22, 1.12), (.46, .68), -.16, WAND, "f6c39c")
    done(name + "_ab", 0)
    for s in (-1, 1): arm(s, (.22, 1.08), (.56, 1.78), -.06, WAND, "f6c39c")
    done(name + "_auf", 0)

def leute():
    person("mann", False, "tirol"); person("frau", True, "zopf", "c8843a"); person("oma", True, "tuch", "d8d4cc"); person("baeck", False, "koch", "3a2a24", True)
    # Maus im Dorf: Pink = Fell
    lathe([(.3, 0), (.36, .2), (.3, .55), (.2, .72), (0, .74)], WAND, seg=7); ball((0, -.04, .92), (.3, .32, .27), WAND, seg=8); okta((0, -.38, .87), .09, "ff8a9a"); klotz((0, -.32, .72), (.12, .05, .12), "fffaf0")
    for s in (-1, 1): cyl((s * .26, .04, 1.2), .2, .2, .08, WAND, (90, 0, 0), 7, 0); cyl((s * .26, -.02, 1.2), .13, .13, .06, "ff9db0", (90, 0, 0), 6, 0); okta((s * .12, -.3, 1.0), (.055, .09), "221a1c"); klotz((s * .15, -.1, .06), (.2, .36, .12), "ff9db0")
    prisma([(.3, .1), (.95, .4), (.95, .32), (.3, .02)], -.04, .04, "ff9db0", "x"); done("maus", .3, .4)
    for s in (-1, 1): arm(s, (.2, .6), (.36, .42), -.24, WAND, "ff9db0", .06)
    done("maus_ab", 0)
    for s in (-1, 1): arm(s, (.2, .58), (.42, 1.02), -.12, WAND, "ff9db0", .06)
    done("maus_auf", 0)
    # Instrumente, vor dem Bauch
    lathe([(.1, 0), (.12, .5), (.2, .8), (.5, 1.15), (.52, 1.2), (.42, 1.12), (0, .7)], G, (.25, -.45, .9), (0, -12, 0), 10); ring((-.02, -.42, .95), .3, .09, "e0a020", (90, 0, 0), 10); done("tuba", 0)
    cyl((0, -.6, .85), .5, .5, .42, "e0412f", (90, 0, 0), 12, 0); [cyl((0, -.6 + q, .85), .52, .52, .06, C, (90, 0, 0), 12, 0) for q in (-.22, .22)]; done("trommel", 0)
    klotz((0, -.45, .95), (.24, .3, .5), "3a2a24"); [klotz((s * .3, -.45, .95), (.16, .34, .56), "c8322a") for s in (-1, 1)]; klotz((.4, -.45, .95), (.05, .3, .5), "fffaf0"); done("quetsche", 0)
    lathe([(.05, 0), (.07, 1.6), (.14, 2.4), (.3, 2.75), (0, 2.6)], HL, (0, -.35, 1.35), (118, 0, 0), 7); klotz((0, -2.9, .12), (.5, .3, .2), HO); done("alphorn", 0)

def platz():
    # Käsebrunnen: im Kapitel 0 trocken, danach fließt Fondue
    prof = [(3.4, -.6), (3.4, .75), (3.6, .8), (3.6, 1.05), (3.0, 1.05), (3.0, .35), (0, .35)]
    lathe(prof, lambda p: mix(STEIN2, "b8b0a4", p.z), seg=16); lathe([(.9, .3), (.6, .8), (.5, 2.3), (1.7, 2.7), (1.8, 2.95), (1.5, 2.95), (.4, 2.75), (.35, 3.9), (0, 3.9)], lambda p: STEIN, seg=12)
    for i in range(8): a = i * math.tau / 8 + .2; klotz((math.cos(a) * 3.45, math.sin(a) * 3.45, .35), (.5, .5, .5), "a89f94")
    done("brunnen", .35, .8)
    ecke((0, 0, 4.45), 1.9, (90, 0, 0)); done("brunnen_kaese", .2)
    cyl((0, 0, .8), 3.0, 3.0, .1, "ffc83a", seg=16, bevel=0); cyl((0, 0, 2.9), 1.55, 1.55, .1, "ffd860", seg=12, bevel=0)
    for i in range(6): a = i * math.tau / 6; tube([(math.cos(a) * 1.55, math.sin(a) * 1.55, 2.92), (math.cos(a) * 2.1, math.sin(a) * 2.1, 2.6), (math.cos(a) * 2.25, math.sin(a) * 2.25, .8)], .14, "ffd450", seg=5, res=3)
    done("brunnen_nass", 0)
    # Der größte Käse der Welt steht am Ende über dem Brunnen
    r, h = 4.6, 2.6; cols = lambda p: "e0412f" if math.hypot(p.x, p.y) > r * .96 else "ffd04a"
    o = lathe([(0, 0), (r * .92, 0), (r, .25), (r, h - .25), (r * .92, h), (0, h)], cols, (0, h / 2, 7.4), (90, 0, 0), 26)
    for x, z, q in ((-1.8, 1.4, .75), (1.3, 2.0, .55), (2.2, -.9, .8), (-.7, -2.4, .6), (-2.7, -.9, .45), (.4, .1, .5)): cyl((x, -h / 2 - .02, 7.4 + z), q, q, .06, "d8942a", (90, 0, 0), 10, 0); cyl((x + .06, -h / 2 - .05, 7.36 + z), q * .8, q * .8, .06, "b87420", (90, 0, 0), 10, 0)
    augen(0, -h / 2 - .1, 8.6, .75, .85, (0, -.2), n=10); tube([(-1.1, -h / 2 - .15, 6.6), (0, -h / 2 - .2, 5.9), (1.1, -h / 2 - .15, 6.6)], .16, "7a3a1a", seg=6, res=4)
    for i in range(5): a = (i - 2) * .32; cyl((math.sin(a) * 2.2 * 1.0, 0, 12.55 - abs(i - 2) * .12), .42, .02, 1.5, G, (0, math.degrees(a) * .5, 0), 5, 0); ball((math.sin(a) * 2.45, 0, 13.4 - abs(i - 2) * .16), .2, "e0412f", seg=6)
    klotz((0, 0, 11.95), (3.6, 1.5, .5), G); klotz((0, 0, 1.6), (4.6, 3.6, 3.2), HL); klotz((0, 0, 3.1), (5.2, 4.2, .3), HO)
    schrift("1.000.000", .95, (0, -1.86, 1.75), "ffe26b", .04); done("gross", .3)
    # Musikpavillon
    cyl((0, 0, .1), 3.7, 3.7, 1.5, STEIN, seg=8, bevel=0); cyl((0, 0, .9), 3.5, 3.5, .14, HL, seg=8, bevel=0)
    for i in range(8):
        a = (i + .5) * math.tau / 8; cyl((math.cos(a) * 3.2, math.sin(a) * 3.2, 2.7), .13, .13, 3.6, C, seg=6, bevel=0)
        if i not in (5, 6): b = a + math.tau / 8; tube([(math.cos(a) * 3.2, math.sin(a) * 3.2, 1.8), (math.cos(b) * 3.2, math.sin(b) * 3.2, 1.8)], .09, C, seg=4, res=1)
    paintf(lathe([(4.0, 4.4), (4.1, 4.6), (2.2, 5.7), (.5, 6.9), (0, 7.0)], None, seg=16), lambda p: DACH if int((math.atan2(p.y, p.x) + math.pi) / (math.pi / 4)) % 2 else C); ball((0, 0, 7.1), .35, G, seg=8)
    done("pavillon", .4)
    # Maibaum
    mast(0, 0, -.5, 15, .28, .16, ("fbf6ea", "3b82c4"), 12, 7); reif((0, 0, 12.6), 1.35, .24, "3f8a3a", seg=12); reif((0, 0, 10.4), .9, .2, "3f8a3a", seg=10); cyl((0, 0, 15.6), .9, .05, 2.2, "2f7a4a", seg=7, bevel=0)
    for i in range(8): a = i * math.tau / 8; grid(lambda u, v: (math.cos(a) * 1.35 + (u - .5) * .18, math.sin(a) * 1.35, 12.4 - 1.8 * v), 1, 2, ("e0412f", G, "3b82c4", "ff8ab4")[i % 4], .03)
    for z, s in ((8.6, 1), (6.9, -1)): klotz((s * .9, 0, z), (1.5, .12, 1.0), C); (rad_käse((s * .9, -.1, z), .32, .1, "e0412f", "ffd25a", (90, 0, 0), 8) if s > 0 else ecke((s * .9, -.12, z), .6, (90, 0, 0)))
    done("maibaum", 0)
    # Festzelt, offen nach vorn
    w, d = 13, 9
    for s in (-1, 1):
        for i in range(8):
            y = -d / 2 + (i + .5) * d / 8; grid(lambda u, v: (s * (w / 2 + .4) * (1 - v), y + (u - .5) * d / 8, 3.4 + 3.4 * v - .5 * math.sin(math.pi * v)), 1, 4, ("e0412f", C)[i % 2], .08)
        for y in (-d / 2, 0, d / 2): cyl((s * w / 2, y, 1.4), .13, .13, 4.2, HL, seg=6, bevel=0)
        klotz((s * (w / 2 - .1), .1, 1.6), (.1, d, 3.4), C); okta((0, s * d / 2, 7.3), (.25, .5), G)
    for i in range(13): x = (i - 6) * 1.0; prisma([(x - .5, 3.5 + (6.5 - abs(x)) * .42), (x + .5, 3.5 + (6.5 - abs(x)) * .42), (x, 2.7 + (6.5 - abs(x)) * .42)], -d / 2 - .1, -d / 2 - .02, ("e0412f", G)[i % 2])
    for x in (-3.8, 0, 3.8): klotz((x, -.6, .85), (1.1, 6.5, .12), HL); [klotz((x + q, -.6, .5), (.4, 6.5, .1), HL) for q in (-.9, .9)]; klotz((x, -.6, .4), (.3, 5.5, .8), HO)
    klotz((0, d / 2 - .1, 2), (w, .1, 4.2), C); done("zelt", .35)
    # Riesenrad: Gestell, Rad (Mitte in 0) und Gondel (Aufhängung in 0)
    for y in (-1.5, 1.5):
        for s in (-1, 1): tube([(s * 4.2, y * 1.5, -1.5), (0, y, 11.5)], .26, "3b82c4", seg=6, res=1)
    cyl((0, 0, 11.5), .5, .5, 3.8, G, (90, 0, 0), 10, 0); klotz((0, 0, .1), (10, 5, .9), HL); done("rad_fuss", .2)
    for y in (-.9, .9):
        reif((0, y, 0), 8.6, .2, "e0412f", (90, 0, 0), 24); reif((0, y, 0), 4.2, .13, C, (90, 0, 0), 14)
        for i in range(10): a = i * math.tau / 10; tube([(0, y, 0), (math.sin(a) * 8.6, y, math.cos(a) * 8.6)], .09, C, seg=4, res=1); okta((math.sin(a + .31) * 8.6, y * 1.15, math.cos(a + .31) * 8.6), .3, "ffe9a0", True)
    ball((0, -1.2, 0), (1.3, .3, 1.3), G, seg=14); done("rad", 0)
    cyl((0, 0, -2.0), 1.2, 1.2, 1.0, "ffd25a", seg=3, bevel=0); klotz((0, .62, -2.0), (2.1, .2, 1.05), "e0412f"); [klotz((s * .5, .1, -.9), (.12, .12, 1.7), HD) for s in (-1, 1)]; grid(lambda u, v: (1.35 * math.cos(math.pi * u), (v - .5) * 1.8, -.75 + .55 * math.sin(math.pi * u)), 6, 1, "3b82c4", .08); done("gondel", 0)

def bude():
    """Marktstand, Grün = Tuch"""
    klotz((0, 0, .6), (3.9, 1.5, 1.2), "b97a48"); [klotz((-1.6 + i * .8, -.8, .6), (.7, .08, 1.0), HL if i % 2 else "a86f3c") for i in range(5)]; box((0, -.05, 1.26), (4.3, 1.8, .16), "e2b87e", bevel=.05)
    for x in (-1.9, 1.9): cyl((x, .7, 1.75), .13, .11, 3.5, HO, seg=6, bevel=0); cyl((x, -1.35, 2.2), .08, .08, 1.9, HO, seg=5, bevel=0)
    for z, r, h, rind, teig in ((1.34, .5, .4, "e0412f", "ffd25a"), (1.74, .4, .34, "d99a2b", "ffe9a0"), (2.08, .28, .26, "4f74b8", "fbf3d9")): cyl((-1.4, -.1, z + h / 2), r, r, h, rind, seg=10, bevel=0); cyl((-1.4, -.1, z + h + .005), r * .8, r * .8, .02, teig, seg=10, bevel=0)
    for x, s, w, rind, teig in ((-.35, .75, 195, "e0412f", "ffd25a"), (.5, .65, 160, "a81f1f", "ff9a2e")): cyl((x, -.2, 1.52), .62 * s, .62 * s, .5 * s, teig, (0, 0, w), 3, 0); klotz((x, .16, 1.52), (1.0 * s, .1, .5 * s), rind)
    klotz((1.35, -.05, 1.44), (.8, .8, .24), HO); [ball((1.15 + (i % 2) * .4, -.25 + i // 2 * .38, 1.62), .2, ("e8402c", "8fcf4a")[i % 2], seg=6) for i in range(4)]
    for i in range(7):
        x = (i - 3) * .66; col = LADEN if i % 2 == 0 else C
        grid(lambda u, v: (x + (u - .5) * .66, 1.2 - 2.8 * v, 3.72 - .62 * v - .10 * math.sin(math.pi * v)), 1, 3, col, .07); prisma([(x - .33, 3.12), (x + .33, 3.12), (x + .2, 2.78), (x - .2, 2.78)], -1.64, -1.57, col)
    done("bude", .35)

def strasse():
    cyl((0, 0, .1), .3, .22, .5, STEIN2, seg=8, bevel=0); cyl((0, 0, 1.9), .1, .08, 3.4, "3a3f4c", seg=7, bevel=0); klotz((0, 0, 3.68), (.5, .5, .1), "3a3f4c"); cyl((0, 0, 4.5), .5, .06, .4, "3a3f4c", seg=6, bevel=0); done("laterne", 0)
    cyl((0, 0, 4.0), .22, .34, .6, "a8b0b8", seg=6, bevel=0); done("laterne_aus", 0)
    cyl((0, 0, 4.0), .22, .34, .6, "ffd878", seg=6, bevel=0, glow=True); done("laterne_an", 0)
    for z in (.45, .95): klotz((0, 0, z), (3.0, .1, .2), HL)
    for x in (-1.5, -.5, .5, 1.5): klotz((x, -.06, .5), (.2, .14, 1.3), "b98250")
    done("zaun", 0)
    lathe([(.2, -.6), (.17, 1.2), (0, 1.3)], HO, seg=6)      # Bäume: Pink = Laub
    for z, r, h in ((.9, 1.9, 2.4), (2.4, 1.5, 2.2), (3.8, 1.05, 2.3)): paint(cyl((0, 0, z + h / 2), r, .05, h, None, seg=6, bevel=0), lambda p: "b400b4" if p.z < z + .2 else WAND)
    done("tanne", .3)
    lathe([(.26, -.6), (.2, 1.6), (0, 1.8)], HO, seg=6)
    for x, y, z, r in ((0, 0, 3.2, 1.7), (.9, .3, 2.5, 1.15), (-.9, -.3, 2.7, 1.2)): paint(ball((x, y, z), r, None, seg=8), lambda p: mix("a000a0", WAND, (p.z - 1.6) / 2.6))
    done("laubbaum", .3)
    klotz((0, 0, .5), (1.9, .55, .14), HL); klotz((0, .26, .95), (1.9, .1, .4), HL); [klotz((s * .7, .05, .25), (.14, .5, .5), "3a3f4c") for s in (-1, 1)]; done("bank", 0)
    klotz((0, 0, .35), (1.5, .8, .7), HL); klotz((0, 0, .72), (1.4, .7, .14), "3f8a3a"); [okta((-.5 + i * .25, (-.18, .16)[i % 2], .95), .24, ("ff4a5c", "ffc52e", "ff8ab4", "ffffff", "8a6af0")[i]) for i in range(5)]; done("kuebel", 0)
    # Brennholz, Handkarren, Fässer
    for i in range(3):
        for j in range(3 - i): cyl(((j - (2 - i) / 2) * .62, 0, .3 + i * .54), .3, .3, 1.5, "c89058", (90, 0, 0), 6, 0)
    done("holz", 0)
    for x, y in ((0, 0), (.95, .2)): paintf(lathe([(.34, 0), (.42, .2), (.45, .32), (.46, .64), (.42, .78), (.34, 1.0), (0, 1.0)], None, (x, y, 0), seg=8), lambda p: "8b8f98" if .2 < p.z < .32 or .64 < p.z < .78 else HO)
    done("fass", 0)
    # Ortsschild
    for s in (-1, 1): mast(s * 3.3, 0, -1, 4.6, .2, .17, (HO, HO), 1, 7); ball((s * 3.3, 0, 4.7), .3, G, seg=8)
    box((0, 0, 3.3), (7.0, .3, 1.9), "f2c43a", bevel=.1); box((0, -.02, 3.3), (6.7, .34, 1.6), "fff6dc", bevel=.06); schrift("UNTERKÄSINGEN", .78, (0, -.24, 3.3), "382e2c", .04); prisma([(-3.9, 4.3), (0, 5.5), (3.9, 4.3), (3.9, 4.55), (0, 5.8), (-3.9, 4.55)], -.6, .6, "c8372c")
    done("schild", .2)
    klotz((0, 0, 1.75), (4.6, .2, .95), HL); schrift("KÄSEFREI", .6, (0, -.14, 1.75), "fff6dc", .03); done("schild_0", 0)
    klotz((0, 0, 1.75), (4.6, .2, .95), HL); schrift("VOLL KÄSE!", .6, (0, -.14, 1.75), "ffe26b", .03); done("schild_1", 0)
    for name, t, col in (("banner_hopp", "HOPP KÄSE!", "3b82c4"), ("banner_fest", "KÄSEFEST", "e0412f")):
        grid(lambda u, v: ((u - .5) * 11, .15 * math.sin(u * 9), 1.0 - 1.9 * v - .5 * math.sin(math.pi * u)), 10, 1, col, .08); schrift(t, 1.35, (0, -.3, -.45), "fffaf0", .04)
        done(name, 0)

def fabrik():
    """Graf Goudas Gummikäse-Werk, zerfällt in Etappen"""
    gr, gr2, gd = "8c8f96", "777a83", "5a5d66"
    klotz((0, 0, -1.5), (24.6, 13.6, 5), gd); klotz((0, 0, 4), (24, 13, 7), gr); klotz((0, 0, 7.6), (24.5, 13.5, .5), gr2)
    for i in range(7): klotz((-10.5 + i * 3.5, -6.6, 4), (.6, .4, 7), gr2)
    klotz((8.2, -6.7, 2.2), (4.2, .3, 4.2), "3e4048"); [klotz((8.2, -6.85, .7 + i * .8), (4.0, .1, .12), gr2) for i in range(5)]
    lathe([(2.6, 0), (2.6, 7.5), (1.8, 8.8), (0, 9.2)], lambda p: "9aa0a8" if p.z < 7 else gr2, (-15.4, -1, -.5), seg=14); lathe([(2.2, 0), (2.2, 5.5), (1.5, 6.6), (0, 6.9)], lambda p: "9aa0a8", (-15.2, 4.4, -.5), seg=12)
    tube([(-13, -1, 6.5), (-11.5, -1, 8.8), (-9, -1, 8.8), (-9, -1, 7.5)], .4, "b08a5a", seg=7, res=2); lathe([(2.0, 0), (1.9, 1.5), (1.75, 5)], "9a5a48", (13.5, 1, 6 - 6.5), seg=12)
    done("fab", .25, 1.0)
    for i in range(4): x = -9 + i * 6; prisma([(x - 3, 7.8), (x - 3, 11.4), (x + 3, 7.8)], -6.4, 6.4, "6c707a"); klotz((x - 3.05, 0, 9.6), (.12, 11.6, 2.6), "b8f07a", True)
    done("fab_dach", .3)
    for i in (0, 1, 3): x = -9 + i * 6; prisma([(x - 3, 7.8), (x - 3, (11.4, 9.3, 10)[min(i, 2)]), (x + (3, .4, 1.6)[min(i, 2)], 7.8)], -6.4, (6.4, 1, 4)[min(i, 2)], "5c5a5c")
    klotz((3.6, -3, 8.3), (5.4, .3, .3), "7a4a34"); klotz((3, 1, 8.3), (.3, 7, .3), "7a4a34"); done("fab_dach_loch", .3)
    lathe([(1.75, 4.5), (1.35, 21), (1.6, 21.2), (1.6, 22.2), (1.2, 22.2), (1.1, 21), (0, 20.8)], None, (13.5, 1, 0), seg=12); o = bpy.context.object; paintf(o, lambda p: C if 15 < p.z < 17 or 19 < p.z < 21 else "a85a48"); done("fab_schlot", .2)
    lathe([(1.75, 4.5), (1.6, 10.2), (1.3, 10.6), (0, 10)], "9a5a48", (13.5, 1, 0), seg=8); lathe([(1.5, 0), (1.35, 7), (0, 7)], None, (17.5, -4.5, .4), (0, 78, 25), 10); paintf(bpy.context.object, lambda p: "a85a48"); [klotz((14 + i * 1.2, -2.4 - i % 2, .3), (.9, .7, .7), "9a5a48") for i in range(4)]; done("fab_schlot_ab", .3)
    def fenster(col, glow): [klotz((-9 + i * 3.5, -6.6, 4.4), (2.2, .3, 2.4), col, glow) for i in range(5)]
    fenster("c8f08a", True); done("fab_an", 0); fenster("34363e", False)
    done("fab_aus", 0)
    for i in range(5): [prisma([(-9 + i * 3.5 - 1.3, 4.4 + q), (-9 + i * 3.5 + 1.3, 4.4 - q), (-9 + i * 3.5 + 1.3, 4.0 - q), (-9 + i * 3.5 - 1.3, 4.0 + q)], -6.95, -6.8, HL) for q in (-.7, .7)]
    done("fab_bretter", 0)
    def schild(): return [box((0, 0, 0), (13, .5, 3.0), "5a4a7a", bevel=.15), schrift("GOUDA GUMMI", 1.7, (0, -.35, .05), "ffb0d8", .06, glow=True)]
    schild(); done("fab_schild", 0)
    # Musterlaib aus Gummi auf dem Dach
    rad_käse((-2, -4.2, 8), 2.6, 2.0, "8a7a9a", "d8b8c8", seg=18); done("fab_laib", .2)
    for x, z, r in ((-11, 1.5, 1.4), (-10.6, 3.6, 1.1), (-11.2, 5.4, .9), (11.6, 1.2, 1.3), (11.4, 3.0, .9), (-3.5, 1.0, 1.0), (2.8, .9, 1.1), (3.4, 2.2, .7)): ball((x, -6.8, z), (r, .5, r), ("4a9a44", "5fae4c")[int(r * 10) % 2], seg=8)
    for x in (-9, -5, -1, 3, 6): okta((x, -7.6, .5), .35, ("ff8ab4", "ffc52e", "ffffff")[x % 3]); klotz((x, -7.6, .1), (.1, .1, .8), "3f8a3a")
    done("fab_gruen", 0)
    grid(lambda u, v: ((u - .5) * 11, -.2 * math.sin(u * 7), 1.3 - 2.6 * v), 8, 1, "fff6dc", .08); schrift("ZU! FÜR IMMER.", 1.15, (0, -.4, 0), "c8322a", .04); done("fab_banner", 0)

def ketten():
    """Wimpel- und Lichterkette, Länge 1 in x, Durchhang 1 in z"""
    f = lambda u: (u - .5, 0, -4 * u * (1 - u))
    def seil(n, r):
        for k in (-1, 1): netz([(f(i / n)[0], k * .02, f(i / n)[2] + z) for i in range(n + 1) for z in (-.03, .03)], [(2 * i, 2 * i + 2, 2 * i + 3, 2 * i + 1)[::-k] for i in range(n)], "6a5a50")
    seil(10, 0)
    for i in range(14):
        x, _, z = f((i + .5) / 14); netz([(x - .024, 0, z), (x + .024, 0, z), (x, 0, z - .55)], [(0, 1, 2)], ("e0412f", "ffc52e", "3b82c4", "fff6dc", "4aa35a")[i % 5]); netz([(x - .024, .02, z), (x + .024, .02, z), (x, .02, z - .55)], [(2, 1, 0)], ("e0412f", "ffc52e", "3b82c4", "fff6dc", "4aa35a")[i % 5])
    done("wimpel", 0)
    seil(10, 0); done("lichter", 0)
    okta((0, 0, -.2), (.2, .26), "ffd860", True); done("birne", 0)

if __name__ == "__main__":
    reset()
    haeuser(); laeden(); kirche(); zeiger("zeiger_gross", 1.5, .13); zeiger("zeiger_klein", 1.0, .17); rathaus(); leute(); platz(); bude(); strasse(); fabrik(); ketten()
    export("dorf", DONE); pack("dorf")
