class_name Meshes
extends RefCounted
## Alle Modelle werden aus einfachen Formen im Code gebaut (Platzhalter-Grafik).

static var _mat: StandardMaterial3D

static func mat() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.85
	return _mat

## parts: [[Mesh, Transform3D, Color], ...] -> ein Mesh mit Vertexfarben
static func merge(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		var arr: Array = (p[0] as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var t: Transform3D = p[1]
		var nb := t.basis.inverse().transposed()
		for i: int in arr[Mesh.ARRAY_INDEX]:
			st.set_color(p[2])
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
		[cyl(0.4, 0.3, 2.0, 6), at(0, 0.8, 0), Color("7a4f2c")],
		[cyl(2.0, 0.5, 2.6, 7), at(0, 2.7, 0), Color("2f7a43")],
		[cyl(1.6, 0.3, 2.3, 7), at(0, 4.2, 0), Color("388a4c")],
		[cyl(1.1, 0.0, 2.1, 7), at(0, 5.7, 0), Color("43995a")],
	])

static func rock() -> ArrayMesh:
	return merge([
		[ball(1.5, 6), Transform3D(Basis.from_scale(Vector3(1.1, 0.95, 1)), Vector3(0, 0.6, 0)), Color("8b8f98")],
		[ball(0.9, 5), at(1.1, 0.3, 0.5), Color("7a7e88")],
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
	return merge([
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

static func coin() -> ArrayMesh:
	var b := Basis(Vector3.RIGHT, PI / 2)
	return merge([
		[cyl(0.7, 0.7, 0.18, 14), Transform3D(b, Vector3.ZERO), Color("ffc927")],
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

## Käselaib mit Radius 1, Achse = X. Löcher und Wachs zeigen das Rollen.
static func cheese(sort: Dictionary) -> ArrayMesh:
	var b := Basis(Vector3.BACK, PI / 2)
	var c: Color = sort.col
	var parts := [
		[cyl(1.0, 1.0, 0.72, 28), Transform3D(b, Vector3.ZERO), sort.rind],
		[cyl(1.0, 0.86, 0.14, 28), Transform3D(Basis(Vector3.BACK, -PI / 2), Vector3(0.43, 0, 0)), c],
		[cyl(1.0, 0.86, 0.14, 28), Transform3D(b, Vector3(-0.43, 0, 0)), c],
	]
	var hole := c.darkened(0.28)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for side in [-1.0, 1.0]:
		for i in 6:
			var a := i * TAU / 6 + rng.randf() * 0.5
			var d := rng.randf_range(0.3, 0.65)
			var r := rng.randf_range(0.09, 0.19)
			parts.append([cyl(r, r, 0.04, 9), Transform3D(b, Vector3(side * 0.5, cos(a) * d, sin(a) * d)), hole])
	for i in 5:   # helle Etiketten auf der Lauffläche
		var a := i * TAU / 5
		parts.append([box(0.4, 0.06, 0.34), Transform3D(Basis(Vector3.RIGHT, a), Vector3(0, cos(a) * 0.98, sin(a) * 0.98)), c])
	return merge(parts)
