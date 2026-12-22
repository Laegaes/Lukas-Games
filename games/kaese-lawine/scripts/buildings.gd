class_name Buildings
extends RefCounted
## Modelle des Käse-Imperiums, komplett aus Grundformen. Vorne ist +Z, Boden y = 0.
## make(id, stufe) -> {mesh, boxes: [[x, z, w, d, h]], moves: [...], smoke: [...], signs: [...]}

const WOOD := Color("9a5f33")
const DARK := Color("3a2a38")
const CREAM := Color("f2e4c4")
const WHITE := Color("eeece4")
const CHEESE := Color("ffd84e")
const RIND := Color("ffb53a")
const HOLE := Color("e6a02e")
const RED := Color("d8402f")
const PINK := Color("f59aa8")
const STEEL := Color("aab7c6")
const STONE := Color("b9b4ad")
const GOLD := Color(1.0, 0.8, 0.22, 0.95)
const LIT := Color(1.0, 0.85, 0.4, 0.5)
const GREEN := Color("4c9c4a")
const BLUE := Color("3d8fd8")
const GLASS := Color("5b7fa8")

static var _prim := {}
static var _mat: ShaderMaterial

static func mat() -> ShaderMaterial:         # die Fassaden liegen im Schatten, darum etwas Eigenlicht
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://shaders/bau.gdshader")
	return _mat

## Sammelt Teile und backt sie zu einem einzigen Netz. Ohne Drehung ist y die Unterkante, mit Drehung die Mitte.
class Kit:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()
	var tri := PackedVector3Array()          # Ecknummern der Bauteile als Dreiergruppen: so verschiebt sie Godot selbst, ohne Schleife im Skript
	var mid := PackedVector3Array()          # dasselbe für mittlere Entfernung: Kleinkram fehlt, Bauteile sind gröber
	var far := PackedVector3Array()          # und für weit weg

	var coarse := false                      # true: schon aus der Nähe die gröbere Fassung, für Kleines in Massen

	## Dreiecke eines Bauteils anhängen, mit Fernstufen. m[4], m[5] = gröbere Dreiecke, m[6] = Mass des Teils
	func _tris(base: int, m: Array, b_: Basis) -> void:
		var o := Transform3D(Basis.IDENTITY, Vector3(base, base, base))
		tri.append_array(o * (m[4 if coarse else 2] as PackedVector3Array))
		var size := (b_ * (m[6] as Vector3)).length()
		if size > 0.25: mid.append_array(o * (m[4] as PackedVector3Array))
		if size > 0.65: far.append_array(o * (m[5] as PackedVector3Array))

	func add(m: Array, t: Transform3D, col: Color) -> void:
		var base := v.size()
		v.append_array(t * (m[0] as PackedVector3Array))
		n.append_array(Transform3D(t.basis.inverse().transposed(), Vector3.ZERO) * (m[1] as PackedVector3Array))
		var cc := PackedColorArray()
		cc.resize(m[0].size())
		cc.fill(col)
		c.append_array(cc)
		_tris(base, m, t.basis)

	func join(s: Kit, t: Transform3D) -> void:
		var base := v.size()
		v.append_array(t * s.v)
		n.append_array(Transform3D(t.basis, Vector3.ZERO) * s.n)
		c.append_array(s.c)
		for k in s.i: i.append(base + k)
		var o := Transform3D(Basis.IDENTITY, Vector3(base, base, base))
		tri.append_array(o * s.tri)
		mid.append_array(o * s.mid)
		far.append_array(o * s.far)

	func index(from: PackedVector3Array = tri) -> PackedInt32Array:
		var out := PackedInt32Array(Array(from.to_byte_array().to_float32_array()))
		out.append_array(i)
		return out

	## Fernstufen: Schlüssel = Fehler in Metern, den man erst unter einem Bildpunkt nicht mehr sieht
	func lods() -> Dictionary:
		var out := {}
		if mid.size() + i.size() / 3 > 0 and mid.size() < tri.size() * 0.9: out[0.04] = index(mid)
		if far.size() + i.size() / 3 > 0 and far.size() < mid.size() * 0.9: out[0.12] = index(far)
		return out

	func b(x: float, y: float, z: float, w: float, h: float, d: float, col: Color, rot := Vector3.ZERO) -> void:
		if rot == Vector3.ZERO and h > 2.6 and minf(w, d) > 2.5 and col.a > 0.9:      # grosse Wand: oben wirft das Dach weichen Schatten
			_tinted(Buildings.wall(h, minf(w, d)), Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(x, y + h * 0.5, z)), col)
			return
		bt(Transform3D(Basis.IDENTITY if rot == Vector3.ZERO else Basis.from_euler(rot * PI / 180.0), Vector3(x, y + (h * 0.5 if rot == Vector3.ZERO else 0.0), z)), Vector3(w, h, d), col)

	## Kasten mit weichen Kanten in beliebiger Lage. Dünnes bleibt schlicht
	func bt(t: Transform3D, size: Vector3, col: Color) -> void:
		var lo := minf(size.x, minf(size.y, size.z))
		var mid := size.x + size.y + size.z - lo - maxf(size.x, maxf(size.y, size.z))
		var p := Buildings.prim("box") if mid < 0.24 or lo < 0.05 else Buildings.soft(size, clampf(lo * 0.3, 0.03, 0.32))
		add(p, t * Transform3D(Basis.from_scale(size), Vector3.ZERO), col)

	func _tinted(m: Array, t: Transform3D, col: Color) -> void:       # m[3] = Helligkeit je Ecke
		var from := c.size()
		add(m, t, col)
		var f: PackedFloat32Array = m[3]
		for k in f.size():
			if f[k] < 1.0: c[from + k] = Color(col.r * f[k], col.g * f[k], col.b * f[k], col.a)

	## Bauteil aus Blender (models/bau.glb, models/maschinen.glb). t1..t3 ersetzen die Platzhalterfarben
	func part(id: String, t: Transform3D, t1 := Color.WHITE, t2 := Color.WHITE, t3 := Color.WHITE) -> void:
		var was := coarse
		if id in ["kegeldach", "fenster_blumen", "fenster_laden"]: coarse = true
		var m := Buildings.teil(id)
		var base := v.size()
		v.append_array(t * (m[0] as PackedVector3Array))
		n.append_array(Transform3D(t.basis.inverse().transposed(), Vector3.ZERO) * (m[1] as PackedVector3Array))
		c.append_array(Buildings.colors(id, t1, t2, t3))
		_tris(base, m, t.basis)
		coarse = was

	func at(id: String, x: float, y: float, z: float, sc := Vector3.ONE, yaw := 0.0, t1 := Color.WHITE, t2 := Color.WHITE, t3 := Color.WHITE) -> void:
		part(id, Meshes.xf(Vector3(x, y, z), Vector3(0, yaw, 0), sc), t1, t2, t3)

	## Satteldach, First läuft nach z. tiles: mit Ziegelreihen und Firstbalken
	func roof(x: float, y: float, z: float, w: float, h: float, d: float, col: Color, yaw := 0.0, tiles := false) -> void:
		var t := Meshes.xf(Vector3(x, y, z), Vector3(0, yaw, 0))
		var from := c.size()
		add(Buildings.prim("prism"), t * Transform3D(Basis.from_scale(Vector3(w, h, d)), Vector3(0, h * 0.5, 0)), col.darkened(0.3) if tiles else col)
		if not tiles: return
		for k in 3:                                        # Giebel: Bretter und Fachwerk
			c[from + k] = Color("f0d9a8")
			c[from + 3 + k] = Color("f0d9a8")
		for sz: float in [-1.0, 1.0]:
			bt(t * Transform3D(Basis.IDENTITY, Vector3(0, h * 0.42, sz * d * 0.5)), Vector3(0.28, h * 0.8, 0.14), WOOD)
			bt(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.14, sz * d * 0.5)), Vector3(w * 0.92, 0.28, 0.16), WOOD)
			for sx: float in [-1.0, 1.0]:
				bt(t * Transform3D(Basis(Vector3.BACK, sx * atan2(h, w * 0.5)), Vector3(sx * w * 0.16, h * 0.32, sz * d * 0.5)), Vector3(w * 0.3, 0.22, 0.12), WOOD)
				bt(t * Transform3D(Basis(Vector3.BACK, -sx * atan2(h, w * 0.5)), Vector3(sx * w * 0.25, h * 0.5 - 0.1, sz * (d * 0.5 + 0.04))), Vector3(Vector2(w * 0.5, h).length(), 0.3, 0.2), CREAM)
		var len_ := Vector2(w * 0.5, h).length()
		var rows := maxi(roundi(len_ / 1.15), 2)
		var cols := maxi(roundi(d / 1.25), 2)
		for sx: float in [-1.0, 1.0]:
			var down := Vector3(sx * w * 0.5, -h, 0) / len_
			var up := Vector3(sx * h, w * 0.5, 0) / len_
			var bs := Basis(Vector3(0, 0, -sx) * d / cols, up * 1.5, down * len_ / rows)
			for r in rows:
				for q in cols:
					var f := 0.9 + 0.1 * sin(r * 5.1 + q * 7.7 + sx)
					part("ziegel", t * Transform3D(bs, Vector3(0, h, 0) + down * (r + 0.5) * len_ / rows + up * 0.02 + Vector3(0, 0, (q + 0.5) / cols - 0.5) * d), Color(col.r * f, col.g * f, col.b * f))
			bt(t * Transform3D(Basis(Vector3.BACK, 0), Vector3(sx * w * 0.5, 0.02, 0)), Vector3(0.22, 0.24, d + 0.1), col.darkened(0.2))
		cy(x, y + h + 0.1, z, 0.24, 0.24, d + 0.35, col.darkened(0.12), Vector3(90, yaw, 0), 8)

	func cy(x: float, y: float, z: float, r0: float, r1: float, h: float, col: Color, rot := Vector3.ZERO, seg := 14) -> void:
		var big := maxf(r0, r1)
		var soft := big > 0.13 and h > 0.1
		var p := Buildings.round_cyl(snappedf(r0 / big, 0.05), snappedf(r1 / big, 0.05), seg, clampf(big * 0.16, 0.03, 0.3) / big, clampf(minf(big * 0.16, h * 0.3), 0.03, 0.3) / h) if soft else Buildings.prim("cyl", snappedf(r0 / big, 0.05), snappedf(r1 / big, 0.05), seg)
		add(p, Meshes.xf(Vector3(x, y + (h * 0.5 if rot == Vector3.ZERO else 0.0), z), rot, Vector3(big, h, big)), col)

	func s(x: float, y: float, z: float, r: float, col: Color, sc := Vector3.ONE, seg := 12) -> void:   # Kugel, y = Mitte
		add(Buildings.prim("ball", 0, 0, seg), Meshes.xf(Vector3(x, y, z), Vector3.ZERO, sc * r), col)

	func ring(x: float, y: float, z: float, r: float, thick: float, col: Color, rot := Vector3.ZERO) -> void:
		add(Buildings.prim("ring", snappedf(thick / r, 0.02)), Meshes.xf(Vector3(x, y, z), rot, Vector3.ONE * r), col)

	## Käselaib: rot (90,0,0) = Scheibe zeigt nach vorn, (0,0,0) = liegt flach. y = Mitte
	func wheel(x: float, y: float, z: float, r: float, w: float, rot := Vector3.ZERO, body := RIND, face := CHEESE) -> void:
		var q := w / r
		var id := "laib_klein" if rot == Vector3.ZERO and r < 1.9 and q > 0.3 else "laib_flach" if q < 0.42 else "laib_mittel" if q < 1.0 else "laib_dick"
		var real: float = {"laib_klein": 0.62, "laib_flach": 0.28, "laib_mittel": 0.65, "laib_dick": 1.4}[id]
		part(id, Meshes.xf(Vector3(x, y, z), rot, Vector3(r, w / real, r)), body, face, HOLE if face == CHEESE else face.darkened(0.25))

	## Fensterraster auf einer Wand, die nach vorn zeigt. shut: Farbe der Fensterläden
	func wins(x: float, y: float, z: float, nx: int, ny: int, dx: float, dy: float, w: float, h: float, round_ := false, shut := Color(0, 0, 0, 0)) -> void:
		for a in nx:
			for e in ny:
				win(Vector3(x + (a - (nx - 1) * 0.5) * dx, y + e * dy, z), 0.0, w, h, LIT if (a * 7 + e * 5 + nx) % 4 != 0 else GLASS, round_, shut)

	func win(p: Vector3, yaw: float, w: float, h: float, col: Color, round_ := false, shut := Color(0, 0, 0, 0)) -> void:
		if round_: part("bullauge", Meshes.xf(p + Vector3(0, h * 0.5, 0), Vector3(0, yaw, 0), Vector3(w * 1.05, w * 1.05, 1.5)), CREAM, col)
		else: part("fenster" if shut.a < 0.1 else "fenster_blumen" if w > 1.2 else "fenster_laden", Meshes.xf(p, Vector3(0, yaw, 0), Vector3(w, h, 1.2)), shut, col)

	func door(x: float, y: float, z: float, w: float, h: float, col := WOOD, yaw := 0.0) -> void:
		part("tuer", Meshes.xf(Vector3(x, y, z), Vector3(0, yaw, 0), Vector3(w, h, 1.6)), col)

	func side_wins(x: float, y: float, z: float, nz: int, ny: int, dz: float, dy: float, w: float, h: float, shut := Color(0, 0, 0, 0)) -> void:
		for a in nz:
			for e in ny:
				for sx: float in [-1.0, 1.0]: win(Vector3(x * sx, y + e * dy, z + (a - (nz - 1) * 0.5) * dz), sx * 90.0, w, h, LIT if (a + e * 3) % 4 != 1 else GLASS, false, shut)

	func flag(x: float, y: float, z: float, h: float, col: Color) -> void:
		cy(x, y, z, 0.09, 0.07, h, STEEL, Vector3.ZERO, 6)
		s(x, y + h, z, 0.18, GOLD, Vector3.ONE, 8)
		at("flagge", x + 0.05, y + h - 0.6, z, Vector3.ONE, 0.0, col)

	func crown(x: float, y: float, z: float, r: float) -> void:
		at("krone", x, y, z, Vector3.ONE * r)

	func cow(x: float, y: float, z: float, k: float, yaw: float, bath := false) -> void:
		at("kuh_bad" if bath else "kuh_klein", x, y, z, Vector3.ONE * k, yaw)

	func gild(from := 0) -> void:                               # alles ab hier wird aus Gold, Schatten bleiben
		for k in range(from, c.size()):
			var g := GOLD if c[k].v > 0.5 else Color("d08a1a")
			c[k] = g.darkened(clampf(1.0 - c[k].v, 0.0, 0.45) if c[k].v > 0.5 else 0.0)

	func hedge(hx: float, hz: float) -> void:                   # Einfassung des Grundstücks: Buschreihe
		var g := Maps.col("tuft").darkened(0.12)
		for sx: float in [-1.0, 1.0]:
			var n_ := int(hz * 2.0 / 1.7)
			for q in n_ + 1: at("busch", sx * hx, 0, lerpf(-hz, hz, float(q) / n_), Vector3(1.15, 1.1 + 0.2 * (q % 2), 1.2), 90.0 + q * 25.0, g.lightened(0.07 * (q % 3)))
		var m_ := int(hx * 2.0 / 1.7)
		for q in range(1, m_): at("busch", lerpf(-hx, hx, float(q) / m_), 0, -hz, Vector3(1.15, 1.1 + 0.2 * (q % 2), 1.2), q * 25.0, g.lightened(0.07 * (q % 3)))

	## Rohr entlang von Punkten
	func pipe(pts: Array, r: float, cols: Array, seg := 8) -> void:
		for j in pts.size() - 1:
			var dv: Vector3 = pts[j + 1] - pts[j]
			if dv.length() < 0.05: continue
			add(Buildings.prim("cyl", 1, 1, seg), Transform3D(Basis(Quaternion(Vector3.UP, dv.normalized())) * Basis.from_scale(Vector3(r, dv.length() * 1.08, r)), (pts[j] + pts[j + 1]) * 0.5), cols[j % cols.size()])

	func done() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = index()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods())
		m.surface_set_material(0, Buildings.mat())
		return m

static func prim(kind: String, a := 0.0, e := 0.0, seg := 16) -> Array:
	var key := "%s %.2f %.2f %d" % [kind, a, e, seg]
	if not _prim.has(key):
		var m: PrimitiveMesh
		match kind:
			"box": m = Meshes.box(1, 1, 1)
			"prism": m = PrismMesh.new()
			"cyl": m = Meshes.cyl(a, e, 1.0, seg)
			"ball": m = Meshes.ball(1.0, seg)
			"ring":
				m = Meshes.torus(1.0 - a, 1.0 + a)
				(m as TorusMesh).rings = 24
				(m as TorusMesh).ring_segments = 6
		var ar := m.get_mesh_arrays()
		_prim[key] = _teilmass([ar[Mesh.ARRAY_VERTEX], ar[Mesh.ARRAY_NORMAL], _tri(ar[Mesh.ARRAY_INDEX])])
	return _prim[key]

## Nachbar auf einer groben Leiter, damit wenige Netze reichen
static func _step(x: float) -> float:
	for q: float in [0.008, 0.016, 0.03, 0.055, 0.1, 0.17, 0.27]:
		if x < q * 1.35: return q
	return 0.4

## Einheitswürfel mit Fase in Metern: 24 Ecken, 44 Dreiecke, durch weiche Normalen wirken die Kanten rund
static func soft(size: Vector3, bevel: float) -> Array:
	var e := Vector3(_step(bevel / size.x), _step(bevel / size.y), _step(bevel / size.z))
	if not _prim.has(e): _prim[e] = _rounded(e, [-0.5, 0.5], [1.0, 1.0])
	return _prim[e]

## Hohe Wand: wie soft, dazu Reihen für den Schatten unter dem Dach
static func wall(h: float, thin: float) -> Array:
	var b := 0.16
	var e := Vector3(_step(b / thin * 0.5), _step(b / h), _step(b / thin * 0.5))
	var top := snappedf(minf(1.3 / h, 0.4), 0.05)
	var key := "wand %s %.2f" % [e, top]
	if not _prim.has(key): _prim[key] = _rounded(e, [-0.5, 0.5 - top, 0.5 - top * 0.35, 0.5], [1.0, 1.0, 0.8, 0.66])
	return _prim[key]

static func _rounded(e: Vector3, ys: Array, dark: Array) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	var f := PackedFloat32Array()
	var at := {}
	var put := func(p: Vector3, nm: Vector3, d: float) -> int:
		v.append(p)
		n.append(nm)
		f.append(d)
		return v.size() - 1
	var tri := func(a: int, b: int, c: int) -> void:             # Vorderseite im Uhrzeigersinn
		if (v[b] - v[a]).cross(v[c] - v[a]).dot(n[a] + n[b] + n[c]) > 0.0: ix.append_array([a, c, b])
		else: ix.append_array([a, b, c])
	var hi: int = ys.size() - 1
	for ax in 3:
		for s: float in [-1.0, 1.0]:
			var nm := Vector3.ZERO
			nm[ax] = s
			for j in ys.size():
				if ax == 1 and j not in [0, hi]: continue
				for q: float in [-1.0, 1.0]:
					for r: float in [-1.0, 1.0]:                     # q, r = Vorzeichen der beiden anderen Achsen (bei Seiten r = unbenutzt)
						if ax != 1 and r > 0.0: continue
						var p := Vector3.ZERO
						if ax == 1: p = Vector3(q * (0.5 - e.x), s * 0.5, r * (0.5 - e.z))
						else:
							p[ax] = s * 0.5
							p[2 - ax] = q * (0.5 - e[2 - ax])
							p.y = clampf(ys[j], -0.5 + e.y, 0.5 - e.y)
						if ax == 1 and j != (hi if s > 0.0 else 0): continue
						at["%d %d %d %d %d" % [ax, s, j, q, r if ax == 1 else 0.0]] = put.call(p, nm, dark[j] if ax != 1 or s < 0.0 else 1.0)
	var g := func(ax: int, s: float, j: int, q: float, r := 0.0) -> int: return at["%d %d %d %d %d" % [ax, s, j, q, r]]
	for s: float in [-1.0, 1.0]:
		for ax: int in [0, 2]:
			for j in hi:
				tri.call(g.call(ax, s, j, -1.0), g.call(ax, s, j, 1.0), g.call(ax, s, j + 1, -1.0))
				tri.call(g.call(ax, s, j, 1.0), g.call(ax, s, j + 1, 1.0), g.call(ax, s, j + 1, -1.0))
		var y: int = hi if s > 0.0 else 0
		tri.call(g.call(1, s, y, -1.0, -1.0), g.call(1, s, y, 1.0, -1.0), g.call(1, s, y, -1.0, 1.0))
		tri.call(g.call(1, s, y, 1.0, -1.0), g.call(1, s, y, 1.0, 1.0), g.call(1, s, y, -1.0, 1.0))
		for q: float in [-1.0, 1.0]:                                   # Kanten oben/unten und Ecken
			tri.call(g.call(0, q, y, -1.0), g.call(0, q, y, 1.0), g.call(1, s, y, q, -1.0))
			tri.call(g.call(0, q, y, 1.0), g.call(1, s, y, q, 1.0), g.call(1, s, y, q, -1.0))
			tri.call(g.call(2, q, y, -1.0), g.call(2, q, y, 1.0), g.call(1, s, y, -1.0, q))
			tri.call(g.call(2, q, y, 1.0), g.call(1, s, y, 1.0, q), g.call(1, s, y, -1.0, q))
			for r: float in [-1.0, 1.0]: tri.call(g.call(0, q, y, r), g.call(2, r, y, q), g.call(1, s, y, q, r))
	for q: float in [-1.0, 1.0]:                                       # senkrechte Kanten
		for r: float in [-1.0, 1.0]:
			for j in hi:
				tri.call(g.call(0, q, j, r), g.call(2, r, j, q), g.call(0, q, j + 1, r))
				tri.call(g.call(2, r, j, q), g.call(2, r, j + 1, q), g.call(0, q, j + 1, r))
	return _teilmass([v, n, _tri(ix), f], true)

## Zylinder/Kegelstumpf mit runden Kanten: grösster Radius 1, Höhe 1. br, bh = Fase im Verhältnis zu Radius und Höhe
static func round_cyl(a: float, e: float, seg: int, br: float, bh: float) -> Array:
	br = _step(br)
	bh = _step(bh)
	var key := "rund %.2f %.2f %d %.3f %.3f" % [a, e, seg, br, bh]
	if _prim.has(key): return _prim[key]
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var ix := PackedInt32Array()
	var rows := [[maxf(a - br, a * 0.3), -0.5, Vector2(0, -1)], [a, -0.5 + bh, Vector2(1, (a - e) * 0.5)], [e, 0.5 - bh, Vector2(1, (a - e) * 0.5)], [maxf(e - br, e * 0.3), 0.5, Vector2(0, 1)]]
	for r: Array in rows:
		for q in seg:
			var w := q * TAU / seg
			v.append(Vector3(cos(w) * r[0], r[1], sin(w) * r[0]))
			n.append(Vector3(cos(w) * r[2].x, r[2].y, sin(w) * r[2].x).normalized())
	for r in 3:
		for q in seg:
			var p := r * seg + q
			var o := r * seg + (q + 1) % seg
			ix.append_array([p, o, p + seg, o, o + seg, p + seg])
	for q in range(1, seg - 1): ix.append_array([0, q + 1, q, seg * 3, seg * 3 + q, seg * 3 + q + 1])
	_prim[key] = _teilmass([v, n, _tri(ix)])
	_prim[key][5] = _tri(ix.slice(seg * 6, seg * 12))                 # von weitem reicht der Mantel
	_prim[key][5].append_array(_tri(ix.slice(seg * 18)))
	return _prim[key]

static func _tri(ix: PackedInt32Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for k in range(0, ix.size(), 3): out.append(Vector3(ix[k], ix[k + 1], ix[k + 2]))
	return out

## Ergänzt ein Bauteil um Fernstufen und Mass. flat: von weitem nur die ebenen Flächen ohne Fasen
static func _teilmass(m: Array, flat := false) -> Array:
	if m.size() < 4: m.append(null)
	var out: PackedVector3Array = m[2]
	if flat:
		out = PackedVector3Array()
		for q: Vector3 in m[2]:
			if (m[1][int(q.x)] as Vector3) == m[1][int(q.y)] and (m[1][int(q.x)] as Vector3) == m[1][int(q.z)]: out.append(q)
	m.append_array([m[2], out])
	var box := AABB(m[0][0], Vector3.ZERO)
	for p: Vector3 in m[0]: box = box.expand(p)
	m.append(box.size)
	return m

static var _teile := {}

## Netz eines Blender-Bauteils als [Ecken, Normalen, Ecknummern, Farben]
static func teil(id: String) -> Array:
	if _teile.is_empty():
		for file: String in ["bau", "maschinen"]:
			if not ResourceLoader.exists("res://models/%s.glb" % file): continue
			var root: Node = (load("res://models/%s.glb" % file) as PackedScene).instantiate()
			for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
				var a := mi.mesh.surface_get_arrays(0)
				var m := _teilmass([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], _tri(a[Mesh.ARRAY_INDEX]), a[Mesh.ARRAY_COLOR]])
				for l: Dictionary in RenderingServer.mesh_get_surface(mi.mesh.get_rid(), 0).get("lods", []):     # gröbere Stufen aus dem Import
					var raw: PackedByteArray = l.index_data
					var ix := PackedInt32Array()
					for q in raw.size() / 2: ix.append(raw.decode_u16(q * 2))
					var cnt := ix.size() / 3
					if cnt > m[2].size() * 0.3: m[4] = _tri(ix)
					if cnt > m[2].size() * 0.1: m[5] = _tri(ix)
				_teile[String(mi.name)] = m
			root.free()
	return _teile[id]

static var _cols := {}

## Farben eines Bauteils: Magenta, Cyan und Gelb der Werkstatt werden durch t1..t3 ersetzt
static func colors(id: String, t1: Color, t2: Color, t3: Color) -> PackedColorArray:
	var key := [id, t1.to_rgba32(), t2.to_rgba32(), t3.to_rgba32()]
	if not _cols.has(key):
		if _cols.size() > 500: _cols.clear()
		var c: PackedColorArray = teil(id)[3].duplicate()
		for k in c.size():
			var q := c[k]
			if q.g < 0.03 and absf(q.r - q.b) < 0.03: c[k] = Color(t1.r * q.r, t1.g * q.r, t1.b * q.r, t1.a)
			elif q.r < 0.03 and absf(q.g - q.b) < 0.03: c[k] = Color(t2.r * q.g, t2.g * q.g, t2.b * q.g, t2.a)
			elif q.b < 0.03 and absf(q.r - q.g) < 0.03: c[k] = Color(t3.r * q.r, t3.g * q.r, t3.b * q.r, t3.a)
		_cols[key] = c
	return _cols[key]

## Ausbaustufe 0..4 (Stufe 1-2, 3-4, 5-6, 7-9, 10)
static func tier(l: int) -> int: return 4 if l >= 10 else 3 if l >= 7 else 2 if l >= 5 else 1 if l >= 3 else 0

static func make(id: String, l: int) -> Dictionary:
	var k := Kit.new()
	var o := {"boxes": [], "moves": [], "smoke": [], "signs": []}
	var sz: Vector2 = Empire.LIST[id].size
	var t := tier(l)
	match id:
		"stall": _stall(k, o, l, t)
		"molkerei": _molkerei(k, o, l, t)
		"windrad": _windrad(k, o, l, t)
		"fahrschule": _fahrschule(k, o, l, t)
		"keller": _keller(k, o, l, t)
		"seilbahn": _seilbahn(k, o, l, t)
		"fabrik": _fabrik(k, o, l, t)
		"boerse": _boerse(k, o, l, t)
		"wellness": _wellness(k, o, l, t)
		"bahnhof": _bahnhof(k, o, l, t)
		"labor": _labor(k, o, l, t)
		"roboter": _roboter(k, o, l, t)
		"tempel": _tempel(k, o, l, t)
		"rakete": _rakete(k, o, l, t)
	_ground(k, sz, o.boxes)
	o.mesh = k.done()
	return o

## Pflaster im Schachbrett. Rund um alles, was darauf steht, wird es weich dunkler
static func _ground(k: Kit, sz: Vector2, boxes: Array) -> void:
	k.b(0, 0, 0, sz.x, 0.13, sz.y, Color("b7a684"))
	var nx := maxi(roundi((sz.x - 0.8) / 3.0), 1)
	var nz := maxi(roundi((sz.y - 0.8) / 3.0), 1)
	var dx := (sz.x - 0.8) / nx * 0.5
	var dz := (sz.y - 0.8) / nz * 0.5
	var row := nx * 2 + 1
	var dark := PackedFloat32Array()
	for e in nz * 2 + 1:
		for a in row:
			var x := (a - nx) * dx
			var z := (e - nz) * dz
			var f := 1.0
			for b: Array in boxes:
				var ex: float = absf(x - b[0]) - b[2] * 0.5
				if ex > 2.2: continue
				var ez: float = absf(z - b[1]) - b[3] * 0.5
				if ez > 2.2: continue
				f = minf(f, 0.56 + 0.2 * (maxf(ex, 0.0) + maxf(ez, 0.0)))
			dark.append(f)
	for a in nx:
		for e in nz:
			var col := Color("d6c8a6") if (a + e) % 2 else Color("cbbc98")
			var base := k.v.size()
			for j in 3:
				for i in 3:
					var g := 0.02 if i == 0 else -0.02 if i == 2 else 0.0
					k.v.append(Vector3((a * 2 + i - nx) * dx + g, 0.15, (e * 2 + j - nz) * dz))
					k.n.append(Vector3.UP)
					var f := dark[(e * 2 + j) * row + a * 2 + i]
					k.c.append(Color(col.r * f, col.g * f, col.b * f))
			for q: int in [0, 1, 3, 4]: k.i.append_array([base + q, base + q + 1, base + q + 3, base + q + 1, base + q + 4, base + q + 3])

static func _move(o: Dictionary, k: Kit, kind: String, pos: Vector3, more := {}) -> void:
	var d := {"kind": kind, "mesh": k.done(), "pos": pos}
	d.merge(more)
	o.moves.append(d)

static func _path(o: Dictionary, k: Kit, pts: Array, count: int, speed: float, more := {}) -> void:
	var d := {"kind": "path", "mesh": k.done(), "pts": pts, "n": count, "speed": speed}
	d.merge(more)
	o.moves.append(d)

static func _spins(o: Dictionary, k: Kit, at: Array, turn: float, more := {}) -> void:
	var d := {"kind": "spins", "mesh": k.done(), "at": at, "turn": turn}
	d.merge(more)
	o.moves.append(d)

## Leuchtschild mit Tafel dahinter
static func _sign(k: Kit, o: Dictionary, text: String, x: float, y: float, z: float, h: float, col := Color("fff0a0"), back := Color("2b2140"), glow := Color(1.0, 0.35, 0.5, 0.5)) -> void:
	var w := (text.length() + text.count("M") * 0.35) * h * 0.66 + h * 0.8
	k.b(x, y - h * 0.78, z - 0.2, w + 0.3, h * 1.56, 0.2, glow)
	k.b(x, y - h * 0.68, z - 0.15, w, h * 1.36, 0.24, back)
	o.signs.append({"text": text, "pos": Vector3(x, y, z + 0.06), "h": h, "col": col})

static func _gear(r: float, teeth: int, col: Color) -> Kit:
	var k := Kit.new()
	k.at("zahnrad8" if teeth < 10 else "zahnrad12", 0, 0, 0, Vector3(r, r, 1.0), 0.0, col)
	return k

static func _belt(k: Kit, from: Vector3, to: Vector3, w := 2.0) -> void:
	var len_ := from.distance_to(to)
	var t := Transform3D(Basis.looking_at(to - from), (from + to) * 0.5)
	k.add(prim("box"), t * Transform3D(Basis.from_scale(Vector3(w, 0.3, len_)), Vector3(0, -0.15, 0)), Color("4a4656"))
	for sx: float in [-1.0, 1.0]: k.bt(t * Transform3D(Basis.IDENTITY, Vector3(sx * w * 0.5, -0.05, 0)), Vector3(0.2, 0.5, len_), CHEESE)
	for q in int(len_ / 0.8): k.bt(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.01, (q + 0.5) * 0.8 - len_ * 0.5)), Vector3(w - 0.24, 0.05, 0.14), Color("6a6478"))
	for p: Vector3 in [from, to]: k.part("bandkopf", Transform3D(t.basis * Basis.from_scale(Vector3(w * 0.95, 1.1, 1.1)), p), CHEESE)
	var n := int(len_ / 3.0) + 1
	for i in n + 1:
		var p := from.lerp(to, float(i) / n)
		k.b(p.x, 0, p.z, w * 0.8, p.y - 0.3, 0.25, STEEL.darkened(0.25))

# --- 1 Kuhstall: ein Hotel mit Kuhgesicht, rein geht es über die Zunge ---------
static func _stall(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var w := 9.0 + l * 0.8
	var h := 4.6 + l * 0.75
	var d := 9.0 + l * 0.2
	var rh := 3.2 + l * 0.18
	k.b(0, 0, -1.2, w, h, d, WHITE)
	k.b(0, 0, -1.2, w + 0.3, 0.8, d + 0.3, STONE)
	for i in 7:                              # Kuhflecken
		var sx := -1.0 if i % 2 else 1.0
		k.s(sx * w * 0.5, h * (0.35 + 0.12 * (i % 4)), -1.2 + (i - 3) * d * 0.13, 1.1 + 0.2 * (i % 3), DARK, Vector3(0.12, 1, 0.9))
		k.s((i - 3) * w * 0.15, h * (0.4 + 0.13 * (i % 4)), -1.2 - d * 0.5, 1.0 + 0.2 * (i % 3), DARK, Vector3(1, 0.8, 0.1))
	k.roof(0, h, -1.2, w + 1.6, rh, d + 1.6, RED, 0.0, true)
	k.roof(0, h - 0.35, -1.2, w + 2.0, rh, d + 1.0, CREAM)
	var z := -1.2 + d * 0.5
	var q := 0.85 + l * 0.055               # Kuhkopf
	var y := h * 0.62 + 0.8
	z += 1.2                                 # Kopf vor das Dach
	k.b(0, 0, z - 0.9, 3.4 * q, 2.9 * q, 0.4, DARK)
	k.at("kuhkopf", 0, y, z + 0.3, Vector3.ONE * q, 0.0, GOLD if t >= 4 else Color("efdcae"))
	k.at("zunge", 0, 0, z, Vector3(q, 1, 1))
	for sx: float in [-1.0, 1.0]: k.win(Vector3(sx * w * 0.4, 1.7, -1.2 + d * 0.5), 0.0, 1.0, 1.4, LIT, false, RED)
	k.side_wins(w * 0.5, 1.6, -1.2, 4, 1 + int(h > 7.0), d * 0.22, 3.0, 1.0, 1.4, RED)
	o.boxes.append([0, -1.2, w, d, h])
	var tail := Kit.new()
	tail.cy(0, -3.6, 0, 0.2, 0.28, 3.6, WHITE)
	tail.s(0, -3.8, 0, 0.7, DARK, Vector3(0.8, 1.2, 0.8))
	_move(o, tail, "swing", Vector3(0, h * 0.9, -1.4 - d * 0.5), {"axis": Vector3.BACK, "amp": 0.6, "speed": 3.0})
	var bell := Kit.new()
	bell.at("glocke", 0, 0, 0, Vector3.ONE * 1.15 * q)
	_move(o, bell, "swing", Vector3(0, y - 2.45 * q, z + 1.8 * q), {"axis": Vector3.BACK, "amp": 0.45, "speed": 2.2})
	for i in mini(l, 6): k.at("heu", -10.5 + (i % 2) * 1.75, 0.1, 5.5 - (i / 2) * 2.0)
	if t >= 1:                               # Euter-Tank
		var ex := 9.7
		k.at("euter", ex, 0, 5.2)
		o.boxes.append([ex, 5.2, 3.2, 3.2, 4])
	if t >= 2:
		_sign(k, o, "KUHOTEL", 0, h + rh + 1.2, z - 0.8, 1.7)
		for sx: float in [-1.0, 1.0]: k.b(sx * 3.0, h, z - 1.2, 0.3, rh + 1.0, 0.3, STEEL)
	if t >= 3:
		for sx: float in [-1.0, 1.0]:
			var tx := sx * (w * 0.5 - 0.3)
			var tz := -1.6 - d * 0.35
			k.cy(tx, 0, tz, 2.1, 2.0, h + 4.0, CREAM)
			k.at("kegeldach", tx, h + 4.0, tz, Vector3(2.7, 3.6, 2.7), 0.0, RED)
			k.flag(tx, h + 7.2, tz, 2.2, CHEESE)
			for i in 3: k.win(Vector3(tx, 2.6 + i * h * 0.42, tz + 2.02), 0.0, 1.0, 1.0, LIT, true)
	if t >= 4: k.crown(0, y + 3.1 * q, z + 0.4, 1.4)

# --- 2 Molkerei: Riesenflaschen, eine Kanne kippt ständig -----------------------
static func _bottle(k: Kit, x: float, z: float, r: float, h: float, cap: Color) -> void:
	k.at("flasche", x, 0.1, z, Vector3(r, h / 3.7, r), 0.0, cap)

static func _molkerei(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 4.0 + l * 0.35
	k.b(1.5, 0, 0.5, 12.0, h, 8.5, Color("7cc4ec"))
	k.b(1.5, h * 0.45, 0.5, 12.15, 0.7, 8.65, WHITE)
	k.b(1.5, h, 0.5, 12.8, 0.7, 9.3, WHITE)
	k.wins(1.5, h * 0.62, 4.8, 4, 1, 2.7, 2, 1.5, 1.2, true)
	k.door(1.5, 0.1, 4.75, 2.0, 2.3, BLUE)
	o.boxes.append([1.5, 0.5, 12, 8.5, h])
	var cols := [BLUE, RED, GREEN, Color("8e5ad0"), Color("f08a2a")]
	var pos := [Vector2(-7.6, -1.6), Vector2(9.0, -5.0), Vector2(-3.2, -5.7), Vector2(3.6, -5.7), Vector2(-9.0, -6.0)]
	var bh := 9.0 + l * 0.9
	for i in 1 + t:                          # Flaschen-Silos
		var r := 2.0 if i else 2.6
		var hh := bh * (1.0 if i == 0 else 0.62 + 0.09 * i)
		_bottle(k, pos[i].x, pos[i].y, r if i < 4 else 1.6, hh, cols[i])
		o.boxes.append([pos[i].x, pos[i].y, r * 1.8, r * 1.8, 9])
	k.pipe([Vector3(-7.6, h * 0.9, -1.6), Vector3(-7.6, h + 2.2, -1.0), Vector3(-3.0, h + 2.2, -1.0), Vector3(-3.0, h, -1.0)], 0.24, [STEEL])
	var jug := Kit.new()                     # Kanne kippt und gießt
	jug.at("kanne", 0, 0, 0)
	k.b(0.2, h + 0.7, 2.0, 0.4, 2.4, 0.4, STEEL.darkened(0.3))
	_move(o, jug, "tip", Vector3(0.2, h + 3.4, 2.0), {"axis": Vector3.BACK, "amp": -1.25, "speed": 0.9})
	k.cy(4.2, h + 0.7, 2.0, 1.4, 2.2, 1.5, RED, Vector3.ZERO, 20)         # Trichter
	k.cy(4.2, h + 2.12, 2.0, 2.0, 2.0, 0.12, WHITE, Vector3.ZERO, 20)
	var a := Vector3(-10.4, 1.1, 6.3)        # Band mit Flaschen
	var e := Vector3(-1.0, 1.1, 6.3)
	_belt(k, a, e, 1.5)
	o.boxes.append([-5.7, 6.3, 9.4, 1.8, 1.2])
	var fl := Kit.new()
	fl.cy(0, 0, 0, 0.38, 0.38, 0.9, WHITE, Vector3.ZERO, 10)
	fl.cy(0, 0.9, 0, 0.38, 0.17, 0.3, WHITE, Vector3.ZERO, 10)
	fl.cy(0, 1.2, 0, 0.2, 0.2, 0.25, BLUE, Vector3.ZERO, 10)
	_path(o, fl, [e, a], 4 + l / 3, 1.6)
	for i in mini(l, 9): k.at("milchkanne", 5.0 + (i % 5) * 1.25, 0.1, 6.6 - (i / 5) * 1.1, Vector3.ONE, i * 37.0, [STEEL, WHITE][i % 2])
	if t >= 1: _sign(k, o, "MUH & CO", 1.5, h + 0.1, 5.4, 1.15, Color("ffffff"), Color("1f5fa8"), LIT)
	if t >= 2:
		o.smoke.append({"pos": Vector3(6.4, h + 4.6, -1.5), "col": Color("ffffff"), "size": 1.0})
		k.cy(6.4, h + 0.6, -1.5, 0.7, 0.55, 3.6, RED)
	if t >= 3:                               # Milchfontäne auf dem Dach
		k.cy(1.0, h + 0.7, -2.0, 2.0, 2.2, 0.7, STONE, Vector3.ZERO, 20)
		k.cy(1.0, h + 1.3, -2.0, 1.9, 1.9, 0.12, WHITE, Vector3.ZERO, 20)
		o.smoke.append({"pos": Vector3(1.0, h + 2.0, -2.0), "col": Color("ffffff"), "size": 0.45, "up": 7.0, "rate": 5.0, "fall": true})
	if t >= 4:
		k.crown(-7.6, bh, -1.6, 1.9)
		k.hedge(10.6, 7.6)

# --- 3 Windrad: Mühle mit Oma Resis Pustebacken, Flügel aus Käseecken ----------
static func _blades(n: int, r: float) -> Kit:
	var q := Kit.new()
	q.cy(0, 0, 0, r * 0.11, r * 0.08, 0.7, RED, Vector3(90, 0, 0))
	q.s(0, 0, 0.4, r * 0.06, GOLD)
	for i in n:
		var tr := Meshes.xf(Vector3.ZERO, Vector3(0, 0, i * 360.0 / n))
		if r > 2.0: q.part("fluegel", tr * Transform3D(Basis.from_scale(Vector3.ONE * r), Vector3.ZERO))
		else:
			q.add(prim("prism"), tr * Meshes.xf(Vector3(0, r * 0.58, 0), Vector3(0, 0, 180), Vector3(r * 0.42, r * 0.85, 0.35)), CHEESE)
			q.add(prim("box"), tr * Meshes.xf(Vector3(0, r * 1.0, 0), Vector3.ZERO, Vector3(r * 0.46, 0.28, 0.45)), RIND)
	return q

static func _windrad(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 8.0 + l * 1.25
	k.wheel(0, 0.9, 0, 4.4, 1.7)
	k.cy(0, 1.7, 0, 3.0, 2.0, h, CREAM, Vector3.ZERO, 20)
	for i in 1 + l / 3: k.cy(0, 2.6 + i * h * 0.24, 0, 3.0 - i * 0.24, 2.9 - i * 0.24, h * 0.09, [BLUE, RED, GREEN, CHEESE][i], Vector3.ZERO, 20)
	var y := h + 1.7
	k.at("oma", 0, y, 0)
	k.door(0, 0.1, 4.25, 1.6, 2.6)
	k.wins(0, 4.2, 2.6, 1, 1, 1, 1, 1.0, 1.0, true)
	o.boxes.append([0, 0, 7.4, 7.4, 6])
	_move(o, _blades(4 if t < 2 else 6 if t < 4 else 8, 4.8 + l * 0.34), "spin", Vector3(0, y + 0.2, 4.0), {"axis": Vector3.BACK, "speed": 0.7 + l * 0.12})
	if t >= 1:                               # kleine Kinder-Windräder
		var at := []
		for i in mini(t * 2, 6):
			var p := Vector3([-5.4, 5.4][i % 2], 4.5 + (i % 3), [4.6, -5.0, 0.0][i / 2])
			k.cy(p.x, 0, p.z, 0.4, 0.22, p.y, WHITE, Vector3.ZERO, 10)
			k.s(p.x, p.y, p.z, 0.42, RED)
			at.append(p + Vector3(0, 0, 0.5))
		_spins(o, _blades(3, 1.7), at, 3.0)
	if t >= 2:                               # Balkon
		k.cy(0, h * 0.42, 0, 3.6, 3.6, 0.3, WOOD, Vector3.ZERO, 20)
		k.ring(0, h * 0.42 + 1.1, 0, 3.5, 0.1, WHITE)
		for i in 12: k.b(cos(i * TAU / 12) * 3.5, h * 0.42 + 0.2, sin(i * TAU / 12) * 3.5, 0.12, 1.0, 0.12, WHITE)
	if t >= 3: _sign(k, o, "PUUUST!", 0, 2.6, 5.0, 0.8, Color("ffffff"), RED, LIT)
	if t >= 4: k.crown(0, y + 5.1, -0.7, 1.2)

# --- 4 Fahrschule: Roboterkopf mit L-Schild, Rundkurs mit Käsewagen ---------------
static func _fahrschule(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 4.5 + l * 0.35
	var neon := Color(0.25, 0.95, 1.0, 0.5)
	k.b(0, 0.05, 1.0, 24.5, 0.14, 15.0, Color("5a5866"))                 # Asphalt
	k.b(0, 0.05, 1.2, 14.0, 0.3, 6.6, Color("7cc060"))
	for i in 14:
		var a := i * TAU / 14
		k.b(cos(a) * 9.6, 0.2, 1.2 + sin(a) * 5.4, 1.0, 0.03, 0.25, WHITE)
	k.at("fahrkopf", 0, 0.2, 0, Vector3(1, h / 6.0, 1))
	k.door(0, 0.2, 2.95, 1.7, 1.5, Color("6e4bb0"))
	o.boxes.append([0, 0, 8, 5.8, h])
	k.b(0, h + 0.3, 0, 8.4, 0.35, 6.4, DARK)
	k.at("lschild", 0, h + 0.6, 0)
	for i in 6 + l:                                                         # Hütchen
		var a := i * 2.399
		var p := Vector2(cos(a) * 6.3, 1.2 + sin(a) * 2.9)
		if absf(p.x) > 4.8: k.at("huetchen", p.x, 0.3, p.y, Vector3.ONE, i * 31.0)
	var car := Kit.new()
	car.at("fahrauto", 0, 0, 0)
	var pts := []
	for i in 25: pts.append(Vector3(cos(i * TAU / 24) * 9.8, 0.15, 1.2 + sin(i * TAU / 24) * 5.6))
	_path(o, car, pts, 1 + int(l * 0.6), 5.0 + l * 0.3, {"wob": 0.25})
	k.b(11.2, 0, 8.3, 0.25, 3.2, 0.25, DARK)                                 # Ampel zeigt alles gleichzeitig
	k.b(11.2, 3.0, 8.3, 0.9, 2.5, 0.7, DARK)
	for i in 3: k.s(11.2, 3.5 + i * 0.75, 8.7, 0.28, [Color(0.2, 1, 0.3, 0.5), Color(1, 0.8, 0.1, 0.5), Color(1, 0.2, 0.15, 0.5)][i])
	if t >= 1:
		_sign(k, o, "KI-FAHRSCHULE", 0, h + 5.0, 0.3, 1.1, Color("9ff4ff"), Color("182238"), Color(0.2, 0.9, 1.0, 0.5))
		for sx: float in [-3.0, 3.0]: k.b(sx, h + 0.5, 0, 0.25, 3.8, 0.25, STEEL)
	if t >= 2:                                                               # Looping
		k.ring(-10.0, 4.6, -6.6, 4.0, 0.36, Color("ff5a7a"), Vector3(90, 0, 0))
		k.b(-10.0, 0, -6.6, 3.5, 0.9, 1.6, STEEL)
		var lp := []
		for i in 25: lp.append(Vector3(-10.0 + sin(i * TAU / 24) * 3.3, 4.6 - cos(i * TAU / 24) * 3.3, -6.6))
		var ball := Kit.new()
		ball.wheel(0, 0, 0, 0.8, 0.7, Vector3(90, 0, 0))
		_path(o, ball, lp, 1 + t / 2, 9.0)
		o.boxes.append([-10.0, -6.6, 3.5, 1.6, 6])
	if t >= 3:                                                               # Tower
		var th := 9.0 + l * 0.5
		k.cy(10.6, 0, -6.4, 1.5, 1.1, th, WHITE)
		k.cy(10.6, th, -6.4, 1.6, 2.6, 1.6, Color(0.4, 0.85, 1.0, 0.6))
		k.at("kegeldach", 10.6, th + 1.6, -6.4, Vector3(2.9, 1.3, 2.9), 0.0, RED)
		k.flag(10.6, th + 2.3, -6.4, 2.5, CHEESE)
		o.boxes.append([10.6, -6.4, 2.8, 2.8, 9])
		for sx: float in [-2.6, 2.6]:
			k.cy(sx, h + 0.6, -1.6, 0.14, 0.1, 7.5, STEEL, Vector3.ZERO, 6)
			k.s(sx, h + 8.2, -1.6, 0.55, Color(1, 0.2, 0.2, 0.5))
	if t >= 4:
		for i in 16:
			for j in 2: k.b(-7.5 + i, 0.2, 7.0 + j * 0.8, 1.0, 0.03, 0.8, WHITE if (i + j) % 2 else DARK)
		k.wheel(0, h + 8.6, 0, 2.2, 1.0, Vector3(90, 0, 0), GOLD, CHEESE)

# --- 5 Reifekeller: Käselaib-Gewölbe mit Riesennase und Wäscheklammer ----------
static func _keller(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var n := 1 if t < 1 else 2 if t < 3 else 3
	var r := 5.0 + l * 0.12 if n < 3 else 4.1
	var z := 5.6
	for i in n:
		var x := (i - (n - 1) * 0.5) * (r * 2.0 + 0.2)
		k.wheel(x, 0.6, -2.0, r, 14.0, Vector3(90, 0, 0), Color("c98a4a"), CHEESE)
		k.at("tresor", x, r * 0.42, z - 0.4, Vector3(r * 0.45, r * 0.45, 3.0))
		for j in 5: k.ring(x, 0.6, -7.5 + j * 2.8, r * 1.01, 0.18, Color("a86a34"), Vector3(90, 0, 0))
		o.boxes.append([x, -2.0, r * 1.9, 14.5, r])
	var hw := Kit.new()                                                      # Tresorräder
	hw.at("tresorrad", 0, 0, 0, Vector3(r * 0.2, r * 0.2, 1.0))
	_spins(o, hw, range(n).map(func(i: int) -> Vector3: return Vector3((i - (n - 1) * 0.5) * (r * 2.0 + 0.2), r * 0.42, z + 0.7)), 0.8)
	var ny := r + 0.4                                                        # die Nase
	var q := 0.8 + l * 0.05
	k.at("nase", 0, ny, 2.6 - 1.9 * q, Vector3.ONE * q)
	for i in 1 + t:
		o.smoke.append({"pos": Vector3((i - t * 0.5) * 3.0, r + 2.2, -6.0), "col": Color("a8e05a"), "size": 0.9 + 0.12 * t})
		k.cy((i - t * 0.5) * 3.0, r - 2.6, -6.0, 0.6, 0.5, 4.6, WOOD)
	for i in mini(l * 2, 16):                                                # Laibstapel vor der Tür
		k.wheel((-1.0 if i % 2 else 1.0) * (11.0 - float((i / 2) % 2) * 0.4), 0.45 + (i / 2) * 0.62, 8.7, 0.95, 0.56)
	if t >= 2: _sign(k, o, "MÜFFELKELLER", 0, r * 0.42 + r * 0.8, z + 0.8, 1.05, Color("d8ff9a"), Color("2c3a1c"), Color(0.6, 1.0, 0.3, 0.5))
	if t >= 3:
		for sx: float in [-1.0, 1.0]:                                        # Turm aus Laiben
			for i in l - 2: k.wheel(sx * 11.0, 0.6 + i * 1.25, -8.8, 1.7 - i * 0.07, 1.15)
			o.boxes.append([sx * 11.0, -8.8, 3, 3, 6])
	if t >= 4:
		for sx: float in [-1.0, 1.0]: k.wheel(sx * 11.0, 11.8, -8.8, 1.5, 0.8, Vector3(90, 0, 0), GOLD, CHEESE)
		k.crown(0, ny + 5.4 * q, 1.4, 1.1)

# --- 6 Seilbahn: ab Stufe 5 geht das Seil quer über die Dächer zur Bergstation -----
static func _seilbahn(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 5.0 + l * 0.35
	var green := Color("3f9a78")
	k.b(0, 0, 6.0, 11.0, h, 9.0, Color("b8743f"))
	k.b(0, 0, 6.0, 11.3, 1.3, 9.3, STONE)
	for i in 6: k.b(-4.8 + i * 1.92, 0, 10.55, 0.28, h, 0.16, Color("7a4426"))
	k.wins(0, h * 0.5 + 0.2, 10.55, 3, 1, 3.4, 2, 1.5, 1.3, false, green)
	k.door(0, 0.1, 10.55, 2.0, 2.2)
	k.side_wins(5.5, h * 0.5, 6.0, 3, 1, 2.8, 1, 1.1, 1.3, green)
	k.roof(0, h, 6.0, 14.0, 3.6, 11.0, green, 0.0, true)
	k.roof(0, h - 0.3, 6.0, 14.4, 3.6, 10.6, CREAM)
	k.wheel(0, h + 1.4, 11.5, 0.9, 0.3, Vector3(90, 0, 0))
	o.boxes.append([0, 6, 11, 9, h])
	var big := t >= 2
	var a := Vector3(0, h + 5.2, 1.5)
	var e := Vector3(0, 12.0 + l, -11.0)
	if big:
		a = Vector3(0, 24.0 + l, -5.0)
		e = Vector3(-80.0, 19.0, -5.0)                                       # zur Bergstation am Hang
		for sx: float in [-1.0, 1.0]:                                          # Turm
			for sz: float in [-1.0, 1.0]:
				k.pipe([Vector3(sx * 3.4, 0, a.z + sz * 3.4), Vector3(sx * 1.9, a.y, a.z + sz * 1.9)], 0.45, [RED if t < 4 else GOLD])
				k.b(sx * 3.0, a.y, a.z + sz * 2.4, 0.3, 2.7, 0.3, WHITE)
		for i in 5:
			var ww := 6.6 - i * 0.6
			k.b(0, 3.0 + i * a.y * 0.18, a.z, ww, 0.4, ww, WHITE)
		k.b(0, a.y - 0.8, a.z, 7.0, 0.8, 6.0, STEEL.darkened(0.2))
		k.roof(0, a.y + 2.6, a.z, 9.0, 2.8, 7.5, green, 0.0, true)
		k.b(e.x - 4.0, 0, e.z, 9.0, 20.5, 9.0, STONE)                          # Bergstation
		k.b(e.x + 0.2, 16.5, e.z, 1.0, 3.6, 5.5, DARK)
		k.roof(e.x - 4.0, 20.5, e.z, 11.0, 4.0, 11.0, RED, 0.0, true)
		k.wins(e.x - 4.0, 13.0, e.z + 4.5, 3, 2, 2.6, 2.8, 1.4, 1.5)
		k.flag(e.x - 4.0, 24.0, e.z, 4.0, CHEESE)
		o.boxes.append([0, a.z, 7.0, 7.0, 9])
	else:
		for sx: float in [-1.0, 1.0]: k.pipe([Vector3(sx * 2.2, 0, -11), Vector3(sx * 1.2, e.y, -11)], 0.4, [RED])
		k.b(0, e.y - 0.3, -11.0, 5.0, 0.6, 1.0, STEEL)
		k.b(0, h + 2, 1.5, 0.6, 3.2, 0.6, STEEL)
		k.b(0, a.y - 0.2, 1.5, 4.0, 0.4, 0.6, STEEL)
		o.boxes.append([0, -11, 5, 1.6, 6])
	var side := Vector3(0, 0, 1.6) if big else Vector3(1.6, 0, 0)
	var sag := 4.0 if big else 1.0
	var pts := []
	for i in 13: pts.append(a.lerp(e, i / 12.0) + side - Vector3(0, sin(i / 12.0 * PI) * sag, 0))
	for i in 13: pts.append(e.lerp(a, i / 12.0) - side - Vector3(0, sin(i / 12.0 * PI) * sag, 0))
	pts.append(pts[0])
	k.pipe(pts, 0.09, [DARK], 6)
	var g := Kit.new()                                                       # Gondel: Käselaib mit Mäusen
	g.at("gondel", 0, 0, 0)
	for sx: float in [-0.4, 0.4]:
		g.s(sx, -1.35, signf(sx) * 0.4, 0.34, Color("8d8894"), Vector3.ONE, 8)
		for ex: float in [-0.2, 0.2]: g.s(sx + ex, -1.05, signf(sx) * 0.4, 0.2, PINK, Vector3(1, 1, 0.4), 6)
	_path(o, g, pts, 2 + l if big else l, 5.0 if big else 2.5, {"swing": true})
	var wh := Kit.new()
	wh.at("seilrad", 0, 0, 0)
	_move(o, wh, "spin", a + Vector3(0, 0.1, 0), {"axis": Vector3.UP, "speed": 2.0})
	if t >= 1: _sign(k, o, "KÄSE-LIFT", 0, h + 0.2, 11.9, 1.2, Color("ffffff"), Color("1f5a46"), LIT)
	if t >= 3:
		for sx: float in [-1.0, 1.0]:
			k.b(sx * 6.5, 0, 5.0, 2.2, h + 2.0, 6.0, Color("e8a04a"))
			k.roof(sx * 6.5, h + 2.0, 5.0, 3.0, 2.0, 7.0, green, 0.0, true)
			k.win(Vector3(sx * 6.5, h * 0.6, 8.0), 0.0, 1.0, 1.5, LIT)
			o.boxes.append([sx * 6.5, 5, 2.2, 6, h])
	if t >= 4: k.wheel(0, a.y + 7.4, a.z, 2.2, 1.0, Vector3(90, 0, 0), GOLD, CHEESE)

# --- 7 Käsefabrik: Zahnräder, Schornsteine, Band raus zur Straße ---------------
static func _fabrik(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 6.0 + l * 0.5
	var brick := Color("c0563c")
	k.b(0, 0, -2.5, 23.0, h, 15.0, brick)
	k.b(0, 0, -2.5, 23.4, 1.2, 15.4, STONE)
	k.b(0, h - 0.5, -2.5, 23.5, 0.6, 15.5, CREAM)
	var nr := 4 + t / 2
	var rw := 23.0 / nr
	for i in nr:                                                             # Sägezahndach
		var x := -11.5 + rw * (i + 0.5)
		k.b(x - rw * 0.45, h, -2.5, 0.4, 2.8, 14.4, LIT)
		k.b(x + 0.1, h + 1.35, -2.5, Vector2(rw, 2.7).length(), 0.4, 14.8, CHEESE, Vector3(0, 0, -rad_to_deg(atan2(2.7, rw))))
	k.side_wins(11.5, h * 0.4, -2.5, 4, 1, 3.4, 1, 1.8, 2.0)
	o.boxes.append([0, -2.5, 23, 15, h])
	for i in 1 + int(l * 0.6):                                               # Schornsteine, geringelt
		var x := -9.5 + i * 3.4
		var ch := h + 6.0 + (i % 3) * 1.8 + l * 0.35
		k.cy(x, 0, -8.6, 1.25, 0.85, ch, brick.lightened(0.12))
		for j in 3: k.cy(x, ch * (0.62 + j * 0.13), -8.6, 1.14 - j * 0.07, 1.1 - j * 0.07, ch * 0.05, WHITE)
		k.ring(x, ch, -8.6, 0.95, 0.24, DARK)
		o.smoke.append({"pos": Vector3(x, ch + 0.4, -8.6), "col": [Color("ffffff"), Color("ffe08a"), Color("ffc0d0")][i % 3], "size": 1.25})
	for i in mini(1 + t, 4):                                                 # Zahnräder an der Front
		var r: float = [2.4, 1.7, 1.35, 1.9][i]
		var p: Vector3 = [Vector3(-7.4, h * 0.45, 5.5), Vector3(-3.05, h * 0.45 + 1.0, 5.5), Vector3(-10.0, h * 0.45 + 3.2, 5.6), Vector3(9.2, h * 0.5, 5.5)][i]
		_move(o, _gear(r, int(r * 5.0), [CHEESE, STEEL, RED, Color("7cc4ec")][i]), "spin", p, {"axis": Vector3.BACK, "speed": 2.2 / r * (1 if i % 2 else -1)})
	k.at("maultor", 3.5, 0, 5.0)                                              # das Tor schluckt Milch und spuckt Käse
	var a := Vector3(3.5, 1.0, 5.0)
	var e := Vector3(3.5, 1.0, 11.3)
	_belt(k, a, e, 2.0)
	o.boxes.append([3.5, 8.2, 2.4, 6.0, 1.2])
	var laib := Kit.new()
	laib.wheel(0, 0.32, 0, 0.75, 0.55)
	_path(o, laib, [a, e], 3 + t / 2, 1.5)
	for sx: float in [-1.0, 1.0]: k.b(3.5 + sx * 1.6, 0, 7.6, 0.4, 3.6, 0.6, RED)    # Stempel
	k.b(3.5, 3.4, 7.6, 3.8, 0.6, 1.0, RED)
	k.b(3.5, 3.98, 7.6, 4.0, 0.16, 1.15, GOLD)
	var st := Kit.new()
	st.at("stempel_gross", 0, 0, 0)
	_move(o, st, "stamp", Vector3(3.5, 1.72, 7.6), {"amp": 0.95, "speed": 2.4})
	if t >= 1: _sign(k, o, "KÄSEWERK", 3.4, h + 0.7, 5.6, 1.5, Color("fff0a0"), Color("3a2030"), Color(1.0, 0.5, 0.2, 0.5))
	if t >= 2:                                                               # Rohre und Fondue-Tank
		k.at("fonduetank", 11.3, 0.1, 8.6)
		k.pipe([Vector3(11.3, 6.0, 8.6), Vector3(11.3, 7.4, 8.0), Vector3(11.0, 7.4, 4.0), Vector3(11.0, h, 3.0)], 0.35, [STEEL])
		o.boxes.append([11.3, 8.6, 3.4, 3.4, 5])
	if t >= 3:                                                               # Riesenlaib auf dem Dach
		k.cy(5.0, h + 1.0, -2.0, 2.6, 2.0, 2.8, STEEL.darkened(0.2))
		var wh := Kit.new()
		wh.wheel(0, 0, 0, 4.2, 2.0, Vector3(90, 0, 0))
		_move(o, wh, "spin", Vector3(5.0, h + 7.6, -2.0), {"axis": Vector3.UP, "speed": 0.6})
		k.b(-6, h, -2.0, 8.0, 5.5, 8.0, brick.lightened(0.08))
		k.wins(-6, h + 1.8, 2.05, 3, 1, 2.4, 2, 1.4, 1.8)
		k.b(-6, h + 5.5, -2.0, 8.6, 0.6, 8.6, CREAM)
	if t >= 4:
		k.ring(5.0, h + 7.6, -2.0, 5.4, 0.22, GOLD, Vector3(70, 0, 20))
		k.hedge(13.4, 11.4)

# --- 8 Börse: Säulen, Glastürme mit Käsedach, Kurspfeil, Laufband --------------------
static func _boerse(k: Kit, o: Dictionary, l: int, t: int) -> void:
	for i in 4: k.b(0, i * 0.35, 1.0, 22.0 - i, 0.36, 17.0 - i * 1.4, WHITE.darkened(0.03 * (3 - i)))
	k.b(0, 1.4, -1.5, 18.0, 6.0, 9.5, Color("efe4cc"))
	for i in 7:
		k.at("saeule", -8.1 + i * 2.7, 1.4, 5.2, Vector3(0.95, 1.035, 0.95), 0.0, CHEESE)
	k.b(0, 7.0, 1.4, 19.0, 0.8, 9.6, WHITE)
	k.roof(0, 7.8, 1.4, 19.6, 3.4, 9.8, CREAM)
	k.wheel(0, 9.0, 6.3, 1.15, 0.4, Vector3(90, 0, 0))
	k.door(0, 1.4, 3.25, 2.6, 3.7, Color("5a3a6a"))
	for sx: float in [-1.0, 1.0]: k.wins(sx * 5.4, 3.0, 3.25, 2, 1, 2.7, 1, 1.2, 2.0)
	o.boxes.append([0, 0.2, 19, 12, 7])
	var top := 11.2 + l * 1.9
	for i in 1 + t:                                                          # Türme
		var th := (9.0 + l * 1.9) * (1.0 - 0.15 * i)
		var x: float = [0.0, -6.4, 6.4, -11.4, 11.4][i]
		var w: float = [6.0, 5.4, 5.4, 4.0, 4.0][i]
		var g: Color = [Color("4aa0d8"), Color("5ab8c8"), Color("7a8ae0"), Color("4ab890"), Color("d87aa8")][i]
		var z := -8.0
		k.b(x, 0, z, w, th, w, g)
		for j in int(th / 1.9): k.b(x, 1.4 + j * 1.9, z, w + 0.12, 0.8, w + 0.12, LIT if (j * 3 + i) % 4 else g.lightened(0.35))
		for sx: float in [-1.0, 1.0]: k.b(x + sx * w * 0.5, 0, z + w * 0.5, 0.35, th, 0.35, WHITE)
		k.b(x, th, z, w + 0.8, 0.5, w + 0.8, RIND)                             # Käsedach
		k.b(x, th + 0.5, z, w + 0.4, 1.7, w + 0.4, CHEESE)
		for j in 5: k.s(x + (j - 2) * w * 0.19, th + 1.0 + (j % 2) * 0.7, z + w * 0.5 + 0.2, 0.36 + 0.1 * (j % 3), HOLE, Vector3(1, 1, 0.25), 8)
		o.boxes.append([x, z, w, w, 9])
	var coin := Kit.new()
	coin.at("muenze", 0, 0, 0)
	_move(o, coin, "spin", Vector3(0, top + 2.4, -8.0), {"axis": Vector3.UP, "speed": 1.6})
	var neon := Color(0.25, 1.0, 0.4, 0.6)                                      # Kurspfeil: Zacken nach oben
	var pp := [Vector2(-9.5, 9.0), Vector2(-5.5, 11.5 + l * 0.25), Vector2(-2.5, 10.4), Vector2(2.5, 13.4 + l * 0.6), Vector2(5.0, 12.0 + l * 0.4), Vector2(9.8, 14.0 + l * 1.0)]
	for i in 5:
		var d: Vector2 = pp[i + 1] - pp[i]
		k.b((pp[i].x + pp[i + 1].x) * 0.5, (pp[i].y + pp[i + 1].y) * 0.5, -3.2, d.length() + 0.5, 0.75, 0.6, neon, Vector3(0, 0, rad_to_deg(d.angle())))
	var last: Vector2 = (pp[5] - pp[4]).normalized()
	k.add(prim("prism"), Meshes.xf(Vector3(pp[5].x + last.x * 0.8, pp[5].y + last.y * 0.8, -3.2), Vector3(0, 0, rad_to_deg(last.angle()) - 90), Vector3(2.6, 2.2, 0.7)), neon)
	for i in 3: k.b([-7.5, 0.0, 7.4][i], 7.8, -3.2, 0.25, [2.4, 4.0, 5.5 + l * 0.7][i], 0.25, STEEL)
	k.b(0, 7.05, 6.32, 18.6, 0.95, 0.24, Color("141020"))                    # Laufband
	o.signs.append({"text": "GOUDA +12 %   CAMEMBERT LÄUFT DAVON   EMMENTALER: LÖCHER IN DER BILANZ   RACLETTE HEISS   FETA BRÖCKELT   ", "pos": Vector3(0, 7.5, 6.48), "h": 0.72, "col": Color("8dff9a"), "scroll": 34})
	if t >= 1:                                                                # goldene Börsenkuh
		k.b(-8.6, 0, 10.0, 3.4, 1.3, 3.0, STONE)
		k.at("boersenkuh", -8.6, 1.3, 9.9, Vector3.ONE * 1.15, 40.0)
		o.boxes.append([-8.6, 10.0, 3.4, 3.0, 3])
	if t >= 2:
		for sx: float in [-1.0, 1.0]: k.flag(sx * 9.4, 7.8, 5.4, 4.0, Color(0.25, 0.9, 0.4))
	if t >= 3:                                                                # Fonduebrunnen
		k.cy(8.6, 0, 9.8, 1.9, 2.1, 0.9, STONE, Vector3.ZERO, 20)
		k.cy(8.6, 0.85, 9.8, 1.8, 1.8, 0.12, LIT, Vector3.ZERO, 20)
		k.cy(8.6, 0.8, 9.8, 0.4, 0.3, 1.6, STONE)
		o.boxes.append([8.6, 9.8, 3.6, 3.6, 1.2])
		o.smoke.append({"pos": Vector3(8.6, 2.6, 9.8), "col": Color("ffd84a"), "size": 0.4, "up": 6.0, "rate": 5.0, "fall": true})
	if t >= 4: k.ring(0, top + 2.4, -8.0, 3.4, 0.2, GOLD, Vector3(75, 0, 0))

# --- 9 Kuh-Wellness: Badehaus, Schlammbecken, Riesenkuh in der Wanne -------------
static func _wellness(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var water := Color("4ac4e8")
	k.b(0, 0.02, 0, 55.0, 0.16, 21.0, Color("e0c890"))
	for i in 2 + int(l * 0.4):                                                # Becken
		var x := -23.0 + i * 6.8
		var z := 6.0
		k.cy(x, 0, z, 2.9, 2.9, 0.75, STONE, Vector3.ZERO, 22)
		k.cy(x, 0.1, z, 2.5, 2.5, 0.72, [Color("8a5a34"), water, Color("ff9ac8"), Color("9adf6a"), CHEESE, Color("b08af0")][i], Vector3.ZERO, 22)
		k.cow(x + 0.3, -0.35, z, 1.15, i * 47.0 - 40.0, true)
		if i % 2 == 0: o.smoke.append({"pos": Vector3(x, 1.4, z), "col": Color("ffffff"), "size": 0.5, "rate": 0.6})
		o.boxes.append([x, z, 4.4, 4.4, 1.2])
	var fl := 1 + t                                                           # Badehaus mit geschwungenen Dächern
	for i in fl:
		var w := 13.0 - i * 1.7
		var d := 9.8 - i * 0.8
		var y := i * 3.7
		k.b(-15.0, y, -5.5, w - 2.0, 3.0, d - 2.3, Color("fff0dc") if i % 2 == 0 else Color("ffd9d2"))
		k.wins(-15.0, y + 0.9, -5.5 + (d - 2.3) * 0.5, maxi(5 - i, 1), 1, 1.9, 1, 1.0, 1.3)
		k.at("pagode", -15.0, y + 2.85, -5.5, Vector3(w * 0.52, 2.0, d * 0.53), 0.0, Color("e0567e"))
	k.cy(-15.0, fl * 3.7, -5.5, 0.5, 0.05, 2.2, GOLD)
	k.door(-15.0, 0.1, -1.8, 1.9, 2.3)
	o.boxes.append([-15, -5.5, 11.5, 7.5, 4])
	var q := 1.3 + l * 0.05                                                   # Riesenkuh in der Wanne
	var bx := 12.0
	var bz := -3.2
	k.at("wanne", bx, 0, bz, Vector3.ONE * q)
	o.boxes.append([bx, bz, 6.6 * q, 6.6 * q, 2.7 * q])
	var c := Kit.new()                                                        # Kopf wippt entspannt
	c.at("badekopf", 0, 0, 0, Vector3.ONE * q)
	_move(o, c, "bob", Vector3(bx, 4.6 * q, bz + 0.4), {"amp": 0.22 * q, "speed": 1.4})
	for i in mini(3 + t * 2, 11):                                             # Schirme
		var x := -25.5 + i * 4.6
		if absf(x) < 2.2: continue
		k.at("schirm", x, 0.1, 9.8, Vector3.ONE, i * 23.0, [RED, CHEESE, BLUE][i % 3])
	if t >= 1: _sign(k, o, "MUH-SPA", 0.4, 7.0, -8.6, 2.0, Color("ffffff"), Color("a8386a"), LIT)
	if t >= 1:
		for sx: float in [-1.0, 1.0]: k.b(0.4 + sx * 3.8, 0, -8.9, 0.3, 6.0, 0.3, WHITE)
	if t >= 2:                                                                # Rutsche
		k.cy(24.5, 0, -8.0, 0.9, 0.9, 9.0, STEEL)
		k.cy(24.5, 9.0, -8.0, 1.8, 1.8, 0.4, CHEESE)
		k.at("kegeldach", 24.5, 10.7, -8.0, Vector3(2.3, 1.7, 2.3), 0.0, RED)
		for j in 4: k.cy(24.5 + cos(j * 1.57) * 1.5, 9.4, -8.0 + sin(j * 1.57) * 1.5, 0.08, 0.08, 1.3, WHITE, Vector3.ZERO, 6)
		var pts := [Vector3(24.5, 9.2, -8.0)]
		for i in range(1, 23): pts.append(Vector3(24.0 - sin(i * 0.5) * 2.2, 9.2 - i * 0.37, -5.2 - cos(i * 0.5) * 2.2 + i * 0.42))
		k.pipe(pts, 0.8, [Color("3ac0e8"), Color("ffe04a")], 10)
		k.cy(24.0, 0, 6.4, 3.2, 3.2, 0.7, STONE, Vector3.ZERO, 20)
		k.cy(24.0, 0.1, 6.4, 2.9, 2.9, 0.65, water, Vector3.ZERO, 20)
		var co := Kit.new()
		co.cow(0, 0.3, 0, 0.85, 180.0)
		_path(o, co, pts, 2, 5.0)
		o.boxes.append([24.5, -8, 2, 2, 9])
		o.boxes.append([24.0, 6.4, 5.5, 5.5, 1])
	if t >= 3:                                                                # Riesenente
		k.cy(14.0, 0, 6.6, 3.1, 3.1, 0.8, STONE, Vector3.ZERO, 22)
		k.cy(14.0, 0.1, 6.6, 2.8, 2.8, 0.76, water, Vector3.ZERO, 22)
		var du := Kit.new()
		du.at("ente", 0, 0, 0)
		_move(o, du, "bob", Vector3(14.0, 0.9, 6.6), {"amp": 0.18, "speed": 2.0, "tilt": 0.08})
		o.boxes.append([14.0, 6.6, 5, 5, 3])
	if t >= 4:
		k.ring(bx, 3.1 * q, bz, 4.05 * q, 0.25, GOLD)
		k.hedge(27.4, 10.4)

# --- 10 Bahnhof: Gleise, Glasdach, Uhrturm, der Zug fährt ab Stufe 5 ums Imperium --
static func loop() -> Array:                # Gleis in Weltkoordinaten (x, z)
	var r := 9.0
	var pts := [Vector2(-10, 71)]
	for c: Array in [[Vector2(78 - r, 71 + r), -90.0], [Vector2(78 - r, 157 - r), 0.0], [Vector2(-78 + r, 157 - r), 90.0], [Vector2(-78 + r, 71 + r), 180.0]]:
		for i in 7: pts.append(c[0] + Vector2.from_angle(deg_to_rad(c[1] + i * 15.0)) * r)
	pts.append(pts[0])
	return pts

static func _bahnhof(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var big := t >= 2
	var pts := [Vector3(34, 0.35, 9), Vector3(-31, 0.35, 9)]
	if big:
		var c: Vector2 = Empire.LIST.bahnhof.pos
		pts = loop().map(func(p: Vector2) -> Vector3: return Vector3(c.x - p.x, 0.35, c.y - p.y))
	for i in pts.size() - 1:                                                  # Schienen
		var dv: Vector3 = pts[i + 1] - pts[i]
		var tr := Transform3D(Basis.looking_at(dv), (pts[i] + pts[i + 1]) * 0.5)
		for sx: float in [-0.75, 0.75]: k.add(prim("box"), tr * Transform3D(Basis.from_scale(Vector3(0.16, 0.16, dv.length() + 0.1)), Vector3(sx, -0.12, 0)), STEEL)
		k.add(prim("box"), tr * Transform3D(Basis.from_scale(Vector3(3.0, 0.1, dv.length() + 0.3)), Vector3(0, -0.29, 0)), Color("a39a8e"))
		var ns := maxi(int(dv.length() / 1.6), 1)
		for j in ns: k.add(prim("box"), tr * Transform3D(Basis.from_scale(Vector3(2.3, 0.12, 0.4)), Vector3(0, -0.22, (j - ns * 0.5 + 0.5) * dv.length() / ns)), WOOD)
	if not big:
		for x: float in [32.0, -28.8]:                                          # Tunnelkäse
			k.wheel(x, 0.3, 9.0, 3.7, 4.6, Vector3(0, 0, 90))
			k.cy(x, 0.9, 9.0, 1.9, 1.9, 5.2, DARK, Vector3(0, 0, 90))
	var hw := 22.0 + l * 1.6                                                  # Halle
	var h := 6.0 + l * 0.35
	k.b(0, 0, -3.0, hw, h, 9.0, Color("d8926a"))
	k.b(0, 0, -3.0, hw + 0.4, 1.1, 9.4, STONE)
	k.b(0, h - 0.4, -3.0, hw + 0.6, 0.7, 9.6, CREAM)
	k.wins(0, 1.9, 1.5, int(hw / 3.2), 1, 3.0, 2, 1.4, 2.0, false, Color("3f7a8c"))
	k.door(0, 0.7, 1.6, 2.6, 2.9, Color("3f7a8c"))
	k.add(prim("cyl", 1, 1, 28), Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(3.2 + l * 0.12, hw * 0.98, 4.6)), Vector3(0, h, -3.0)), Color("5a8a9c"))
	for i in int(hw / 3.0) + 1: k.add(prim("cyl", 1, 1, 28), Transform3D(Basis(Vector3.BACK, PI / 2) * Basis.from_scale(Vector3(3.35 + l * 0.12, 0.45, 4.75)), Vector3(-hw * 0.5 + i * 3.0 + 0.3, h, -3.0)), CHEESE)
	o.boxes.append([0, -3, hw, 9, h])
	var pw := minf(hw + 8, 56)
	k.b(0, 0, 4.6, pw, 0.75, 4.6, Color("cfc3ae"))                              # Bahnsteig
	k.b(0, 0.7, 6.7, pw, 0.08, 0.3, WHITE)
	for i in 3: k.b(0, i * 0.25, 7.5 - i * 0.3, 4.0, 0.25, 0.4, STONE)
	o.boxes.append([0, 4.6, pw, 4.6, 0.8])
	for i in 2 + l:                                                           # Kisten und Laibe
		var x := (i - (1.0 + l) * 0.5) * 4.1
		if absf(x) < 2.2: continue
		if i % 2: k.at("kiste", x, 0.75, 4.4, Vector3(1.35, 1.2, 1.35), i * 9.0, [RED, BLUE, GREEN][i % 3])
		k.wheel(x, 1.05 + (1.2 if i % 2 else 0.0), 4.4, 0.8, 0.5)
	var tx := -hw * 0.5 + 1.0                                                 # Uhrturm
	var th := 10.0 + l * 1.3
	k.b(tx, 0, -1.0, 4.6, th, 4.6, Color("e8a87c"))
	k.b(tx, th, -1.0, 5.4, 0.6, 5.4, CREAM)
	k.at("pagode", tx, th + 0.5, -1.0, Vector3(3.1, 4.2, 3.1), 0.0, Color("3f7a8c"))
	k.flag(tx, th + 4.8, -1.0, 2.2, RED)
	k.wheel(tx, th - 2.4, 1.4, 1.9, 0.4, Vector3(90, 0, 0), WOOD, CREAM)
	o.boxes.append([tx, -1, 4.6, 4.6, 9])
	for i in 2:                                                               # Uhr geht falsch rum
		var hd := Kit.new()
		hd.b(0, 0, 0, 0.18, 1.5 - i * 0.4, 0.1, DARK)
		_move(o, hd, "spin", Vector3(tx, th - 2.4, 1.75 + i * 0.1), {"axis": Vector3.BACK, "speed": 1.5 - i * 1.3})
	var e := Kit.new()                                                        # Lok, fährt nach -Z
	e.at("lok", 0, 0, 0)
	var w := Kit.new()
	w.at("waggon", 0, 0, 0)
	var sp := 8.0 if big else 5.0
	_path(o, e, pts, 1, sp, {"gap": 4.3, "train": true, "puff": Vector3(0, 3.8, -1.2)})
	_path(o, w, pts, l + 1, sp, {"gap": 4.3, "lag": 4.4, "train": true})
	if t >= 1: _sign(k, o, "KÄSE-BAHNHOF", 1.5, h + 1.0, 2.4, 1.5, Color("fff0a0"), Color("1f3a48"), LIT)
	if t >= 3:                                                                # zweiter Turm, Wasserturm
		k.b(-tx, 0, -1.0, 4.6, th - 3.0, 4.6, Color("e8a87c"))
		k.at("pagode", -tx, th - 3.0, -1.0, Vector3(3.1, 4.2, 3.1), 0.0, Color("3f7a8c"))
		k.wins(-tx, 3.0, 1.4, 1, 3, 1, 3.2, 1.4, 1.8, true)
		o.boxes.append([-tx, -1, 4.6, 4.6, 9])
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]: k.cy(26.5 + sx * 1.2, 0, -5.0 + sz * 1.2, 0.16, 0.16, 5.0, WOOD, Vector3.ZERO, 6)
		k.wheel(26.5, 6.4, -5.0, 2.2, 2.8)
		k.at("kegeldach", 26.5, 7.7, -5.0, Vector3(2.6, 1.8, 2.6), 0.0, RED)
	if t >= 4: k.wheel(tx, th + 8.6, -1.0, 1.4, 0.7, Vector3(90, 0, 0), GOLD, CHEESE)

# --- 11 Labor: Riesenkolben, Kuppel, kreisende Käseatome, Lochportal --------------
static func _labor(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var q := 1.0 + l * 0.055
	var goo := Color(0.45, 1.0, 0.35, 0.55)
	var violet := Color("7a5ad0")
	var zc := -2.0
	k.cy(0, 0, zc, 7.4, 7.0, 1.2, WHITE, Vector3.ZERO, 24)                       # Kolben-Haus
	k.at("kolben", 0, 1.2, zc, Vector3.ONE * q)
	var top := 1.2 + 11.4 * q
	k.b(0, 0, 5.4, 3.6, 2.7, 2.4, WHITE)                                          # Eingang
	k.door(0, 0.1, 6.6, 1.9, 2.2, violet)
	k.b(0, 2.7, 5.4, 4.2, 0.35, 3.0, violet)
	o.boxes.append([0, zc, 10.5, 10.5, 9])
	o.boxes.append([0, 5.4, 3.6, 2.4, 3])
	o.smoke.append({"pos": Vector3(0, top, zc), "col": Color("9aff6a"), "size": 1.1, "rate": 2.0})
	for r in 1 + mini(t, 2):                                                      # Atombahnen
		var ar := 5.2 * q + r * 0.8
		var at := Kit.new()
		at.ring(0, 0, 0, ar, 0.12, Color(0.6, 0.5, 1.0, 0.5))
		for j in 2: at.wheel(cos(j * PI) * ar, 0, 0, 0.95, 0.6)
		_move(o, at, "orbit", Vector3(0, 1.2 + 8.6 * q, zc), {"tilt": Vector3(20 + r * 50, r * 65, 15), "speed": 1.1 + r * 0.35})
	if t >= 1:                                                                    # Kuppel mit Teleskop
		k.cy(-8.4, 0, -7.6, 3.2, 3.2, 3.6, CREAM, Vector3.ZERO, 20)
		k.s(-8.4, 3.6, -7.6, 3.2, violet, Vector3(1, 0.9, 1), 20)
		k.cy(-8.4, 6.2, -5.2, 0.6, 0.9, 5.5, STEEL, Vector3(50, 0, 0))
		o.boxes.append([-8.4, -7.6, 5.6, 5.6, 5])
		_sign(k, o, "LOCHFORSCHUNG", 0, 3.75, 6.8, 0.8, Color("c8ffa0"), Color("241a44"), Color(0.6, 0.4, 1.0, 0.5))
	if t >= 2:                                                                    # Reagenzgläser
		for i in 4:
			var c: Color = [Color(1, 0.4, 0.6, 0.55), Color(0.3, 0.8, 1, 0.55), Color(1, 0.85, 0.2, 0.55), goo][i]
			var gh := (i % 2) * 1.2
			var gz := -9.0 + i * 2.5
			k.at("reagenz", 9.4, 0.4, gz, Vector3(1, (5.7 + gh) / 5.0, 1), 0.0, c)
		k.b(9.4, 2.6, -5.25, 2.2, 0.4, 10.4, WOOD)
		o.boxes.append([9.4, -5.25, 2.2, 10.4, 5])
	if t >= 3:                                                                    # Portal ins Loch
		k.ring(-8.2, 3.4, 6.0, 2.8, 0.4, STEEL, Vector3(90, 0, 0))
		k.b(-8.2, 0, 6.0, 3.2, 0.7, 2.0, STONE)
		var pt := Kit.new()
		for i in 5: pt.cy(0, 0, i * 0.06, 2.6 - i * 0.5, 2.6 - i * 0.5, 0.1, [Color(0.5, 0.2, 1, 0.5), Color(0.9, 0.3, 1, 0.5)][i % 2], Vector3(90, 0, 0), 5)
		_move(o, pt, "spin", Vector3(-8.2, 3.4, 6.0), {"axis": Vector3.BACK, "speed": 2.4})
		o.boxes.append([-8.2, 6.0, 5.6, 1.4, 5])
		for sx: float in [5.0, 9.4]:                                                # Blitzspulen
			k.cy(sx, 0, 8.8, 0.5, 0.3, 4.0, STEEL)
			for j in 4: k.ring(sx, 1.0 + j * 0.8, 8.8, 0.6, 0.2, Color("e08a3a"))
			k.s(sx, 4.5, 8.8, 0.75, Color(0.5, 0.9, 1.0, 0.5))
	if t >= 4:
		k.crown(0, top + 0.2, zc, 2.4)
		k.hedge(11.4, 11.4)

# --- 12 Roboterwerk: die Fabrik ist selbst ein Riesenroboter und rührt im Topf -----
static func _roboter(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var q := 0.8 + l * 0.05
	var bd := Color("7a8cc8")
	var dst := STEEL.darkened(0.15)
	var zc := -5.0
	var y0 := 1.5 if t < 2 else 4.5 * q                                             # ab Stufe 5 steht er auf Beinen
	if t >= 2:
		for sx: float in [-1.0, 1.0]:
			k.b(sx * 3.4 * q, 0, zc + 0.6, 3.4 * q, 1.5, 6.0 * q, STEEL.darkened(0.35))
			k.cy(sx * 3.4 * q, 1.4, zc, 1.1 * q, 1.1 * q, y0 - 1.0, STEEL)
			for j in 3: k.ring(sx * 3.4 * q, 1.8 + j * (y0 - 1.6) / 3.0, zc, 1.2 * q, 0.18, DARK)
			o.boxes.append([sx * 3.4 * q, zc + 0.6, 3.4 * q, 6.0 * q, 5])
	else:
		k.b(0, 0, zc, 13.0 * q, 1.5, 9.5 * q, STEEL.darkened(0.35))
		o.boxes.append([0, zc, 13.0 * q, 9.5 * q, 6])
	var bh := 7.0 * q
	k.b(0, y0, zc, 11.0 * q, bh, 7.5 * q, bd)                                        # Bauch
	k.b(0, y0 + bh, zc, 8.0 * q, 0.8, 5.5 * q, STEEL)
	var fz := zc + 3.75 * q
	k.b(0, y0 + bh * 0.12, fz + 0.05, 7.4 * q, bh * 0.62, 0.3, DARK)
	k.wins(0, y0 + bh * 0.82, fz + 0.1, 5, 1, 1.9 * q, 1, 0.8 * q, 0.7 * q, true)
	_move(o, _gear(1.7 * q, 9, CHEESE), "spin", Vector3(-1.7 * q, y0 + bh * 0.42, fz + 0.4), {"axis": Vector3.BACK, "speed": 1.4})
	_move(o, _gear(1.25 * q, 7, RED), "spin", Vector3(1.75 * q, y0 + bh * 0.5, fz + 0.4), {"axis": Vector3.BACK, "speed": -1.9})
	for sx: float in [-1.0, 1.0]:
		k.s(sx * 6.0 * q, y0 + bh * 0.82, zc, 1.8 * q, STEEL)
		k.cy(sx * 4.4 * q, y0 + bh, zc - 2.5 * q, 0.6, 0.5, 2.8 + t * 0.5, DARK)
		o.smoke.append({"pos": Vector3(sx * 4.4 * q, y0 + bh + 3.2 + t * 0.5, zc - 2.5 * q), "col": Color("e8e8ff"), "size": 0.9})
	var hd := Kit.new()                                                             # Kopf schaut herum
	hd.at("robokopf", 0, 0, 0, Vector3.ONE * q)
	if t >= 4: hd.crown(0, 9.2 * q, 0, 1.3 * q)
	_move(o, hd, "swing", Vector3(0, y0 + bh + 0.7, zc), {"axis": Vector3.UP, "amp": 0.5, "speed": 0.7})
	var arm := Kit.new()                                                            # rechter Arm rührt
	var ay := y0 + bh * 0.82
	var sh := Vector3(6.2 * q, ay, zc)
	var pot := Vector3(7.6, 0, 6.0)
	var hand := Vector3(pot.x - sh.x, 5.6 - ay, pot.z - sh.z)
	var elbow := hand * 0.5 + Vector3(1.6 * q, 0.6 * q, -0.6)
	arm.pipe([Vector3.ZERO, elbow, hand], 0.6 * q, [dst])
	arm.s(elbow.x, elbow.y, elbow.z, 1.0 * q, RED)
	arm.at("robohand", hand.x, hand.y, hand.z, Vector3.ONE * 1.15 * q)
	arm.b(hand.x, hand.y - 2.6, hand.z, 0.4, 5.0, 0.4, WOOD)
	_move(o, arm, "stir", sh, {"amp": 0.07, "speed": 2.2})
	k.cy(pot.x, 0.1, pot.z, 2.6, 3.3, 2.8, Color("d8803a"), Vector3.ZERO, 24)          # Topf
	k.ring(pot.x, 2.9, pot.z, 3.3, 0.2, GOLD)
	k.cy(pot.x, 2.6, pot.z, 3.0, 3.0, 0.14, LIT, Vector3.ZERO, 24)
	o.boxes.append([pot.x, pot.z, 5.4, 5.4, 3])
	var ar2 := Kit.new()                                                            # linker Arm winkt mit Käse
	ar2.pipe([Vector3.ZERO, Vector3(-1.9, 4.8, 0) * q], 0.6 * q, [dst])
	ar2.s(-1.9 * q, 4.8 * q, 0, 1.0 * q, RED)
	ar2.wheel(-2.2 * q, 6.8 * q, 0, 1.9 * q, 1.0 * q, Vector3(90, 0, 0))
	if t >= 1: _move(o, ar2, "swing", Vector3(-6.2 * q, ay, zc), {"axis": Vector3.BACK, "amp": 0.35, "speed": 1.6})
	else: k.cy(-6.4 * q, y0 + 1.0 * q, zc, 0.6 * q, 0.6 * q, 5.0 * q, dst)
	var a := Vector3(-11.8, 1.0, -9.0)                                               # Kleinroboter vom Band
	var e := Vector3(-11.8, 1.0, 10.5)
	_belt(k, a, e, 1.8)
	o.boxes.append([-11.8, 0.7, 2.2, 19.5, 1.2])
	var rb := Kit.new()
	rb.b(0, 0.35, 0, 0.8, 0.8, 0.55, Color("7cc4ec"))
	rb.b(0, 1.2, 0, 0.7, 0.5, 0.5, STEEL.lightened(0.2))
	rb.b(0, 1.32, -0.24, 0.5, 0.18, 0.08, Color(0.3, 0.95, 1.0, 0.5))
	rb.cy(0, 1.7, 0, 0.3, 0.38, 0.35, WHITE, Vector3.ZERO, 10)
	for sx: float in [-0.2, 0.2]: rb.b(sx, 0, 0, 0.2, 0.4, 0.25, DARK)
	_path(o, rb, [a, e], 3 + l / 2, 1.7, {"hop": 0.18})
	k.b(-11.8, 0, -9.6, 3.4, 4.2, 3.0, bd.darkened(0.2))
	if t >= 1: _sign(k, o, "ROBO-RÜHR", -2.0, 1.6, 9.0, 1.1, Color("9ff4ff"), Color("182238"), Color(0.3, 0.9, 1.0, 0.5))
	if t >= 3:                                                                      # Raketenrucksack, Schulterlaibe
		for sx: float in [-1.0, 1.0]:
			k.wheel(sx * 6.0 * q, ay + 2.0 * q, zc, 1.7 * q, 1.0 * q)
			k.cy(sx * 2.4 * q, y0 + 1.0, zc - 4.6 * q, 1.4 * q, 1.4 * q, 5.0 * q, RED)
			k.cy(sx * 2.4 * q, y0 + 1.0 + 5.0 * q, zc - 4.6 * q, 1.4 * q, 0.1, 1.6 * q, WHITE)
	if t >= 4: k.b(0, y0 + bh * 0.72, fz + 0.2, 8.2 * q, 0.35, 0.4, GOLD)

# --- 13 Tempel: Stufenpyramide, oben meditiert der Große Laib ------------------------
static func _tempel(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var steps := 2 + int(l * 0.5)
	var marble := Color("fbeec8")
	var y := steps * 1.5
	for i in steps:                                                                 # Stufen
		var w := 30.0 - i * 2.9
		var d := 18.0 - i * 1.7
		k.b(0, i * 1.5, -1.5, w, 1.5, d, marble if i % 2 == 0 else Color("ffd98a"))
		k.b(0, i * 1.5 + 1.25, -1.5, w + 0.3, 0.3, d + 0.3, RIND)
	o.boxes.append([0, -1.5, 28.0, 16.5, y])
	for i in steps * 3: k.b(0, 0, 8.1 - i * 0.285, 5.0, i * 0.5 + 0.5, 0.4, WHITE.darkened(0.06 * (i % 2)))
	k.b(0, 0.05, 9.2, 4.6, 0.12, 3.0, RED)
	for sx: float in [-1.0, 1.0]:                                                    # Säulengang mit Käseköpfen
		for i in 2 + t:
			var x: float = sx * (17.0 + (i % 3) * 3.0)
			var z := 8.0 - (i / 3) * 16.5
			var ch := 6.0 + t * 0.9
			k.b(x, 0, z, 2.0, 0.7, 2.0, STONE)
			k.at("saeule", x, 0.5, z, Vector3(1.05, (ch + 0.3) / 5.41, 1.05), 0.0, Color("ffd98a"))
			k.wheel(x, ch + 1.1, z, 1.25, 0.8)
			k.cy(x, ch + 1.5, z, 0.3, 0.6, 0.6, DARK)
			k.cy(x, ch + 2.0, z, 0.5, 0.02, 1.4, Color(1.0, 0.55, 0.15, 0.5), Vector3.ZERO, 8)
			o.boxes.append([x, z, 1.8, 1.8, 6])
	var q := 2.6 + l * 0.18                                                          # der Große Laib
	var gy := y + q * (1.35 if t < 2 else 1.7)
	k.at("kissen", 0, y + 0.35 * q, -1.5, Vector3.ONE * q)
	var g := Kit.new()
	g.at("grosser_laib", 0, 0, 0, Vector3.ONE * q)
	_move(o, g, "bob", Vector3(0, gy, -1.5), {"amp": 0.12 + 0.12 * t, "speed": 1.1})
	var halo := Kit.new()
	halo.ring(0, 0, 0, q * 1.35, 0.25, GOLD, Vector3(90, 0, 0))
	for i in 12 + t * 2:
		var a := i * TAU / (12 + t * 2)
		halo.b(cos(a) * q * 1.6, sin(a) * q * 1.6, 0, q * (0.4 if i % 2 else 0.2), 0.25, 0.2, GOLD, Vector3(0, 0, rad_to_deg(a) + 0.01))
	_move(o, halo, "spin", Vector3(0, gy, -1.5 - q * 0.55), {"axis": Vector3.BACK, "speed": 0.4})
	for sx: float in [-1.0, 1.0]:
		o.smoke.append({"pos": Vector3(sx * 4.2, 2.2, 9.4), "col": Color("e0b8ff"), "size": 0.55, "rate": 1.0})
		k.cy(sx * 4.2, 0, 9.4, 0.5, 0.9, 1.9, GOLD)
	if t >= 1:
		_sign(k, o, "OMMMMM", 0, gy + q * 1.9 + 2.2, -4.5, 1.8, Color("ffe9a0"), Color("5a2a5a"), LIT)
		for sx: float in [-1.0, 1.0]: k.cy(sx * 3.4, y - 1.0, -4.8, 0.25, 0.2, gy + q * 1.9 + 2.2 - y, GOLD, Vector3.ZERO, 8)
	if t >= 2:                                                                       # Pagodentürme
		for sx: float in [-1.0, 1.0]:
			for i in 1 + t:
				var pw := 5.0 - i * 0.55
				k.b(sx * 21.0, i * 3.0, -1.0, pw, 2.4, pw, marble)
				k.win(Vector3(sx * 21.0, i * 3.0 + 0.7, -1.0 + pw * 0.5), 0.0, 1.1, 1.2, LIT)
				k.at("pagode", sx * 21.0, i * 3.0 + 2.2, -1.0, Vector3(pw * 0.68, 1.6, pw * 0.68), 0.0, Color("f0a838"))
			k.cy(sx * 21.0, (1 + t) * 3.0, -1.0, 0.7, 0.04, 2.6, GOLD)
			o.boxes.append([sx * 21, -1, 5, 5, 9])
	if t >= 3:                                                                       # schwebende Jünger-Käse
		var js := Kit.new()
		js.wheel(0, 0, 0, 0.9, 0.6, Vector3(90, 0, 0))
		var pts := []
		for i in 33: pts.append(Vector3(cos(i * TAU / 32) * 11.0, gy + sin(i * TAU / 8) * 0.8, -1.5 + sin(i * TAU / 32) * 8.0))
		_path(o, js, pts, 8, 2.5)

# --- 14 Raketenrampe: Käserakete, startet regelmäßig --------------------------------
static func _rakete(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 7.0 + l * 1.9
	var r := 1.5 + l * 0.14
	var pz := -4.0
	k.cy(0, 0, pz, 11.0, 10.0, 1.0, STONE.darkened(0.15), Vector3.ZERO, 28)            # Rampe
	k.cy(0, 1.0, pz, 8.0, 8.0, 0.15, Color("5a5866"), Vector3.ZERO, 28)
	for i in 12: k.b(cos(i * TAU / 12) * 9.0, 1.0, pz + sin(i * TAU / 12) * 9.0, 1.3, 0.14, 1.3, CHEESE if i % 2 else DARK)
	o.boxes.append([0, pz, 17, 17, 1.1])
	o.boxes.append([0, pz, 2.6 * r, 2.6 * r, 7])
	var rk := Kit.new()
	rk.at("raketenrumpf", 0, 0.8, 0, Vector3(r, h / 7.0, r))
	rk.at("mausfenster", 0, 0.8 + h * 0.38, r * 0.98, Vector3.ONE * r)
	for i in 4: rk.part("flosse", Transform3D(Basis(Vector3.UP, i * PI / 2 + PI / 4), Vector3.ZERO) * Transform3D(Basis.from_scale(Vector3(r * 1.35, h * 0.17, r)), Vector3(r * 0.86, 0.8 + h * 0.07, 0)))
	var nb: int = [0, 0, 2, 4, 4][t]                                                     # Booster
	for i in nb:
		var p := Vector3(cos(i * TAU / nb), 0, sin(i * TAU / nb)) * r * 1.6
		rk.at("booster", p.x, 0.5, p.z, Vector3(r, h * 0.54 / 4.0, r), 0.0, CHEESE if t < 4 else GOLD)
	_move(o, rk, "launch", Vector3(0, 1.4, pz), {"up": 14.0 + l * 16.0, "wait": 16.0, "r": r})
	var tx := -r * 2.2 - 2.4                                                            # Startturm
	var th := h * 0.85 + 2.0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]: k.b(tx + sx * 1.2, 0, pz + sz * 1.2, 0.35, th, 0.35, RED)
	for i in int(th / 2.4):
		k.b(tx, i * 2.4 + 1.6, pz, 2.8, 0.22, 2.8, RED.lightened(0.15))
		k.b(tx, i * 2.4 + 2.7, pz + 1.25, 3.2, 0.2, 0.2, WHITE, Vector3(0, 0, 42 if i % 2 else -42))
	k.b(tx + 2.0, th * 0.72, pz, 3.0, 0.5, 1.0, CHEESE)
	k.s(tx, th + 0.4, pz, 0.6, Color(1, 0.25, 0.2, 0.5))
	o.boxes.append([tx, pz, 3, 3, 9])
	k.b(14.5, 0, 14.0, 12.0, 3.6, 8.0, Color("e8eef6"))                                  # Kontrollzentrum
	k.b(14.5, 1.4, 14.0, 12.2, 1.2, 8.2, Color(0.35, 0.8, 1.0, 0.6))
	k.door(14.5, 0.1, 18.05, 2.0, 2.5, BLUE)
	k.b(14.5, 3.6, 14.0, 12.8, 0.5, 8.8, BLUE)
	o.boxes.append([14.5, 14, 12, 8, 4])
	var ds := Kit.new()                                                                 # Schüsseln
	ds.at("schuessel", 0, 0, 0)
	_spins(o, ds, [Vector3(11.4, 4.1, 13), Vector3(17.6, 4.1, 13), Vector3(21, 0.2, -8), Vector3(21, 0.2, -16)].slice(0, 1 + mini(t, 3)), 0.6, {"up": true})
	if t >= 1:
		_sign(k, o, "MOND ODER NIX", 14.5, 5.3, 18.2, 1.0, Color("ffffff"), Color("141a3a"), Color(0.4, 0.7, 1.0, 0.5))
		for i in 1 + t:                                                                  # Fondue-Tanks
			var z := -18.0 + i * 6.0
			k.s(-18.0, 3.0, z, 2.5, CREAM if i % 2 else CHEESE, Vector3.ONE, 18)
			for j in 4: k.cy(-18.0 + cos(j * 1.57 + 0.78) * 1.8, 0, z + sin(j * 1.57 + 0.78) * 1.8, 0.18, 0.18, 2.6, STEEL, Vector3.ZERO, 6)
			k.ring(-18.0, 3.0, z, 2.52, 0.12, RED)
			o.boxes.append([-18.0, z, 4, 4, 5])
	if t >= 2:                                                                          # Hangar
		var along := Basis(Vector3.RIGHT, PI / 2)
		k.add(prim("cyl", 1, 1, 24), Transform3D(along * Basis.from_scale(Vector3(6.5, 8.0, 6.0)), Vector3(-15.0, 0, 16.0)), Color("8fa3bd"))
		for i in 4: k.add(prim("cyl", 1, 1, 24), Transform3D(along * Basis.from_scale(Vector3(6.7, 0.6, 6.2)), Vector3(-15.0, 0, 12.4 + i * 2.4)), WHITE)
		k.b(-15.0, 0, 20.0, 7.0, 4.2, 0.4, DARK)
		k.b(-15.0, 3.8, 20.1, 7.4, 0.5, 0.5, LIT)
		o.boxes.append([-15, 16, 12, 8, 6])
	if t >= 3:                                                                          # Mond am Kran
		k.cy(21.5, 0, 0.5, 0.9, 0.6, 21.0, STEEL, Vector3.ZERO, 10)
		k.b(17.0, 20.5, 0.5, 11.0, 0.7, 0.7, CHEESE)
		var mo := Kit.new()
		mo.at("mond", 0, -5.2, 0)
		_move(o, mo, "swing", Vector3(14.0, 20.5, 0.5), {"axis": Vector3.BACK, "amp": 0.12, "speed": 0.9})
		o.boxes.append([21.5, 0.5, 2, 2, 9])
	if t >= 4:
		for i in 10:
			if i != 5: k.flag(-22.5 + i * 4.9, 0, 22.0, 4.5, [RED, CHEESE, BLUE][i % 3])
		k.hedge(24.4, 22.4)

# --- Drumherum ---------------------------------------------------------------------
static func plot(id: String, sketch: bool) -> ArrayMesh:       # abgesteckter Bauplatz
	var k := Kit.new()
	var sz: Vector2 = Empire.LIST[id].size
	var hx := sz.x * 0.5
	var hz := sz.y * 0.5
	if not sketch:
		k.b(0, 0, 0, sz.x, 0.07, sz.y, Color("c9a873"))
		for i in 9: k.cy(sin(i * 5.1) * hx * 0.8, 0.0, cos(i * 3.7) * hz * 0.75, 1.3 + i % 3, 1.2 + i % 3, 0.1 + i * 0.004, Color("b8935c"), Vector3.ZERO, 9)
	var corner := [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]
	for i in 4:
		var a: Vector2 = corner[i]
		var e: Vector2 = corner[(i + 1) % 4]
		var n := int(a.distance_to(e) / 4.0)
		for j in n:
			var p := a.lerp(e, float(j) / n)
			k.b(p.x, 0, p.y, 0.25, 1.3, 0.25, WHITE if j % 2 or sketch else RED)
		if sketch or i == 2: continue
		var m := int(a.distance_to(e) / 1.6)
		for j in m:                                            # Absperrband
			var p := a.lerp(e, (j + 0.5) / m)
			var along := a.distance_to(e) / m
			k.b(p.x, 1.0, p.y, along if i % 2 == 0 else 0.06, 0.2, 0.06 if i % 2 == 0 else along, RED if j % 2 else WHITE)
	if not sketch:                                             # Bretterstapel, Sandhaufen, Schubkarre
		for i in 6: k.b(-hx * 0.5, 0.1 + i * 0.22, -1.0, 4.0, 0.18, 1.6 - (i % 2) * 0.3, WOOD.lightened(0.1 * (i % 3)))
		k.cy(hx * 0.45, 0, -1.5, 2.3, 0.2, 1.7, Color("f0d890"), Vector3.ZERO, 12)
		k.b(hx * 0.45 + 0.6, 1.4, -0.6, 0.12, 1.9, 0.12, WOOD, Vector3(20, 0, 15))
		for i in 3: k.at("huetchen", -hx * 0.7 + i * 1.1, 0.07, hz * 0.5, Vector3.ONE, i * 40.0)
		k.at("kiste", -hx * 0.1, 0.07, 1.0, Vector3.ONE * 1.1, 20.0, RED)
		k.at("fass", hx * 0.75, 0.07, 1.2)
		k.b(hx * 0.1, 0.6, -2.5, 1.2, 0.6, 1.6, GREEN)
		k.cy(hx * 0.1, 0.4, -1.4, 0.4, 0.4, 0.2, DARK, Vector3(0, 0, 90), 10)
	k.at("bautafel", 0, 0, hz - 0.6, Vector3.ONE, 0.0, Color("fff2d4") if not sketch else Color("a4aec4"), RED if not sketch else STEEL)
	return k.done()

static func lamp() -> ArrayMesh:
	var k := Kit.new()
	k.coarse = true
	k.at("laterne", 0, 0, 0)
	return k.done()

static func worker() -> ArrayMesh: return Tiere.maus("arbeiter", 1.0)   # Maus schleppt Käse, Helm auf. Blick nach -Z, Hüpfen und Beine macht der Shader

static func puff() -> ArrayMesh:
	var k := Kit.new()
	k.at("wolke", 0, 0, 0, Vector3.ONE * 1.35)
	return k.done()

static func hammer() -> ArrayMesh:
	var k := Kit.new()
	k.at("hammer", 0, 0, 0)
	return k.done()

static func gate_h(total: int) -> float: return 6.0 + minf(total * 0.05, 5.0)

static func gate(total: int) -> Kit:                           # Eingangstor der Hauptstraße
	var k := Kit.new()
	var h := gate_h(total)
	for sx: float in [-1.0, 1.0]:
		for i in int(h / 1.3): k.wheel(sx * 7.6, 0.65 + i * 1.3, 0, 1.35 - i * 0.04, 1.2)
		k.wheel(sx * 7.6, h + 1.0, 0, 1.3, 0.8, Vector3(90, 0, 0), GOLD if total >= 60 else RIND, CHEESE)
	k.b(0, h - 1.4, 0, 13.6, 2.0, 0.7, Color("5a2a6a"))
	k.b(0, h - 1.6, 0, 13.8, 0.25, 0.9, LIT)
	k.b(0, h + 0.55, 0, 13.8, 0.25, 0.9, LIT)
	for i in 13: k.s(-6.0 + i, h + 1.0, 0, 0.24, [Color(1, 0.3, 0.4, 0.5), LIT, Color(0.3, 0.8, 1, 0.5)][i % 3], Vector3.ONE, 8)
	if total >= 30:
		k.wheel(0, h + 3.2, 0, 2.2, 1.0, Vector3(90, 0, 0))
		k.crown(0, h + 5.2, 0, 1.3)
	return k

static func statue(total: int) -> Kit:                          # goldene Kuh reitet den Laib
	var k := Kit.new()
	var q := 0.8 + minf(total, 140) * 0.008
	k.cy(0, 0, 0, 2.6, 2.4, 0.7, STONE, Vector3.ZERO, 20)
	k.cy(0, 0.7, 0, 1.9, 1.7, 1.6 + q * 2.0, STONE.lightened(0.15), Vector3.ZERO, 16)
	var y := 2.3 + q * 2.0
	k.at("denkmal", 0, y + 1.5 * q, 0, Vector3.ONE * q)
	return k
