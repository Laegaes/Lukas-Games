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
var _loaves2: MultiMeshInstance3D      # dasselbe für den hinteren Teil des Geländes
var _crates2: MultiMeshInstance3D
const MIDDLE := 44.0                   # z, ab dem hinten anfängt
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
	var cu := PackedColorArray()
	var loafs: Array = []          # [Lage, Platz, Lücke, Gruppe, Aussehen]
	var boxes: Array = []          # [x, y, z, w, h, d, (Richtung, Gruppe)]
	var signs: Array = []
	var own: K                     # langes Zubringerband als eigenes Netz, damit die Halle selbst von weitem grob sein darf

	func _pad() -> void:
		var d := v.size() - uv.size()
		if d <= 0: return
		var z := PackedVector2Array()
		z.resize(d)
		z.fill(Vector2.ZERO)
		uv.append_array(z)
		uv2.append_array(z)
		var f := PackedColorArray()
		f.resize(d)
		f.fill(Color(0, 0, 0, 0))
		cu.append_array(f)

	## Alles ab from bekommt denselben Wert (viel schneller als Ecke für Ecke)
	func _same2(a: PackedVector2Array, from: int, x: Vector2) -> void:
		var n_ := a.size() - from
		a.resize(from)
		var z := PackedVector2Array()
		z.resize(n_)
		z.fill(x)
		a.append_array(z)

	func _same4(from: int, x: Color) -> void:
		var z := PackedColorArray()
		z.resize(cu.size() - from)
		z.fill(x)
		cu.resize(from)
		cu.append_array(z)

	func now() -> int:
		_pad()
		return v.size()

	## Alles seit from bewegt sich: 1 stampfen, 2-4 drehen x/y/z, 5 schwenken, 6 Aufzug, 7 hüpfen, 8 Dampf, 9 pumpen
	func move(from: int, kind: int, a: float, pv: Vector3, g: int) -> void:
		_pad()
		_same2(uv2, from, Vector2(kind, a))
		_same4(from, Color(pv.x, pv.y, pv.z, g))

	## Fläche seit from: 3 Ampel, 5 Lauflicht (x = Versatz), 6 wird auf Stufe 20 golden
	func skin(from: int, m: int, g := 0, x := 0.0) -> void:
		_pad()
		_same2(uv, from, Vector2(m, x))
		_same4(from, Color(0, 0, 0, g))

	func quad(a: Vector3, b_: Vector3, c_: Vector3, d: Vector3, nrm: Vector3, m: int, y0: float, y1: float, g: int) -> void:
		_pad()
		var k := v.size()
		v.append_array([a, b_, c_, d])
		for j in 4:
			n.append(nrm)
			c.append(Color.WHITE)
			uv.append(Vector2(m, y0 if j < 2 else y1))
			uv2.append(Vector2.ZERO)
			cu.append(Color(0, 0, 0, g))
		i.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])

	func lamp(x: float, y: float, z: float, g: int, r := 0.22) -> void:
		at("ampel", x, y, z, Vector3.ONE * r * 4.2)
		var f := now()
		s(x, y, z, r, Color.WHITE, Vector3.ONE, 8)
		skin(f, 3, g)

	func mouse(x: float, y: float, z: float, yaw: float, hat: Color, k_ := 1.0) -> void:
		Tiere.ins_kit(self, "maus_klein", ["maus", "vorn", "latz", "helm"], Transform3D(Basis(Vector3.UP, yaw + PI).scaled(Vector3.ONE * k_ * 0.9), Vector3(x, y, z)), hat)

	func mesh(m: Material) -> ArrayMesh:
		_pad()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = index()
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_CUSTOM0] = cu.to_byte_array().to_float32_array()
		var out := ArrayMesh.new()
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], lods(), Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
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
	_loaves = _multi("bandlaib", -30.0, MIDDLE)
	_loaves2 = _multi("bandlaib", MIDDLE, 180.0)
	_crates = _multi("bandkiste", -30.0, MIDDLE)
	_crates2 = _multi("bandkiste", MIDDLE, 180.0)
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
		b.visibility_range_begin = 8.0          # aus der Nähe läge die Schrift quer über dem Bild
		_signs[id] = b
	_milk0 = Farm.milk
	_stock0 = Farm.stock
	refresh()
	_first = false

func _multi(id: String, z0: float, z1: float) -> MultiMeshInstance3D:
	var k := Buildings.Kit.new()
	k.at(id, 0, 0, 0)
	var near := k.tri.size()
	k.at(id + "_fern", 0, 0, 0)              # im selben Netz: von weitem gilt nur dieses Stück
	k.mid = k.tri.slice(near)
	k.far = k.mid
	k.tri.resize(near)
	var m := k.done()
	m.surface_set_material(0, _loaf_mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = m
	mm.custom_aabb = AABB(Vector3(-90, -5, z0), Vector3(180, 40, z1 - z0))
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
		if k.own:
			var more := MeshInstance3D.new()
			more.mesh = k.own.mesh(_mat)
			mi.add_child(more)
			k.loafs.append_array(k.own.loafs)
			k.boxes.append_array(k.own.boxes)
			k.signs.append_array(k.own.signs)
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
	for part: Array in [[_loaves, false, false], [_loaves2, false, true], [_crates, true, false], [_crates2, true, true]]:
		var buf := PackedFloat32Array()
		var cnt := 0
		for id: String in _mods:
			for l: Array in _mods[id].loafs:
				var t: Transform3D = l[0]
				if (l[4] == 2) != part[1] or (t.origin.z >= MIDDLE) != part[2]: continue
				var b := t.basis
				buf.append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, l[1], l[2], l[3], l[4]])
				cnt += 1
		var mm: MultiMesh = part[0].multimesh
		mm.instance_count = cnt
		part[0].visible = cnt > 0
		if cnt: mm.buffer = buf

func _pop(id: String) -> void:
	var n: Node3D = _mods[id].node
	var box: AABB = _mods[id].mid
	n.scale = Vector3(1, 0.05, 1)
	n.create_tween().tween_property(n, "scale:y", 1.0, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_dust.position = Vector3(box.get_center().x, 0.4, box.get_center().z)
	_dust.emission_box_extents = Vector3(minf(box.size.x * 0.5, 14.0), 0.3, minf(box.size.z * 0.5, 14.0))
	var cam := get_viewport().get_camera_3d()
	var near := smoothstep(2.0, 12.0, cam.global_position.distance_to(_dust.global_position)) if cam else 1.0
	_dust.scale_amount_min = lerpf(0.08, 0.3, near)      # dicht vor der Kamera nur feiner Staub
	_dust.scale_amount_max = lerpf(0.2, 0.8, near)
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
		for sx: float in [-1.0, 1.0]: k.bt(t * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 + 0.06), -0.05, 0)), Vector3(0.18, 0.36, len_), col)
		if j == 0 and not o.has("round"): k.part("bandkopf", Transform3D(bs * Basis.from_scale(Vector3(w * 1.02, 1.0, 1.0)), a), col)
		if j == pts.size() - 2 and not o.has("round"): k.part("bandkopf", Transform3D(bs * Basis.from_scale(Vector3(w * 1.02, 1.0, 1.0)), e), col)
		k.skin(f, 6)
		var r := bs.x * w * 0.5
		var up := bs.y * 0.01
		k.quad(a - r + up, a + r + up, e - r + up, e + r + up, bs.y, 1, slot, slot + cnt[j], g)
		var step := len_ / float(cnt[j])
		for i: int in cnt[j]:
			k.loafs.append([Transform3D(bs, a - bs.z * step * i + bs.y * 0.23), slot + i, step, g, o.get("look", 1)])
		slot += cnt[j]
		if minf(a.y, e.y) > 4.5:                                # Lichterkette unter den hohen Bändern
			for i in int(len_ / 2.0):
				f = k.now()
				var p := a.lerp(e, (i + 0.5) / int(len_ / 2.0))
				k.b(p.x, p.y - 0.38, p.z, 0.2, 0.2, 0.2, Color(1.0, 0.86, 0.45, 0.5))
				k.skin(f, 5, 0, i * 0.25)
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
				for q in int(h / 2.4): k.add(Buildings.prim("box"), tr * Transform3D(Basis(Vector3.RIGHT, -0.75 if q % 2 else 0.75) * Basis.from_scale(Vector3(0.14, 0.2, w * 1.15)), Vector3(0, 1.9 + q * 2.4, 0)), col)
				k.at("stuetze", p.x, 0, p.z, Vector3(w + 0.5, 1.0, w + 0.5))
				if h > 5.0: k.boxes.append([p.x, 0.0, p.z, w + 0.1, 3.0, w + 0.1])
			break

## Aufzug: offene Säule, Körbe mit Laiben fahren hoch
func _lift(k: K, x: float, z: float, y1: float, g: int, col := BLUE, raw := false) -> void:
	for sx: float in [-0.75, 0.75]:
		for sz: float in [-0.75, 0.75]: k.b(x + sx, 0, z + sz, 0.2, y1 + 1.7, 0.2, col)
	for i in int((y1 + 1.0) / 2.4) + 1:
		for sg: float in [-0.75, 0.75]:
			k.b(x, 0.3 + i * 2.4, z + sg, 1.5, 0.12, 0.1, col.lightened(0.15))
			k.b(x + sg, 0.3 + i * 2.4, z, 0.1, 0.12, 1.5, col.lightened(0.15))
	k.at("aufzugdach", x, y1 + 1.6, z, Vector3.ONE, 0.0, col)
	if not raw: k.at("spitzdach", x, y1 + 2.4, z, Vector3(1.25, 1.2, 1.25), 0.0, RED)
	k.at("stuetze", x, 0, z, Vector3(1.95, 1.1, 1.95))
	var f := k.now()
	for sz: float in [-0.87, 0.87]:                          # Umlenkräder oben, drehen sich mit den Körben
		k.at("zahnrad_klein", x, y1 + 1.2, z + sz, Vector3(0.42, 0.42, 0.45), 0.0, RAIL)
	k.move(f, 4, 0.5, Vector3(x, y1 + 1.2, z), g)
	k.lamp(x + 0.8, y1 + 2.1, z - 0.8, g)
	var n := maxi(int(y1 / 1.5), 1)
	for i in n:
		f = k.now()
		k.at("korb", x, 0.35, z)
		k.cy(x, 0.47, z, 0.5, 0.5, 0.4, Buildings.WHITE if raw else Buildings.RIND, Vector3.ZERO, 10)
		k.cy(x, 0.86, z, 0.43, 0.43, 0.04, CREAM if raw else Buildings.CHEESE, Vector3.ZERO, 10)
		if raw and i == 0: k.mouse(x, 0.9, z, 0.0, Color("7cc4ec"), 0.5)      # blinder Passagier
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
			k.skin(f, 5, 0, i * 0.25)
	k.signs.append({"text": text, "pos": Vector3(x, y, z - 0.14), "h": h, "col": Color("fff0a0")})
	if both: k.signs.append({"text": text, "pos": Vector3(x, y, z + 0.14), "h": h, "col": Color("fff0a0"), "yaw": 0.0})

# --- Hof: Melker, Leitung, Rührwerk, Presse, Band ---------------------------------

func _robo(k: K) -> void:                    # steht neben der Kuh (Kuh blickt nach +Z, Euter bei z -0.6)
	Tiere.ins_kit(k, "melkrobo", ["koerper"], Transform3D.IDENTITY)
	k.lamp(1.55, 2.4, -0.6, STIR, 0.1)
	var f := k.now()
	Tiere.ins_kit(k, "melkrobo", ["arm"], Transform3D.IDENTITY)                  # vier Becher
	k.move(f, 9, 0.06, Vector3.ZERO, ROBO)
	f = k.now()
	Tiere.ins_kit(k, "melkrobo", ["rad"], Transform3D.IDENTITY)                  # Schwungrad
	k.move(f, 4, 1.0, Vector3(1.55, 1.0, -1.07), ROBO)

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
		for u: float in [0.33, 0.66]:
			if len_ > 1.6: k.add(Buildings.prim("ring", 0.2), Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3.ONE * r * 1.05), a.lerp(e, u)), RAIL)

func _tank(k: K) -> void:                      # Schauglas am Stall
	k.at("glasfuss", -4.7, 0, 1.9)
	var f := k.now()
	for q in 14:                               # viele Ringe, damit der Pegel glatt steigt
		var a := q * TAU / 14
		var e := (q + 1) * TAU / 14
		var p := Vector3(cos(a) * 0.62 - 4.7, 0.3, sin(a) * 0.62 + 1.9)
		var u := Vector3(cos(e) * 0.62 - 4.7, 0.3, sin(e) * 0.62 + 1.9)
		k.quad(p, u, p + Vector3(0, 2, 0), u + Vector3(0, 2, 0), Vector3(cos((a + e) * 0.5), 0, sin((a + e) * 0.5)), 4, 0.0, 1.0, TANK)
	k.at("glashaube", -4.7, 0, 1.9, Vector3.ONE, 180.0)
	for i in 3:                                # Blasen steigen im Glas
		f = k.now()
		k.s(-4.7 + sin(i * 2.4) * 0.5, 0.45, 1.9 - cos(i * 2.4) * 0.5, 0.13, Color("ffffff"), Vector3.ONE, 6)
		k.move(f, 6, 0.35, Vector3(1.6, 0, i * 0.55), MILK)
	f = k.now()
	k.s(-4.7, 3.05, 1.9, 0.16, Color.WHITE, Vector3.ONE, 8)
	k.skin(f, 3, STIR)
	k.boxes.append([-4.7, 0.0, 1.9, 1.3, 2.6, 1.3])

func _leitung(k: K) -> void:                   # im Bogen über die Rampe in den Kessel
	_tube(k, [Vector3(-4.7, 2.6, 1.9), Vector3(-4.7, 4.9, 1.9), Vector3(-3.9, 5.7, 1.7), Vector3(0.4, 5.9, 0.4), Vector3(4.6, 5.7, -1.0), Vector3(5.45, 4.9, -1.1), Vector3(5.45, 2.0, -1.0)], 0.24)
	for x: float in [-3.9, 4.4]:
		k.pipe([Vector3(x, 5.5, 1.7 if x < 0 else -1.0), Vector3(x + (0.0 if x < 0 else -1.4), 0, 1.3 if x < 0 else -2.6)], 0.09, [RED], 6)
	var f := k.now()
	k.at("pumpe", 0.4, 5.9, 0.4)                # schnauft im Takt der Milch
	k.move(f, 12, 0.13, Vector3(0.4, 5.9, 0.4), MILK)
	f = k.now()
	k.at("handrad", 0.4, 6.62, 0.4)             # dreht sich wichtig
	k.move(f, 3, 0.25, Vector3(0.4, 6.5, 0.4), MILK)

func _senn(k: K, n: int) -> void:              # Mäuse schieben ein Drehkreuz rund um den Kessel
	var c := Vector3(5.0, 0, -0.5)
	k.at("senn_steg", c.x, 0, c.z)
	k.lamp(c.x - 1.6, 3.95, c.z, STIR, 0.2)
	var f := k.now()
	k.at("senn_kreuz", c.x, 0, c.z)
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
	k.at("presse_fuss", p.x, 0, p.z)
	var f := k.now()
	k.at("presse_kopf", p.x, 3.32, p.z)                                      # holt Luft, bevor sie stampft
	k.move(f, 10, 0.12, Vector3(p.x, 2.75, p.z), RAW)
	for i in 4:                                                              # Dampfstoss genau beim Schlag
		f = k.now()
		k.at("wolke", p.x - 0.98, 5.9, p.z + 0.25, Vector3.ONE * (0.62 + 0.1 * (i % 2)), i * 70.0)
		k.move(f, 11, i * 0.07, Vector3(p.x - 0.98, 5.7, p.z + 0.25), RAW)
	for sx: float in [-1.0, 1.0]:
		f = k.now()
		k.at("wolke", p.x + sx * 1.3, 1.3, p.z - 0.6, Vector3.ONE * 0.4, 40.0)
		k.move(f, 13, sx, Vector3(p.x + sx * 1.2, 1.25, p.z - 0.6), RAW)
	f = k.now()
	k.at("presse_stempel", p.x, 0, p.z)
	k.move(f, 1, 0.62, p, RAW)
	k.wheel(p.x, 0.72, p.z, 0.7, 0.4)
	f = k.now()                                                               # Schwungrad außen
	k.at("schwungrad", p.x + 1.52, 2.1, p.z)
	k.move(f, 2, 1.0, Vector3(p.x + 1.52, 2.1, p.z), RAW)
	k.lamp(p.x + 0.9, 4.1, p.z - 0.7, RAW)
	k.boxes.append([p.x, 0.0, p.z, 2.6, 4.5, 2.1])

func _band(k: K) -> void:
	_belt(k, [Vector3(-3, LOW, 8.4), Vector3(-3, LOW, 1.7), Vector3(-1.9, 0.55, 0.3)], BAND, {"end": 0})
	k.lamp(-3.95, 1.9, 1.7, BAND, 0.24)                                      # Ampel am Ende: rot = Stau
	k.b(-3.95, 0, 1.7, 0.12, 1.6, 0.12, DARK)
	var f := k.now()
	k.mouse(-3.9, 0.0, 2.9, PI * 0.5 + PI, Color("ff9a3a"), 0.9)             # Rampenmaus zählt mit
	k.move(f, 7, 0.18, Vector3.ZERO, BAND)
	k.at("fass", -4.15, 0.0, 3.6, Vector3(0.6, 0.9, 0.6))
	k.boxes.append([-3.95, 0.0, 3.2, 0.7, 1.2, 1.3])

# --- Maschinen einer Fertigungsstraße (Band läuft in x, Höhe LOW) ------------------

func _stempel(k: K, x: float, z: float, col: Color, g := NET) -> void:
	k.at("stempel_geruest", x, 0, z, Vector3.ONE, 0.0, col)
	k.lamp(x, 4.35, z, g)
	var f := k.now()
	k.at("stempel_kolben", x, 0, z)
	k.move(f, 1, 0.55, Vector3.ZERO, g)
	for sz: float in [-1.0, 1.0]:                                    # Dampf pfeift seitlich heraus
		f = k.now()
		k.s(x, 1.5, z + sz * 0.7, 0.34, Color("ffffff"), Vector3.ONE, 6)
		k.move(f, 14, sz, Vector3(x, 1.5, z + sz * 0.7), g)

func _wachs(k: K, x: float, z: float, g := NET) -> void:             # Bürstenstraße: drei Walzen mit rotem Wachs
	k.at("wachsbad", x, 0, z)
	for i in 3:
		var cx := x + (i - 1) * 1.1
		var f := k.now()
		k.at("walze", cx, 1.95, z)
		k.move(f, 4, 0.5, Vector3(cx, 1.95, z), g)
	var e := k.now()
	k.coarse = true
	k.at("ente", x + 1.45, 3.05, z, Vector3.ONE * 0.15, 200.0)                  # wartet, dass jemand Wasser einlässt
	k.move(e, 7, 0.22, Vector3(x + 1.45, 3.05, z), g)
	k.coarse = false

func _packer(k: K, x: float, z: float, col: Color, g := NET) -> void:       # vorne Laib rein, hinten Geschenk raus
	var f := k.now()
	k.at("packer", x, 0, z, Vector3.ONE, 0.0, col)
	k.move(f, 12, 0.05, Vector3(x, 0, z), g)                                    # kaut
	for i in 2:
		var gx := x - 1.15 + i * 2.3
		f = k.now()
		k.at("zahnrad_klein", gx, 1.35, z - 1.32, Vector3(0.42, 0.42, 0.6), 0.0, RAIL if i else STEEL)
		k.move(f, 4, 0.5 if i else -0.5, Vector3(gx, 1.35, z - 1.32), g)
	for i in 5:                                                                 # nach jedem Bissen ein Konfetti-Rülpser
		f = k.now()
		k.s(x - 0.3, 4.1, z + (i - 2) * 0.1, 0.13, [RED, BLUE, RAIL, Color("58b868"), Buildings.PINK][i], Vector3(1, 0.5, 1), 6)
		k.move(f, 11, i * 0.05, Vector3(x - 0.3, 3.9, z + (i - 2) * 0.1), g)
	k.lamp(x + 1.3, 3.75, z, g)

func _trichter(k: K, x: float, z: float, g := NET) -> void:           # hier kommt der Bruch an
	k.at("trichter", x, 0, z)
	var f := k.now()
	k.at("ruehrer", x, 0, z)
	k.move(f, 3, 0.25, Vector3(x, 3.5, z), g)
	k.boxes.append([x, 0.0, z, 1.8, 3.4, 1.8])

func _arm(k: K, x: float, z: float, side: float, col: Color, g := NET) -> void:   # Greifarm schwenkt zwischen Band und Stapel
	k.at("arm_sockel", x, 0, z)
	var f := k.now()
	k.at("arm", x, 0, z, Vector3.ONE, 0.0 if side > 0.0 else 180.0, col)
	k.wheel(x, 1.72, z + side * 2.2, 0.42, 0.34)
	k.move(f, 5, 1.35, Vector3(x, 0, z), g)
	k.boxes.append([x, 0.0, z, 1.0, 2.5, 1.0])

func _hamster(k: K, x: float, z: float, g := NET) -> void:             # Antrieb: eine Maus im Rad
	var c := Vector3(x, 1.75, z)
	for sz: float in [-0.55, 0.55]:
		k.b(x, 0, z + sz, 0.2, 1.8, 0.14, W)
		k.b(x, 0, z + sz, 1.6, 0.16, 0.3, W)
	var f := k.now()
	k.at("hamsterrad", x, c.y, z)
	k.move(f, 4, 0.5, c, g)
	f = k.now()
	k.mouse(x, 0.45, z, PI * 0.5, Color("ff7a9a"), 1.05)
	k.move(f, 7, 0.22, Vector3.ZERO, g)
	k.boxes.append([x, 0.0, z, 2.6, 3.0, 1.3])

## Fliesen im Schachbrett statt grauer Platte, an der Rückwand weich dunkler
func _boden(k: K, x0: float, x1: float, z0: float, z1: float) -> void:
	var nx := maxi(roundi((x1 - x0) / 2.6), 1)
	var nz := maxi(roundi((z1 - z0) / 2.6), 1)
	var dx := (x1 - x0) / nx
	var dz := (z1 - z0) / nz
	for a in nx:
		for e in nz:
			var col := Color("d9cfbd") if (a + e) % 2 else Color("b7aca0")
			var from := k.now()
			for q in 4:
				k.v.append(Vector3(x0 + (a + q % 2) * dx, 0.07, z0 + (e + q / 2) * dz))
				k.n.append(Vector3.UP)
				k.c.append(col.darkened(0.42 if e == nz - 1 and q > 1 else 0.0))
			k.i.append_array([from, from + 1, from + 2, from + 1, from + 3, from + 2])

## Offene Halle mit Sägezahndach. Vorne (kleines z) bleibt sie offen, damit man hineinschauen kann.
func _halle(k: K, x0: float, x1: float, z0: float, z1: float, h: float, cover: float, col: Color) -> void:
	var w := x1 - x0
	_boden(k, x0, x1, z0, z1)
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
			k.at("kiste", c.x, c.y, c.z, Vector3(0.95, 0.82, 0.95), (i * 7 + j * 5) % 13 - 6.0, [RED, BLUE, Color("58b868")][(i + j) % 3])
	k.boxes.append([x - 0.6, 0.0, z, n * 1.25, 1.6, 1.0])

func _wendel(k: K) -> void:                                                # Wendelrutsche im Hof, sammelt alle Hochbänder
	var c := Vector3(-7.2, 0, 4.5)
	k.cy(c.x, 0, c.z, 0.35, 0.35, 8.0, CREAM, Vector3.ZERO, 12)
	for i in 5: k.cy(c.x, 0.8 + i * 1.5, c.z, 0.37, 0.37, 0.5, RED, Vector3.ZERO, 12)
	k.at("kegeldach", c.x, 8.0, c.z, Vector3(1.75, 1.5, 1.75), 0.0, RED)
	k.flag(c.x, 9.4, c.z, 1.8, RAIL)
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
	k.at("teller", x, HIGH - 0.16, z)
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
	k.own = K.new()
	_belt(k.own, [Vector3(-58.3, HIGH, 33.7), Vector3(-TX, HIGH, 33.7)], NET, {"end": 0, "col": Color("5ac8d8")})
	_weiche(k.own, -TX, 33.7)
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
	k.own = K.new()
	_belt(k.own, [Vector3(66.7, HIGH, 36.0), Vector3(TX, HIGH, 36.0)], NET, {"end": 0, "col": Color("c890ff")})
	_weiche(k.own, TX, 36.0)
	for i in 3: _schlot(k, 84.6, 32.2 + i * 7.4, 12.0 + i * 2.5)
	_sign(k, "HALLE OST", 76.0, 8.1, 17.8, 1.7)

func _schlot(k: K, x: float, z: float, h: float) -> void:              # Schornstein mit Dampf aus dem Shader
	k.cy(x, 0, z, 0.95, 0.65, h, Color("c86a4a"), Vector3.ZERO, 14)
	for i in 3: k.cy(x, h * 0.62 + i * h * 0.13, z, 0.76 - i * 0.03, 0.74 - i * 0.03, h * 0.05, CREAM, Vector3.ZERO, 14)
	k.cy(x, h, z, 0.8, 0.8, 0.4, DARK, Vector3.ZERO, 14)
	for i in 3:
		var f := k.now()
		k.at("wolke", x, h + 1.0, z, Vector3.ONE * (1.35 + 0.25 * i), i * 80.0)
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
	k.at("kegeldach", x, h + 2.85, z, Vector3(2.7, 2.1, 2.7), 0.0, RED)
	k.flag(x, h + 4.8, z, 2.4, RAIL)
	for i in 14:
		var f := k.now()
		k.s(x + cos(i * TAU / 14) * 2.55, h + 1.2, z + sin(i * TAU / 14) * 2.55, 0.17, Color(1.0, 0.75, 0.25, 0.5), Vector3.ONE, 6)
		k.skin(f, 5, 0, i / 14.0)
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
		k.skin(f, 5, 0, i / 5.0)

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
		k.bt(Transform3D(bs, e + Vector3(0, 0.45, 0)), Vector3(1.9, 1.5, 0.5), CREAM)      # Luke in der Wand
		k.bt(Transform3D(bs, e + Vector3(0, 0.45, 0)), Vector3(1.4, 1.0, 0.56), DARK)
		k.lamp(e.x, e.y + 1.5, e.z, NET, 0.18)
