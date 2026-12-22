class_name Works
extends Node3D
## Die Fabrik im Hof und zwischen den Gebäuden: zeigt nur, was Farm und Empire rechnen.
## Jedes Bauteil ("Modul") ist ein einziges Netz. Drehen, Stampfen und Laufen macht shaders/fabrik.gdshader,
## die Laibe liegen in zwei MultiMeshes (shaders/laib.gdshader). Pro Bild ändern sich nur Takt, Dichte und Ampel je Gruppe.

signal sound(id: String)

const NET := 0                 # Gruppen: Fertigungsstraßen, Quark zur Presse, Band zur Rampe, Milch, Rührwerk, Melker, Schauglas, Lager
const RAW := 1
const BAND := 2
const MILK := 3
const STIR := 4
const ROBO := 5
const TANK := 6
const SHELF := 7
const GAP := 1.5               # Meter je Laib
const LOW := 0.9               # Bandhöhe am Boden
const HIGH := 6.4              # Bandhöhe über dem Dorf
const TOP := 10.5              # zweites Stockwerk
const TX := 6.6                # Hauptbänder laufen links und rechts der Hauptstraße
const WRAP := 1024.0
const WX := -35.2              # Wendeltürme
const EX := 33.0
const RAIL := Color("ffd84e")
const FRAME := Color("565266")

const W := Buildings.WOOD
const RED := Buildings.RED
const STEEL := Buildings.STEEL
const CREAM := Buildings.CREAM
const BLUE := Buildings.BLUE
const DARK := Buildings.DARK

## Anschluss eines gebauten Gebäudes ans Netz ab der Stufe from: entweder schräg in die Wand (at = Platz am Hauptband, Richtung,
## Höhe y an der Wand, Länge je Gebäudestufe, an den echten Netzen aus buildings.gd ausgemessen) oder über einen Aufzug am Zaun (lift).
const DOCKS := {
	"stall": {"from": 3, "at": Vector3(-TX, HIGH, 24.0), "dir": Vector3.LEFT, "y": 4.4, "len": [8.5, 8.1, 7.7, 7.3, 6.9, 6.5, 6.1, 5.7, 5.3, 4.9]},
	"windrad": {"from": 7, "at": Vector3(-47.0, HIGH, 33.7), "dir": Vector3.FORWARD, "y": 3.8, "len": [7.2]},
	"fahrschule": {"from": 8, "at": Vector3(49.0, HIGH, 36.0), "dir": Vector3.FORWARD, "y": 3.8, "len": [8.25]},
	"seilbahn": {"from": 8, "at": Vector3(16.0, HIGH, 36.0), "dir": Vector3.BACK, "y": 3.8, "len": [7.5]},
	"molkerei": {"from": 8, "at": Vector3(19.0, HIGH, 36.0), "lift": Vector3(19.0, 0, 33.6)},
	"wellness": {"from": 12, "at": Vector3(TX, HIGH, 89.0), "dir": Vector3.RIGHT, "y": 2.6, "len": [14.69, 14.51, 14.33, 14.15, 13.97, 13.79, 13.61, 13.43, 13.25, 13.07]},
	"keller": {"from": 13, "at": Vector3(-21.0, HIGH, 64.9), "lift": Vector3(-21.0, 0, 62.5)},
	"fabrik": {"from": 13, "at": Vector3(-54.0, HIGH, 64.9), "dir": Vector3.FORWARD, "y": 5.0, "len": [3.9]},
	"boerse": {"from": 13, "at": Vector3(46.0, HIGH, 68.2), "dir": Vector3.FORWARD, "y": 5.0, "len": [4.2]},
	"bahnhof": {"from": 14, "at": Vector3(-39.0, HIGH, 92.0), "dir": Vector3.FORWARD, "y": 5.0, "len": [4.5]},
	"labor": {"from": 14, "at": Vector3(-TX, HIGH, 110.5), "dir": Vector3.LEFT, "y": 3.2, "len": [9.7, 9.4, 9.11, 8.81, 8.52, 8.23, 7.96, 7.68, 7.41, 7.13]},
	"rakete": {"from": 14, "at": Vector3(28.0, HIGH, 98.0), "dir": Vector3.BACK, "y": 2.6, "len": [10.0]},
	"roboter": {"from": 15, "at": Vector3(-35.0, HIGH, 123.0), "lift": Vector3(-35.0, 0, 119.6)},
	"tempel": {"from": 15, "at": Vector3(-34.0, HIGH, 152.5), "lift": Vector3(-34.0, 0, 150.2)},
}

var track: Track
var _mods := {}                # Name -> {key, node, loafs, boxes}
var _mat: ShaderMaterial
var _mat_robo: ShaderMaterial
var _loaf_mat: ShaderMaterial
var _loaves: MultiMeshInstance3D
var _crates: MultiMeshInstance3D
var _dust: CPUParticles3D
var _signs := {}               # Wartende Mäuse: Name -> Label3D
var _ph := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _dens := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _alarm := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _want := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])      # Zieldichte
var _vel := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])       # Plätze pro Sekunde
var _check := 0.0
var _t := 0.0
var _milk0 := 0.0
var _stock0 := 0.0
var _hand := 0.0               # von Hand Gemachtes hält die Bänder kurz in Gang
var _squeeze := 0.0
var _first := true
var _news := {}                # seit dem letzten parade() gebaut
var _walks: Array = []         # [Körper, Richtung, Gruppe]: wer aufs Band hüpft, fährt mit

# --- Baukasten ---------------------------------------------------------------

## Buildings.Kit mit Bewegung und besonderen Flächen
class K:
	extends Buildings.Kit
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cu := PackedFloat32Array()
	var loafs: Array = []          # [Lage, Platz, Lücke, Gruppe, Aussehen]
	var boxes: Array = []          # [x, y, z, w, h, d, (Richtung, Gruppe)]
	var signs: Array = []

	func _pad() -> void:
		var d := v.size() - uv.size()
		if d <= 0: return
		var z := PackedVector2Array()
		z.resize(d)
		z.fill(Vector2.ZERO)
		uv.append_array(z)
		uv2.append_array(z)
		var f := PackedFloat32Array()
		f.resize(d * 4)
		f.fill(0.0)
		cu.append_array(f)

	func now() -> int:
		_pad()
		return v.size()

	## Alles seit from bewegt sich: 1 stampfen, 2-4 drehen x/y/z, 5 schwenken, 6 Aufzug, 7 hüpfen, 8 Dampf, 9 pumpen
	func move(from: int, kind: int, a: float, pv: Vector3, g: int) -> void:
		_pad()
		for k in range(from, v.size()):
			uv2[k] = Vector2(kind, a)
			cu[k * 4] = pv.x
			cu[k * 4 + 1] = pv.y
			cu[k * 4 + 2] = pv.z
			cu[k * 4 + 3] = g

	## Fläche seit from: 3 Ampel, 4 Schauglas (co = Unterkante, Höhe), 5 Lauflicht, 6 wird auf Stufe 20 golden
	func skin(from: int, m: int, g := 0, y0 := 0.0, h := 0.0, x := 0.0) -> void:
		_pad()
		for k in range(from, v.size()):
			uv[k] = Vector2(m, (v[k].y - y0) / h if h > 0.0 else x)
			cu[k * 4 + 3] = g

	func quad(a: Vector3, b_: Vector3, c_: Vector3, d: Vector3, nrm: Vector3, m: int, y0: float, y1: float, g: int) -> void:
		_pad()
		var k := v.size()
		v.append_array([a, b_, c_, d])
		for j in 4:
			n.append(nrm)
			c.append(Color.WHITE)
			uv.append(Vector2(m, y0 if j < 2 else y1))
			uv2.append(Vector2.ZERO)
			cu.append_array([0.0, 0.0, 0.0, float(g)])
		i.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])

	func lamp(x: float, y: float, z: float, g: int, r := 0.22) -> void:
		cy(x, y - r * 1.4, z, r * 1.2, r * 1.2, r, Buildings.DARK, Vector3.ZERO, 8)
		var f := now()
		s(x, y, z, r, Color.WHITE, Vector3.ONE, 8)
		skin(f, 3, g)

	func mouse(x: float, y: float, z: float, yaw: float, hat: Color, k_ := 1.0) -> void:
		var m := Buildings.Kit.new()
		var gr := Color("a8a2b0")
		m.s(0, 0.42, 0, 0.36, gr, Vector3(1, 1.15, 0.95), 8)
		m.b(0, 0.2, 0, 0.66, 0.24, 0.6, Color("3d78c9"))
		m.s(0, 0.92, -0.06, 0.28, gr, Vector3.ONE, 8)
		m.cy(0, 0.88, -0.34, 0.14, 0.03, 0.22, gr.lightened(0.1), Vector3(-90, 0, 0), 6)
		m.s(0, 0.88, -0.46, 0.06, Buildings.PINK, Vector3.ONE, 6)
		for sx: float in [-1.0, 1.0]:
			m.cy(sx * 0.27, 1.12, 0, 0.2, 0.2, 0.07, Buildings.PINK, Vector3(80, 0, 0), 8)
			m.s(sx * 0.12, 0.98, -0.29, 0.05, Buildings.DARK, Vector3.ONE, 6)
			m.b(sx * 0.36, 0.55, -0.22, 0.12, 0.12, 0.5, gr, Vector3(8, 0, 0))
			m.b(sx * 0.16, 0, 0, 0.18, 0.2, 0.3, Buildings.DARK)
		m.s(0, 1.1, -0.04, 0.27, hat, Vector3(1, 0.6, 1.05), 8)
		join(m, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * k_), Vector3(x, y, z)))

	func mesh(m: Material) -> ArrayMesh:
		_pad()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = i
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_CUSTOM0] = cu
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.surface_set_material(0, m)
		return out

# --- Anlegen und Abgleichen ----------------------------------------------------

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF

func setup(t: Track) -> void:
	track = t
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/fabrik.gdshader")
	_loaf_mat = ShaderMaterial.new()
	_loaf_mat.shader = load("res://shaders/laib.gdshader")
	var l := Buildings.Kit.new()
	l.cy(0, -0.21, 0, 0.58, 0.58, 0.42, Color.WHITE, Vector3.ZERO, 12)
	_loaves = _multi(l)
	var c := Buildings.Kit.new()
	c.b(0, -0.21, 0, 1.0, 0.72, 1.0, Color.WHITE)
	_crates = _multi(c)
	_dust = CPUParticles3D.new()
	_dust.mesh = Buildings.puff()
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 0.9
	_dust.amount = 26
	_dust.lifetime = 1.1
	_dust.direction = Vector3.UP
	_dust.spread = 80.0
	_dust.initial_velocity_min = 2.0
	_dust.initial_velocity_max = 6.0
	_dust.gravity = Vector3(0, -3, 0)
	_dust.scale_amount_min = 0.3
	_dust.scale_amount_max = 0.8
	_dust.color = Color("ecd9b4")
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)
	for id: String in ["milch", "stau"]:
		var b := _label({"text": "", "pos": Vector3(5.0, 4.0, -0.5) if id == "milch" else Vector3(-3.9, 3.0, 2.9), "h": 0.36, "col": Color("ffffff")}, self)
		b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		b.outline_size = 18
		b.no_depth_test = true
		b.render_priority = 2
		b.outline_render_priority = 1
		b.outline_modulate = Color("5a1a20")
		b.visible = false
		_signs[id] = b
	_milk0 = Farm.milk
	_stock0 = Farm.stock
	refresh()
	_first = false

func _multi(k: Buildings.Kit) -> MultiMeshInstance3D:
	var m := k.done()
	m.surface_set_material(0, _loaf_mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.custom_aabb = AABB(Vector3(-90, -5, -30), Vector3(180, 40, 210))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Welche Module stehen sollen und in welchem Zustand: ändert sich der Text, wird nur dieses Modul neu gebaut
func _wanted() -> Dictionary:
	var o := {}
	var n := Farm.level("linien")
	if Farm.has("robo"): o.robo = "%d" % mini(Farm.level("robo"), mini(Farm.cows(), 14))
	if Farm.has("robo") or Farm.has("leitung"): o.tank = "x"
	if Farm.has("leitung"): o.leitung = "x"
	if Farm.has("senn"): o.senn = "%d" % mini(Farm.level("senn"), 6)
	if Farm.has("presse"): o.presse = "x"
	if Farm.has("band"): o.band = "x"
	if n >= 1: o.halle_a = "%d%s" % [mini(n, 2), "a" if n >= 6 else ""]
	if n >= 3:
		o.wendel = "x"
		o.links = "%d" % _reach(n, false)
	if n >= 4: o.halle_b = "a" if n >= 6 else "x"
	if n >= 5: o.rechts = "%d" % _reach(n, true)
	if n >= 7: o.west = "x"
	if n >= 8: o.ost = "x"
	if n >= 10: o.turm_w = "x"
	if n >= 11: o.turm_o = "x"
	if n >= 13: o.quer2 = "x"
	if n >= 14: o.quer3 = "x"
	if n >= 15: o.quer4 = "x"
	if n >= 16: o.oben = "x"
	if n >= 17: o.lager_w = "x"
	if n >= 18: o.lager_o = "x"
	if n >= 19: o.ring = "x"
	if n >= 20: o.krone = "x"
	var d := ""
	for id: String in DOCKS:
		if Empire.level(id) > 0 and n >= DOCKS[id].from: d += "%s%d " % [id, Empire.level(id)]
	if d != "": o.docks = d
	return o

## So weit reichen die Hauptbänder in die Tiefe
static func _reach(n: int, right: bool) -> float:
	if n >= 15: return 152.5
	if n >= 14: return 123.0
	if n >= 12: return 98.0 if right else 92.0
	if n >= 9: return 66.5 if right else 64.9
	return 36.0 if right else 33.7

func refresh() -> void:
	var want := _wanted()
	var hit := false
	for id: String in _mods.keys():
		if want.has(id) and _mods[id].key == want[id]: continue
		(_mods[id].node as Node).queue_free()
		_walks = _walks.filter(func(x: Array) -> bool: return x[3] != id)
		if not want.has(id): _mods.erase(id)
		hit = true
	for id: String in want:
		if _mods.has(id) and _mods[id].key == want[id]: continue
		var fresh := not _mods.has(id)
		_make(id, want[id])
		if not _first and (fresh or id != "docks"):
			_news[id] = 1
			_pop(id)
		hit = true
	_mat.set_shader_parameter("gold", 1.0 if Farm.level("linien") >= 20 else 0.0)
	if hit: _fill()

## Nach dem Shop aufrufen: Was drinnen gekauft wurde, ploppt noch einmal vor aller Augen hoch
func parade() -> void:
	for id: String in _news:
		if _mods.has(id): _pop(id)
	_news.clear()

func _make(id: String, key: String) -> void:
	var k := K.new()
	var node: Node3D
	if id == "robo":
		_robo(k)
		node = _herd(k, int(key))
	else:
		match id:
			"tank": _tank(k)
			"leitung": _leitung(k)
			"senn": _senn(k, int(key))
			"presse": _presse(k)
			"band": _band(k)
			"halle_a": _halle_a(k, int(key), key.ends_with("a"))
			"wendel": _wendel(k)
			"links": _haupt(k, float(key), -1.0)
			"rechts": _haupt(k, float(key), 1.0)
			"halle_b": _halle_b(k, key == "a")
			"west": _west(k)
			"ost": _ost(k)
			"turm_w": _turm(k, WX, 33.7, -1.0)
			"turm_o": _turm(k, EX, 36.0, 1.0)
			"quer2":
				_quer(k, Vector2(-66, 64.9), RED)
				_quer(k, Vector2(62, 68.2), BLUE)
			"quer3":
				_quer(k, Vector2(-66, 92), BLUE)
				_quer(k, Vector2(64, 98), Color("58b868"))
			"quer4":
				_quer(k, Vector2(-64, 123), Color("58b868"))
				_quer(k, Vector2(-66, 152.5), RED)
				_quer(k, Vector2(64, 152.5), RED)
			"oben": _oben(k)
			"lager_w": _lager(k, -36.0)
			"lager_o": _lager(k, 36.0)
			"ring": _ring(k)
			"krone": _krone(k)
			"docks": _docks(k)
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh(_mat)
		node = mi
	add_child(node)
	for s: Dictionary in k.signs: _label(s, node)
	if k.boxes.size(): _bodies(node, k.boxes, id)
	_mods[id] = {"key": key, "node": node, "loafs": k.loafs}
	var box := AABB(k.v[0], Vector3.ZERO) if k.v.size() else AABB()
	for j in range(0, k.v.size(), 24): box = box.expand(k.v[j])
	_mods[id].mid = box

func _label(s: Dictionary, p: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = s.text
	l.font_size = 64
	l.pixel_size = s.h / 58.0
	l.modulate = s.col
	l.outline_size = 0
	l.double_sided = false
	l.position = s.pos
	l.rotation.y = s.get("yaw", PI)
	p.add_child(l)
	return l

func _bodies(p: Node3D, boxes: Array, id: String) -> void:
	var still: StaticBody3D
	for x: Array in boxes:
		var b := still
		if b == null or x.size() > 6:
			b = StaticBody3D.new()
			b.collision_layer = EmpireView.LAYER
			b.collision_mask = 0
			p.add_child(b)
			if x.size() > 6: _walks.append([b, x[6], x[7], id])
			else: still = b
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(x[3], x[4], x[5])
		cs.shape = sh
		cs.position = Vector3(x[0], x[1] + x[4] * 0.5, x[2])
		b.add_child(cs)

## Alle Laibe aller Module in die zwei MultiMeshes schreiben
func _fill() -> void:
	for crate: bool in [false, true]:
		var buf := PackedFloat32Array()
		var cnt := 0
		for id: String in _mods:
			for l: Array in _mods[id].loafs:
				if (l[4] == 2) != crate: continue
				var t: Transform3D = l[0]
				var b := t.basis
				buf.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, l[1], l[2], l[3], l[4]])
				cnt += 1
		var mm := (_crates if crate else _loaves).multimesh
		mm.instance_count = cnt
		if cnt: mm.buffer = buf

func _pop(id: String) -> void:
	var n: Node3D = _mods[id].node
	var box: AABB = _mods[id].mid
	n.scale = Vector3(1, 0.05, 1)
	n.create_tween().tween_property(n, "scale:y", 1.0, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_dust.position = Vector3(box.get_center().x, 0.4, box.get_center().z)
	_dust.emission_box_extents = Vector3(minf(box.size.x * 0.5, 14.0), 0.3, minf(box.size.z * 0.5, 14.0))
	_dust.restart()
	sound.emit("klopf")
	sound.emit("thud")

# --- Takt ------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED: set_process(is_visible_in_tree())

## Was die Fabrik gerade wirklich schafft, in Käse pro Sekunde
static func made() -> float:
	return minf(Farm.cook_rate(), Farm.milk_rate() / Farm.MILK) if starved() else Farm.cook_rate()

static func starved() -> bool:
	return Farm.has("senn") and Farm.milk < Farm.MILK * 0.5 and Farm.cook_rate() * Farm.MILK > (Farm.milk_rate() if Farm.has("leitung") else 0.0)

static func jammed() -> bool:              # der Käse kommt schneller an der Rampe an, als ihn jemand wegfährt
	return Farm.has("band") and Farm.stock > Farm.load_max() * 4.0 and Farm.cook_rate() > Farm.ship_rate() * 1.05

func _measure() -> void:
	var r := made() if Farm.has("leitung") or Farm.milk >= Farm.MILK else 0.0
	var dry := starved()
	var jam := jammed()
	var hand := _hand if not Farm.has("senn") else 0.0
	var v := clampf(0.9 + 0.55 * log(1.0 + r) / log(10.0), 0.9, 3.0)       # wenig Käse: jeder Laib einzeln, viel: volle, schnelle Bänder
	var on := r > 0.0001 or hand > 0.0
	_flow(NET, v if on else 0.0, maxf(r / v, 0.12 if r > 0.0 else 0.0) if r > 0.0 else (0.5 if hand > 0.0 else _want[NET]))
	_flow(RAW, _vel[NET], _want[NET])
	_flow(BAND, _vel[NET], _want[NET])
	_flow(STIR, (0.35 + 0.12 * v) if Farm.has("senn") and not dry else 0.06 if r > 0.0 else 0.0, 1.0)
	_alarm[RAW] = 1.0 if dry else 0.0
	_alarm[STIR] = _alarm[RAW]
	_alarm[NET] = _alarm[RAW]
	if dry:                                # Bänder schleichen, dazwischen bleiben die Laibe liegen
		_vel[NET] *= 0.45
		_vel[RAW] = _vel[NET]
	_alarm[BAND] = 1.0 if jam else 0.0
	if jam: _want[BAND] = 1.0
	var m := Farm.milk_rate()
	_flow(ROBO, clampf(0.45 + 0.1 * log(1.0 + m), 0.0, 1.6) if m > 0.0 else 0.0, 1.0)
	_flow(MILK, clampf(0.7 + 0.2 * log(1.0 + m), 0.0, 2.5) if m > 0.0 or _squeeze > 0.0 else 0.0, 1.0 if m > 0.0 or _squeeze > 0.0 else 0.0)
	var full := log(1.0 + Farm.milk) / log(1.0 + Farm.batch() * Farm.MILK * 40.0) if Farm.has("leitung") else Farm.can / maxf(Farm.pail_max() * 3.0, 0.1)
	_want[TANK] = clampf(full, 0.0, 1.0)
	_want[SHELF] = clampf(log(1.0 + Farm.stock) / log(1.0 + Farm.load_max() * 200.0), 0.15, 1.0)
	_say("milch", dry, "Wo bleibt die Milch?!")
	_say("stau", jam, "STAU! Fahr mal einer!")
	for w: Array in _walks: (w[0] as StaticBody3D).constant_linear_velocity = w[1] * _vel[w[2]] * GAP

func _flow(g: int, v: float, d: float) -> void:
	_vel[g] = v
	_want[g] = clampf(d, 0.0, 0.94)

func _say(id: String, on: bool, text: String) -> void:
	var l: Label3D = _signs[id]
	l.visible = on
	if on: l.text = text

func _process(dt: float) -> void:
	_t += dt
	_check -= dt
	_hand = maxf(_hand - dt, 0.0)
	_squeeze = maxf(_squeeze - dt, 0.0)
	if Farm.stock + Farm.done > _stock0 + 0.9: _hand = 5.0
	if Farm.milk > _milk0 + 0.01: _squeeze = 1.2
	_stock0 = Farm.stock + Farm.done
	_milk0 = Farm.milk
	if _check <= 0.0:
		_check = 0.5
		if _keys() != _wanted(): refresh()        # gebaut, gereift oder neuer Spielstand
		_measure()
	for g in 7:
		var v := _vel[g]
		if g == BAND and _alarm[BAND] > 0.5: v *= 1.0 if fmod(_t, 2.6) < 0.7 else 0.0      # Stop and go
		_ph[g] = fmod(_ph[g] + v * dt, WRAP)
		_dens[g] = move_toward(_dens[g], _want[g], dt * 0.35)
	_dens[SHELF] = move_toward(_dens[SHELF], _want[SHELF], dt * 0.35)
	_mat.set_shader_parameter("ph", _ph)
	_mat.set_shader_parameter("dens", _dens)
	_mat.set_shader_parameter("alarm", _alarm)
	_loaf_mat.set_shader_parameter("ph", _ph)
	_loaf_mat.set_shader_parameter("dens", _dens)

func _keys() -> Dictionary:
	var o := {}
	for id: String in _mods: o[id] = _mods[id].key
	return o

# --- Bänder ------------------------------------------------------------------------

## Darf hier eine Stütze stehen? Nicht auf Straßen, Bauplätzen, Gleisen und in der Schlange der Fahrer.
static func clear(x: float, z: float) -> bool:
	if z > 9.5 and absf(x) < 5.9: return false
	if x > 6.8 and x < 9.6 and z < 11.0: return false
	for id: String in Empire.LIST:
		var b: Dictionary = Empire.LIST[id]
		if absf(x - b.pos.x) < b.size.x * 0.5 + 0.3 and absf(z - b.pos.y) < b.size.y * 0.5 + 0.3: return false
		var f := EmpireView.front(id)
		if absf(z - f.y) < 1.7 and x * f.x > 0.0 and absf(x) < absf(f.x) + 3.4: return false
	for p: Vector3 in [Vector3(0, 71, 80), Vector3(0, 157, 80)]:
		if absf(z - p.y) < 2.4 and absf(x) < p.z: return false
	if absf(absf(x) - 78.0) < 2.4 and z > 69.0 and z < 159.0: return false
	return not (absf(x) > 67.0 and absf(x) < 80.0 and (absf(z - 71.5) < 7.5 or absf(z - 154.0) < 5.0))

## Förderband durch alle Punkte (Oberkante). o: w Breite, col Holm, look, legs, end = Platznummer am Ende. Gibt die nächste Platznummer zurück.
func _belt(k: K, pts: Array, g: int, o := {}) -> int:
	var w: float = o.get("w", 1.3)
	var col: Color = o.get("col", RAIL)
	var cnt := []
	var sum := 0
	for j in pts.size() - 1:
		cnt.append(maxi(roundi((pts[j] as Vector3).distance_to(pts[j + 1]) / GAP), 1))
		sum += cnt[-1]
	var slot: int = int(o.end) - sum if o.has("end") else o.get("slot", 0)
	for j in pts.size() - 1:
		var a: Vector3 = pts[j]
		var e: Vector3 = pts[j + 1]
		var len_ := a.distance_to(e)
		var bs := Basis.looking_at(e - a)
		var t := Transform3D(bs, (a + e) * 0.5)
		k.add(Buildings.prim("box"), t * Transform3D(Basis.from_scale(Vector3(w, 0.2, len_)), Vector3(0, -0.12, 0)), FRAME)
		var f := k.now()
		for sx: float in [-1.0, 1.0]: k.add(Buildings.prim("box"), t * Transform3D(Basis.from_scale(Vector3(0.14, 0.34, len_)), Vector3(sx * (w * 0.5 + 0.05), -0.05, 0)), col)
		k.skin(f, 6)
		var r := bs.x * w * 0.5
		var up := bs.y * 0.01
		k.quad(a - r + up, a + r + up, e - r + up, e + r + up, bs.y, 1, slot, slot + cnt[j], g)
		var step := len_ / float(cnt[j])
		for i: int in cnt[j]:
			k.loafs.append([Transform3D(bs, a - bs.z * step * i + bs.y * 0.23), slot + i, step, g, o.get("look", 1)])
		slot += cnt[j]
		if j < pts.size() - 2 and not o.has("round"): k.cy(e.x, e.y - 0.24, e.z, w * 0.56, w * 0.56, 0.235, FRAME.lightened(0.1), Vector3.ZERO, 12)
		if o.get("legs", true): _legs(k, a, e, w, col)
		if minf(a.y, e.y) < 1.5 and not o.has("round"):       # am Boden: Kollision, und wer draufsteht, fährt mit
			var m := (a + e) * 0.5
			var dv := (e - a).abs()
			var flat := Vector3(e.x - a.x, 0, e.z - a.z).normalized()
			if dv.x < 0.1 or dv.z < 0.1: k.boxes.append([m.x, 0.0, m.z, maxf(dv.x, w + 0.2), minf(a.y, e.y), maxf(dv.z, w + 0.2), flat, g])
	return slot

func _legs(k: K, a: Vector3, e: Vector3, w: float, col: Color) -> void:
	var len_ := Vector2(e.x - a.x, e.z - a.z).length()
	if maxf(a.y, e.y) < 0.6 or len_ < 1.0: return
	var side := Vector3(e.z - a.z, 0, a.x - e.x).normalized() * w * 0.42
	var n := maxi(int(len_ / (3.0 if a.y < 2.0 else 8.0)), 1)
	for i in n:
		for off: float in [0.0, 1.2, -1.2, 2.4, -2.4, 3.4, -3.4]:
			var u := ((i + 0.5) * len_ / n + off) / len_
			if u < 0.0 or u > 1.0: continue
			var p := a.lerp(e, u)
			if not clear(p.x + side.x, p.z + side.z) or not clear(p.x - side.x, p.z - side.z): continue
			var h := p.y - 0.2
			var th := 0.14 if h < 2.0 else 0.28
			for sg: float in [-1.0, 1.0]: k.b(p.x + side.x * sg, 0, p.z + side.z * sg, th, h, th, STEEL.darkened(0.25) if h < 2.0 else CREAM)
			if h > 2.0:
				var tr := Transform3D(Basis.looking_at(side), Vector3(p.x, 0, p.z))
				for q in int(h / 2.4): k.add(Buildings.prim("box"), tr * Transform3D(Basis.from_scale(Vector3(0.16, 0.24, w * 0.84)), Vector3(0, 1.9 + q * 2.4, 0)), col)
				k.b(p.x, 0, p.z, w + 0.5, 0.25, w + 0.5, Color("a39a8e"))
				if h > 5.0: k.boxes.append([p.x, 0.0, p.z, w + 0.1, 3.0, w + 0.1])
			break

## Aufzug: offene Säule, Körbe mit Laiben fahren hoch
func _lift(k: K, x: float, z: float, y1: float, g: int, col := BLUE, raw := false) -> void:
	for sx: float in [-0.75, 0.75]:
		for sz: float in [-0.75, 0.75]: k.b(x + sx, 0, z + sz, 0.16, y1 + 1.7, 0.16, col)
	for i in int((y1 + 1.0) / 2.4) + 1:
		for sg: float in [-0.75, 0.75]:
			k.b(x, 0.3 + i * 2.4, z + sg, 1.5, 0.12, 0.1, col)
			k.b(x + sg, 0.3 + i * 2.4, z, 0.1, 0.12, 1.5, col)
	k.b(x, y1 + 1.6, z, 2.0, 0.22, 2.0, col.darkened(0.2))
	if not raw: k.add(Buildings.prim("cyl", 1, 0, 4), Meshes.xf(Vector3(x, y1 + 2.4, z), Vector3(0, 45, 0), Vector3(1.5, 1.2, 1.5)), RED)
	k.b(x, 0, z, 1.9, 0.3, 1.9, Color("a39a8e"))
	k.lamp(x + 0.8, y1 + 2.1, z - 0.8, g)
	var n := maxi(int(y1 / 1.5), 1)
	for i in n:
		var f := k.now()
		k.b(x, 0.35, z, 1.25, 0.1, 1.25, STEEL)
		k.cy(x, 0.45, z, 0.5, 0.5, 0.4, Buildings.WHITE if raw else Buildings.RIND, Vector3.ZERO, 10)
		k.cy(x, 0.84, z, 0.44, 0.44, 0.04, CREAM if raw else Buildings.CHEESE, Vector3.ZERO, 10)
		k.move(f, 6, GAP * 0.8, Vector3(y1, 0, i * y1 / n), g)
	k.boxes.append([x, 0.0, z, 1.8, y1, 1.8])

## Wendelrutsche um eine Säule, von oben nach unten. Endet bei Winkel 0 (Richtung +x) oder a1
func _spiral(k: K, x: float, z: float, r: float, y1: float, y0: float, g: int, col: Color, a1 := 0.0, dir := 1.0) -> int:
	var seg := maxi(roundi(TAU * r / GAP), 7)
	var drop := 2.3
	var n := maxi(roundi((y1 - y0) / drop * seg), 2)
	var pts := []
	for i in n + 1: pts.append(Vector3(x + cos(a1 + dir * (n - i) * TAU / seg) * r, lerpf(y1, y0, float(i) / n), z + sin(a1 + dir * (n - i) * TAU / seg) * r))
	for i in range(0, n + 1, 3):
		var p: Vector3 = pts[i]
		k.pipe([Vector3(x, p.y - 0.5, z), p - Vector3(0, 0.2, 0)], 0.07, [STEEL], 5)
	return _belt(k, pts, g, {"w": 1.05, "col": col, "legs": false, "round": true})

func _sign(k: K, text: String, x: float, y: float, z: float, h: float, back := Color("2b2140"), both := false) -> void:
	var w := text.length() * h * 0.66 + h * 0.8
	k.b(x, y - h * 0.68, z, w, h * 1.36, 0.24, back)
	for j in 2:                                      # Lauflichter ringsum
		var c := int(w / 0.6)
		for i in c:
			var f := k.now()
			k.s(x - w * 0.5 + (i + 0.5) * w / c, y + (h * 0.78 if j else -h * 0.78), z, 0.13, Color(1.0, 0.75, 0.25, 0.5), Vector3.ONE, 6)
			k.skin(f, 5, 0, 0, 0, i * 0.25)
	k.signs.append({"text": text, "pos": Vector3(x, y, z - 0.14), "h": h, "col": Color("fff0a0")})
	if both: k.signs.append({"text": text, "pos": Vector3(x, y, z + 0.14), "h": h, "col": Color("fff0a0"), "yaw": 0.0})

# --- Hof: Melker, Leitung, Rührwerk, Presse, Band ---------------------------------

func _robo(k: K) -> void:                    # steht neben der Kuh (Kuh blickt nach +Z, Euter bei z -0.6)
	k.b(1.55, 0, -0.6, 0.9, 0.35, 0.9, DARK)
	k.b(1.55, 0.35, -0.6, 0.62, 1.1, 0.62, Color("e8ecf4"))
	k.b(1.55, 0.75, -0.6, 0.66, 0.24, 0.66, BLUE)
	k.s(1.55, 1.75, -0.6, 0.36, Color("e8ecf4"), Vector3(1, 0.9, 1), 10)
	k.b(1.55, 1.68, -0.26, 0.44, 0.16, 0.06, Color(0.2, 0.9, 1.0, 0.6))
	k.b(1.21, 1.68, -0.6, 0.06, 0.16, 0.44, Color(0.2, 0.9, 1.0, 0.6))
	k.cy(1.55, 2.05, -0.6, 0.03, 0.03, 0.3, DARK, Vector3.ZERO, 5)
	k.lamp(1.55, 2.4, -0.6, STIR, 0.1)
	var f := k.now()
	k.b(0.85, 0.42, -0.6, 1.3, 0.14, 0.16, STEEL, Vector3(0, 0, 0.01))       # Arm mit vier Bechern
	k.b(0.1, 0.34, -0.6, 0.55, 0.08, 0.55, DARK)
	for sx: float in [-0.13, 0.13]:
		for sz: float in [-0.13, 0.13]: k.cy(0.1 + sx, 0.4, -0.6 + sz, 0.07, 0.08, 0.26, Color(0.7, 0.92, 1.0, 0.7), Vector3.ZERO, 6)
	k.move(f, 9, 0.06, Vector3.ZERO, ROBO)
	f = k.now()
	k.cy(1.55, 1.0, -1.0, 0.3, 0.3, 0.12, RAIL, Vector3(90, 0, 0), 10)       # Schwungrad
	k.b(1.55, 1.0, -1.08, 0.5, 0.1, 0.06, DARK, Vector3(0, 0, 0.01))
	k.move(f, 4, 1.0, Vector3(1.55, 1.0, -1.0), ROBO)

func _herd(k: K, n: int) -> Node3D:
	var root := Node3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = k.mesh(_mat)
	mm.instance_count = n
	for i in n:                                # gleiche Plätze wie die Kühe in main.gd
		var p := track.world(1.0, -7.0, 0.05) if i == 0 else track.world(12.0 + ((i - 1) / 4) * 3.6, -13.5 + ((i - 1) % 4) * 3.1)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, 1.9 if i == 0 else i * 2.4), p))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	root.add_child(mi)
	if n > 1:                                  # Sammelleitung von der Weide in den Stall
		var h := K.new()
		var pts := []
		for i in 8: pts.append(track.world(20.0 - i * 2.5, -3.7 + sin(i * 0.9) * 0.3 - maxf(4.0 - i, 0.0) * 0.6, 0.2))
		pts.append(Vector3(-3.8, 0.2, 0.0))
		pts.append(Vector3(-4.4, 0.4, 1.5))
		_tube(h, pts, 0.13)
		var m := MeshInstance3D.new()
		m.mesh = h.mesh(_mat)
		root.add_child(m)
	return root

## Glasrohr, in dem Milch läuft
func _tube(k: K, pts: Array, r: float) -> void:
	var d := 0.0
	for j in pts.size() - 1:
		var a: Vector3 = pts[j]
		var e: Vector3 = pts[j + 1]
		var dir := (e - a).normalized()
		var len_ := a.distance_to(e)
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(dir)
		for q in 8:
			var n0 := side * cos(q * TAU / 8) + up * sin(q * TAU / 8)
			var n1 := side * cos((q + 1) * TAU / 8) + up * sin((q + 1) * TAU / 8)
			k.quad(a + n0 * r, a + n1 * r, e + n0 * r, e + n1 * r, (n0 + n1).normalized(), 2, d, d + len_ / 1.2, MILK)
		d += len_ / 1.2
		k.s(e.x, e.y, e.z, r * 1.35, RAIL, Vector3.ONE, 8)

func _tank(k: K) -> void:                      # Schauglas am Stall
	k.cy(-4.7, 0, 1.9, 0.8, 0.8, 0.3, DARK, Vector3.ZERO, 14)
	var f := k.now()
	for q in 14:                               # viele Ringe, damit der Pegel glatt steigt
		var a := q * TAU / 14
		var e := (q + 1) * TAU / 14
		var p := Vector3(cos(a) * 0.62 - 4.7, 0.3, sin(a) * 0.62 + 1.9)
		var u := Vector3(cos(e) * 0.62 - 4.7, 0.3, sin(e) * 0.62 + 1.9)
		k.quad(p, u, p + Vector3(0, 2, 0), u + Vector3(0, 2, 0), Vector3(cos((a + e) * 0.5), 0, sin((a + e) * 0.5)), 4, 0.0, 1.0, TANK)
	k.cy(-4.7, 2.3, 1.9, 0.75, 0.3, 0.5, STEEL, Vector3.ZERO, 14)
	k.ring(-4.7, 1.3, 1.9, 0.63, 0.05, STEEL)
	f = k.now()
	k.s(-4.7, 3.05, 1.9, 0.16, Color.WHITE, Vector3.ONE, 8)
	k.skin(f, 3, STIR)
	k.boxes.append([-4.7, 0.0, 1.9, 1.3, 2.6, 1.3])

func _leitung(k: K) -> void:                   # im Bogen über die Rampe in den Kessel
	_tube(k, [Vector3(-4.7, 2.6, 1.9), Vector3(-4.7, 4.9, 1.9), Vector3(-3.9, 5.7, 1.7), Vector3(0.4, 5.9, 0.4), Vector3(4.6, 5.7, -1.0), Vector3(5.45, 4.9, -1.1), Vector3(5.45, 2.0, -1.0)], 0.24)
	for x: float in [-3.9, 4.4]:
		k.pipe([Vector3(x, 5.5, 1.7 if x < 0 else -1.0), Vector3(x + (0.0 if x < 0 else -1.4), 0, 1.3 if x < 0 else -2.6)], 0.09, [RED], 6)
	k.s(0.4, 5.9, 0.4, 0.42, STEEL, Vector3.ONE, 10)
	var f := k.now()
	k.ring(0.4, 6.5, 0.4, 0.42, 0.08, RED)    # Handrad, dreht sich wichtig
	for i in 3: k.b(0.4, 6.5, 0.4, 0.8, 0.07, 0.07, RED, Vector3(0, i * 60, 0.01))
	k.move(f, 3, 0.25, Vector3(0.4, 6.5, 0.4), MILK)
	k.cy(0.4, 6.0, 0.4, 0.06, 0.06, 0.5, STEEL, Vector3.ZERO, 6)

func _senn(k: K, n: int) -> void:              # Mäuse schieben ein Drehkreuz rund um den Kessel
	var c := Vector3(5.0, 0, -0.5)
	for i in 10:
		var a := i * TAU / 10
		k.b(c.x + cos(a) * 1.68, 0.74, c.z + sin(a) * 1.68, 0.74, 0.12, 1.12, W.lightened(0.12 * (i % 2)), Vector3(0, -rad_to_deg(a), 0.01))
		if i % 2: k.b(c.x + cos(a) * 1.9, 0, c.z + sin(a) * 1.9, 0.14, 0.7, 0.14, W.darkened(0.2))
	for sx: float in [-1.0, 1.0]: k.b(c.x + sx * 2.1, 0, c.z, 0.2, 3.5, 0.2, CREAM)
	k.b(c.x, 3.4, c.z, 4.5, 0.22, 0.26, CREAM)
	k.lamp(c.x - 2.1, 3.85, c.z, STIR, 0.2)
	var f := k.now()
	k.cy(c.x, 0.9, c.z, 0.09, 0.09, 2.6, STEEL, Vector3.ZERO, 8)
	k.b(c.x, 1.3, c.z, 1.5, 0.45, 0.1, W)
	k.join(Buildings._gear(0.55, 9, RAIL), Meshes.xf(Vector3(c.x, 3.1, c.z), Vector3(90, 0, 0), Vector3(1, 1, 0.5)))
	for i in n:
		var a := i * TAU / n
		var d := Vector3(cos(a), 0, sin(a))
		k.pipe([c + Vector3(0, 1.62, 0), c + d * 1.95 + Vector3(0, 1.45, 0)], 0.05, [RED], 5)
		var q := c + d * 1.6 + Vector3(-d.z, 0, d.x) * 0.36
		k.mouse(q.x, 0.8, q.z, atan2(d.z, -d.x) + PI, [RAIL, Color("ff7a9a"), Color("7ad0ff"), Color("9ae06a")][i % 4], 0.72)
	k.move(f, 3, 0.25, c, STIR)

func _presse(k: K) -> void:
	var p := Vector3(-3.0, 0, 9.1)
	_lift(k, 5.0, 2.7, 4.7, RAW, Color("d8803a"), true)                    # Quark fährt hoch und quer zur Presse
	_belt(k, [Vector3(5, 4.8, 2.7), Vector3(5, 4.8, 9.1), Vector3(-2.6, 4.8, 9.1)], RAW, {"look": 0, "col": CREAM, "w": 1.15})
	k.b(p.x, 0, p.z, 2.5, 0.5, 2.0, Color("a39a8e"))
	for sx: float in [-0.95, 0.95]:
		for sz: float in [-0.75, 0.75]: k.cy(p.x + sx, 0.4, p.z + sz, 0.14, 0.14, 3.1, STEEL, Vector3.ZERO, 8)
	k.b(p.x, 2.9, p.z, 2.4, 0.9, 1.9, RED)                                   # Zylinderkopf mit Gesicht
	for sx: float in [-0.45, 0.45]:
		k.s(p.x + sx, 3.45, p.z - 0.98, 0.24, Buildings.WHITE, Vector3(1, 1.1, 0.5), 10)
		k.s(p.x + sx, 3.42, p.z - 1.08, 0.12, DARK, Vector3(1, 1, 0.5), 8)
	k.b(p.x, 3.02, p.z - 0.98, 0.9, 0.14, 0.1, DARK)
	k.cy(p.x, 3.8, p.z, 0.45, 0.95, 0.85, STEEL, Vector3.ZERO, 14)           # Trichter
	k.cy(p.x, 4.56, p.z, 0.85, 0.85, 0.06, Buildings.WHITE, Vector3.ZERO, 14)
	k.cy(p.x - 0.95, 3.8, p.z + 0.25, 0.24, 0.18, 1.7, DARK, Vector3.ZERO, 10)
	k.cy(p.x - 0.95, 5.4, p.z + 0.25, 0.28, 0.28, 0.2, RED, Vector3.ZERO, 10)
	for i in 3:
		var fs := k.now()
		k.s(p.x - 0.95, 5.8, p.z + 0.25, 0.5, Color("ffffff"), Vector3.ONE, 8)
		k.move(fs, 8, i / 3.0, Vector3(p.x - 0.95, 5.8, p.z + 0.25), RAW)
	var f := k.now()
	k.cy(p.x, 2.0, p.z, 0.24, 0.24, 1.2, STEEL.lightened(0.2), Vector3.ZERO, 10)
	k.cy(p.x, 1.85, p.z, 0.85, 0.95, 0.35, Buildings.GOLD, Vector3.ZERO, 16)
	k.move(f, 1, 0.62, p, RAW)
	k.wheel(p.x, 0.72, p.z, 0.7, 0.4)
	f = k.now()                                                               # Schwungrad außen
	k.ring(p.x + 1.45, 2.1, p.z, 0.85, 0.12, DARK, Vector3(0, 0, 90))
	for i in 3: k.b(p.x + 1.45, 2.1, p.z, 0.08, 1.6, 0.12, RAIL, Vector3(i * 60 + 0.01, 0, 0))
	k.move(f, 2, 0.5, Vector3(p.x + 1.45, 2.1, p.z), RAW)
	k.lamp(p.x + 0.9, 4.1, p.z - 0.7, RAW)
	k.boxes.append([p.x, 0.0, p.z, 2.6, 4.5, 2.1])

func _band(k: K) -> void:
	_belt(k, [Vector3(-3, LOW, 8.4), Vector3(-3, LOW, 1.7), Vector3(-1.9, 0.55, 0.3)], BAND, {"end": 0})
	k.lamp(-3.95, 1.9, 1.7, BAND, 0.24)                                      # Ampel am Ende: rot = Stau
	k.b(-3.95, 0, 1.7, 0.12, 1.6, 0.12, DARK)
	var f := k.now()
	k.mouse(-3.9, 0.0, 2.9, PI * 0.5 + PI, Color("ff9a3a"), 0.9)             # Rampenmaus zählt mit
	k.move(f, 7, 0.18, Vector3.ZERO, BAND)
	k.b(-4.15, 0.0, 3.6, 0.5, 1.0, 0.5, W)
	k.boxes.append([-3.95, 0.0, 3.2, 0.7, 1.2, 1.3])

# --- Maschinen einer Fertigungsstraße (Band läuft in x, Höhe LOW) ------------------

func _stempel(k: K, x: float, z: float, col: Color, g := NET) -> void:
	for sz: float in [-1.0, 1.0]: k.b(x, 0, z + sz, 0.5, 3.4, 0.3, col)
	k.b(x, 2.9, z, 1.3, 1.0, 2.5, col)
	k.b(x, 3.9, z, 1.5, 0.2, 2.7, CREAM)
	k.wheel(x, 3.4, z - 1.3, 0.42, 0.12, Vector3(90, 0, 0))
	k.lamp(x, 4.35, z, g)
	var f := k.now()
	k.cy(x, 1.9, z, 0.14, 0.14, 1.3, STEEL.lightened(0.25), Vector3.ZERO, 8)
	k.cy(x, 1.95, z, 0.55, 0.45, 0.3, RED, Vector3.ZERO, 12)
	k.move(f, 1, 0.55, Vector3.ZERO, g)

func _wachs(k: K, x: float, z: float, g := NET) -> void:             # Bürstenstraße: drei Walzen mit rotem Wachs
	for sz: float in [-1.0, 1.0]: k.b(x, 0, z + sz, 3.4, 2.0, 0.22, STEEL)
	k.b(x, 2.55, z, 3.6, 0.35, 2.3, Color("c03038"))
	for i in 3:
		var cx := x + (i - 1) * 1.1
		k.cy(cx, 2.9, z, 0.1, 0.32, 0.6, Color("d84048"), Vector3.ZERO, 8)
		var f := k.now()
		k.cy(cx, 1.95, z, 0.46, 0.46, 1.8, Color("f06060"), Vector3(90, 0, 0), 9)
		for j in 3: k.b(cx, 1.95, z, 1.06, 0.16, 1.7, Color("ffd0c0"), Vector3(0, 0, j * 60 + 0.01))
		k.move(f, 4, 0.5, Vector3(cx, 1.95, z), g)

func _packer(k: K, x: float, z: float, col: Color, g := NET) -> void:       # vorne Laib rein, hinten Geschenk raus
	k.b(x, 1.75, z, 3.4, 1.7, 2.3, col)
	for sz: float in [-1.0, 1.0]: k.b(x, 0, z + sz, 3.4, 1.8, 0.3, col)
	for sx: float in [-1.0, 1.0]: k.b(x + sx * 1.66, 1.0, z, 0.1, 0.8, 1.7, DARK)
	k.b(x, 1.7, z, 0.5, 1.8, 2.36, RED)
	k.b(x, 3.45, z, 3.5, 0.1, 0.5, RED)
	for sx: float in [-1.0, 1.0]: k.s(x + sx * 0.5, 3.85, z, 0.5, RED, Vector3(1.1, 0.75, 0.6), 10)   # Schleife
	k.s(x, 3.75, z, 0.26, RED.darkened(0.2), Vector3.ONE, 8)
	for i in 2:
		var gx := x - 0.95 + i * 1.9
		var f := k.now()
		k.join(Buildings._gear(0.5 + 0.1 * i, 8, RAIL if i else STEEL), Transform3D(Basis.IDENTITY, Vector3(gx, 2.4, z - 1.3)))
		k.move(f, 4, 0.5 if i else -0.6, Vector3(gx, 2.4, z - 1.3), g)
	k.lamp(x + 1.3, 3.85, z, g)

func _trichter(k: K, x: float, z: float, g := NET) -> void:           # hier kommt der Bruch an
	for sx: float in [-0.7, 0.7]:
		for sz: float in [-0.7, 0.7]: k.b(x + sx, 0, z + sz, 0.18, 2.4, 0.18, STEEL)
	k.cy(x, 1.9, z, 0.5, 1.45, 1.6, BLUE, Vector3.ZERO, 14)
	k.ring(x, 3.5, z, 1.42, 0.1, CREAM)
	k.cy(x, 3.35, z, 1.36, 1.36, 0.08, Buildings.WHITE, Vector3.ZERO, 14)
	var f := k.now()
	k.b(x, 3.5, z, 2.2, 0.16, 0.24, RAIL, Vector3(0, 0, 0.01))
	k.b(x, 3.5, z, 0.24, 0.16, 2.2, RAIL, Vector3(0, 0, 0.01))
	k.move(f, 3, 0.25, Vector3(x, 3.5, z), g)
	k.b(x, 0.85, z, 1.1, 1.1, 1.1, BLUE.darkened(0.2))
	k.boxes.append([x, 0.0, z, 1.8, 3.4, 1.8])

func _arm(k: K, x: float, z: float, side: float, col: Color, g := NET) -> void:   # Greifarm schwenkt zwischen Band und Stapel
	k.cy(x, 0, z, 0.6, 0.5, 0.5, DARK, Vector3.ZERO, 12)
	var f := k.now()
	k.cy(x, 0.5, z, 0.42, 0.42, 0.6, col, Vector3.ZERO, 12)
	var e := Vector3(x, 2.9, z + side * 0.7)
	var h := Vector3(x, 2.5, z + side * 2.2)
	k.pipe([Vector3(x, 1.0, z), e], 0.2, [col], 8)
	k.pipe([e, h], 0.16, [col.lightened(0.15)], 8)
	k.s(e.x, e.y, e.z, 0.3, DARK, Vector3.ONE, 8)
	k.s(h.x, h.y, h.z, 0.24, DARK, Vector3.ONE, 8)
	k.b(h.x, 2.05, h.z, 0.12, 0.4, 0.12, STEEL)
	k.b(h.x, 2.0, h.z, 0.9, 0.1, 0.3, STEEL)
	for sx: float in [-0.45, 0.45]: k.b(h.x + sx, 1.6, h.z, 0.08, 0.45, 0.3, STEEL)
	k.wheel(h.x, 1.72, h.z, 0.42, 0.34)
	k.move(f, 5, 1.35, Vector3(x, 0, z), g)
	k.boxes.append([x, 0.0, z, 1.0, 2.5, 1.0])

func _hamster(k: K, x: float, z: float, g := NET) -> void:             # Antrieb: eine Maus im Rad
	var c := Vector3(x, 1.75, z)
	for sz: float in [-0.55, 0.55]:
		k.b(x, 0, z + sz, 0.2, 1.8, 0.14, W)
		k.b(x, 0, z + sz, 1.6, 0.16, 0.3, W)
	var f := k.now()
	for sz: float in [-0.4, 0.4]: k.ring(x, c.y, z + sz, 1.4, 0.07, RAIL, Vector3(90, 0, 0))
	for i in 12:
		var a := i * TAU / 12
		k.b(x + cos(a) * 1.4, c.y + sin(a) * 1.4, z, 0.08, 0.3, 0.84, W.lightened(0.2), Vector3(0, 0, rad_to_deg(a) + 0.01))
	for i in 3: k.b(x, c.y, z + 0.42, 2.7, 0.08, 0.06, STEEL, Vector3(0, 0, i * 60 + 0.01))
	k.move(f, 4, 0.5, c, g)
	f = k.now()
	k.mouse(x, 0.45, z, PI * 0.5, Color("ff7a9a"), 1.05)
	k.move(f, 7, 0.22, Vector3.ZERO, g)
	k.boxes.append([x, 0.0, z, 2.6, 3.0, 1.3])

## Offene Halle mit Sägezahndach. Vorne (kleines z) bleibt sie offen, damit man hineinschauen kann.
func _halle(k: K, x0: float, x1: float, z0: float, z1: float, h: float, cover: float, col: Color) -> void:
	var w := x1 - x0
	k.b((x0 + x1) * 0.5, 0, (z0 + z1) * 0.5, w, 0.07, z1 - z0, Color("b9b4ad"))
	k.b((x0 + x1) * 0.5, 0, z0 + 0.15, w, 0.09, 0.3, RAIL)
	var n := maxi(roundi(w / 6.0), 1)
	var zc := lerpf(z1, z0, cover)
	for i in n + 1:
		var x := x0 + 0.2 + (w - 0.4) * i / n
		for z: float in [z1 - 0.2, z0 + 0.2]:
			if not clear(x, z) and z0 < 14.0: continue
			k.b(x, 0, z, 0.36, h, 0.36, col)
		k.b(x, h, (z0 + z1) * 0.5, 0.3, 0.4, z1 - z0, col)
	for z: float in [z1 - 0.2, zc, z0 + 0.2]: k.b((x0 + x1) * 0.5, h, z, w, 0.4, 0.3, col)
	var teeth := maxi(roundi(w / 3.0), 1)
	var tw := w / teeth
	for i in teeth:                              # Sägezahn: Blech schräg, Glas senkrecht
		var x := x0 + (i + 0.5) * tw
		k.b(x, h + 1.0, (z1 + zc) * 0.5, sqrt(tw * tw + 1.96), 0.14, z1 - zc + 0.4, [CREAM, RAIL][i % 2], Vector3(0, 0, rad_to_deg(atan2(1.4, tw))))
		k.b(x + tw * 0.5 - 0.1, h + 0.3, (z1 + zc) * 0.5, 0.1, 1.35, z1 - zc, Buildings.LIT)
	k.b((x0 + x1) * 0.5, 0, z1 - 0.1, w, 1.4, 0.15, col.lightened(0.3))      # niedrige Rückwand
	k.boxes.append([(x0 + x1) * 0.5, 0.0, z1 - 0.1, w, 2.4, 0.4])

## Eine komplette Straße: Trichter, Stempel, Wachs, Packer. dir = Laufrichtung in x. Ergebnis: Platznummer am Ende
func _strasse(k: K, x0: float, x1: float, z: float, pack: bool, seed_: int) -> int:
	var dir := signf(x1 - x0)
	_trichter(k, x0 - dir * 1.5, z)
	var cols := [BLUE, Color("58b868"), Color("a868d8"), Color("f09030")]
	var a := Vector3(x0, LOW, z)
	var mid := x0 + dir * GAP * roundf(absf(x1 - x0) * 0.72 / GAP)
	var out := 0
	if pack:
		out = _belt(k, [a, Vector3(mid, LOW, z)], NET, {"col": cols[seed_ % 4]})
		out = _belt(k, [Vector3(mid, LOW, z), Vector3(x1, LOW, z)], NET, {"look": 2, "slot": out, "col": cols[seed_ % 4]})
		_packer(k, mid, z, cols[(seed_ + 1) % 4])
	else: out = _belt(k, [a, Vector3(x1, LOW, z)], NET, {"col": cols[seed_ % 4]})
	_stempel(k, x0 + dir * GAP * 3.0, z, cols[(seed_ + 2) % 4])
	_wachs(k, x0 + dir * GAP * 6.0, z)
	return out

# --- Ausbaustufen --------------------------------------------------------------------

func _halle_a(k: K, n: int, arms: bool) -> void:                       # Hof links: die erste Fertigungsstraße
	_halle(k, -37.0, -11.4, 5.4, 12.2, 5.6, 0.45, RED)
	var x0 := WX + 1.5
	_strasse(k, x0, -12.2, 7.5, n > 1, 0)
	_belt(k, [Vector3(-12.2, LOW, 7.5), Vector3(-5.2, LOW, 7.5), Vector3(-3.7, LOW, 6.7)], NET, {"look": 2 if n > 1 else 1, "col": BLUE})
	if n > 1:
		_strasse(k, x0, -13.7, 10.5, true, 2)
		_belt(k, [Vector3(-13.7, LOW, 10.5), Vector3(-12.2, LOW, 10.5), Vector3(-12.2, LOW, 8.2)], NET, {"look": 2, "col": Color("a868d8")})
		_stapel(k, -14.6, 4.4, 5)
	if arms:
		_arm(k, -14.8, 9.0, -1.0, Color("f09030"))
		_arm(k, -29.0, 9.0, 1.0, Color("f09030"))
		_hamster(k, -27.3, 5.6)
		_hamster(k, -21.0, 5.6)
	_sign(k, "STEMPELWERK", -24.0, 6.7, 5.2, 1.1)

func _halle_b(k: K, arms: bool) -> void:                                   # Hof rechts, fährt über die Köpfe zur Wendelrutsche
	_halle(k, 12.8, 35.0, 5.4, 12.2, 5.6, 0.45, BLUE)
	_strasse(k, EX - 1.5, 13.5, 7.5, true, 1)
	_strasse(k, EX - 1.5, 15.0, 10.5, true, 3)
	_belt(k, [Vector3(15.0, LOW, 10.5), Vector3(13.6, LOW, 10.5), Vector3(13.6, LOW, 8.2)], NET, {"look": 2})
	_lift(k, 12.0, 7.5, 4.3, NET, RED)
	_belt(k, [Vector3(12.0, 4.3, 8.3), Vector3(12.0, 4.3, 10.7), Vector3(-5.3, 4.3, 10.7), Vector3(-5.3, 4.3, 5.0)], NET, {"look": 2, "col": RED})
	_stapel(k, 16.6, 4.4, 5)
	if arms:
		_arm(k, 17.4, 9.0, -1.0, Color("58b868"))
		_arm(k, 28.0, 9.0, 1.0, Color("58b868"))
		_hamster(k, 21.2, 5.6)
		_hamster(k, 26.6, 5.6)
	_sign(k, "PACKEREI", 24.0, 6.7, 5.2, 1.1)

func _stapel(k: K, x: float, z: float, n: int) -> void:               # fertige Kisten warten auf Abholung
	for i in n:
		for j in 1 + (i * 7 + int(x)) % 3:
			var c := Vector3(x + (i - n * 0.5) * 1.25, j * 0.85, z)
			k.b(c.x, c.y, c.z, 0.95, 0.8, 0.95, W.lightened(0.35))
			k.b(c.x, c.y, c.z, 0.2, 0.82, 0.97, [RED, BLUE, Color("58b868")][(i + j) % 3])
	k.boxes.append([x - 0.6, 0.0, z, n * 1.25, 1.6, 1.0])

func _wendel(k: K) -> void:                                                # Wendelrutsche im Hof, sammelt alle Hochbänder
	var c := Vector3(-7.2, 0, 4.5)
	k.cy(c.x, 0, c.z, 0.35, 0.35, 8.0, CREAM, Vector3.ZERO, 12)
	for i in 5: k.cy(c.x, 0.8 + i * 1.5, c.z, 0.37, 0.37, 0.5, RED, Vector3.ZERO, 12)
	k.cy(c.x, 8.0, c.z, 1.6, 0.05, 1.2, RAIL, Vector3.ZERO, 14)
	k.flag(c.x, 9.0, c.z, 1.8, RED)
	var n := _spiral(k, c.x, c.z, 1.5, HIGH, LOW, NET, BLUE)
	_belt(k, [Vector3(c.x + 1.5, LOW, c.z), Vector3(-3.7, LOW, c.z)], NET, {"slot": n, "col": BLUE})
	k.boxes.append([c.x, 0.0, c.z, 3.0, 6.0, 3.0])

func _haupt(k: K, z: float, sx: float) -> void:                      # Hochband neben der Hauptstraße
	var col := RAIL if sx < 0.0 else Color("ff8a4a")
	var end := z >= 120.0
	var pts := [Vector3(sx * TX, HIGH, z), Vector3(sx * TX, HIGH, 15.15)]
	if sx < 0.0: pts.append_array([Vector3(-10.2, HIGH, 15.15), Vector3(-10.2, HIGH, 10.2), Vector3(-7.2, HIGH, 10.2), Vector3(-7.2, HIGH, 6.0)])
	else: pts.append_array([Vector3(10.2, HIGH, 15.15), Vector3(10.2, HIGH, 10.7), Vector3(9.2, 4.6, 10.7)])
	_belt(k, pts, NET, {"end": 0, "col": col})
	if not end: _lift(k, sx * TX, z + 1.6, HIGH, NET, RED if sx < 0.0 else BLUE)
	k.lamp(sx * TX, HIGH + 1.5, 15.15, NET, 0.3)
	k.b(sx * (TX + 0.75), HIGH - 0.2, 15.15, 0.12, 1.3, 0.12, DARK)

## Querband von weit außen zum Hauptband, mit Weiche und Ampel
func _quer(k: K, p: Vector2, col: Color, lift := true) -> void:
	var sx := signf(p.x)
	_belt(k, [Vector3(p.x, HIGH, p.y), Vector3(sx * TX, HIGH, p.y)], NET, {"end": 0, "col": col})
	if lift: _lift(k, p.x + sx * 1.6, p.y, HIGH, NET, col)
	_weiche(k, sx * TX, p.y)

func _weiche(k: K, x: float, z: float) -> void:
	k.cy(x, HIGH - 0.3, z, 1.15, 1.15, 0.31, RED, Vector3.ZERO, 16)
	var f := k.now()
	k.b(x, HIGH + 0.1, z, 0.12, 0.25, 1.5, RAIL, Vector3(0, 0.01, 0))
	k.move(f, 5, 0.6, Vector3(x, 0, z), NET)
	k.b(x + signf(x) * 0.95, HIGH - 0.2, z + 0.75, 0.12, 1.7, 0.12, DARK)
	k.lamp(x + signf(x) * 0.95, HIGH + 1.8, z + 0.75, NET)

func _west(k: K) -> void:
	_halle(k, -78.5, -57.0, 14.6, 32.2, 6.6, 0.5, Color("3f7a8c"))
	for i in 3:
		var z := 18.0 + i * 5.2
		_strasse(k, -75.0, -60.0, z, true, i)
		if i < 2: _arm(k, -61.5, z + 2.6, 1.0, Color("f09030"))
	_belt(k, [Vector3(-59.2, LOW, 16.5), Vector3(-59.2, LOW, 32.4)], NET, {"look": 2})
	_lift(k, -59.2, 33.7, HIGH, NET, RED)
	_belt(k, [Vector3(-58.3, HIGH, 33.7), Vector3(-TX, HIGH, 33.7)], NET, {"end": 0, "col": Color("5ac8d8")})
	_weiche(k, -TX, 33.7)
	_schlot(k, -76.6, 30.4, 15.0)
	_schlot(k, -73.6, 30.4, 12.0)
	_sign(k, "HALLE WEST", -67.5, 8.1, 14.4, 1.7)

func _ost(k: K) -> void:
	_halle(k, 65.2, 86.5, 18.0, 53.0, 6.6, 0.45, Color("8e5ad0"))
	for i in 5:
		var z: float = [22.0, 28.5, 36.0, 43.5, 50.0][i]
		_strasse(k, 83.0, 68.8 if i == 2 else 69.0, z, true, i + 1)
		if i in [0, 3]: _arm(k, 70.5, z + 3.2, 1.0, Color("58b868"))
	_belt(k, [Vector3(68.2, LOW, 20.5), Vector3(68.2, LOW, 34.7)], NET, {"look": 2})
	_belt(k, [Vector3(68.2, LOW, 51.5), Vector3(68.2, LOW, 37.3)], NET, {"look": 2})
	_lift(k, 67.6, 36.0, HIGH, NET, RED)
	_belt(k, [Vector3(66.7, HIGH, 36.0), Vector3(TX, HIGH, 36.0)], NET, {"end": 0, "col": Color("c890ff")})
	_weiche(k, TX, 36.0)
	for i in 3: _schlot(k, 84.6, 32.2 + i * 7.4, 12.0 + i * 2.5)
	_sign(k, "HALLE OST", 76.0, 8.1, 17.8, 1.7)

func _schlot(k: K, x: float, z: float, h: float) -> void:              # Schornstein mit Dampf aus dem Shader
	k.cy(x, 0, z, 0.95, 0.65, h, Color("c86a4a"), Vector3.ZERO, 14)
	for i in 3: k.cy(x, h * 0.62 + i * h * 0.13, z, 0.76 - i * 0.03, 0.74 - i * 0.03, h * 0.05, CREAM, Vector3.ZERO, 14)
	k.cy(x, h, z, 0.8, 0.8, 0.4, DARK, Vector3.ZERO, 14)
	for i in 3:
		var f := k.now()
		k.s(x, h + 1.0, z, 1.0 + 0.2 * i, Color("ffffff"), Vector3.ONE, 8)
		k.move(f, 8, i / 3.0, Vector3(x, h + 1.0, z), NET)

## Wendelturm: Aufzug bis unters Dach, außen rutschen die Laibe runter und weiter in die Halle im Hof
func _turm(k: K, x: float, zh: float, sx: float) -> void:
	var z := 23.5
	var h := 21.0
	var col := Color("ff5c8a") if sx < 0.0 else Color("3db8d8")
	_belt(k, [Vector3(x, HIGH, zh - 0.8), Vector3(x, HIGH, z + 0.4)], NET, {"col": col})
	k.cy(x, 0, z, 1.0, 1.0, HIGH, CREAM, Vector3.ZERO, 14)
	for i in 6:
		var a := i * TAU / 6
		k.cy(x + cos(a) * 0.85, HIGH, z + sin(a) * 0.85, 0.09, 0.09, h - HIGH + 1.0, STEEL, Vector3.ZERO, 6)
	for i in 9:
		var f := k.now()
		k.wheel(x, HIGH + 0.3, z, 0.55, 0.4)
		k.move(f, 6, GAP, Vector3(h - HIGH, 0, i * (h - HIGH) / 9.0), NET)
	var a1 := -PI * 0.5
	_spiral(k, x, z, 1.95, h, HIGH, NET, col, a1, sx)
	k.cy(x, h + 1.0, z, 2.6, 2.4, 0.4, col, Vector3.ZERO, 18)
	k.wheel(x, h + 2.2, z, 2.3, 1.4)
	k.cy(x, h + 2.9, z, 2.5, 0.05, 1.8, RED, Vector3.ZERO, 18)
	k.flag(x, h + 4.6, z, 2.4, RAIL)
	for i in 14:
		var f := k.now()
		k.s(x + cos(i * TAU / 14) * 2.55, h + 1.2, z + sin(i * TAU / 14) * 2.55, 0.17, Color(1.0, 0.75, 0.25, 0.5), Vector3.ONE, 6)
		k.skin(f, 5, 0, 0, 0, i / 14.0)
	_belt(k, [Vector3(x, HIGH, z - 1.95), Vector3(x, HIGH, 17.0), Vector3(x, 4.0, 8.4)], NET, {"col": col})
	k.boxes.append([x, 0.0, z, 2.2, 12.0, 2.2])

func _oben(k: K) -> void:                                                   # zweites Stockwerk und Brücke über die Hauptstraße
	for sx: float in [-1.0, 1.0]:
		var x := sx * TX
		_belt(k, [Vector3(x, TOP, 150.0), Vector3(x, TOP, 25.0), Vector3(x, HIGH + 0.8, 17.0)], NET, {"look": 2, "col": Color("ff5c8a"), "end": 0})
		_lift(k, x, 154.2, TOP, NET, Color("ff5c8a"))
		_belt(k, [Vector3(x, TOP, 153.3), Vector3(x, TOP, 150.0)], NET, {"look": 2, "col": Color("ff5c8a"), "legs": false})
	for z: float in [44.0, 84.0, 116.0]:
		var d := 1.0 if z == 84.0 else -1.0
		_belt(k, [Vector3(-d * (TX - 0.7), TOP, z), Vector3(d * (TX - 0.7), TOP, z)], NET, {"look": 1, "legs": false})
		for i in 9:
			var a := i * PI / 8
			var b := (i + 1) * PI / 8
			if i < 8: k.pipe([Vector3(cos(a) * TX, TOP + sin(a) * 4.0, z + 0.9), Vector3(cos(b) * TX, TOP + sin(b) * 4.0, z + 0.9)], 0.16, [CREAM, RED], 6)
	_sign(k, "KÄSE-WERK", 0.0, TOP + 1.5, 43.0, 1.4, Color("5a2a6a"), true)

func _lager(k: K, x: float) -> void:                                       # Hochregallager: füllt sich mit dem echten Lagerbestand
	var w := 50.0
	var z := 167.0
	k.b(x, 0, z, w + 2, 0.1, 9.0, Color("b9b4ad"))
	var slot := 0
	for row in 2:
		var rz := z - 2.2 + row * 4.4
		for i in 11: k.b(x - w * 0.5 + i * w * 0.1, 0, rz, 0.22, 11.2, 1.7, BLUE if row == 0 else RED)
		for y in 6:
			k.b(x, 0.6 + y * 2.0, rz, w, 0.16, 1.8, Color("f09030"))
			if y == 5: continue
			for i in 30:
				var px := x - w * 0.5 + 1.0 + (i + 0.5 * (i / 3 % 2)) * (w - 2.4) / 30.0
				k.loafs.append([Transform3D(Basis.IDENTITY, Vector3(px, 0.98 + y * 2.0, rz)), slot, 0.0, SHELF, 1 if (i / 3 + y) % 3 else 2])
				slot += 7
		k.boxes.append([x, 0.0, rz, w, 11.0, 2.0])
	for i in 2:                                 # Regalbediener
		var bx := x + (i * 2 - 1) * w * 0.22
		k.b(bx, 0, z, 0.4, 12.0, 0.4, RAIL)
		k.b(bx, 0, z, 2.2, 0.4, 1.4, DARK)
		var f := k.now()
		k.b(bx, 0.6, z, 1.8, 0.25, 1.6, STEEL)
		k.wheel(bx, 1.1, z, 0.6, 0.5)
		k.move(f, 6, 0.8, Vector3(9.0, 0, i * 4.0), NET)
	k.roof(x, 11.6, z, w + 3, 2.4, 9.6, Color("3f7a8c"), 0.0)
	_lift(k, x, 161.6, HIGH, NET, RED)
	_belt(k, [Vector3(x, HIGH, 160.7), Vector3(x, HIGH, 153.3)], NET, {"look": 1})
	_weiche(k, x, 152.5)
	_sign(k, "HOCHREGAL", x + 12.0, 13.2, z - 5.0, 1.8)

func _ring(k: K) -> void:                                                    # Ringbahn ganz außen
	var c := Color("58d878")
	_belt(k, [Vector3(-72.6, HIGH, 148.0), Vector3(-72.6, HIGH, 42.0), Vector3(-72.6, 4.0, 35.0)], NET, {"end": 0, "col": c})
	_trichter(k, -72.6, 34.4)
	_lift(k, -72.6, 149.6, HIGH, NET, c)
	_belt(k, [Vector3(70.6, HIGH, 148.0), Vector3(70.6, HIGH, 62.0), Vector3(70.6, 4.0, 55.4)], NET, {"end": 0, "col": c})
	_trichter(k, 70.6, 54.7)
	_lift(k, 70.6, 149.6, HIGH, NET, c)

func _krone(k: K) -> void:                                                    # Stufe 20: der goldene Riesenlaib dreht sich über der Hauptstraße
	var c := Vector3(0, 21.5, 44.0)
	for sx: float in [-1.0, 1.0]:
		k.pipe([Vector3(sx * TX, TOP, 45.6), Vector3(sx * 1.0, 16.0, 44.0)], 0.3, [Buildings.GOLD], 8)
		k.pipe([Vector3(sx * TX, 0.0, 45.6), Vector3(sx * TX, TOP, 45.6)], 0.3, [Buildings.GOLD], 8)
	k.cy(0, 15.6, 44.0, 1.4, 1.0, 0.9, Buildings.GOLD, Vector3.ZERO, 16)
	var f := k.now()
	k.wheel(c.x, c.y, c.z, 5.0, 2.2, Vector3(90, 0, 0), Buildings.GOLD, Buildings.CHEESE)
	k.crown(c.x, c.y + 4.9, c.z, 2.0)
	k.move(f, 3, 0.0625, c, NET)
	for i in 20:
		f = k.now()
		k.s(cos(i * TAU / 20) * 5.8, c.y + sin(i * TAU / 20) * 5.8, 44.0, 0.28, Color(1.0, 0.8, 0.25, 0.5), Vector3.ONE, 6)
		k.skin(f, 5, 0, 0, 0, i / 5.0)

## Kurze Bänder von den gebauten Gebäuden zum Netz
func _docks(k: K) -> void:
	for id: String in DOCKS:
		var l := Empire.level(id)
		if l < 1 or Farm.level("linien") < DOCKS[id].from: continue
		var d: Dictionary = DOCKS[id]
		var a: Vector3 = d.at
		var col: Color = [RED, BLUE, Color("58b868")][l % 3]
		if d.has("lift"):
			var q: Vector3 = d.lift
			_lift(k, q.x, q.z, HIGH, NET, col)
			_belt(k, [Vector3(q.x, HIGH, q.z + signf(a.z - q.z) * 0.9), a], NET, {"end": 0, "legs": false, "w": 1.1, "col": col})
			continue
		var e: Vector3 = a + d.dir * d.len[mini(l, d.len.size()) - 1]
		e.y = d.y
		_belt(k, [e, a], NET, {"end": 0, "legs": false, "w": 1.1, "col": col})
		var bs := Basis.looking_at(d.dir)
		k.add(Buildings.prim("box"), Transform3D(bs * Basis.from_scale(Vector3(1.9, 1.5, 0.5)), e + Vector3(0, 0.45, 0)), CREAM)      # Luke in der Wand
		k.add(Buildings.prim("box"), Transform3D(bs * Basis.from_scale(Vector3(1.4, 1.0, 0.56)), e + Vector3(0, 0.45, 0)), DARK)
		k.lamp(e.x, e.y + 1.5, e.z, NET, 0.18)
