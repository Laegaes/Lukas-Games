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

static func tree(i := 0, kind := "") -> ArrayMesh:      # drei Sorten je Berg
	return Models.mesh("baum%d%s" % [Maps.cur, "abc"[i % 3]], kind)

static func rock() -> ArrayMesh: return Models.mesh("fels%d" % Maps.cur)

static func fence() -> ArrayMesh: return snowy("zaun", 0.3)

static func hay() -> ArrayMesh:                  # Heuballen, Schneemann, Fonduetopf, Mondfähre
	return Models.mesh("heu%d" % Maps.cur)

static func can() -> ArrayMesh: return Models.mesh("kanne")

static func cow() -> ArrayMesh: return Tiere.kuh_herde()       # sparsame Kuh, auf dem Mond mit Helm; auf dem Hof steht scripts/kuh.gd

static func coin() -> ArrayMesh: return Teile.raw("strecke", "coin")

static func gate() -> ArrayMesh: return Teile.raw("strecke", "gate")

static func hut() -> ArrayMesh: return snowy("huette", 3.0)

static func stall_barn() -> ArrayMesh: return snowy("stall", 2.5)          # offener Kuhstall

static func kettle() -> ArrayMesh: return Models.mesh("kessel")     # Käsekessel, Kelle und Flammen bewegt Handwork

static func robot() -> ArrayMesh: return Tiere.robo_netz(Color("5aa0e0"), "vorsichtig", "antenne")

static func kaesomat() -> ArrayMesh: return Models.mesh("kaesomat")         # Skin-Automat

static func board() -> ArrayMesh: return snowy("tafel", 2.6)               # Bergkarte

static func closet() -> ArrayMesh: return Models.mesh("schrank")

static func stall(c: Color) -> ArrayMesh: return merge([Teile.part("markt"), Teile.part("markt_tuch", c)])

## Viele gleiche Dinge, die in einem Zug gezeichnet werden. Zuerst sind alle unsichtbar (visible_instance_count)
static func many(mesh: Mesh, n: int) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = MultiMesh.new()
	mi.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	mi.multimesh.mesh = mesh
	mi.multimesh.instance_count = n
	mi.multimesh.visible_instance_count = 0
	return mi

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
		_tinted[key] = _made(arr, kind, Models.mesh(id))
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
		_tinted["schnee " + id] = _made(arr, "", Models.mesh(id))
	return _tinted["schnee " + id]

## Fertige Modelle zu einem Netz zusammenlegen, damit sie nur einmal gezeichnet werden. parts: [[Mesh, Transform3D], ...]
static func fuse(parts: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	for p: Array in parts: st.append_from(p[0], 0, p[1])
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, st.commit_to_arrays(), [], fern(parts.map(func(p: Array) -> Array: return [p[0], (p[1] as Transform3D).basis.get_scale().x])))
	m.surface_set_material(0, mat())
	return m

## Fernstufen fürs Zusammenlegen: Der Import hat jedes Modell schon in groben Fassungen abgelegt, hier werden sie zu denen des Sammelnetzes.
## teile: [[Mesh, Größe], ...] in der Reihenfolge, in der ihre Ecken im Sammelnetz stehen
static var _grob := {}
static func fern(teile: Array) -> Dictionary:
	var out := {}
	for weit: float in [0.03, 0.07, 0.14, 0.28, 0.5]:
		var ix := PackedInt32Array()
		var base := 0
		var voll := 0
		for t: Array in teile:
			var key: int = t[0].get_instance_id()
			if not _grob.has(key):
				var d := RenderingServer.mesh_get_surface(t[0].get_rid(), 0)
				var st: Array = [[0.0, t[0].surface_get_arrays(0)[Mesh.ARRAY_INDEX]]]
				for l: Dictionary in d.get("lods", []):
					var roh: PackedByteArray = l.index_data
					var i32 := PackedInt32Array()
					if d.vertex_count <= 65536:
						i32.resize(roh.size() / 2)
						for i in i32.size(): i32[i] = roh.decode_u16(i * 2)
					else: i32 = roh.to_int32_array()
					st.append([l.edge_length, i32])
				_grob[key] = [st, d.vertex_count, t[0]]
			var g: Array = _grob[key]
			voll += g[0][0][1].size()
			var nimm: PackedInt32Array = g[0][0][1]
			for l: Array in g[0]:
				if l[0] * t[1] <= weit: nimm = l[1]
			var n := ix.size()
			ix.append_array(nimm)
			if base > 0: for i in range(n, ix.size()): ix[i] += base
			base += g[1]
		if ix.size() < voll * 0.85 and (out.is_empty() or ix.size() < out.values()[-1].size() * 0.8): out[weit] = ix
	return out

static func _made(arr: Array, kind: String, von: Mesh = null) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], fern([[von, 1.0]]) if von else {})
	m.surface_set_material(0, mat(kind))
	return m

## Käselaib mit Radius 1, Achse = X. wear: 0 frisch, 1 und 2 angebissen, -1 einfache Fassung für Stapel.
## Das Modell trägt eine Maske (siehe tools/blender/kaese.py), hier kommen die Farben der Sorte dazu. UV = (Schatten, Rinde), UV2.x = 1 im Loch der Seitenfläche.
static var _laibe := {}
static func cheese(sort: Dictionary, wear := 0) -> ArrayMesh:
	var c: Color = sort.col
	var key := "%s%s%d" % [c.to_html(), sort.rind.to_html(), wear]
	if _laibe.has(key): return _laibe[key]
	var roh := Teile.raw("kaese", ["laib_k", "laib", "laib_1", "laib_2"][wear + 1])
	var arr := roh.surface_get_arrays(0)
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
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], fern([[roh, 1.0]]))
	out.surface_set_material(0, mat())
	out.set_meta("sort", sort)
	_laibe[key] = out
	return out
