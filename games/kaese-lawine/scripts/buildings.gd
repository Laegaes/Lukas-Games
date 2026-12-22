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
		_mat = Meshes.mat().duplicate()
		_mat.set_shader_parameter("glow", 0.55)
	return _mat

## Sammelt Teile und backt sie zu einem einzigen Netz. Ohne Drehung ist y die Unterkante, mit Drehung die Mitte.
class Kit:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func add(m: Array, t: Transform3D, col: Color) -> void:
		var base := v.size()
		v.append_array(t * (m[0] as PackedVector3Array))
		n.append_array(Transform3D(t.basis.inverse().transposed(), Vector3.ZERO) * (m[1] as PackedVector3Array))
		var cc := PackedColorArray()
		cc.resize(m[0].size())
		cc.fill(col)
		c.append_array(cc)
		for k: int in m[2]: i.append(base + k)

	func join(s: Kit, t: Transform3D) -> void:
		var base := v.size()
		v.append_array(t * s.v)
		n.append_array(Transform3D(t.basis, Vector3.ZERO) * s.n)
		c.append_array(s.c)
		for k in s.i: i.append(base + k)

	func b(x: float, y: float, z: float, w: float, h: float, d: float, col: Color, rot := Vector3.ZERO) -> void:
		add(Buildings.prim("box"), Meshes.xf(Vector3(x, y + (h * 0.5 if rot == Vector3.ZERO else 0.0), z), rot, Vector3(w, h, d)), col)

	func roof(x: float, y: float, z: float, w: float, h: float, d: float, col: Color, yaw := 0.0) -> void:
		add(Buildings.prim("prism"), Meshes.xf(Vector3(x, y + h * 0.5, z), Vector3(0, yaw, 0), Vector3(w, h, d)), col)

	func cy(x: float, y: float, z: float, r0: float, r1: float, h: float, col: Color, rot := Vector3.ZERO, seg := 14) -> void:
		var big := maxf(r0, r1)
		add(Buildings.prim("cyl", snappedf(r0 / big, 0.05), snappedf(r1 / big, 0.05), seg), Meshes.xf(Vector3(x, y + (h * 0.5 if rot == Vector3.ZERO else 0.0), z), rot, Vector3(big, h, big)), col)

	func s(x: float, y: float, z: float, r: float, col: Color, sc := Vector3.ONE, seg := 12) -> void:   # Kugel, y = Mitte
		add(Buildings.prim("ball", 0, 0, seg), Meshes.xf(Vector3(x, y, z), Vector3.ZERO, sc * r), col)

	func ring(x: float, y: float, z: float, r: float, thick: float, col: Color, rot := Vector3.ZERO) -> void:
		add(Buildings.prim("ring", snappedf(thick / r, 0.02)), Meshes.xf(Vector3(x, y, z), rot, Vector3.ONE * r), col)

	## Käselaib: rot (90,0,0) = Scheibe zeigt nach vorn, (0,0,0) = liegt flach. y = Mitte
	func wheel(x: float, y: float, z: float, r: float, w: float, rot := Vector3.ZERO, body := RIND, face := CHEESE) -> void:
		var t := Meshes.xf(Vector3(x, y, z), rot)
		add(Buildings.prim("cyl", 1, 1, 20), t * Transform3D(Basis.from_scale(Vector3(r, w, r)), Vector3.ZERO), body)
		add(Buildings.prim("cyl", 1, 1, 20), t * Transform3D(Basis.from_scale(Vector3(r * 0.9, w * 1.06, r * 0.9)), Vector3.ZERO), face)
		for k in 6:
			var a := k * 2.4 + 0.5
			var d := r * (0.25 + 0.1 * k)
			var hr := r * (0.09 + 0.03 * (k % 3))
			add(Buildings.prim("cyl", 1, 1, 8), t * Transform3D(Basis.from_scale(Vector3(hr, w * 1.1, hr)), Vector3(cos(a) * d, 0, sin(a) * d)), HOLE if face == CHEESE else face.darkened(0.25))

	## Fensterraster auf einer Wand, die nach vorn zeigt
	func wins(x: float, y: float, z: float, nx: int, ny: int, dx: float, dy: float, w: float, h: float, round_ := false) -> void:
		for a in nx:
			for e in ny:
				var px := x + (a - (nx - 1) * 0.5) * dx
				var col := LIT if (a * 7 + e * 5 + nx) % 4 != 0 else GLASS
				if round_:
					cy(px, y + e * dy + h * 0.5, z, w * 0.62, w * 0.62, 0.16, CREAM, Vector3(90, 0, 0), 14)
					cy(px, y + e * dy + h * 0.5, z, w * 0.48, w * 0.48, 0.24, col, Vector3(90, 0, 0), 14)
				else:
					b(px, y + e * dy - 0.12, z, w + 0.24, h + 0.24, 0.14, CREAM)
					b(px, y + e * dy, z, w, h, 0.22, col)

	func side_wins(x: float, y: float, z: float, nz: int, ny: int, dz: float, dy: float, w: float, h: float) -> void:
		for a in nz:
			for e in ny:
				for sx: float in [-1.0, 1.0]:
					b(x * sx, y + e * dy, z + (a - (nz - 1) * 0.5) * dz, 0.2, h, w, LIT if (a + e * 3) % 4 != 1 else GLASS)

	func flag(x: float, y: float, z: float, h: float, col: Color) -> void:
		cy(x, y, z, 0.09, 0.07, h, STEEL, Vector3.ZERO, 6)
		s(x, y + h, z, 0.18, GOLD, Vector3.ONE, 8)
		b(x + 0.75, y + h - 1.05, z, 1.5, 0.8, 0.07, col)

	func crown(x: float, y: float, z: float, r: float) -> void:
		cy(x, y, z, r * 0.85, r, r * 0.65, GOLD)
		for a in 6: cy(x + cos(a * TAU / 6) * r * 0.88, y + r * 0.65, z + sin(a * TAU / 6) * r * 0.88, r * 0.22, 0.02, r * 0.65, GOLD, Vector3.ZERO, 6)

	func cow(x: float, y: float, z: float, k: float, yaw: float, bath := false) -> void:
		var t := Meshes.xf(Vector3(x, y, z), Vector3(0, yaw, 0), Vector3.ONE * k)
		var parts := [[0, 1.35, 0, 1.2, 1.1, 2.1, WHITE], [0, 1.6, 0.4, 1.24, 0.64, 0.7, DARK], [0, 2.0, 1.35, 0.75, 0.75, 0.8, WHITE], [0, 1.78, 1.78, 0.8, 0.36, 0.3, PINK], [0, 2.3, 1.2, 1.3, 0.2, 0.2, DARK]]
		if bath:                      # Gurkenmaske
			for sx: float in [-0.2, 0.2]: add(Buildings.prim("cyl", 1, 1, 10), t * Meshes.xf(Vector3(sx, 2.15, 1.78), Vector3(90, 0, 0), Vector3(0.18, 0.08, 0.18)), Color("8fe070"))
			add(Buildings.prim("ball", 0, 0, 10), t * Meshes.xf(Vector3(0, 2.6, 1.25), Vector3.ZERO, Vector3(0.5, 0.35, 0.5)), Color("ff8ac0"))
		else:
			for sx: float in [-0.4, 0.4]:
				for sz: float in [-0.8, 0.8]: parts.append([sx, 0.4, sz, 0.28, 0.9, 0.28, WHITE])
				parts.append([sx * 0.5, 2.15, 1.76, 0.12, 0.16, 0.05, DARK])
		for p: Array in parts: add(Buildings.prim("box"), t * Transform3D(Basis.from_scale(Vector3(p[3], p[4], p[5])), Vector3(p[0], p[1], p[2])), p[6])

	func gild(from := 0) -> void:                               # alles ab hier wird aus Gold
		for k in range(from, c.size()): c[k] = GOLD if c[k].v > 0.5 else Color("d08a1a")

	func hedge(hx: float, hz: float) -> void:                   # Einfassung des Grundstücks
		var g := Maps.col("tuft").darkened(0.12)
		for sx: float in [-1.0, 1.0]:
			b(sx * hx, 0, 0, 0.8, 1.0, hz * 2.0, g)
			for sz: float in [-1.0, 1.0]: s(sx * hx, 1.0, sz * hz, 0.75, g.lightened(0.1), Vector3.ONE, 8)
		b(0, 0, -hz, hx * 2.0, 1.0, 0.8, g)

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
		a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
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
		_prim[key] = [ar[Mesh.ARRAY_VERTEX], ar[Mesh.ARRAY_NORMAL], ar[Mesh.ARRAY_INDEX]]
	return _prim[key]

## Ausbaustufe 0..4 (Stufe 1-2, 3-4, 5-6, 7-9, 10)
static func tier(l: int) -> int: return 4 if l >= 10 else 3 if l >= 7 else 2 if l >= 5 else 1 if l >= 3 else 0

static func make(id: String, l: int) -> Dictionary:
	var k := Kit.new()
	var o := {"boxes": [], "moves": [], "smoke": [], "signs": []}
	var sz: Vector2 = Empire.LIST[id].size
	k.b(0, 0, 0, sz.x, 0.1, sz.y, Color("b7a684"))
	k.b(0, 0, 0, sz.x - 0.8, 0.13, sz.y - 0.8, Color("cbbb98"))
	var nx := int((sz.x - 1.0) / 3.0)                       # Pflaster im Schachbrett
	var nz := int((sz.y - 1.0) / 3.0)
	for a in nx:
		for e in nz:
			if (a + e) % 2: k.b((a - (nx - 1) * 0.5) * 3.0, 0, (e - (nz - 1) * 0.5) * 3.0, 2.9, 0.15, 2.9, Color("d6c8a6"))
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
	o.mesh = k.done()
	return o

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
	var w := text.length() * h * 0.66 + h * 0.8
	k.b(x, y - h * 0.78, z - 0.2, w + 0.3, h * 1.56, 0.2, glow)
	k.b(x, y - h * 0.68, z - 0.15, w, h * 1.36, 0.24, back)
	o.signs.append({"text": text, "pos": Vector3(x, y, z + 0.06), "h": h, "col": col})

static func _gear(r: float, teeth: int, col: Color) -> Kit:
	var k := Kit.new()
	k.cy(0, 0, 0, r, r, 0.5, col, Vector3(90, 0, 0), 20)
	k.cy(0, 0, 0, r * 0.62, r * 0.62, 0.58, col.darkened(0.25), Vector3(90, 0, 0), 20)
	k.cy(0, 0, 0, r * 0.25, r * 0.25, 0.75, GOLD, Vector3(90, 0, 0), 12)
	for i in teeth:
		var a := i * TAU / teeth
		k.b(cos(a) * r * 1.08, sin(a) * r * 1.08, 0, r * 0.32, r * 0.3, 0.5, col, Vector3(0, 0, rad_to_deg(a) + 0.01))
	for i in 5:
		var a := i * TAU / 5
		k.b(cos(a) * r * 0.42, sin(a) * r * 0.42, 0, r * 0.5, r * 0.14, 0.66, col.lightened(0.15), Vector3(0, 0, rad_to_deg(a) + 0.01))
	return k

static func _belt(k: Kit, from: Vector3, to: Vector3, w := 2.0) -> void:
	var len_ := from.distance_to(to)
	var t := Transform3D(Basis.looking_at(to - from), (from + to) * 0.5)
	k.add(prim("box"), t * Transform3D(Basis.from_scale(Vector3(w, 0.3, len_)), Vector3(0, -0.15, 0)), Color("4a4656"))
	for sx: float in [-1.0, 1.0]: k.add(prim("box"), t * Transform3D(Basis.from_scale(Vector3(0.2, 0.5, len_)), Vector3(sx * w * 0.5, -0.05, 0)), CHEESE)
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
	k.roof(0, h, -1.2, w + 1.6, rh, d + 1.6, RED)
	k.roof(0, h - 0.35, -1.2, w + 2.0, rh, d + 1.0, CREAM)
	var z := -1.2 + d * 0.5
	var q := 0.85 + l * 0.055               # Kuhkopf
	var y := h * 0.62 + 0.8
	z += 1.2                                 # Kopf vor das Dach
	k.b(0, 0, z - 0.9, 3.4 * q, 2.9 * q, 0.4, DARK)
	k.s(0, y + 0.4 * q, z + 0.3, 2.5 * q, WHITE, Vector3(1, 1.05, 0.65), 18)
	k.s(1.3 * q, y + 1.3 * q, z + 0.95 * q, 1.25 * q, DARK, Vector3(1, 1.1, 0.5))
	k.s(0, y - 0.95 * q, z + 1.3 * q, 2.0 * q, PINK, Vector3(1.05, 0.6, 0.7), 18)
	for sx: float in [-1.0, 1.0]:
		k.s(sx * 0.75 * q, y - 0.7 * q, z + 2.55 * q, 0.3 * q, Color("c2596c"), Vector3(1, 1.2, 0.6))
		k.s(sx * 1.05 * q, y + 1.0 * q, z + 1.6 * q, 0.62 * q, WHITE, Vector3(1, 1.15, 0.5))
		k.s(sx * 0.95 * q, y + 0.95 * q, z + 1.88 * q, 0.3 * q, DARK, Vector3(1, 1.15, 0.5))
		k.s(sx * 3.1 * q, y + 1.2 * q, z + 0.2, 1.05 * q, WHITE if sx < 0 else DARK, Vector3(1.2, 0.5, 0.4))
		var horn := GOLD if t >= 4 else Color("e8d6a8")
		k.cy(sx * 2.1 * q, y + 2.6 * q, z + 0.2, 0.55 * q, 0.35 * q, 1.4 * q, horn, Vector3(0, 0, -sx * 55))
		k.cy(sx * 2.9 * q, y + 3.6 * q, z + 0.2, 0.36 * q, 0.03, 1.6 * q, horn, Vector3(0, 0, -sx * 5))
	k.b(0, 0.05, z + 1.2, 2.4 * q, 0.22, 4.4, Color("ff6f86"))          # Zunge
	k.cy(0, 0.05, z + 3.4, 1.2 * q, 1.2 * q, 0.22, Color("ff6f86"))
	k.side_wins(w * 0.5, 1.6, -1.2, 4, 1 + int(h > 7.0), d * 0.22, 3.0, 1.0, 1.4)
	o.boxes.append([0, -1.2, w, d, h])
	var tail := Kit.new()
	tail.cy(0, -3.6, 0, 0.2, 0.28, 3.6, WHITE)
	tail.s(0, -3.8, 0, 0.7, DARK, Vector3(0.8, 1.2, 0.8))
	_move(o, tail, "swing", Vector3(0, h * 0.9, -1.4 - d * 0.5), {"axis": Vector3.BACK, "amp": 0.6, "speed": 3.0})
	var bell := Kit.new()
	bell.cy(0, -1.5 * q, 0, 0.75 * q, 0.35 * q, 1.1 * q, GOLD)
	bell.s(0, -1.55 * q, 0, 0.22 * q, DARK)
	_move(o, bell, "swing", Vector3(0, y - 1.6 * q, z + 1.9 * q), {"axis": Vector3.BACK, "amp": 0.45, "speed": 2.2})
	for i in mini(l, 6): k.cy(-10.5 + (i % 2) * 1.7, 0.95, 5.5 - (i / 2) * 2.0, 0.85, 0.85, 1.5, Color("e8c04a"), Vector3(0, 0, 90))
	if t >= 1:                               # Euter-Tank
		var ex := 9.7
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]: k.cy(ex + sx * 1.3, 0, 5.2 + sz * 1.3, 0.16, 0.16, 3.4, STEEL, Vector3.ZERO, 6)
			k.cy(ex + sx * 0.8, 1.5, 5.2, 0.12, 0.32, 1.3, PINK.darkened(0.1))
		k.s(ex, 4.0, 5.2, 2.1, PINK, Vector3(1, 0.85, 1), 18)
		k.ring(ex, 4.0, 5.2, 2.1, 0.14, WHITE)
		o.boxes.append([ex, 5.2, 3.2, 3.2, 4])
	if t >= 2:
		_sign(k, o, "KUHOTEL", 0, h + rh + 1.2, z - 0.8, 1.7)
		for sx: float in [-1.0, 1.0]: k.b(sx * 3.0, h, z - 1.2, 0.3, rh + 1.0, 0.3, STEEL)
	if t >= 3:
		for sx: float in [-1.0, 1.0]:
			var tx := sx * (w * 0.5 - 0.3)
			var tz := -1.6 - d * 0.35
			k.cy(tx, 0, tz, 2.1, 2.0, h + 4.0, CREAM)
			k.cy(tx, h + 4.0, tz, 2.6, 0.05, 3.4, RED)
			k.flag(tx, h + 7.2, tz, 2.2, CHEESE)
			for i in 3: k.s(tx, 3.0 + i * h * 0.42, tz + 2.0, 0.6, LIT, Vector3(1, 1.2, 0.3))
	if t >= 4: k.crown(0, y + 2.75 * q, z + 0.3, 1.5)

# --- 2 Molkerei: Riesenflaschen, eine Kanne kippt ständig -----------------------
static func _bottle(k: Kit, x: float, z: float, r: float, h: float, cap: Color) -> void:
	k.cy(x, 0, z, r, r, h * 0.62, WHITE, Vector3.ZERO, 20)
	k.cy(x, h * 0.62, z, r, r * 0.42, h * 0.2, WHITE, Vector3.ZERO, 20)
	k.cy(x, h * 0.82, z, r * 0.42, r * 0.42, h * 0.11, Color("dff0ff"), Vector3.ZERO, 16)
	k.cy(x, h * 0.92, z, r * 0.56, r * 0.5, h * 0.08, cap, Vector3.ZERO, 16)
	k.cy(x, h * 0.32, z, r * 1.03, r * 1.03, h * 0.24, cap, Vector3.ZERO, 20)
	k.s(x, h * 0.44, z + r * 0.95, r * 0.42, WHITE, Vector3(1, 0.9, 0.3))
	for sx: float in [-1.0, 1.0]: k.s(x + sx * r * 0.15, h * 0.47, z + r * 1.08, r * 0.07, DARK, Vector3.ONE, 6)
	k.s(x, h * 0.41, z + r * 1.05, r * 0.2, PINK, Vector3(1.1, 0.7, 0.4), 8)

static func _molkerei(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 4.0 + l * 0.35
	k.b(1.5, 0, 0.5, 12.0, h, 8.5, Color("7cc4ec"))
	k.b(1.5, h * 0.45, 0.5, 12.15, 0.7, 8.65, WHITE)
	k.b(1.5, h, 0.5, 12.8, 0.7, 9.3, WHITE)
	k.wins(1.5, h * 0.62, 4.8, 4, 1, 2.7, 2, 1.5, 1.2, true)
	k.b(1.5, 0, 4.8, 2.6, 2.4, 0.25, DARK)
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
	jug.cy(0, -1.2, 0, 1.5, 1.5, 2.6, STEEL)
	jug.cy(0, 1.4, 0, 1.5, 0.9, 0.8, STEEL.lightened(0.15))
	jug.cy(0, 2.2, 0, 1.05, 1.15, 0.5, STEEL)
	jug.cy(0, 2.62, 0, 0.95, 0.95, 0.1, WHITE)
	jug.ring(-1.7, 0.4, 0, 0.8, 0.2, STEEL.darkened(0.2), Vector3(90, 0, 0))
	jug.cy(0, -0.6, 0, 1.55, 1.55, 0.7, BLUE)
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
	for i in mini(l, 9): k.cy(5.0 + (i % 5) * 1.25, 0, 6.6 - (i / 5) * 1.0, 0.5, 0.42, 1.3, [STEEL, WHITE][i % 2], Vector3.ZERO, 10)   # Milchkannen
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
	for i in n:
		var tr := Meshes.xf(Vector3.ZERO, Vector3(0, 0, i * 360.0 / n))
		q.add(prim("prism"), tr * Meshes.xf(Vector3(0, r * 0.58, 0), Vector3(0, 0, 180), Vector3(r * 0.42, r * 0.85, 0.35)), CHEESE)
		q.add(prim("box"), tr * Meshes.xf(Vector3(0, r * 1.0, 0), Vector3.ZERO, Vector3(r * 0.46, 0.28, 0.45)), RIND)
		for j in 3: q.add(prim("cyl", 1, 1, 10), tr * Meshes.xf(Vector3((j - 1) * r * 0.085, r * (0.68 + 0.13 * (j % 2)), 0), Vector3(90, 0, 0), Vector3(r * 0.05, 0.4, r * 0.05)), HOLE)
	return q

static func _windrad(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 8.0 + l * 1.25
	k.wheel(0, 0.9, 0, 4.4, 1.7)
	k.cy(0, 1.7, 0, 3.0, 2.0, h, CREAM, Vector3.ZERO, 20)
	for i in 1 + l / 3: k.cy(0, 2.6 + i * h * 0.24, 0, 3.0 - i * 0.24, 2.9 - i * 0.24, h * 0.09, [BLUE, RED, GREEN, CHEESE][i], Vector3.ZERO, 20)
	var y := h + 1.7
	var skin := Color("f3c7a2")
	var gray := Color("d8d8e0")
	k.s(0, y + 0.8, 0, 2.6, skin, Vector3(1, 0.95, 1), 20)
	k.s(0, y + 2.0, -0.6, 2.5, gray, Vector3(1.05, 0.85, 1), 18)     # Haare
	k.s(0, y + 4.1, -0.8, 1.1, gray)
	for sx: float in [-1.0, 1.0]:
		k.s(sx * 1.35, y + 0.2, 1.9, 0.95, Color("f59a90"), Vector3(1, 0.95, 0.8))
		k.s(sx * 0.85, y + 1.6, 2.15, 0.4, WHITE, Vector3(1, 1, 0.6))
		k.s(sx * 0.85, y + 1.6, 2.4, 0.18, DARK)
		k.ring(sx * 0.85, y + 1.6, 2.35, 0.58, 0.08, DARK, Vector3(90, 0, 0))
	k.cy(0, y + 0.2, 2.9, 0.35, 0.45, 1.6, skin.darkened(0.1), Vector3(90, 0, 0))
	k.b(0, 0, 4.2, 1.7, 2.8, 0.6, WOOD)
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
	if t >= 4: k.crown(0, y + 4.9, -0.8, 1.25)

# --- 4 Fahrschule: Roboterkopf mit L-Schild, Rundkurs mit Käsewagen ---------------
static func _fahrschule(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var h := 4.5 + l * 0.35
	var neon := Color(0.25, 0.95, 1.0, 0.5)
	k.b(0, 0.05, 1.0, 24.5, 0.14, 15.0, Color("5a5866"))                 # Asphalt
	k.b(0, 0.05, 1.2, 14.0, 0.3, 6.6, Color("7cc060"))
	for i in 14:
		var a := i * TAU / 14
		k.b(cos(a) * 9.6, 0.2, 1.2 + sin(a) * 5.4, 1.0, 0.03, 0.25, WHITE)
	k.b(0, 0.3, 0, 7.5, h, 5.5, Color("8fa3bd"))                          # Kopf
	k.b(0, 0.3, 0, 7.9, 0.9, 5.9, STEEL.darkened(0.3))
	k.b(0, h * 0.5, 2.8, 6.2, h * 0.36, 0.3, DARK)
	for sx: float in [-1.0, 1.0]:
		k.s(sx * 1.6, h * 0.68, 3.0, 0.75, neon, Vector3(1, 1, 0.4))
		k.cy(sx * 4.1, h * 0.55, 0, 1.0, 1.0, 0.8, RED, Vector3(0, 0, 90))
		k.cy(sx * 4.4, h * 0.55, 0, 0.35, 0.35, 1.3, CHEESE, Vector3(0, 0, 90))
	k.b(0, 0.3, 2.8, 2.2, 2.0, 0.35, Color("6e4bb0"))
	o.boxes.append([0, 0, 8, 5.8, h])
	k.b(0, h + 0.3, 0, 8.4, 0.35, 6.4, DARK)
	k.b(0, h + 0.65, 0, 3.8, 3.0, 0.8, WHITE)                             # L-Schild
	k.b(-0.6, h + 1.1, 0.42, 0.55, 2.1, 0.1, RED)
	k.b(0.2, h + 1.1, 0.42, 1.7, 0.55, 0.1, RED)
	k.b(0.6, h + 1.1, -0.42, 0.55, 2.1, 0.1, RED)
	k.b(-0.2, h + 1.1, -0.42, 1.7, 0.55, 0.1, RED)
	for i in 6 + l:                                                         # Hütchen
		var a := i * 2.399
		var p := Vector2(cos(a) * 6.3, 1.2 + sin(a) * 2.9)
		if absf(p.x) > 4.8: k.cy(p.x, 0.35, p.y, 0.42, 0.06, 1.0, Color("ff7a1e"), Vector3.ZERO, 8)
	var car := Kit.new()
	car.wheel(0, 0.95, 0, 1.15, 0.7)
	car.b(0, 1.25, 0.25, 0.75, 0.75, 0.6, STEEL)
	car.b(0, 1.95, 0.25, 0.85, 0.65, 0.7, STEEL.lightened(0.2))
	car.b(0, 2.15, -0.12, 0.6, 0.2, 0.06, neon)
	car.ring(0, 1.65, -0.5, 0.35, 0.07, DARK, Vector3(60, 0, 0))
	for sx: float in [-0.7, 0.7]:
		for sz: float in [-0.7, 0.7]: car.cy(sx, 0.42, sz, 0.42, 0.42, 0.35, DARK, Vector3(0, 0, 90), 10)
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
		k.cy(10.6, th + 1.6, -6.4, 2.8, 1.8, 0.7, RED)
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
		k.cy(x, r * 0.42, z, r * 0.5, r * 0.5, 0.5, STEEL.darkened(0.2), Vector3(90, 0, 0), 22)
		k.cy(x, r * 0.42, z + 0.2, r * 0.42, r * 0.42, 0.6, STEEL, Vector3(90, 0, 0), 22)
		for j in 8: k.s(x + cos(j * TAU / 8) * r * 0.46, r * 0.42 + sin(j * TAU / 8) * r * 0.46, z + 0.3, 0.2, GOLD, Vector3.ONE, 6)
		for j in 5: k.ring(x, 0.6, -7.5 + j * 2.8, r * 1.01, 0.18, Color("a86a34"), Vector3(90, 0, 0))
		o.boxes.append([x, -2.0, r * 1.9, 14.5, r])
	var hw := Kit.new()                                                      # Tresorräder
	hw.ring(0, 0, 0, r * 0.2, 0.14, GOLD, Vector3(90, 0, 0))
	for j in 3: hw.b(0, 0, 0, r * 0.52, 0.18, 0.2, GOLD, Vector3(0, 0, j * 60 + 0.01))
	_spins(o, hw, range(n).map(func(i: int) -> Vector3: return Vector3((i - (n - 1) * 0.5) * (r * 2.0 + 0.2), r * 0.42, z + 0.7)), 0.8)
	var ny := r + 0.4                                                        # die Nase
	var q := 0.8 + l * 0.05
	var skin := Color("f0b890")
	k.s(0, ny + 1.1 * q, 2.6, 1.9 * q, skin, Vector3(0.9, 1.1, 1.0), 18)
	k.s(0, ny + 2.9 * q, 1.5, 1.2 * q, skin, Vector3(0.8, 1.7, 0.9), 16)
	for sx: float in [-1.0, 1.0]:
		k.s(sx * 1.45 * q, ny + 0.6 * q, 2.4, 1.05 * q, skin, Vector3(1, 0.85, 1.1))
		k.s(sx * 0.85 * q, ny + 0.2 * q, 2.5 + 1.75 * q, 0.5 * q, Color("7a4030"), Vector3(1, 0.8, 0.6))
		k.b(sx * 1.35 * q, ny + 3.6 * q, 2.0, 0.4 * q, 4.4 * q, 0.9 * q, Color("e8b45a"), Vector3(0, 0, -sx * 14))
	k.ring(0, ny + 3.4 * q, 2.0, 1.2 * q, 0.2, STEEL, Vector3(90, 0, 0))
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
	k.wins(0, h * 0.5, 10.6, 3, 1, 3.4, 2, 1.7, 1.4)
	k.b(0, 0, 10.6, 2.4, 2.3, 0.3, DARK)
	k.roof(0, h, 6.0, 14.0, 3.6, 11.0, green)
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
		k.roof(0, a.y + 2.6, a.z, 9.0, 2.8, 7.5, green)
		k.b(e.x - 4.0, 0, e.z, 9.0, 20.5, 9.0, STONE)                          # Bergstation
		k.b(e.x + 0.2, 16.5, e.z, 1.0, 3.6, 5.5, DARK)
		k.roof(e.x - 4.0, 20.5, e.z, 11.0, 4.0, 11.0, RED)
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
	g.b(0, -1.5, 0, 0.14, 1.6, 0.14, DARK)
	g.wheel(0, -2.9, 0, 1.45, 1.7, Vector3(0, 0, 90))
	g.b(0, -2.95, 0, 1.98, 0.9, 1.5, Color(0.55, 0.85, 1.0, 0.6))
	g.b(0, -4.5, 0, 1.9, 0.3, 2.2, RED)
	for sx: float in [-0.4, 0.4]:
		g.s(sx, -1.35, signf(sx) * 0.4, 0.34, Color("8d8894"))
		for ex: float in [-0.2, 0.2]: g.s(sx + ex, -1.05, signf(sx) * 0.4, 0.2, PINK, Vector3(1, 1, 0.4), 8)
	_path(o, g, pts, 2 + l if big else l, 5.0 if big else 2.5, {"swing": true})
	var wh := Kit.new()
	wh.ring(0, 0, 0, 1.7, 0.16, CHEESE)
	for j in 3: wh.b(0, 0, 0, 3.2, 0.16, 0.3, STEEL, Vector3(0, j * 60, 0.01))
	_move(o, wh, "spin", a + Vector3(0, 0.1, 0), {"axis": Vector3.UP, "speed": 2.0})
	if t >= 1: _sign(k, o, "KÄSE-LIFT", 0, h + 0.2, 11.9, 1.2, Color("ffffff"), Color("1f5a46"), LIT)
	if t >= 3:
		for sx: float in [-1.0, 1.0]:
			k.b(sx * 6.5, 0, 5.0, 2.2, h + 2.0, 6.0, Color("e8a04a"))
			k.roof(sx * 6.5, h + 2.0, 5.0, 3.0, 2.0, 7.0, green)
			k.b(sx * 6.5, h * 0.6, 8.0, 1.2, 1.6, 0.2, LIT)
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
	k.b(3.5, 0, 5.2, 4.6, 3.8, 0.5, DARK)                                     # Tor + Band
	k.b(3.5, 3.8, 5.3, 5.2, 0.6, 0.7, CHEESE)
	var a := Vector3(3.5, 1.0, 5.0)
	var e := Vector3(3.5, 1.0, 11.3)
	_belt(k, a, e, 2.0)
	o.boxes.append([3.5, 8.2, 2.4, 6.0, 1.2])
	var laib := Kit.new()
	laib.wheel(0, 0.32, 0, 0.75, 0.55)
	_path(o, laib, [a, e], 3 + t / 2, 1.5)
	for sx: float in [-1.0, 1.0]: k.b(3.5 + sx * 1.6, 0, 7.6, 0.4, 5.2, 0.6, RED)    # Stempel
	k.b(3.5, 5.0, 7.6, 3.8, 0.7, 1.0, RED)
	var st := Kit.new()
	st.cy(0, 0.6, 0, 0.3, 0.3, 2.0, STEEL)
	st.cy(0, 0, 0, 0.95, 0.75, 0.6, RED.darkened(0.2))
	_move(o, st, "stamp", Vector3(3.5, 1.75, 7.6), {"amp": 1.3, "speed": 2.4})
	if t >= 1: _sign(k, o, "KÄSEWERK", 3.4, h + 0.7, 5.6, 1.5, Color("fff0a0"), Color("3a2030"), Color(1.0, 0.5, 0.2, 0.5))
	if t >= 2:                                                               # Rohre und Fondue-Tank
		k.cy(11.3, 0, 8.6, 1.9, 1.9, 5.5, STEEL, Vector3.ZERO, 20)
		k.s(11.3, 5.5, 8.6, 1.9, STEEL.lightened(0.1), Vector3(1, 0.6, 1))
		k.cy(11.3, 1.6, 8.6, 1.96, 1.96, 1.8, LIT, Vector3.ZERO, 20)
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
		k.cy(-8.1 + i * 2.7, 1.4, 5.2, 0.62, 0.52, 5.4, WHITE, Vector3.ZERO, 14)
		k.b(-8.1 + i * 2.7, 6.5, 5.2, 1.5, 0.45, 1.5, CHEESE)
	k.b(0, 7.0, 1.4, 19.0, 0.8, 9.6, WHITE)
	k.roof(0, 7.8, 1.4, 19.6, 3.4, 9.8, CREAM)
	k.wheel(0, 9.0, 6.3, 1.15, 0.4, Vector3(90, 0, 0))
	k.b(0, 1.4, 3.4, 2.8, 3.8, 0.3, DARK)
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
	coin.cy(0, 0, 0, 1.9, 1.9, 0.5, GOLD, Vector3(90, 0, 0), 24)
	coin.wheel(0, 0, 0, 1.5, 0.6, Vector3(90, 0, 0))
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
		var from := k.c.size()
		k.cow(-8.6, 1.3, 10.0, 1.3, 60.0)
		k.gild(from)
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
		k.add(prim("cyl", 1, 0.6, 4), Transform3D(Basis.from_scale(Vector3(w * 0.72, 1.1, d * 0.72)) * Basis(Vector3.UP, PI / 4), Vector3(-15.0, y + 3.5, -5.5)), Color("e0567e"))
		for sx: float in [-1.0, 1.0]: k.s(-15.0 + sx * w * 0.5, y + 3.2, -5.5 + d * 0.5, 0.3, GOLD, Vector3.ONE, 8)
	k.cy(-15.0, fl * 3.7, -5.5, 0.5, 0.05, 2.2, GOLD)
	k.b(-15.0, 0, -1.7, 2.2, 2.3, 0.3, DARK)
	o.boxes.append([-15, -5.5, 11.5, 7.5, 4])
	var q := 1.3 + l * 0.05                                                   # Riesenkuh in der Wanne
	var bx := 12.0
	var bz := -3.2
	k.cy(bx, 0.3, bz, 3.4 * q, 4.0 * q, 2.7 * q, WHITE, Vector3.ZERO, 28)
	k.ring(bx, 3.0 * q, bz, 4.0 * q, 0.2, Color("ffd0dc"))
	k.cy(bx, 0.3 + 1.1 * q, bz, 3.85 * q, 3.95 * q, 0.45 * q, Color("ff8ab4"), Vector3.ZERO, 28)
	k.cy(bx, 2.8 * q, bz, 3.8 * q, 3.8 * q, 0.2, WHITE, Vector3.ZERO, 28)
	for i in 16:                                                              # Schaum
		var a := i * TAU / 16
		k.s(bx + cos(a) * 3.1 * q, 3.0 * q + (i % 3) * 0.2, bz + sin(a) * 3.1 * q, (0.7 + 0.2 * (i % 3)) * q, Color("ffffff") if i % 4 else Color("ffd8ea"), Vector3.ONE, 8)
	o.boxes.append([bx, bz, 6.6 * q, 6.6 * q, 2.7 * q])
	var c := Kit.new()                                                        # Kopf wippt entspannt
	c.s(0, 0, 0, 1.75 * q, WHITE, Vector3(1, 1.05, 0.95), 18)
	c.s(0.9 * q, 0.75 * q, 0.35 * q, 1.05 * q, DARK)
	c.s(0, -0.6 * q, 1.2 * q, 1.35 * q, PINK, Vector3(1.05, 0.65, 0.75), 16)
	for sx: float in [-1.0, 1.0]:
		c.cy(sx * 0.72 * q, 0.55 * q, 1.62 * q, 0.55 * q, 0.55 * q, 0.2 * q, Color("5fbf4a"), Vector3(80, 0, 0), 16)
		c.cy(sx * 0.72 * q, 0.55 * q, 1.67 * q, 0.44 * q, 0.44 * q, 0.2 * q, Color("d8f5a8"), Vector3(80, 0, 0), 16)
		c.s(sx * 0.5 * q, -0.45 * q, 2.1 * q, 0.17 * q, Color("c2596c"))
		c.s(sx * 2.1 * q, 0.5 * q, 0, 0.75 * q, WHITE if sx < 0 else DARK, Vector3(1.2, 0.5, 0.4))
		c.cy(sx * 1.3 * q, 1.9 * q, -0.1, 0.3 * q, 0.04, 1.3 * q, Color("e8d6a8"), Vector3(0, 0, -sx * 25))
	c.s(0, 1.75 * q, 0, 1.1 * q, Color("ff6fa8"), Vector3(1, 0.75, 1))           # Handtuch-Turban
	c.s(0, 2.35 * q, 0, 0.6 * q, Color("ff8fc0"))
	_move(o, c, "bob", Vector3(bx, 4.6 * q, bz + 0.4), {"amp": 0.22 * q, "speed": 1.4})
	for i in mini(3 + t * 2, 11):                                             # Schirme
		var x := -25.5 + i * 4.6
		if absf(x) < 2.2: continue
		k.cy(x, 0, 9.8, 0.08, 0.08, 2.8, WHITE, Vector3.ZERO, 6)
		k.cy(x, 2.6, 9.8, 1.5, 0.05, 0.8, [RED, CHEESE, BLUE][i % 3], Vector3.ZERO, 10)
	if t >= 1: _sign(k, o, "MUH-SPA", 0.4, 7.0, -8.6, 2.0, Color("ffffff"), Color("a8386a"), LIT)
	if t >= 1:
		for sx: float in [-1.0, 1.0]: k.b(0.4 + sx * 3.8, 0, -8.9, 0.3, 6.0, 0.3, WHITE)
	if t >= 2:                                                                # Rutsche
		k.cy(24.5, 0, -8.0, 0.9, 0.9, 9.0, STEEL)
		k.cy(24.5, 9.0, -8.0, 1.8, 1.8, 0.4, CHEESE)
		k.cy(24.5, 10.7, -8.0, 2.2, 0.05, 1.6, RED)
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
		du.s(0, 0.9, 0, 1.8, Color("ffd62e"), Vector3(1, 0.75, 1.25), 18)
		du.s(0, 2.5, 0.9, 1.15, Color("ffd62e"), Vector3.ONE, 16)
		du.b(0, 2.35, 2.2, 1.05, 0.3, 1.0, Color("ff7a1e"), Vector3(5, 0, 0))
		for sx: float in [-0.5, 0.5]: du.s(sx, 2.8, 1.85, 0.19, DARK)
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
	k.wins(0, 1.9, 1.55, int(hw / 3.2), 1, 3.0, 2, 1.6, 2.4)
	k.b(0, 0, 1.6, 3.4, 3.6, 0.3, DARK)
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
		if i % 2: k.b(x, 0.75, 4.4, 1.4, 1.2, 1.4, WOOD.lightened(0.2))
		k.wheel(x, 1.05 + (1.2 if i % 2 else 0.0), 4.4, 0.8, 0.5)
	var tx := -hw * 0.5 + 1.0                                                 # Uhrturm
	var th := 10.0 + l * 1.3
	k.b(tx, 0, -1.0, 4.6, th, 4.6, Color("e8a87c"))
	k.b(tx, th, -1.0, 5.4, 0.6, 5.4, CREAM)
	k.add(prim("cyl", 1, 0, 4), Meshes.xf(Vector3(tx, th + 2.4, -1.0), Vector3(0, 45, 0), Vector3(3.9, 3.8, 3.9)), Color("3f7a8c"))
	k.flag(tx, th + 4.2, -1.0, 2.2, RED)
	k.wheel(tx, th - 2.4, 1.4, 1.9, 0.4, Vector3(90, 0, 0), WOOD, CREAM)
	o.boxes.append([tx, -1, 4.6, 4.6, 9])
	for i in 2:                                                               # Uhr geht falsch rum
		var hd := Kit.new()
		hd.b(0, 0, 0, 0.18, 1.5 - i * 0.4, 0.1, DARK)
		_move(o, hd, "spin", Vector3(tx, th - 2.4, 1.75 + i * 0.1), {"axis": Vector3.BACK, "speed": 1.5 - i * 1.3})
	var e := Kit.new()                                                        # Lok, fährt nach -Z
	e.b(0, 0.5, 0.2, 1.9, 0.4, 4.2, DARK)
	e.cy(0, 1.65, -0.5, 0.85, 0.85, 2.7, RED, Vector3(90, 0, 0))
	e.cy(0, 1.65, -1.9, 0.9, 0.9, 0.3, GOLD, Vector3(90, 0, 0))
	e.wheel(0, 1.65, -2.05, 0.7, 0.16, Vector3(90, 0, 0))
	e.b(0, 0.9, 1.5, 2.0, 2.3, 1.6, RED.darkened(0.1))
	e.b(0, 2.0, 1.5, 2.06, 0.8, 1.1, LIT)
	e.b(0, 3.2, 1.5, 2.4, 0.25, 2.1, CHEESE)
	e.cy(0, 2.3, -1.2, 0.28, 0.5, 1.2, DARK)
	e.add(prim("prism"), Meshes.xf(Vector3(0, 0.55, -2.4), Vector3(-90, 0, 0), Vector3(2.0, 1.0, 0.7)), CHEESE)
	var w := Kit.new()
	w.b(0, 0.5, 0, 1.9, 0.35, 3.6, DARK)
	w.b(0, 0.85, 0, 2.0, 0.7, 3.6, Color("4a8ad0"))
	for i in 3: w.wheel(0, 1.65, (i - 1) * 1.15, 0.95, 0.85, Vector3(90, 0, 0))
	for sx: float in [-0.95, 0.95]:
		for z: float in [-1.2, 0.0, 1.4]: e.cy(sx, 0.5, z, 0.5, 0.5, 0.2, CHEESE, Vector3(0, 0, 90), 12)
		for z: float in [-1.1, 1.1]: w.cy(sx, 0.45, z, 0.45, 0.45, 0.2, STEEL, Vector3(0, 0, 90), 12)
	var sp := 8.0 if big else 5.0
	_path(o, e, pts, 1, sp, {"gap": 4.3, "train": true, "puff": Vector3(0, 3.8, -1.2)})
	_path(o, w, pts, l + 1, sp, {"gap": 4.3, "lag": 4.4, "train": true})
	if t >= 1: _sign(k, o, "KÄSE-BAHNHOF", 1.5, h + 1.0, 2.4, 1.5, Color("fff0a0"), Color("1f3a48"), LIT)
	if t >= 3:                                                                # zweiter Turm, Wasserturm
		k.b(-tx, 0, -1.0, 4.6, th - 3.0, 4.6, Color("e8a87c"))
		k.add(prim("cyl", 1, 0, 4), Meshes.xf(Vector3(-tx, th - 1.0, -1.0), Vector3(0, 45, 0), Vector3(3.9, 3.8, 3.9)), Color("3f7a8c"))
		k.wins(-tx, 3.0, 1.4, 1, 3, 1, 3.2, 1.4, 1.8, true)
		o.boxes.append([-tx, -1, 4.6, 4.6, 9])
		for sx: float in [-1.0, 1.0]:
			for sz: float in [-1.0, 1.0]: k.cy(26.5 + sx * 1.2, 0, -5.0 + sz * 1.2, 0.16, 0.16, 5.0, WOOD, Vector3.ZERO, 6)
		k.wheel(26.5, 6.4, -5.0, 2.2, 2.8)
		k.cy(26.5, 7.8, -5.0, 2.5, 0.05, 1.6, RED)
	if t >= 4: k.wheel(tx, th + 8.0, -1.0, 1.4, 0.7, Vector3(90, 0, 0), GOLD, CHEESE)

# --- 11 Labor: Riesenkolben, Kuppel, kreisende Käseatome, Lochportal --------------
static func _labor(k: Kit, o: Dictionary, l: int, t: int) -> void:
	var q := 1.0 + l * 0.055
	var goo := Color(0.45, 1.0, 0.35, 0.55)
	var violet := Color("7a5ad0")
	var zc := -2.0
	k.cy(0, 0, zc, 7.4, 7.0, 1.2, WHITE, Vector3.ZERO, 24)                       # Kolben-Haus
	k.cy(0, 1.2, zc, 5.0 * q, 3.4 * q, 3.8 * q, goo, Vector3.ZERO, 24)
	k.cy(0, 1.2 + 3.8 * q, zc, 3.4 * q, 1.4 * q, 4.4 * q, Color("bfe8f5"), Vector3.ZERO, 24)
	k.cy(0, 1.2 + 8.2 * q, zc, 1.4 * q, 1.4 * q, 3.0 * q, Color("d8f4ff"), Vector3.ZERO, 20)
	k.ring(0, 1.2 + 11.2 * q, zc, 1.6 * q, 0.2, WHITE)
	var top := 1.2 + 11.4 * q
	for i in 12:                                                                  # Blasen
		var by := (i % 5) * 0.75 * q
		var br := 5.0 * q - by * 0.42
		k.s(cos(i * 2.4) * br, 1.7 + by, zc + sin(i * 2.4) * br, 0.35 + 0.15 * (i % 3), Color(0.85, 1.0, 0.6, 0.5), Vector3.ONE, 8)
	for i in 5: k.b(0, 1.2 + (4.6 + i * 0.75) * q, zc + (3.1 - i * 0.34) * q, 1.6 - (i % 2) * 0.6, 0.16, 0.5, RED)   # Messstriche
	k.b(0, 0, 5.4, 3.6, 3.4, 2.4, WHITE)                                          # Eingang
	k.b(0, 0.1, 6.6, 2.2, 2.4, 0.2, Color(0.4, 0.9, 1.0, 0.6))
	k.b(0, 3.4, 5.4, 4.2, 0.4, 3.0, violet)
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
		_sign(k, o, "LOCHFORSCHUNG", 0, 4.9, 6.8, 0.95, Color("c8ffa0"), Color("241a44"), Color(0.6, 0.4, 1.0, 0.5))
	if t >= 2:                                                                    # Reagenzgläser
		for i in 4:
			var c: Color = [Color(1, 0.4, 0.6, 0.55), Color(0.3, 0.8, 1, 0.55), Color(1, 0.85, 0.2, 0.55), goo][i]
			var gh := (i % 2) * 1.2
			var gz := -9.0 + i * 2.5
			k.cy(9.4, 1.2, gz, 0.8, 0.8, 3.2 + gh, c, Vector3.ZERO, 14)
			k.cy(9.4, 4.3 + gh, gz, 0.8, 0.8, 1.8, Color("d8f4ff"), Vector3.ZERO, 14)
			k.s(9.4, 1.2, gz, 0.8, c)
			k.ring(9.4, 6.1 + gh, gz, 0.85, 0.12, WHITE)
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
	hd.cy(0, 0, 0, 1.3 * q, 1.1 * q, 1.2 * q, DARK)
	hd.b(0, 1.1 * q, 0, 6.6 * q, 4.4 * q, 5.0 * q, STEEL.lightened(0.15))
	hd.b(0, 2.6 * q, 2.5 * q, 5.6 * q, 1.9 * q, 0.3, DARK)
	for sx: float in [-1.0, 1.0]:
		hd.s(sx * 1.4 * q, 3.55 * q, 2.6 * q, 0.75 * q, Color(0.3, 0.95, 1.0, 0.5), Vector3(1, 1, 0.4))
		hd.cy(sx * 3.5 * q, 3.2 * q, 0, 1.0 * q, 1.0 * q, 0.8 * q, RED, Vector3(0, 0, 90))
	for i in 5: hd.b((i - 2) * 0.8 * q, 1.5 * q, 2.55 * q, 0.6 * q, 0.6 * q, 0.2, LIT)
	hd.cy(0, 5.5 * q, 0, 2.2 * q, 2.2 * q, 1.1 * q, WHITE, Vector3.ZERO, 18)           # Kochmütze
	for i in 6: hd.s(cos(i * TAU / 6) * 1.5 * q, 7.0 * q, sin(i * TAU / 6) * 1.5 * q, 1.35 * q, WHITE, Vector3.ONE, 10)
	if t >= 4: hd.crown(0, 8.0 * q, 0, 1.4 * q)
	_move(o, hd, "swing", Vector3(0, y0 + bh + 0.7, zc), {"axis": Vector3.UP, "amp": 0.5, "speed": 0.7})
	var arm := Kit.new()                                                            # rechter Arm rührt
	var ay := y0 + bh * 0.82
	var sh := Vector3(6.2 * q, ay, zc)
	var pot := Vector3(7.6, 0, 6.0)
	var hand := Vector3(pot.x - sh.x, 5.6 - ay, pot.z - sh.z)
	var elbow := hand * 0.5 + Vector3(1.6 * q, 0.6 * q, -0.6)
	arm.pipe([Vector3.ZERO, elbow, hand], 0.6 * q, [dst])
	arm.s(elbow.x, elbow.y, elbow.z, 1.0 * q, RED)
	arm.s(hand.x, hand.y, hand.z, 0.95 * q, STEEL)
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
			k.cy(x, 0.7, z, 0.75, 0.6, ch, marble, Vector3.ZERO, 14)
			k.wheel(x, ch + 1.1, z, 1.25, 0.8)
			k.cy(x, ch + 1.5, z, 0.3, 0.6, 0.6, DARK)
			k.cy(x, ch + 2.0, z, 0.5, 0.02, 1.4, Color(1.0, 0.55, 0.15, 0.5), Vector3.ZERO, 8)
			o.boxes.append([x, z, 1.8, 1.8, 6])
	var q := 2.6 + l * 0.18                                                          # der Große Laib
	var gy := y + q * (1.35 if t < 2 else 1.7)
	k.s(0, y + 0.5, -1.5, q * 1.25, Color("d85a8a"), Vector3(1, 0.28, 0.8), 20)       # Kissen
	var skin := Color("f3c7a2")
	var g := Kit.new()
	var f := q * 0.42
	g.wheel(0, 0, 0, q, q * 0.75, Vector3(90, 0, 0))
	for sx: float in [-1.0, 1.0]:
		for i in 5:                                                                  # geschlossene Augen als Bögen
			var a := PI + (i - 2) * 0.55 + PI * 0.5
			g.s(sx * q * 0.36 + cos(a) * q * 0.16, q * 0.2 + sin(a) * q * 0.12, f, q * 0.05, DARK, Vector3.ONE, 6)
		g.s(sx * q * 0.58, -q * 0.12, f, q * 0.13, PINK, Vector3(1, 0.7, 0.3), 10)
		g.pipe([Vector3(sx * q * 0.95, -q * 0.2, 0), Vector3(sx * q * 1.15, -q * 0.7, f), Vector3(sx * q * 0.75, -q * 0.78, f * 1.6)], q * 0.1, [skin])
		g.s(sx * q * 0.75, -q * 0.78, f * 1.6, q * 0.17, skin)
		g.s(sx * q * 0.45, -q * 0.98, f * 0.9, q * 0.3, Color("ff9a3a"), Vector3(1.6, 0.6, 1.2))
	for i in 5: g.s((i - 2) * q * 0.07, -q * 0.24 + absf(i - 2.0) * q * 0.03, f, q * 0.045, Color("a8402f"), Vector3.ONE, 6)
	g.s(0, q * 0.55, f, q * 0.08, Color(1.0, 0.3, 0.4, 0.5))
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
				k.b(sx * 21.0, i * 3.0 + 0.6, -1.0 + pw * 0.5, 1.2, 1.3, 0.15, LIT)
				k.add(prim("cyl", 1, 0.55, 4), Meshes.xf(Vector3(sx * 21.0, i * 3.0 + 2.7, -1.0), Vector3(0, 45, 0), Vector3(pw * 0.95, 0.8, pw * 0.95)), CHEESE)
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
	rk.cy(0, 0.8, 0, r * 0.9, r, h * 0.62, WHITE, Vector3.ZERO, 22)
	rk.cy(0, 0.8 + h * 0.62, 0, r, r * 0.55, h * 0.2, CHEESE, Vector3.ZERO, 22)
	rk.cy(0, 0.8 + h * 0.82, 0, r * 0.55, 0.05, h * 0.16, RED, Vector3.ZERO, 22)
	rk.cy(0, 0.8 + h * 0.12, 0, r * 1.0, r * 1.01, h * 0.09, RED, Vector3.ZERO, 22)
	rk.cy(0, 0.8 + h * 0.5, 0, r * 1.02, r * 1.02, h * 0.07, CHEESE, Vector3.ZERO, 22)
	rk.cy(0, 0, 0, r * 0.75, r * 0.5, 0.9, DARK)
	for i in 7: rk.s(cos(i * 2.4) * r * 0.82, 0.8 + h * (0.65 + 0.015 * i), sin(i * 2.4) * r * 0.82, r * 0.18, HOLE, Vector3.ONE, 8)
	rk.ring(0, 0.8 + h * 0.36, r * 0.96, r * 0.45, 0.2, STEEL, Vector3(90, 0, 0))        # Maus guckt raus
	rk.s(0, 0.8 + h * 0.36, r * 0.9, r * 0.4, Color(0.5, 0.85, 1.0, 0.6), Vector3(1, 1, 0.4))
	rk.s(0, 0.8 + h * 0.35, r * 1.0, r * 0.2, Color("8d8894"))
	for sx: float in [-1.0, 1.0]: rk.s(sx * r * 0.17, 0.8 + h * 0.35 + r * 0.2, r * 1.0, r * 0.12, PINK, Vector3(1, 1, 0.4), 8)
	for i in 4:
		var a := deg_to_rad(i * 90.0 + 45.0)
		rk.add(prim("prism"), Meshes.xf(Vector3(sin(a) * r * 1.35, 0.6 + h * 0.13, cos(a) * r * 1.35), Vector3(0, i * 90.0 + 135.0, 0), Vector3(r * 1.5, h * 0.3, 0.3)), RED)
	var nb: int = [0, 0, 2, 4, 4][t]                                                     # Booster
	for i in nb:
		var p := Vector3(cos(i * TAU / nb), 0, sin(i * TAU / nb)) * r * 1.6
		rk.cy(p.x, 0.5, p.z, r * 0.5, r * 0.5, h * 0.42, CHEESE if t < 4 else GOLD, Vector3.ZERO, 14)
		rk.cy(p.x, 0.5 + h * 0.42, p.z, r * 0.5, 0.04, h * 0.12, RED, Vector3.ZERO, 14)
		rk.cy(p.x, 0, p.z, r * 0.5, r * 0.32, 0.6, DARK, Vector3.ZERO, 12)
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
	k.b(14.5, 3.6, 14.0, 12.8, 0.5, 8.8, BLUE)
	o.boxes.append([14.5, 14, 12, 8, 4])
	var ds := Kit.new()                                                                 # Schüsseln
	ds.cy(0, 0, 0, 0.2, 0.2, 1.6, STEEL)
	ds.cy(0, 2.2, 0.4, 0.5, 2.1, 1.0, CHEESE, Vector3(60, 0, 0), 20)
	ds.cy(0, 2.7, 1.2, 0.08, 0.08, 1.6, STEEL, Vector3(60, 0, 0), 6)
	ds.s(0, 3.1, 1.9, 0.28, Color(1, 0.3, 0.3, 0.5))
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
		mo.b(0, -2.0, 0, 0.12, 2.2, 0.12, DARK)
		mo.s(0, -5.2, 0, 3.3, Color(1.0, 0.9, 0.55, 0.7), Vector3.ONE, 20)
		for i in 9: mo.s(cos(i * 2.4) * 2.6, -5.2 + (i - 4) * 0.5, sin(i * 2.4) * 2.6, 0.8, Color("d8b04a"), Vector3.ONE, 8)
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
		k.b(hx * 0.1, 0.6, -2.5, 1.2, 0.6, 1.6, GREEN)
		k.cy(hx * 0.1, 0.4, -1.4, 0.4, 0.4, 0.2, DARK, Vector3(0, 0, 90), 10)
	for sx: float in [-1.0, 1.0]: k.b(sx * 2.3, 0, hz - 0.6, 0.28, 3.6, 0.28, WOOD)
	k.b(0, 1.5, hz - 0.6, 6.6, 2.5, 0.18, Color("fff0cc") if not sketch else Color("8a93a8"))
	k.b(0, 3.95, hz - 0.6, 7.0, 0.25, 0.5, CHEESE if not sketch else STEEL)
	return k.done()

static func lamp() -> ArrayMesh:
	var k := Kit.new()
	k.cy(0, 0, 0, 0.28, 0.2, 0.5, DARK, Vector3.ZERO, 8)
	k.cy(0, 0.4, 0, 0.09, 0.07, 3.4, DARK, Vector3.ZERO, 6)
	k.s(0, 4.0, 0, 0.42, LIT, Vector3.ONE, 10)
	k.cy(0, 4.25, 0, 0.5, 0.08, 0.4, RED, Vector3.ZERO, 10)
	return k.done()

static func worker() -> ArrayMesh:                             # Maus schleppt Käse, Helm auf. Blick nach -Z
	var k := Kit.new()
	var g := Color("a8a2b0")
	k.s(0, 0.42, 0, 0.36, g, Vector3(1, 1.15, 0.95), 10)
	k.b(0, 0.2, 0, 0.66, 0.24, 0.6, Color("3d78c9"))
	k.s(0, 0.92, -0.06, 0.28, g, Vector3.ONE, 10)
	k.cy(0, 0.88, -0.34, 0.14, 0.03, 0.22, g.lightened(0.1), Vector3(-90, 0, 0), 8)
	k.s(0, 0.88, -0.46, 0.06, PINK, Vector3.ONE, 6)
	for sx: float in [-1.0, 1.0]:
		k.cy(sx * 0.27, 1.12, 0, 0.2, 0.2, 0.07, PINK, Vector3(80, 0, 0), 10)
		k.s(sx * 0.12, 0.98, -0.29, 0.05, DARK, Vector3.ONE, 6)
		k.b(sx * 0.42, 1.0, 0, 0.12, 0.8, 0.12, g, Vector3(0, 0, sx * -8))
		k.b(sx * 0.16, 0, 0, 0.18, 0.2, 0.3, DARK)
	k.s(0, 1.1, -0.04, 0.27, Color("ffd62e"), Vector3(1, 0.6, 1.05), 10)
	k.wheel(0, 1.62, 0, 0.52, 0.42)
	return k.done()

static func puff() -> ArrayMesh:
	var k := Kit.new()
	k.s(0, 0, 0, 1.0, Color.WHITE, Vector3.ONE, 8)
	k.s(0.7, 0.2, 0.2, 0.65, Color.WHITE, Vector3.ONE, 7)
	k.s(-0.6, 0.25, -0.3, 0.7, Color.WHITE, Vector3.ONE, 7)
	return k.done()

static func hammer() -> ArrayMesh:
	var k := Kit.new()
	k.b(0, 0, 0, 0.35, 4.0, 0.35, WOOD)
	k.b(0, 3.6, 0, 2.6, 1.3, 1.3, STEEL)
	k.b(1.2, 3.55, 0, 0.3, 1.4, 1.4, RED)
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
	k.wheel(0, y + 1.5 * q, 0, 1.6 * q, 1.0 * q, Vector3(90, 0, 0), GOLD, GOLD)
	var from := k.c.size()
	k.cow(0, y + 2.7 * q, 0, 1.0 * q, 90.0)
	k.gild(from)
	return k
