"""Werkzeugkasten für alle Modelle (Blender als Python-Modul, `pip install bpy`).
Regeln: Z ist oben, 1 Einheit = 1 Meter, Füße bei z = 0. Blender -Y wird im Spiel +Z (dahin schauen Tiere und Schilder),
Blender +Y wird im Spiel -Z (dahin schauen Figuren). Farben sind Hex wie im Spiel und landen als Vertexfarben;
glow=True leuchtet im Spiel. Licht und Kontur kommen vom Spiel-Shader, weiche Schatten in Ecken backt finish() ein."""
import bpy, bmesh, math, pathlib, random, sys
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / "models"

def reset():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def rgb(h, glow=False):
    h = h.lstrip("#")
    return (*[int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)], 0.5 if glow else 1.0)

def paint(o, col, glow=False):
    """Ganzes Objekt einfärben. Oder paint(o, lambda pos: hex) für Verläufe (pos in Weltkoordinaten)."""
    me = o.data
    a = me.color_attributes.get("Col") or me.color_attributes.new("Col", "FLOAT_COLOR", "CORNER")
    me.color_attributes.active_color = a
    if callable(col):
        for l in me.loops:
            a.data[l.index].color = rgb(col(o.matrix_world @ me.vertices[l.vertex_index].co), glow)
    else:
        c = rgb(col, glow)
        for d in a.data: d.color = c
    return o

def _done(o, col, glow, smooth=True):
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if smooth: bpy.ops.object.shade_smooth()
    if col is not None: paint(o, col, glow)
    return o

def _rot(r): return tuple(math.radians(a) for a in r)

def ball(p, s, col, rot=(0, 0, 0), seg=16, glow=False):
    s = (s, s, s) if isinstance(s, (int, float)) else s
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=max(seg // 2, 4), radius=1, location=p, rotation=_rot(rot))
    o = bpy.context.object; o.scale = s
    return _done(o, col, glow)

def box(p, s, col, rot=(0, 0, 0), bevel=0.04, seg=2, glow=False):
    """s = volle Kantenlängen; bevel rundet die Kanten"""
    bpy.ops.mesh.primitive_cube_add(size=1, location=p, rotation=_rot(rot))
    o = bpy.context.object; o.scale = s
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if bevel > 0: mod(o, "BEVEL", width=min(bevel, min(s) * 0.45), segments=seg, harden_normals=False)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(35))
    paint(o, col, glow) if col is not None else None
    return o

def cyl(p, r0, r1, h, col, rot=(0, 0, 0), seg=16, bevel=0.03, glow=False):
    """r0 unten, r1 oben, p = Mitte"""
    bpy.ops.mesh.primitive_cone_add(vertices=seg, radius1=r0, radius2=r1, depth=h, location=p, rotation=_rot(rot))
    o = bpy.context.object
    if bevel > 0: mod(o, "BEVEL", width=min(bevel, h * 0.4, max(r0, r1) * 0.4), segments=2, limit_method="ANGLE", angle_limit=math.radians(40))
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(45))
    paint(o, col, glow) if col is not None else None
    return o

def ring(p, r, t, col, rot=(0, 0, 0), seg=24, glow=False):
    bpy.ops.mesh.primitive_torus_add(location=p, rotation=_rot(rot), major_radius=r, minor_radius=t, major_segments=seg, minor_segments=8)
    return _done(bpy.context.object, col, glow)

def tube(pts, r, col, seg=8, res=6, glow=False):
    """Schlauch entlang von Punkten; r darf eine Liste sein (verjüngt sich): Hörner, Schwänze, Leitungen, Äste"""
    cu = bpy.data.curves.new("k", "CURVE"); cu.dimensions = "3D"; cu.resolution_u = res
    cu.bevel_depth = 1.0; cu.bevel_resolution = max(seg // 4, 1); cu.use_fill_caps = True
    sp = cu.splines.new("NURBS"); sp.points.add(len(pts) - 1); sp.use_endpoint_u = True; sp.order_u = min(4, len(pts))
    for i, p in enumerate(pts):
        sp.points[i].co = (*p, 1); sp.points[i].radius = r[i] if isinstance(r, (list, tuple)) else r
    o = bpy.data.objects.new("k", cu); bpy.context.collection.objects.link(o); pick(o)
    bpy.ops.object.convert(target="MESH"); o = bpy.context.object
    return _done(o, col, glow)

def lathe(profile, col, p=(0, 0, 0), rot=(0, 0, 0), seg=24, glow=False):
    """Drehkörper aus [(Radius, Höhe), ...]: Kannen, Glocken, Türme, Flaschen"""
    me = bpy.data.meshes.new("d"); bm = bmesh.new()
    vs = [bm.verts.new((r, 0, z)) for r, z in profile]
    es = [bm.edges.new((a, b)) for a, b in zip(vs, vs[1:])]
    bmesh.ops.spin(bm, geom=vs + es, cent=(0, 0, 0), axis=(0, 0, 1), dvec=(0, 0, 0), angle=math.tau, steps=seg)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-4); bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("d", me); bpy.context.collection.objects.link(o); o.location = p; o.rotation_euler = _rot(rot); pick(o)
    bpy.ops.object.shade_smooth_by_angle(angle=math.radians(50))
    paint(o, col, glow) if col is not None else None
    return o

def pick(*obs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs: o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]

def mod(o, kind, **kw):
    pick(o); m = o.modifiers.new("m", kind)
    for k, v in kw.items(): setattr(m, k, v)
    bpy.ops.object.modifier_apply(modifier=m.name)
    return o

def join(*obs):
    pick(*obs)
    if len(obs) > 1: bpy.ops.object.join()
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    return bpy.context.object

def blob(obs, col, voxel=0.05, smooth=10, faces=1400):
    """Formen zu EINEM weichen Körper verschmelzen (Tiere, Köpfe, Kissen)"""
    o = join(*obs); o.data.materials.clear()
    mod(o, "REMESH", mode="VOXEL", voxel_size=voxel)
    mod(o, "SMOOTH", factor=0.6, iterations=smooth)
    n = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if n > faces: mod(o, "DECIMATE", ratio=faces / n)
    pick(o); bpy.ops.object.shade_smooth()
    return paint(o, col)

def patch(body, cutter, col, lift=0.012):
    """Sauberer Fleck auf einem Körper: Stück der Oberfläche innerhalb von cutter, leicht angehoben. cutter verschwindet."""
    pick(body); bpy.ops.object.duplicate(); d = bpy.context.object
    mod(d, "BOOLEAN", operation="INTERSECT", object=cutter, solver="EXACT")
    surf = BVHTree.FromObject(body, bpy.context.evaluated_depsgraph_get())
    bm = bmesh.new(); bm.from_mesh(d.data)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if (surf.find_nearest(f.calc_center_median())[3] or 0) > 0.004], context="FACES")
    for v in bm.verts:
        hit = surf.find_nearest(v.co)
        if hit[1]: v.co += hit[1] * lift
    bm.to_mesh(d.data); bm.free()
    bpy.data.objects.remove(cutter); pick(d); bpy.ops.object.shade_smooth()
    return paint(d, col)

def ao(o, strength=0.55, dist=0.8, rays=28, floor=True, others=()):
    """Weiche Eckenschatten in die Vertexfarben backen"""
    rnd = random.Random(1); me = o.data; mw = o.matrix_world
    vs, fs = [], []
    for x in (o, *others):
        n = len(vs); vs += [x.matrix_world @ v.co for v in x.data.vertices]; fs += [[n + i for i in f.vertices] for f in x.data.polygons]
    if floor:
        n = len(vs); vs += [Vector(p) for p in ((-99, -99, 0), (99, -99, 0), (99, 99, 0), (-99, 99, 0))]; fs.append([n, n + 1, n + 2, n + 3])
    t = BVHTree.FromPolygons(vs, fs); dirs = []
    while len(dirs) < rays:
        d = Vector((rnd.gauss(0, 1), rnd.gauss(0, 1), rnd.gauss(0, 1)))
        if d.length > 0.01: dirs.append(d.normalized())
    nm = mw.to_3x3(); k = []
    for v in me.vertices:
        n = (nm @ v.normal).normalized(); p = mw @ v.co + n * 0.02; hit = 0.0; w = 0.0
        for d in dirs:
            d = d if d.dot(n) > 0 else -d; c = d.dot(n); w += c; h = t.ray_cast(p, d, dist)
            if h[0]: hit += c * (1 - h[3] / dist)
        k.append(1 - strength * min(hit / max(w, 0.01) * 1.6, 1))
    a = me.color_attributes["Col"]
    for l in me.loops:
        c = a.data[l.index].color
        if c[3] > 0.9: a.data[l.index].color = (c[0] * k[l.vertex_index], c[1] * k[l.vertex_index], c[2] * k[l.vertex_index], 1)
    return o

def tris(o): return sum(len(p.vertices) - 2 for p in o.data.polygons)

def finish(name, obs=None, shade=0.55, dist=0.8, floor=True):
    """Alles zu EINEM Netz fügen, schattieren und als models/<name>.glb speichern"""
    obs = list(obs or [o for o in bpy.data.objects if o.type == "MESH"])
    o = join(*obs); o.name = o.data.name = name; o.data.materials.clear()
    mod(o, "TRIANGULATE", keep_custom_normals=True) if shade else None
    ao(o, shade, dist, floor=floor)
    export(name, [o])
    return o

def export(name, obs, anims=False):
    OUT.mkdir(exist_ok=True); pick(*obs)
    bpy.ops.export_scene.gltf(filepath=str(OUT / (name + ".glb")), use_selection=True, export_yup=True, export_apply=not anims, export_materials="NONE",
        export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_texcoords=False, export_animations=anims, export_skins=anims,
        **({"export_animation_mode": "ACTIONS", "export_force_sampling": True, "export_frame_step": 2} if anims else {}))
    print("MODELL %-18s %6d Dreiecke  %5d KB" % (name, sum(tris(o) for o in obs if o.type == "MESH"), (OUT / (name + ".glb")).stat().st_size // 1024))

# --- Skelett und Animation -------------------------------------------------
def rig(name, bones):
    """bones: {name: (kopf, ende, eltern oder None)}"""
    ar = bpy.data.objects.new(name, bpy.data.armatures.new(name)); bpy.context.collection.objects.link(ar); pick(ar)
    bpy.ops.object.mode_set(mode="EDIT")
    for n, (h, t, par) in bones.items():
        b = ar.data.edit_bones.new(n); b.head = h; b.tail = t; b.roll = 0
        if par: b.parent = ar.data.edit_bones[par]
    bpy.ops.object.mode_set(mode="POSE")
    for b in ar.pose.bones: b.rotation_mode = "XYZ"
    bpy.ops.object.mode_set(mode="OBJECT")
    return ar

def bind(o, ar, bone=None, soft=0.25):
    """Netz ans Skelett: bone = starr an einen Knochen, sonst weich nach Abstand zu den Knochen (soft = Übergang in Metern)"""
    if bone:
        o.vertex_groups.new(name=bone).add(range(len(o.data.vertices)), 1, "REPLACE")
    else:
        gs = {b.name: o.vertex_groups.new(name=b.name) for b in ar.data.bones}
        for v in o.data.vertices:
            p = o.matrix_world @ v.co; ds = []
            for b in ar.data.bones:
                a, e = b.head_local, b.tail_local; u = max(0, min(1, (p - a).dot(e - a) / max((e - a).length_squared, 1e-6)))
                ds.append(((p - a.lerp(e, u)).length, b.name))
            ds.sort(); lo = ds[0][0]; ws = [(max(0, 1 - (d - lo) / soft) ** 2, n) for d, n in ds[:4]]; s = sum(w for w, _ in ws)
            for w, n in ws:
                if w > 0: gs[n].add([v.index], w / s, "REPLACE")
    o.modifiers.new("a", "ARMATURE").object = ar; o.parent = ar
    return o

def action(ar, name, frames, keys, fps=30):
    """keys: {knochen: [(frame, (rx, ry, rz) in Grad[, (x, y, z)[, (sx, sy, sz)]]), ...]}. Schleife: letztes Bild = erstes."""
    bpy.context.scene.render.fps = fps
    ar.animation_data_create(); act = bpy.data.actions.new(name); ar.animation_data.action = act
    for b in ar.pose.bones: b.rotation_euler = (0, 0, 0); b.location = (0, 0, 0); b.scale = (1, 1, 1)
    for b, ks in keys.items():
        pb = ar.pose.bones[b]
        for k in ks:
            pb.rotation_euler = _rot(k[1]); pb.keyframe_insert("rotation_euler", frame=k[0])
            if len(k) > 2: pb.location = k[2]; pb.keyframe_insert("location", frame=k[0])
            if len(k) > 3: pb.scale = k[3]; pb.keyframe_insert("scale", frame=k[0])
    act.use_frame_range = True; act.frame_start = 0; act.frame_end = frames
    tr = ar.animation_data.nla_tracks.new(); tr.name = name; tr.strips.new(name, 0, act); ar.animation_data.action = None
    tr.mute = True
    return act
