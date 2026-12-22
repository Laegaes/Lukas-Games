class_name Meshes
extends RefCounted
## Modelle: die meisten kommen aus Blender (siehe Models), der Rest wird hier aus einfachen Formen gebaut.

static var _mats := {}
static var _tinted := {}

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

static func tree(i := 0, kind := "") -> ArrayMesh:      # drei Sorten je Berg
	return Models.mesh("baum%d%s" % [Maps.cur, "abc"[i % 3]], kind)

static func rock() -> ArrayMesh: return Models.mesh("fels%d" % Maps.cur)

static func fence() -> ArrayMesh: return snowy("zaun", 0.3)

static func hay() -> ArrayMesh:                  # Heuballen, Schneemann, Fonduetopf, Mondfähre
	return Models.mesh("heu%d" % Maps.cur)

static func can() -> ArrayMesh: return Models.mesh("kanne")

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

static func coin() -> ArrayMesh: return Models.mesh("muenze")

static func gate() -> ArrayMesh: return Models.mesh("tor")

static func hut() -> ArrayMesh: return snowy("huette", 3.0)

static func stall_barn() -> ArrayMesh: return snowy("stall", 2.5)          # offener Kuhstall

static func kettle() -> ArrayMesh: return Models.mesh("kessel")     # Käsekessel, Kelle und Flammen bewegt Handwork

static func robot() -> ArrayMesh:               # KI-Fahrer
	return merge([[box(0.75, 0.7, 0.5), at(0, 0.75, 0), Color("aab4c4")], [box(0.6, 0.45, 0.45), at(0, 1.4, 0), Color("d8dee8")], [box(0.44, 0.16, 0.05), at(0, 1.42, -0.24), Color(0.2, 0.9, 1.0, 0.6)], [cyl(0.03, 0.03, 0.4, 5), at(0, 1.8, 0), Color("6a7484")], [ball(0.09, 6), at(0, 2.02, 0), Color(1.0, 0.25, 0.25, 0.6)],
		[box(0.16, 0.5, 0.2), at(-0.22, 0.2, 0), Color("6a7484")], [box(0.16, 0.5, 0.2), at(0.22, 0.2, 0), Color("6a7484")], [box(0.6, 0.14, 0.16), at(-0.62, 0.95, 0), Color("6a7484")], [box(0.6, 0.14, 0.16), at(0.62, 0.95, 0), Color("6a7484")], [box(0.3, 0.3, 0.04), at(0, 0.78, -0.27), Color("ffd25a")]])

static func kaesomat() -> ArrayMesh: return Models.mesh("kaesomat")         # Skin-Automat

static func board() -> ArrayMesh: return snowy("tafel", 2.6)               # Bergkarte

static func closet() -> ArrayMesh: return Models.mesh("schrank")

static func stall(c: Color) -> ArrayMesh: return tinted("marktstand", c)

## Modell mit eingefärbten Schlüsselfarben: Magenta wird a, Cyan wird b. Alpha < 0.9 leuchtet.
static func tinted(id: String, a: Color, b := Color.WHITE, kind := "") -> ArrayMesh:
	var key := "%s|%s|%s|%s" % [id, a, b, kind]
	if not _tinted.has(key):
		var arr := Models.mesh(id).surface_get_arrays(0)
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for i in cols.size():
			var c := cols[i]
			if absf(c.r - c.b) < 0.05 and c.g < c.r * 0.3: cols[i] = Color(a.r * c.r, a.g * c.r, a.b * c.r, a.a)
			elif absf(c.g - c.b) < 0.05 and c.r < c.g * 0.3: cols[i] = Color(b.r * c.g, b.g * c.g, b.b * c.g, b.a)
		arr[Mesh.ARRAY_COLOR] = cols
		if kind == "gras":            # Licht wie der Boden, sonst wirken Halme schwarz
			var up: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			for i in up.size(): up[i] = up[i].lerp(Vector3.UP, 0.8).normalized()
			arr[Mesh.ARRAY_NORMAL] = up
		_tinted[key] = _made(arr, kind)
	return _tinted[key]

## Auf dem Eiszapfenberg liegt Schnee auf allem, was höher als from ist und nach oben zeigt
static func snowy(id: String, from: float) -> ArrayMesh:
	if Maps.cur != 1: return Models.mesh(id)
	if not _tinted.has("schnee " + id):
		var arr := Models.mesh(id).surface_get_arrays(0)
		var cols: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		for i in cols.size():
			if cols[i].a > 0.9 and arr[Mesh.ARRAY_VERTEX][i].y > from:
				cols[i] = cols[i].lerp(Color("f6fbff"), smoothstep(0.3, 0.6, arr[Mesh.ARRAY_NORMAL][i].y))
		arr[Mesh.ARRAY_COLOR] = cols
		_tinted["schnee " + id] = _made(arr, "")
	return _tinted["schnee " + id]

## Fertige Modelle zu einem Netz zusammenlegen, damit sie nur einmal gezeichnet werden. parts: [[Mesh, Transform3D], ...]
static func fuse(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	for p: Array in parts: st.append_from(p[0], 0, p[1])
	st.set_material(mat())
	return st.commit()

static func _made(arr: Array, kind: String) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, mat(kind))
	return m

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
