class_name EmpireView
extends Node3D
## Das Käse-Imperium auf dem Plateau: Darstellung, Bauplätze, Straßen, Arbeiter-Mäuse, Kollision.
## Daten kommen nur aus Empire. Alles Feste ist pro Gebäude ein Netz, Vielfaches läuft über MultiMesh.

signal sound(id: String)
signal build_asked(id: String)

const LAYER := 8                # nur Walker und Kamera prüfen diese Ebene, Käselaibe nicht
const PUFFS := 170
const CREW := 70
const GATE_Z := 13.0
const STATUE_Z := 53.0
const AWAY := Transform3D(Basis(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001)), Vector3(0, -50, 0))

var track: Track
var _met := ""                 # Haus, vor dem der Spieler gerade steht
var walker: Walker              # optional: wird von der Lok weggeschubst
var _nodes := {}                # id -> {root, moves}
var _state := {}                # id -> -2 unsichtbar, -1 Schemen, 0 Bauplatz, sonst Stufe
var _spots: Array = []
var _t := 0.0
var _check := 0.0
var _busy := false              # Bau-Szene läuft
var _street: Node3D
var _street_key := ""
var _mice: MultiMeshInstance3D            # Mäuse nah an der Kamera
var _mice_far: MultiMeshInstance3D        # und die übrigen, mit weniger Dreiecken
var _crew: Array = []
var _doors: Array = []          # ids fertiger Gebäude
var _puff: MultiMeshInstance3D
var _puffs: Array = []
var _pi := 0
var _smoke := {}                # id -> Quellen in Weltkoordinaten
var _hammer: MeshInstance3D
var _bump := 0.0
var scene_t := 0.0              # > 0: die Kamera schaut beim Bauen zu, siehe shot()
var _scene := ""
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_rng.seed = 11

func setup(t: Track) -> void:
	track = t
	_street = Node3D.new()
	add_child(_street)
	_mice = _multi(self, Buildings.worker(), CREW, true, false)
	_mice_far = _multi(self, _coarse(Buildings.worker()), CREW, true, false)
	_puff = _multi(self, Buildings.puff(), PUFFS, true, false)
	for i in PUFFS:
		_puffs.append({"p": Vector3.ZERO, "v": Vector3.ZERO, "age": 1.0, "life": 0.0, "size": 1.0, "fall": false})
		_puff.multimesh.set_instance_transform(i, AWAY)
	_hammer = _mi(self, Buildings.hammer())
	_hammer.visible = false
	refresh()

static func total() -> int:
	var n := 0
	for id: String in Empire.LIST: n += Empire.level(id)
	return n

## Vorderkante des Bauplatzes in Weltkoordinaten (x, z), gap Meter davor
static func front(id: String, gap := 1.5) -> Vector2:
	var b: Dictionary = Empire.LIST[id]
	return Vector2(b.pos.x, b.pos.y - b.size.y * 0.5 - gap)

func _wanted() -> Dictionary:
	var out := {}
	var teaser := true
	for id: String in Empire.LIST:
		if Empire.level(id) > 0: out[id] = Empire.level(id)
		elif Empire.unlocked(id): out[id] = 0
		else:
			out[id] = -1 if teaser else -2          # nur der nächste gesperrte Platz ist als Schemen zu sehen
			teaser = false
	return out

## Gleicht die Darstellung mit Empire ab. Baut nur neu, was sich geändert hat.
func refresh() -> void:
	var want := _wanted()
	for id: String in want:
		if _state.get(id, -9) != want[id]:
			_state[id] = want[id]
			_place(id, want[id])
	_doors = want.keys().filter(func(id: String) -> bool: return want[id] > 0)
	_spots = []
	for id: String in want:
		if want[id] < 0: continue
		var f := front(id, 0.6)
		var nm: String = Empire.LIST[id].name
		var txt := "%s bauen   (%s Taler)" % [nm, Farm.num(Empire.cost(id))]
		if Empire.maxed(id): txt = "%s bewundern   (voll ausgebaut)" % nm
		elif want[id] > 0: txt = "%s ausbauen, Stufe %d   (%s Taler)" % [nm, want[id] + 1, Farm.num(Empire.cost(id))]
		_spots.append({"pos": track.world(-f.y, f.x), "r": 6.0, "text": txt, "go": func() -> void: build_asked.emit(id)})
	_streets()
	_hire()

func spots() -> Array: return _spots if visible else []

# --- Bauplätze und Gebäude ---------------------------------------------------

func _place(id: String, lv: int) -> void:
	if _nodes.has(id): _nodes[id].root.queue_free()
	_nodes.erase(id)
	_smoke.erase(id)
	if lv == -2: return
	var b: Dictionary = Empire.LIST[id]
	var hz: float = b.size.y * 0.5
	var root := Node3D.new()
	root.position = track.world(-b.pos.y, b.pos.x)
	root.rotation.y = PI                              # Vorderseite zur Hütte
	add_child(root)
	var n := {"root": root, "moves": []}
	_nodes[id] = n
	if lv <= 0:
		_mi(root, Buildings.plot(id, lv < 0)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var txt := "%s\n%s Taler" % [b.name, Farm.num(Empire.cost(id))] if lv == 0 else "Geheimer Bauplatz\nab %s Käse" % Farm.num(b.unlock)
		_label(root, {"text": txt, "pos": Vector3(0, 2.75, hz - 0.48), "h": 0.68, "col": Color("3a2412") if lv == 0 else Color("20263a")})
		_body(root, [[0.0, hz - 0.6, 6.6, 0.4, 4.0]])
		return
	var m := Buildings.make(id, lv)
	_mi(root, m.mesh)
	_body(root, m.boxes)
	for s: Dictionary in m.signs:
		var l := _label(root, s)
		if s.has("scroll"): n.moves.append({"kind": "scroll", "label": l, "text": s.text + s.text, "len": s.text.length(), "n": s.scroll, "i": -1})
	for d: Dictionary in m.moves:
		if d.kind == "path" or d.kind == "spins":
			var cnt: int = d.n if d.kind == "path" else d.at.size()
			d.mm = _multi(root, d.mesh, cnt).multimesh
			if d.kind == "path":
				var acc := [0.0]
				for i in range(1, d.pts.size()): acc.append(acc[-1] + (d.pts[i] as Vector3).distance_to(d.pts[i - 1]))
				d.acc = acc
				d.d = 0.0
				d.world = PackedVector3Array()
				d.world.resize(cnt)
		else:
			d.node = _mi(root, d.mesh)
			d.node.position = d.pos
		d.erase("mesh")
		n.moves.append(d)
	_smoke[id] = m.smoke
	for s: Dictionary in m.smoke:
		s.pos = root.transform * (s.pos as Vector3)
		s.wait = _rng.randf()

func _multi(p: Node3D, m: Mesh, n: int, colors := false, shadow := true) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = colors
	mm.mesh = m
	mm.instance_count = n
	if colors:
		mm.custom_aabb = AABB(Vector3(-130, -60, -30), Vector3(260, 420, 220))
		for i in n: mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	if not shadow: mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

func _mi(p: Node3D, m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	p.add_child(mi)
	return mi

func _label(p: Node3D, s: Dictionary) -> Label3D:
	var l := Label3D.new()
	l.text = "" if s.has("scroll") else s.text
	l.font_size = 64
	l.pixel_size = s.h / 58.0
	l.modulate = s.col
	l.outline_size = 0
	l.double_sided = false
	l.position = s.pos
	p.add_child(l)
	return l

func _body(p: Node3D, boxes: Array) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = LAYER
	b.collision_mask = 0
	for x: Array in boxes:
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(x[2], x[4], x[3])
		cs.shape = sh
		cs.position = Vector3(x[0], x[4] * 0.5, x[1])
		b.add_child(cs)
	p.add_child(b)

# --- Bau-Szene ---------------------------------------------------------------

## Nach Empire.buy aufrufen: Hämmern, Staub, dann ploppt das Gebäude elastisch hoch.
func built(id: String) -> void:
	var b: Dictionary = Empire.LIST[id]
	var mid := track.world(-b.pos.y, b.pos.x)
	var f := front(id, -1.0)
	var hp := Vector3(f.x + 2.5, 1.0, f.y)
	var before: int = Buildings.tier(_state.get(id, 0)) if _state.get(id, 0) > 0 else -1
	_busy = true
	_scene = id
	scene_t = 2.6 if visible else 0.0
	_ring(mid, b.size, 26)
	_hammer.position = hp
	_hammer.rotation = Vector3.ZERO
	_hammer.visible = true
	var tw := create_tween()
	for i in 3:
		tw.tween_property(_hammer, "rotation:z", -0.5, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(_hammer, "rotation:z", 1.35, 0.09).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void:
			sound.emit("klopf")
			if _nodes.has(id): _nodes[id].root.scale = Vector3(1.0 + 0.03 * (i + 1), 1.0 - 0.09 * (i + 1), 1.0 + 0.03 * (i + 1))
			_ring(hp - Vector3(2.5, 1, 0), Vector2(3, 3), 5))
	tw.tween_callback(func() -> void:
		_hammer.visible = false
		_busy = false
		_state.erase(id)                                  # auf jeden Fall frisch aufbauen
		refresh()
		_pop(id)
		_ring(mid, b.size, 44)
		sound.emit("thud")
		sound.emit("fanfare" if Buildings.tier(Empire.level(id)) > before else "coin"))

func _pop(id: String) -> void:
	_jelly(_nodes[id].root, 0.95, 1.2, 9.0)

## Wackelpudding: amp zusammengestaucht, schiesst über und pendelt aus. Wird es niedriger, wird es breiter.
func _jelly(r: Node3D, amp: float, time: float, damp: float) -> void:
	var tw := r.create_tween()
	tw.tween_method(func(u: float) -> void:
		var s := maxf(1.0 - amp * exp(-damp * u) * (cos(u * 21.0) if amp > 0.5 else sin(u * 21.0)), 0.05)      # kleine Knickse fangen weich an
		var w := clampf(1.0 / sqrt(s), 0.88, 1.2)
		r.scale = Vector3(w, s, w), 0.0, 1.0, time)
	tw.tween_callback(func() -> void: r.scale = Vector3.ONE)

## Kommt der Spieler an die Tür, knickst das Haus kurz
func _greet() -> void:
	if walker == null or not walker.active: return
	var near := ""
	for id: String in _doors:
		var f := front(id, 0.6)
		var d := Vector2(track.world(-f.y, f.x).x - walker.position.x, track.world(-f.y, f.x).z - walker.position.z).length()
		if d < (7.0 if id != _met else 14.0): near = id
	if near != _met and near != "" and _nodes.has(near): _jelly(_nodes[near].root, 0.09, 1.0, 4.5)
	_met = near

func _ring(mid: Vector3, sz: Vector2, n: int) -> void:
	for i in n:
		var a := i * TAU / n
		var p := Vector3(cos(a) * sz.x * 0.5, 0.6, sin(a) * sz.y * 0.5)
		_smoke_puff(mid + p, p.normalized() * 5.0 + Vector3(0, _rng.randf_range(1.0, 4.0), 0), _rng.randf_range(0.8, 1.7), Color("ecd9b4"), 1.1)

func _smoke_puff(p: Vector3, v: Vector3, size: float, col: Color, life: float, fall := false) -> void:
	var q: Dictionary = _puffs[_pi]
	q.p = p
	q.v = v
	q.age = 0.0
	q.life = life
	q.size = size
	q.fall = fall
	_puff.multimesh.set_instance_color(_pi, col)
	_pi = (_pi + 1) % PUFFS

# --- Straßen, Laternen, Tor, Denkmal ------------------------------------------

func _streets() -> void:
	var on: Array = _state.keys().filter(func(id: String) -> bool: return _state[id] >= 0)
	var sum := total()
	var key := "%s %s %d" % [on, _doors, sum / 5]
	if key == _street_key: return
	_street_key = key
	for c in _street.get_children(): c.queue_free()
	var k := Buildings.Kit.new()
	var fancy := sum >= 25
	var road := Color("e2c684") if fancy else Color("cfae78")
	var stone := Color("f2dca4") if fancy else Color("c09a62")
	var far := 16.0
	for id: String in on: far = maxf(far, front(id).y + 3.0)
	var w := 7.0 if _doors.size() else 4.0
	k.b(0, 0, (9.0 + far) * 0.5, w, 0.05, far - 9.0, road)
	for i in int((far - 9.0) / 1.5):                           # Pflaster wie Käselöcher
		for j in 3: k.cy(sin(i * 4.7 + j * 2.1) * w * 0.42, 0.0, 9.6 + i * 1.5 + j * 0.4, 0.42 + 0.12 * ((i + j) % 3), 0.42, 0.09, stone, Vector3.ZERO, 7)
	for sx: float in [-1.0, 1.0]: k.b(sx * (w * 0.5 + 0.15), 0, (9.0 + far) * 0.5, 0.35, 0.16, far - 9.0, Buildings.CREAM)
	var y := 0.06
	for id: String in on:                                       # Querstraße zu jedem Platz
		var f := front(id)
		var sx := signf(f.x)
		var end: float = f.x + sx * 3.0
		k.b((end + sx * w * 0.5) * 0.5, 0, f.y, absf(end) - w * 0.5, y, 2.6, road)
		y += 0.004                                                # keine flimmernden Überlappungen
		for i in int(absf(f.x) / 2.2): k.cy(sx * (w * 0.5 + 1.0 + i * 2.2), y, f.y + sin(i * 2.7) * 0.8, 0.45, 0.42, 0.05, stone, Vector3.ZERO, 7)
	if k.v.size(): _mi(_street, k.done()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF      # Pflaster wirft keinen Schatten
	k = Buildings.Kit.new()
	var boxes := []
	if _doors.is_empty():
		var at := Vector3(-9.5, 0, 11.9)                         # Tafel mit Dach, von Hof und Straße aus lesbar
		k.at("bautafel", at.x, 0, at.z, Vector3(0.78, 0.86, 1.0), 0.0, Color("fff0c8"), Buildings.RED)
		k.at("helmlaib", at.x, 4.72, at.z, Vector3.ONE * 0.95, 0.0)
		k.at("kiste", at.x - 1.9, 0, at.z - 1.1, Vector3.ONE * 0.8, 20.0, Buildings.GREEN)
		k.at("fass", at.x + 1.7, 0, at.z + 1.0, Vector3.ONE * 0.8)
		for i in 3: k.at("huetchen", at.x + 0.4 + i * 0.8, 0, at.z - 1.0 - 0.2 * (i % 2), Vector3.ONE * 0.8, i * 40.0)
		for side: float in [-1.0, 1.0]:
			_label(_street, {"text": "Hier entsteht ein\nKÄSE-IMPERIUM\n(irgendwann)", "pos": at + Vector3(0, 2.36, side * 0.13), "h": 0.44, "col": Color("3a2412")}).rotation.y = PI if side < 0.0 else 0.0
	else:
		k.join(Buildings.gate(sum), Transform3D(Basis.IDENTITY, Vector3(0, 0, GATE_Z)))
		for sz: float in [-1.0, 1.0]:
			_label(_street, {"text": "KÄSE-IMPERIUM", "pos": Vector3(0, Buildings.gate_h(sum) - 0.4, GATE_Z + 0.4 * sz), "h": 1.3, "col": Color("ffe27a")}).rotation.y = PI if sz < 0.0 else 0.0
			boxes.append([sz * 7.6, GATE_Z, 2.4, 2.4, 6.0])
	if sum >= 12 and far > STATUE_Z + 5.0:
		k.join(Buildings.statue(sum), Transform3D(Basis.IDENTITY, Vector3(0, 0, STATUE_Z)))
		boxes.append([0.0, STATUE_Z, 4.0, 4.0, 4.0])
	if _doors.size() > 1:                                       # Blumenkübel zwischen den Laternen
		for i in int((far - 24.0) / 11.0):
			for sx: float in [-1.0, 1.0]:
				var p := Vector2(sx * 5.0, 23.0 + i * 11.0)
				if absf(p.y - 71.0) < 3.0: continue              # Gleis frei halten
				k.coarse = true
				k.at("kuebel", p.x, 0, p.y, Vector3.ONE, i * 50.0, [Color("ff6f9a"), Color("ffe04a"), Color("fff6e8")][i % 3])
	if k.v.size(): _mi(_street, k.done())
	if boxes.size(): _body(_street, boxes)
	if _doors.is_empty(): return
	var at: Array[Vector3] = []
	for i in int((far - 16.0) / 11.0) + 1:
		if absf(17.5 + i * 11.0 - 71.0) < 2.5: continue
		for sx: float in [-1.0, 1.0]: at.append(Vector3(sx * 4.4, 0, 17.5 + i * 11.0))
	for id: String in _doors:
		var f := front(id)
		for i in int(absf(f.x) / 13.0): at.append(Vector3(signf(f.x) * (14.0 + i * 13.0), 0, f.y - 1.7 if id != "wellness" else f.y + 0.9))
	var mm := _multi(_street, Buildings.lamp(), at.size()).multimesh
	for i in at.size(): mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, at[i]))

# --- Arbeiter-Mäuse --------------------------------------------------------------

func _hire() -> void:
	var n := mini(3 + int(total() * 0.7), CREW) if _doors.size() else 0
	_mice.multimesh.visible_instance_count = n
	_mice_far.multimesh.visible_instance_count = 0
	if _crew.size() > n: _crew.resize(n)
	while _crew.size() < n:
		var c := {}
		_send(c)
		c.d = _rng.randf() * c.len
		c.col = [Color.WHITE, Color("ffe0c8"), Color("d8e0ff")][_crew.size() % 3]
		_crew.append(c)

## Weg: Tür -> Querstraße -> Hauptstraße -> Querstraße -> Tür. Sonst zum Käselager an der Hütte.
func _send(c: Dictionary) -> void:
	var a := front(_doors[_rng.randi() % _doors.size()])
	var e := front(_doors[_rng.randi() % _doors.size()]) if _doors.size() > 1 and _rng.randf() < 0.8 else Vector2(1.0, 10.0)
	if _rng.randf() < 0.5:
		var s := a
		a = e
		e = s
	var x := (-1.0 if a.y < e.y else 1.0) * _rng.randf_range(2.6, 3.2)      # rechts gehen, wie anständige Mäuse
	var o := _rng.randf_range(-0.8, 0.8)
	c.path = [Vector3(a.x, 0, a.y + 0.8), Vector3(a.x, 0, a.y + o), Vector3(x, 0, a.y + o), Vector3(x, 0, e.y - o), Vector3(e.x, 0, e.y - o), Vector3(e.x, 0, e.y + 0.8)]
	c.len = 0.5
	for i in 5: c.len += (c.path[i + 1] as Vector3).distance_to(c.path[i])
	c.d = 0.0
	c.v = _rng.randf_range(2.6, 4.4)
	c.at = 0
	c.off = 0.0
	c.yaw = 0.0
	c.k = _rng.randf_range(0.85, 1.15)

## Dasselbe Netz mit etwa einem Viertel der Dreiecke
static func _coarse(m: ArrayMesh) -> ArrayMesh:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0))
	im.generate_lods(60.0, 60.0, [])
	var a := m.surface_get_arrays(0)
	var all: int = a[Mesh.ARRAY_INDEX].size()
	for j in im.get_surface_lod_count(0):
		var ix := im.get_surface_lod_indices(0, j)
		if ix.size() > all * 0.17: a[Mesh.ARRAY_INDEX] = ix
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	out.surface_set_material(0, m.surface_get_material(0))
	return out

func _walk_mice(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	var eye := cam.global_position if cam else Vector3.ZERO
	var near := 0
	var far := 0
	for i in _crew.size():
		var c: Dictionary = _crew[i]
		c.d += c.v * dt
		if c.d >= c.len: _send(c)
		var a: Vector3 = c.path[c.at]
		var e: Vector3 = c.path[c.at + 1]
		var seg := a.distance_to(e)
		while c.d > c.off + seg and c.at < 4:
			c.off += seg
			c.at += 1
			a = c.path[c.at]
			e = c.path[c.at + 1]
			seg = a.distance_to(e)
		var p := a.lerp(e, clampf((c.d - c.off) / maxf(seg, 0.01), 0.0, 1.0))
		if seg > 0.05: c.yaw = lerp_angle(c.yaw, atan2(a.x - e.x, a.z - e.z), minf(dt * 9.0, 1.0))
		p.y = 0.08                                             # Hüpfen und Beine: tier.gdshader
		var close := eye.distance_squared_to(p) < 484.0          # näher als 22 m
		var mm := (_mice if close else _mice_far).multimesh
		var slot := near if close else far
		if close: near += 1
		else: far += 1
		mm.set_instance_transform(slot, Transform3D(Basis.from_euler(Vector3(0, c.yaw, 0)).scaled(Vector3.ONE * c.k), p))
		mm.set_instance_color(slot, c.col)
	_mice.multimesh.visible_instance_count = near
	_mice_far.multimesh.visible_instance_count = far

# --- Bewegung ---------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED: set_process(is_visible_in_tree())   # auf Fahrt kostet das Imperium nichts

func _process(dt: float) -> void:
	if track == null: return
	_t += dt
	_bump -= dt
	scene_t -= dt
	_check -= dt
	if _check <= 0.0:                                          # neu freigeschaltet oder zurückgesetzt?
		_check = 1.0
		if not _busy and _wanted() != _state: refresh()
	if not _busy: _greet()
	for id: String in _nodes:
		for m: Dictionary in _nodes[id].moves: _animate(m, _nodes[id].root, dt)
	for id: String in _smoke:
		for s: Dictionary in _smoke[id]:
			s.wait -= dt * s.get("rate", 1.3)
			if s.wait > 0.0: continue
			s.wait += 1.0
			var fall: bool = s.has("fall")
			var side := Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-1.6, 1.6)) if fall else Vector3(_rng.randf_range(0.2, 0.9), 0, _rng.randf_range(-0.4, 0.4))
			_smoke_puff(s.pos, side + Vector3(0, s.get("up", 2.2), 0), s.size, s.col, 1.2 if fall else 2.8, fall)
	_move_puffs(dt)
	_walk_mice(dt)

func _move_puffs(dt: float) -> void:
	var mm := _puff.multimesh
	var eye := get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else Vector3.INF
	for i in PUFFS:
		var q: Dictionary = _puffs[i]
		if q.life <= 0.0: continue
		q.age += dt
		if q.age >= q.life:
			q.life = 0.0
			mm.set_instance_transform(i, AWAY)
			continue
		if q.fall: q.v.y -= 12.0 * dt
		else: q.v *= 1.0 - 0.7 * dt
		q.p += q.v * dt
		var u: float = q.age / q.life
		var sc: float = q.size * (0.35 + 1.1 * u) * (1.0 - smoothstep(0.6, 1.0, u)) * smoothstep(1.5, 9.0, eye.distance_to(q.p)) + 0.001      # nie als Klotz vor der Kamera
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, i + _t * 0.4).scaled(Vector3.ONE * sc), q.p))

func _animate(m: Dictionary, root: Node3D, dt: float) -> void:
	match m.kind:
		"spin": m.node.basis = Basis(m.axis, fmod(_t * m.speed, TAU))
		"swing": m.node.basis = Basis(m.axis, sin(_t * m.speed) * m.amp)
		"tip": m.node.basis = Basis(m.axis, m.amp * smoothstep(0.1, 0.8, sin(_t * m.speed)))
		"bob":
			m.node.position.y = m.pos.y + sin(_t * m.speed) * m.amp
			m.node.rotation.z = sin(_t * m.speed * 0.7) * m.get("tilt", 0.05)
		"stamp":                                             # Aufprall bei u = 0, zittert nach, hebt sich, holt aus, saust runter
			var u := fmod(_t * m.speed / PI, 1.0)
			var h := smoothstep(0.12, 0.5, u) + 0.12 * sin(clampf((u - 0.6) / 0.32, 0.0, 1.0) * PI)
			m.node.position.y = m.pos.y + m.amp * 0.92 * (h * (1.0 - smoothstep(0.9, 1.0, u)) + 0.07 * absf(sin(u * 50.0)) * exp(-u * 20.0))
		"stir": m.node.basis = Basis.from_euler(Vector3(cos(_t * m.speed) * m.amp * 0.5, sin(_t * m.speed) * m.amp, 0))
		"orbit": m.node.basis = Basis.from_euler(m.tilt * PI / 180.0) * Basis(Vector3.UP, _t * m.speed)
		"scroll":
			var i := int(_t * 7.0) % int(m.len)
			if i != m.i:
				m.i = i
				m.label.text = m.text.substr(i, m.n)
		"spins":
			for i in m.at.size(): m.mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP if m.has("up") else Vector3.BACK, _t * m.turn + i * 1.3), m.at[i]))
		"path": _follow(m, root, dt)
		"launch": _launch(m, root, dt)

func _follow(m: Dictionary, root: Node3D, dt: float) -> void:
	var full: float = m.acc[-1]
	var train: bool = m.has("train")
	m.d = fmod(m.d + m.speed * dt, full)
	var gap: float = m.get("gap", full / m.n)
	for i: int in m.n:
		var d := fposmod(m.d - i * gap - m.get("lag", 0.0), full)
		var j: int = clampi(m.acc.bsearch(d, false) - 1, 0, m.pts.size() - 2)
		var a: Vector3 = m.pts[j]
		var e: Vector3 = m.pts[j + 1]
		var seg := maxf(m.acc[j + 1] - m.acc[j], 0.001)
		var p := a.lerp(e, (d - m.acc[j]) / seg)
		var r := Vector3(0, atan2(a.x - e.x, a.z - e.z), 0)
		if train: m.world[i] = root.transform * p
		if m.has("swing"): r.z = sin(_t * 1.7 + i) * 0.08
		if m.has("wob"): r.y += sin(_t * 2.6 + i * 2.0) * m.wob
		if m.has("hop"): p.y += absf(sin(_t * 6.0 + i)) * m.hop
		m.mm.set_instance_transform(i, Transform3D(Basis.from_euler(r), p))
		if m.has("puff"):
			m.pw = m.get("pw", 0.0) - dt
			if m.pw <= 0.0:
				m.pw = 0.35
				_smoke_puff(root.transform * (p + Basis(Vector3.UP, r.y) * m.puff), Vector3(0, 2.4, 0), 0.8, Color.WHITE, 1.8)
	if train and walker and walker.active and _bump <= 0.0:       # Bahn frei!
		for w: Vector3 in m.world:
			var o := walker.position - w
			if absf(o.y) < 3.0 and Vector2(o.x, o.z).length() < 2.0:
				_bump = 1.0
				walker.velocity = Vector3(o.x, 0, o.z).normalized() * 11.0 + Vector3(0, 9.0, 0)
				sound.emit("juhu")
				break

func _launch(m: Dictionary, root: Node3D, dt: float) -> void:
	var c: float = fmod(_t + 6.0, m.wait + 14.0) - m.wait
	var y := 0.0
	var n: Node3D = m.node
	n.rotation.z = 0.0
	if c > 0.0 and c < 7.0:                                      # hoch, dabei Qualm
		y = m.up * pow(maxf(c - 1.0, 0.0) / 6.0, 2.2)
		n.rotation.z = sin(_t * 40.0) * 0.012
		m.sm = m.get("sm", 0.0) - dt
		if m.sm <= 0.0:
			m.sm = 0.07
			_smoke_puff(root.transform * (m.pos + Vector3(0, y, 0)), Vector3(_rng.randf_range(-5, 5), -2.0 if y > 4.0 else 1.0, _rng.randf_range(-5, 5)), m.r * _rng.randf_range(0.6, 1.0), [Color("ffffff"), Color("ffd84a"), Color("ff9a3a")][_rng.randi() % 3], 1.6)
	elif c >= 7.0: y = m.up * (1.0 - smoothstep(9.0, 14.0, c))    # und zurück: Mond hatte zu
	n.position = m.pos + Vector3(0, y, 0)

## Blick auf die Baustelle: [Kameraplatz, Blickziel], von der Hauptstraße aus über die Dächer
func shot() -> Array:
	var b: Dictionary = Empire.LIST[_scene]
	var big: float = maxf(b.size.x, b.size.y)
	return [Vector3(b.pos.x * 0.45, 9.0 + big * 0.5, b.pos.y - b.size.y * 0.5 - big * 0.7), Vector3(b.pos.x, 4.0 + big * 0.08, b.pos.y)]

## Kamera nicht in Gebäude stecken lassen
var _kugel: PhysicsShapeQueryParameters3D
func unblock(from: Vector3, to: Vector3) -> Vector3:
	if not visible: return to
	var raum := get_world_3d().direct_space_state
	if from.z >= 8.0:
		var hit := raum.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, LAYER))
		return to if hit.is_empty() else (hit.position as Vector3).lerp(from, 0.08)
	if _kugel == null:                         # Hütte: Kugel statt Strahl, sonst ragen Balkenköpfe ins Bild
		_kugel = PhysicsShapeQueryParameters3D.new()
		_kugel.shape = SphereShape3D.new()
		_kugel.shape.radius = 0.7
		_kugel.collision_mask = Track.SICHT
	_kugel.transform.origin = from
	_kugel.motion = to - from
	var platz := from.lerp(to, raum.cast_motion(_kugel)[0])
	if platz.distance_to(from) < 1.1:          # der Spieler steht dicht an der Wand: von schräg oben schauen statt im Hut stecken
		if raum.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Track.SICHT)).is_empty(): return to
		platz = from + from.direction_to(to) * 0.7 + Vector3.UP * 1.7
	return platz
