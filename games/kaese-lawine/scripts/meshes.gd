class_name Meshes
extends RefCounted
## Alle Modelle werden aus einfachen Formen im Code gebaut (Platzhalter-Grafik).

static var _mats := {}

static func mat(kind := "") -> ShaderMaterial:      # "", "wind", "gras", "boden"
	if not _mats.has(kind):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/toon.gdshader")
		m.set_shader_parameter("wind", {"wind": 0.0035, "gras": 0.35}.get(kind, 0.0))
		m.set_shader_parameter("ground", 1.0 if kind == "boden" else 0.0)
		_mats[kind] = m
	return _mats[kind]

static func outline(width: float) -> ShaderMaterial:
	var key := "o%.3f" % width
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/outline.gdshader")
		m.set_shader_parameter("width", width)
		_mats[key] = m
	return _mats[key]

static func inked() -> ShaderMaterial:              # Comic-Material mit Kontur, für Figuren
	if not _mats.has("ink"):
		var m: ShaderMaterial = mat().duplicate()
		m.next_pass = outline(0.016)
		_mats["ink"] = m
	return _mats["ink"]

## parts: [[Mesh, Transform3D, Color], ...] -> ein Mesh mit Vertexfarben
static func merge(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		var arr: Array = (p[0] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var vc = arr[Mesh.ARRAY_COLOR]              # Blender-Modelle bringen eigene Farben mit, p[2] tönt sie dann nur
		var t: Transform3D = p[1]
		var nb := t.basis.inverse().transposed()
		for i: int in arr[Mesh.ARRAY_INDEX]:
			st.set_color(p[2] * vc[i] if vc else p[2])
			st.set_normal((nb * n[i]).normalized())
			st.add_vertex(t * v[i])
	st.index()
	st.set_material(mat())
	return st.commit()

static func at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))

static func box(x: float, y: float, z: float) -> BoxMesh:
	var m := BoxMesh.new()
	m.size = Vector3(x, y, z)
	return m

static func cyl(r0: float, r1: float, h: float, seg := 8) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = h
	m.radial_segments = seg
	m.rings = 1
	return m

static func cap(r: float, h: float, seg := 10) -> CapsuleMesh:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = maxf(h, r * 2.0)
	m.radial_segments = seg
	m.rings = 3
	return m

static func torus(inner: float, outer: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = inner
	m.outer_radius = outer
	m.rings = 14
	m.ring_segments = 8
	return m

## Trapezförmige Platte (unten breit, oben schmal), Dicke 1 vor der Streckung
static func flat(w0: float, w1: float, h: float) -> ArrayMesh:
	var c := cyl(w0 * 0.7071, w1 * 0.7071, h, 4)
	var st := SurfaceTool.new()
	st.append_from(c, 0, Transform3D(Basis(Vector3.UP, PI / 4), Vector3.ZERO))
	return st.commit()

## Position + Drehung in Grad + Streckung
static func xf(p: Vector3, deg := Vector3.ZERO, sc := Vector3.ONE) -> Transform3D:
	return Transform3D(Basis.from_euler(deg * PI / 180.0) * Basis.from_scale(sc), p)

static func ball(r: float, seg := 8) -> SphereMesh:
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = seg
	m.rings = maxi(seg / 2, 3)
	return m

static func tree() -> ArrayMesh:
	return merge([
		[cyl(0.4, 0.3, 2.0, 6), at(0, 0.8, 0), Maps.col("trunk")],
		[cyl(2.1, 0.5, 2.4, 8), at(0, 2.6, 0), Color(Maps.m().leaf[0])],
		[cyl(1.75, 0.35, 2.1, 8), xf(Vector3(0, 3.8, 0), Vector3(0, 20, 0)), Color(Maps.m().leaf[1])],
		[cyl(1.35, 0.25, 1.9, 8), xf(Vector3(0, 4.9, 0), Vector3(0, 40, 0)), Color(Maps.m().leaf[1]).lerp(Color(Maps.m().leaf[2]), 0.5)],
		[cyl(0.95, 0.0, 1.8, 8), at(0, 6.0, 0), Color(Maps.m().leaf[2])],
	])

static func rock() -> ArrayMesh:
	return merge([
		[ball(1.5, 6), Transform3D(Basis.from_scale(Vector3(1.1, 0.95, 1)), Vector3(0, 0.6, 0)), Maps.col("stone")],
		[ball(0.9, 5), at(1.1, 0.3, 0.5), Maps.col("stone").darkened(0.12)],
	])

static func fence() -> ArrayMesh:
	var w := Color("c98d52")
	return merge([
		[box(0.22, 1.4, 0.22), at(-1.4, 0.6, 0), Color("a86f3c")],
		[box(0.22, 1.4, 0.22), at(1.4, 0.6, 0), Color("a86f3c")],
		[box(3.0, 0.24, 0.12), at(0, 0.5, 0), w],
		[box(3.0, 0.24, 0.12), at(0, 1.0, 0), w],
	])

static func hay() -> ArrayMesh:
	if Maps.cur == 1:             # Schneemann
		return merge([[ball(0.75, 12), at(0, 0.6, 0), Color("fbfdff")], [ball(0.52, 12), at(0, 1.55, 0), Color("fbfdff")], [ball(0.36, 12), at(0, 2.2, 0), Color("fbfdff")],
			[cyl(0.07, 0.0, 0.4, 6), xf(Vector3(0, 2.2, 0.5), Vector3(90, 0, 0)), Color("ff8a2a")], [cyl(0.3, 0.3, 0.35, 10), at(0, 2.62, 0), Color("2b2c33")], [cyl(0.45, 0.45, 0.05, 10), at(0, 2.45, 0), Color("2b2c33")],
			[ball(0.05, 5), at(-0.13, 2.3, 0.32), Color("222228")], [ball(0.05, 5), at(0.13, 2.3, 0.32), Color("222228")]])
	if Maps.cur == 2:             # Fonduetopf
		return merge([[cyl(0.75, 1.0, 1.0, 14), at(0, 0.7, 0), Color("c8322a")], [cyl(0.92, 0.92, 0.05, 14), at(0, 1.2, 0), Color(1.0, 0.8, 0.2, 0.5)], [cyl(0.09, 0.09, 1.0, 6), xf(Vector3(1.3, 0.9, 0), Vector3(0, 0, 75)), Color("2b2c33")]])
	if Maps.cur == 3:             # Mondfähre
		return merge([[cyl(0.8, 0.6, 1.0, 8), at(0, 1.2, 0), Color("cfd6de")], [ball(0.5, 10), at(0, 1.9, 0), Color("8df0ff")], [cyl(0.05, 0.05, 1.3, 5), xf(Vector3(0.8, 0.5, 0), Vector3(0, 0, 25)), Color("ffcc33")], [cyl(0.05, 0.05, 1.3, 5), xf(Vector3(-0.8, 0.5, 0), Vector3(0, 0, -25)), Color("ffcc33")]])
	var b := Basis(Vector3.BACK, PI / 2)
	return merge([
		[cyl(1.0, 1.0, 1.7, 12), Transform3D(b, Vector3(0, 0.9, 0)), Color("e8c04a")],
		[cyl(0.55, 0.55, 1.75, 10), Transform3D(b, Vector3(0, 0.9, 0)), Color("cfa233")],
	])

static func can() -> ArrayMesh:
	return merge([
		[cyl(0.5, 0.5, 1.0, 10), at(0, 0.5, 0), Color("cfd6de")],
		[cyl(0.5, 0.28, 0.35, 10), at(0, 1.15, 0), Color("b7c0ca")],
		[cyl(0.36, 0.36, 0.18, 10), at(0, 1.4, 0), Color("4d8fd6")],
	])

static func cow() -> ArrayMesh:
	var w := Color("fbfaf5")
	var b := Color("3a2f2c")
	var p := Color("f2a7a0")
	return merge((astro_helmet() if Maps.cur == 3 else []) + [
		[box(1.2, 1.1, 2.1), at(0, 1.35, 0), w],
		[box(1.24, 0.6, 0.7), at(0, 1.6, 0.4), b],
		[box(1.24, 0.5, 0.5), at(0, 1.2, -0.6), b],
		[box(0.75, 0.75, 0.8), at(0, 1.95, 1.35), w],
		[box(0.8, 0.35, 0.3), at(0, 1.75, 1.75), p],
		[box(1.3, 0.2, 0.2), at(0, 2.25, 1.2), b],
		[box(0.5, 0.25, 0.5), at(0, 0.75, -0.6), p],
		[box(0.28, 0.9, 0.28), at(-0.4, 0.4, 0.8), w],
		[box(0.28, 0.9, 0.28), at(0.4, 0.4, 0.8), w],
		[box(0.28, 0.9, 0.28), at(-0.4, 0.4, -0.8), w],
		[box(0.28, 0.9, 0.28), at(0.4, 0.4, -0.8), w],
	])

static func astro_helmet() -> Array:
	return [[torus(0.62, 0.78), xf(Vector3(0, 1.95, 1.0), Vector3(90, 0, 0)), Color("f4f7fb")], [box(0.9, 0.8, 0.5), at(0, 2.2, -0.6), Color("d8dee8")], [ball(0.12, 6), at(0.3, 2.75, -0.6), Color(1.0, 0.2, 0.2, 0.5)]]

static func coin() -> ArrayMesh:
	var b := Basis(Vector3.RIGHT, PI / 2)
	return merge([
		[cyl(0.7, 0.7, 0.18, 14), Transform3D(b, Vector3.ZERO), Color(1.0, 0.75, 0.12, 0.6)],
		[cyl(0.45, 0.45, 0.24, 14), Transform3D(b, Vector3.ZERO), Color("fff0a0")],
	])

static func gate() -> ArrayMesh:
	return merge([
		[box(0.5, 5.5, 0.5), at(-3.2, 2.5, 0), Color("ff5c8a")],
		[box(0.5, 5.5, 0.5), at(3.2, 2.5, 0), Color("ff5c8a")],
		[box(6.9, 1.3, 0.5), at(0, 5.4, 0), Color("ffffff")],
	])

static func hut() -> ArrayMesh:
	var roof := PrismMesh.new()
	roof.size = Vector3(9.5, 3.5, 8.5)
	return merge([
		[box(8, 4.5, 7), at(0, 2, 0), Color("b97a48")],
		[box(8.1, 1.2, 7.1), at(0, 0.3, 0), Color("dcd6c8")],
		[roof, at(0, 6, 0), Color("b8402f")],
		[box(1.8, 3, 0.2), at(0, 1.5, 3.55), Color("5d3a22")],
	])

static func stall_barn() -> ArrayMesh:          # offener Kuhstall
	var p := [[box(5.6, 0.2, 4.6), xf(Vector3(-1.2, 3.35, 0), Vector3(0, 0, 24)), Color("b8402e")], [box(5.6, 0.2, 4.6), xf(Vector3(1.2, 3.35, 0), Vector3(0, 0, -24)), Color("c8503a")], [box(4.6, 2.4, 0.15), at(0, 1.1, -2.0), Color("a8743c")], [box(4.4, 0.08, 3.8), at(0, 0.05, 0), Color("e8c860")]]
	p[0][0] = box(3.0, 0.2, 4.6)
	p[1][0] = box(3.0, 0.2, 4.6)
	for x in [-2.2, 2.2]:
		for z in [-1.9, 1.9]: p.append([box(0.25, 3.0, 0.25), at(x, 1.4, z), Color("7a4f2c")])
	p.append_array([[cyl(0.28, 0.36, 0.5, 12), at(1.4, 0.3, 1.5), Color("cfd6de")], [cyl(0.32, 0.32, 0.04, 12), at(1.4, 0.52, 1.5), Color("ffffff")]])
	return merge(p)

static func kettle() -> ArrayMesh:              # Käsekessel über dem Feuer
	var p := [[cyl(0.7, 1.05, 1.1, 20), at(0, 1.05, 0), Color("d8803a")], [torus(0.95, 1.12), at(0, 1.6, 0), Color("ffb060")], [cyl(0.97, 0.97, 0.05, 20), at(0, 1.55, 0), Color("fff6dc")], [cyl(0.06, 0.06, 1.5, 6), xf(Vector3(0.3, 2.0, 0), Vector3(0, 0, -20)), Color("8a5a34")]]
	for i in 5:
		p.append([cyl(0.14, 0.0, 0.5, 6), at(cos(i * 1.257) * 0.4, 0.3, sin(i * 1.257) * 0.4), Color(1.0, 0.55, 0.15, 0.5)])
		p.append([ball(0.22, 6), at(cos(i * 1.257 + 0.6) * 0.9, 0.12, sin(i * 1.257 + 0.6) * 0.9), Color("8b8f98")])
	return merge(p)

static func robot() -> ArrayMesh:               # KI-Fahrer
	return merge([[box(0.75, 0.7, 0.5), at(0, 0.75, 0), Color("aab4c4")], [box(0.6, 0.45, 0.45), at(0, 1.4, 0), Color("d8dee8")], [box(0.44, 0.16, 0.05), at(0, 1.42, -0.24), Color(0.2, 0.9, 1.0, 0.6)], [cyl(0.03, 0.03, 0.4, 5), at(0, 1.8, 0), Color("6a7484")], [ball(0.09, 6), at(0, 2.02, 0), Color(1.0, 0.25, 0.25, 0.6)],
		[box(0.16, 0.5, 0.2), at(-0.22, 0.2, 0), Color("6a7484")], [box(0.16, 0.5, 0.2), at(0.22, 0.2, 0), Color("6a7484")], [box(0.6, 0.14, 0.16), at(-0.62, 0.95, 0), Color("6a7484")], [box(0.6, 0.14, 0.16), at(0.62, 0.95, 0), Color("6a7484")], [box(0.3, 0.3, 0.04), at(0, 0.78, -0.27), Color("ffd25a")]])

static func kaesomat() -> ArrayMesh:            # Skin-Automat
	var p := [[box(2.2, 2.9, 1.2), at(0, 1.55, 0), Color("c8323e")], [box(2.5, 0.25, 1.5), at(0, 0.12, 0), Color("4a2030")], [box(1.8, 0.9, 0.08), at(0, 1.95, 0.6), Color("1a1626")],
		[box(1.96, 1.06, 0.06), at(0, 1.95, 0.58), Color("ffd25a")], [box(1.3, 0.35, 0.3), at(0, 0.75, 0.6), Color("5a1a26")], [box(0.5, 0.08, 0.1), at(0, 1.2, 0.62), Color("ffd25a")],
		[cyl(0.06, 0.06, 1.0, 8), at(1.32, 1.9, 0), Color("cfd6de")], [ball(0.2, 10), at(1.32, 2.45, 0), Color(1.0, 0.8, 0.2, 0.5)], [cyl(0.75, 0.75, 0.35, 18), xf(Vector3(0, 3.55, 0), Vector3(90, 0, 0)), Color("ffd25a")]]
	for i in 3:
		p.append([cyl(0.25, 0.25, 0.1, 14), xf(Vector3((i - 1) * 0.56, 1.95, 0.64), Vector3(90, 0, 0)), [Color(0.3, 0.6, 1.0, 0.6), Color(1.0, 0.7, 0.15, 0.6), Color(0.7, 0.4, 1.0, 0.6)][i]])
		p.append([ball(0.12, 6), at([-0.3, 0.25, 0.1][i], [3.7, 3.65, 3.3][i], 0.17), Color("d99a2b")])
	for i in 10:
		p.append([ball(0.09, 6), at(-1.0 + (i % 2) * 2.0, 0.6 + (i / 2) * 0.55, 0.62), Color(1.0, 0.9, 0.4, 0.5)])
	return merge(p)

static func board() -> ArrayMesh:               # Bergkarte
	return merge([[box(0.2, 2.8, 0.2), at(-1.3, 1.2, 0), Color("7a4426")], [box(0.2, 2.8, 0.2), at(1.3, 1.2, 0), Color("7a4426")], [box(3.0, 1.7, 0.12), at(0, 1.85, 0), Color("c98d52")], [box(2.7, 1.4, 0.06), at(0, 1.85, 0.06), Color("bfe3f5")],
		[cyl(0.55, 0.0, 1.0, 4), xf(Vector3(-0.75, 1.65, 0.1), Vector3.ZERO, Vector3(1, 1, 0.12)), Color("62a845")], [cyl(0.6, 0.0, 1.2, 4), xf(Vector3(0, 1.75, 0.1), Vector3.ZERO, Vector3(1, 1, 0.1)), Color("eef5fb")],
		[cyl(0.55, 0.0, 0.9, 4), xf(Vector3(0.75, 1.6, 0.1), Vector3.ZERO, Vector3(1, 1, 0.12)), Color("d8501e")], [ball(0.2, 10), xf(Vector3(1.05, 2.3, 0.1), Vector3.ZERO, Vector3(1, 1, 0.2)), Color("ffe27a")], [box(3.4, 0.16, 0.6), xf(Vector3(0, 2.8, 0), Vector3(12, 0, 0)), Color("c8503a")]])

static func closet() -> ArrayMesh:
	return merge([
		[box(2.4, 2.7, 0.9), at(0, 1.35, 0), Color("9a5f33")],
		[box(2.7, 0.2, 1.1), at(0, 2.75, 0), Color("7a4426")],
		[box(1.05, 2.2, 0.06), at(-0.57, 1.35, 0.47), Color("c98d52")],
		[box(1.05, 2.2, 0.06), at(0.57, 1.35, 0.47), Color("c98d52")],
		[ball(0.07, 6), at(-0.12, 1.35, 0.53), Color("ffcc33")],
		[ball(0.07, 6), at(0.12, 1.35, 0.53), Color("ffcc33")],
		[ball(0.16, 8), at(-0.57, 1.9, 0.48), Color("e0508c")],
		[ball(0.16, 8), at(0.57, 1.9, 0.48), Color("e0508c")],
	])

static func stall(c: Color) -> ArrayMesh:
	return merge([
		[box(4, 1.2, 1.6), at(0, 0.6, 0), Color("b97a48")],
		[box(0.2, 3.4, 0.2), at(-1.9, 1.7, -0.7), Color("8a5a34")],
		[box(0.2, 3.4, 0.2), at(1.9, 1.7, -0.7), Color("8a5a34")],
		[box(4.6, 0.25, 2.8), at(0, 3.4, 0.2), c],
		[box(1.5, 0.27, 2.82), at(0, 3.42, 0.2), Color("ffffff")],
	])

## Käselaib mit Radius 1, Achse = X. wear: 0 frisch, 1 und 2 angebissen, -1 einfache Fassung für Stapel.
## Das Modell trägt eine Maske (siehe tools/blender/kaese.py), hier kommen die Farben der Sorte dazu. UV = (Schatten, Rinde), UV2.x = 1 im Loch der Seitenfläche.
static var _laibe := {}
static func cheese(sort: Dictionary, wear := 0) -> ArrayMesh:
	var c: Color = sort.col
	var key := "%s%s%d" % [c.to_html(), sort.rind.to_html(), wear]
	if _laibe.has(key): return _laibe[key]
	var arr := Teile.raw("kaese", ["laib_k", "laib", "laib_1", "laib_2"][wear + 1]).surface_get_arrays(0)
	var col: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var uv := PackedVector2Array()
	uv.resize(col.size())
	var uv2 := uv.duplicate()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var rind: Color = sort.rind
	var paper := Color("fff4dc").lerp(c, 0.18)
	var seal := rind.darkened(0.12) if rind.get_luminance() < 0.75 else Color("e08a1e")
	for i in col.size():
		var m := col[i]
		var rad := Vector2(v[i].y, v[i].z).length()
		var base := rind if m.r < 0.12 else seal if m.r < 0.37 else paper if m.r < 0.75 else c.lerp(Color(c.r * 0.9, c.g * 0.62, c.b * 0.4), 0.25 + 0.6 * m.b if m.b > 0.02 else 0.0)
		uv2[i] = Vector2(1.0 if m.b > 0.02 and rad < 0.86 and absf(v[i].x) > 0.2 else 0.0, 0.0)
		uv[i] = Vector2(1.0 - m.g, 0.0 if m.r > 0.75 else 2.0 if rad > 1.03 else 1.0)
		col[i] = Color(base.r * m.g, base.g * m.g, base.b * m.g)
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_TANGENT] = null
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	out.surface_set_material(0, mat())
	out.set_meta("sort", sort)
	_laibe[key] = out
	return out
