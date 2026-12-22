"""Helfer für alles rund um die Abfahrt: mehrere Netze in EINER Datei (Teile.raw), Tücher, Pfützen, Gesichter, Schrift."""
from kit import *
import kit
DONE = []

def box(p, s, col, rot=(0, 0, 0), bevel=.04, seg=1, glow=False): return kit.box(p, s, col, rot, bevel, seg, glow)      # eine Fase reicht hier

def cyl(p, r0, r1, h, col, rot=(0, 0, 0), seg=12, bevel=.03, glow=False):
    o = kit.cyl(p, r0, r1, h, None, rot, seg, 0)
    if bevel > 0:
        mod(o, "BEVEL", width=min(bevel, h * .4, max(r0, r1) * .4), segments=1, limit_method="ANGLE", angle_limit=math.radians(50)); bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    return paint(o, col, glow) if col is not None else o

def tube(pts, r, col, seg=8, res=3, glow=False): return kit.tube(pts, r, col, seg, max(res, 2), glow)

def lathe(profile, col, p=(0, 0, 0), rot=(0, 0, 0), seg=24, glow=False):
    """Wie kit.lathe, aber offene Formen zeigen sicher nach außen"""
    o = kit.lathe(profile, None, p, rot, seg)
    side = sum(f.area * (f.normal.x * f.center.x + f.normal.y * f.center.y) / max(math.hypot(f.center.x, f.center.y), .01) for f in o.data.polygons); top = sum(f.area * f.normal.z for f in o.data.polygons)
    if (top if abs(top) > abs(side) else side) < 0: o.data.flip_normals()
    bpy.context.view_layer.update()
    return paint(o, col, glow) if col is not None else o

def paintf(o, fn, glow=False):
    """Harte Farbkanten: fn(Flächenmitte in Weltkoordinaten) -> hex oder (hex, leuchtet)"""
    paint(o, "ffffff"); a = o.data.color_attributes["Col"]; bpy.context.view_layer.update()
    for f in o.data.polygons:
        c = fn(o.matrix_world @ f.center); c = rgb(*c) if isinstance(c, tuple) else rgb(c, glow)
        for li in f.loop_indices: a.data[li].color = c
    return o

def mast(x, y, z0, z1, r0, r1, cols, n, seg=10):
    """Runder Pfahl mit n farbigen Ringen"""
    o = lathe([(r0 + (r1 - r0) * i / n, z0 + (z1 - z0) * i / n) for i in range(n + 1)] + [(0, z1)], None, (x, y, 0), seg=seg)
    return paintf(o, lambda p: cols[int((p.z - z0) / (z1 - z0) * n) % len(cols)])

def done(name, shade=.45, dist=.7, floor=True):
    """Alles seit dem letzten Aufruf wird das Netz <name>"""
    obs = [o for o in bpy.data.objects if o.type == "MESH" and o not in DONE]
    o = join(*obs); o.name = o.data.name = name; o.data.materials.clear()
    if shade: mod(o, "TRIANGULATE", keep_custom_normals=True); ao(o, shade, dist, floor=floor)
    DONE.append(o); print("  %-14s %5d Dreiecke" % (name, tris(o)))
    return o

def mix(a, b, u):
    u = max(0, min(1, u)); a, b = rgb(a), rgb(b)
    return "%02x%02x%02x" % tuple(round(255 * (x + (y - x) * u)) for x, y in zip(a[:3], b[:3]))

def grad(a, b, z0, z1): return lambda p: mix(a, b, (p.z - z0) / (z1 - z0))

def grid(fn, nu, nv, col, thick=0, glow=False):
    """Fläche aus fn(u, v) -> (x, y, z), u und v von 0 bis 1; thick macht sie dick"""
    me = bpy.data.meshes.new("g"); vs = [fn(i / nu, j / nv) for j in range(nv + 1) for i in range(nu + 1)]
    me.from_pydata(vs, [], [(j * (nu + 1) + i, j * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i + 1, (j + 1) * (nu + 1) + i) for j in range(nv) for i in range(nu)]); me.update()
    o = bpy.data.objects.new("g", me); bpy.context.collection.objects.link(o); pick(o)
    if thick: mod(o, "SOLIDIFY", thickness=thick, offset=0)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    return paint(o, col, glow) if col is not None else o

def tuch(x, z, w, h, col, amp=.14, wav=1.3, thick=.05, y=0, nu=10, glow=False):
    """Wehende Fahne ab (x, z) nach rechts (w < 0: nach links), am Mast ruhig, außen schwungvoll. col = [unten, Mitte, oben], je hex oder (hex, leuchtet)"""
    o = grid(lambda u, v: (x + w * u, y + amp * u ** .7 * math.sin(u * math.tau * wav + v * .5), z + h * (v - .5) - .1 * u * u * h + .05 * math.sin(u * 6)), nu, 3, None, thick)
    row = lambda p: (p.z - z + .1 * ((p.x - x) / w) ** 2 * h - .05 * math.sin((p.x - x) / w * 6)) / h + .5
    return paintf(o, lambda p: col[max(0, min(2, int(row(p) * 3)))], glow)

def pfuetze(r, rings, seg=32, sy=1.0, seed=1, amp=.13, p=(0, 0)):
    """Flache, unregelmäßige Lache. rings: [(Anteil 0..1, Höhe, Farbe, leuchtet), ...] von innen nach außen"""
    rnd = random.Random(seed); ph = [rnd.random() * 6.28 for _ in range(3)]
    rad = lambda a: 1 + amp * (math.sin(a * 2 + ph[0]) * .5 + math.sin(a * 3 + ph[1]) * .6 + math.sin(a * 5 + ph[2]) * .35)
    vs = [(p[0], p[1], rings[0][1])]; fs = []; cs = []
    for k, (u, z, c, g) in enumerate(rings):
        for i in range(seg):
            a = i * math.tau / seg; vs.append((p[0] + math.cos(a) * r * u * rad(a), p[1] + math.sin(a) * r * u * rad(a) * sy, z))
        for i in range(seg):
            j = (i + 1) % seg; n = 1 + k * seg
            if k == 0: fs.append((0, n + i, n + j)); cs.append((k, k, k))
            else: fs.append((n - seg + i, n + i, n + j, n - seg + j)); cs.append((k - 1, k, k, k - 1))
    me = bpy.data.meshes.new("p"); me.from_pydata(vs, [], fs); me.update()
    a = me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER"); me.color_attributes.active_color = a
    for f, c in zip(me.polygons, cs):
        for li, k in zip(f.loop_indices, c): a.data[li].color = rgb(rings[k][2], rings[k][3])
    o = bpy.data.objects.new("p", me); bpy.context.collection.objects.link(o); pick(o); bpy.ops.object.shade_smooth()
    return o

def augen(x, y, z, r, sep, blick=(0, 0), lid=None, n=12):
    """Große Comic-Augen, schauen nach -Y (im Spiel zur Kamera)"""
    for sx in (-1, 1):
        ball((x + sx * sep, y, z), (r, r * .55, r * 1.2), "fffdf6", seg=n)
        ball((x + sx * sep + blick[0] * r, y - r * .38, z + blick[1] * r), (r * .55, r * .3, r * .7), "221a1c", seg=n - 2)
        ball((x + sx * sep + blick[0] * r - r * .16, y - r * .66, z + (blick[1] + .3) * r), r * .17, "ffffff", seg=6)
        if lid: ball((x + sx * sep, y + r * .04, z + r * .62), (r * 1.1, r * .62, r * .7), lid, (0, sx * -16, 0), 10)

def schrift(t, size, p, col, ext=.06, rot=(90, 0, 0), glow=False):
    cu = bpy.data.curves.new("t", "FONT"); cu.body = t; cu.size = size; cu.extrude = ext; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.resolution_u = 1; cu.offset = size * .02
    o = bpy.data.objects.new("t", cu); bpy.context.collection.objects.link(o); o.location = p; o.rotation_euler = tuple(math.radians(a) for a in rot); pick(o)
    bpy.ops.object.convert(target="MESH"); o = bpy.context.object; bpy.ops.object.shade_flat()
    return paint(o, col, glow)

def ecke(p, s, rot=(0, 0, 0), rind="e0412f", teig="ffd25a"):
    """Käseecke, liegt flach, Spitze nach -Y"""
    o = cyl((0, 0, 0), .62 * s, .62 * s, .5 * s, teig, seg=3, bevel=.04 * s); r = box((0, .3 * s, 0), (1.06 * s, .1 * s, .52 * s), rind, bevel=.03 * s)
    o.rotation_euler = (0, 0, math.radians(180)); pick(o); bpy.ops.object.transform_apply(location=False, rotation=True, scale=False)
    hs = [ball((x * s, y * s, .25 * s), (.09 * s, .09 * s, .03 * s), mix(teig, "a8641e", .55), seg=6) for x, y in ((-.16, .1), (.15, .02), (0, -.25))]
    o = join(o, r, *hs); o.location = p; o.rotation_euler = tuple(math.radians(a) for a in rot)
    return o

def rad_käse(p, r, h, rind, teig, rot=(0, 0, 0), seg=14):
    """Kleiner liegender Laib"""
    return lathe([(0, h), (r * .94, h), (r, h * .84), (r, h * .12), (r * .9, 0)], lambda q: rind, p, rot, seg), cyl((p[0], p[1], p[2] + h + .004), r * .8, r * .8, .02, teig, seg=seg, bevel=0)

def pack(name):
    """.glb verkleinern: Farben und Normalen als Bytes, das reicht für den Comic-Look und spart ein Drittel"""
    import json, struct, array
    f = OUT / (name + ".glb"); b = f.read_bytes(); n = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n]); data = b[28 + n:]
    out = bytearray(); views = []; bv = j["bufferViews"]
    kind = {}
    for m in j["meshes"]:
        for p in m["primitives"]:
            kind[p["attributes"]["NORMAL"]] = "n"; kind[p["attributes"]["COLOR_0"]] = "c"
    for i, a in enumerate(j["accessors"]):
        v = bv[a["bufferView"]]; raw = data[v.get("byteOffset", 0):v.get("byteOffset", 0) + v["byteLength"]]; view = {k: x for k, x in v.items() if k in ("target",)}
        if kind.get(i) == "n" and a["componentType"] == 5126:
            q = array.array("f", raw); raw = array.array("b", [x for k in range(0, len(q), 3) for x in (*[round(max(-1, min(1, c)) * 127) for c in q[k:k + 3]], 0)]).tobytes(); a.update(componentType=5120, normalized=True); view["byteStride"] = 4
        elif kind.get(i) == "c" and a["componentType"] in (5123, 5126):
            q = array.array("H" if a["componentType"] == 5123 else "f", raw); d = 65535 if a["componentType"] == 5123 else 1; raw = bytes(round(max(0, min(1, x / d)) * 255) for x in q)
            if a["type"] == "VEC3": raw = bytes(x for k in range(0, len(raw), 3) for x in (*raw[k:k + 3], 0))
            a.update(componentType=5121, normalized=True); view["byteStride"] = 4
        out += b"\0" * (-len(out) % 4); view.update(buffer=0, byteOffset=len(out), byteLength=len(raw)); out += raw; a["bufferView"] = len(views); views.append(view)
    out += b"\0" * (-len(out) % 4); j["bufferViews"] = views; j["buffers"] = [{"byteLength": len(out)}]
    t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
    f.write_bytes(struct.pack("<4sII", b"glTF", 2, 28 + len(t) + len(out)) + struct.pack("<I4s", len(t), b"JSON") + t + struct.pack("<I4s", len(out), b"BIN\0") + out)
    print("GEPACKT %s %d KB" % (name, f.stat().st_size // 1024))
