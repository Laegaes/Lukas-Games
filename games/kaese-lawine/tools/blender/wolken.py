"""Wolkenband für den Himmel: pralle Comic-Wolken aus Kugeln, mit Cycles gerendert. Ergebnis: textures/wolken.webp (Helligkeit + Alpha, waagrecht nahtlos).
Farbe, Sonne und Zug macht shaders/sky.gdshader. Aufruf: v/bin/python tools/blender/wolken.py"""
import bpy, math, pathlib, random
OUT = pathlib.Path(__file__).resolve().parents[2] / "textures" / "wolken.webp"
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
random.seed(12)
mat = bpy.data.materials.new("w")
mat.use_nodes = True
bs = mat.node_tree.nodes["Principled BSDF"]
bs.inputs["Base Color"].default_value = (0.9, 0.9, 0.9, 1)
bs.inputs["Roughness"].default_value = 1.0
bs.inputs["Subsurface Weight"].default_value = 0.15
bs.inputs["Subsurface Radius"].default_value = (0.25, 0.25, 0.25)

def wolke(x, z, g):                                    # Haufen aus Kugeln, unten flach, Fugen leicht verschmolzen
    import bmesh
    from mathutils import Matrix
    bm = bmesh.new()
    n = random.randint(6, 8)
    schief = random.uniform(-0.3, 0.3)
    for i in range(n):
        u = (i + 0.5 + random.uniform(-0.25, 0.25)) / n * 2 - 1
        h = max(1 - abs(u - schief) ** 1.6, 0.12)
        z0 = 0.0
        for k in range(1 + int(h * 2.4 + random.random() * 0.5)):
            r = (0.17 + 0.25 * h) * (0.86 ** k) * random.uniform(0.85, 1.12)
            c = (u * 1.2 + random.uniform(-.10, .10), random.uniform(-.22, .22) - 0.05 * k, z0 + r * 0.55)
            bmesh.ops.create_icosphere(bm, subdivisions=4, radius=r, matrix=Matrix.Translation(c))
            z0 += r * 0.85
    for v in bm.verts:                                 # flacher Bauch
        if v.co.z < 0.02: v.co.z = 0.02 + (v.co.z - 0.02) * 0.18
    me = bpy.data.meshes.new("m"); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    me.materials.append(mat)
    o = bpy.data.objects.new("m", me)
    sc.collection.objects.link(o)
    o.scale = (g, g, g * 0.92)
    def glatt(q):
        m = q.modifiers.new("r", "REMESH"); m.mode = "VOXEL"; m.voxel_size = 0.018; m.use_smooth_shade = True
        m = q.modifiers.new("s", "SMOOTH"); m.factor = 0.6; m.iterations = 7
    glatt(o)
    for dx in (0, -8, 8):                              # Umlauf
        c = o if dx == 0 else bpy.data.objects.new("c", me)
        if dx:
            if 0.9 < x < 7.1: continue
            sc.collection.objects.link(c); c.scale = o.scale; glatt(c)
        c.location = (x + dx, -z * 3, z)

for x, z, g in [(0.9, 1.22, 0.58), (2.6, 0.86, 0.36), (3.9, 1.30, 0.44), (5.4, 0.98, 0.62), (7.2, 1.36, 0.40), (6.9, 0.66, 0.27), (1.75, 0.50, 0.21), (3.35, 0.42, 0.17), (4.35, 0.62, 0.23), (0.15, 0.36, 0.15), (5.95, 0.30, 0.15), (2.55, 0.20, 0.10), (7.6, 0.18, 0.10), (4.9, 0.17, 0.09)]:
    wolke(x, z, g)
cam = bpy.data.objects.new("c", bpy.data.cameras.new("c"))
cam.data.type = "ORTHO"; cam.data.ortho_scale = 8.0
cam.location = (4, -20, 0.95); cam.rotation_euler = (math.pi / 2, 0, 0)
sc.collection.objects.link(cam); sc.camera = cam
s = bpy.data.objects.new("s", bpy.data.lights.new("s", "SUN"))
s.data.energy = 1.7; s.data.angle = 0.35; s.rotation_euler = (math.radians(42), math.radians(-32), 0)
sc.collection.objects.link(s)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True
w.node_tree.nodes["Background"].inputs[0].default_value = (0.30, 0.30, 0.30, 1)
sc.render.engine = "CYCLES"; sc.cycles.samples = 40; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 3
sc.render.threads_mode = "FIXED"; sc.render.threads = 2
sc.render.film_transparent = True
sc.render.resolution_x, sc.render.resolution_y = 2048, 480
sc.view_settings.view_transform = "Standard"
sc.render.image_settings.file_format = "WEBP"; sc.render.image_settings.color_mode = "RGBA"; sc.render.image_settings.quality = 90
sc.render.filepath = str(OUT)
bpy.ops.render.render(write_still=True)
