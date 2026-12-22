class_name EmpireView
extends Node3D
## Das Käse-Imperium auf der Alm: zeigt die Gebäude dort, wo sie laut Bau.items stehen, dazu Trampelpfade, Arbeiter-Mäuse, Rauch und Kollision.
## Alles Feste ist pro Gebäude ein Netz, Vielfaches läuft über MultiMesh. Verschieben bewegt nur den Knoten: alles Weitere rechnet vom Haus aus.

signal sound(id: String)
signal build_asked(id: String)

const LAYER := 8                # nur Walker und Kamera prüfen diese Ebene, Käselaibe nicht
const PUFFS := 170
const CREW := 70
const AWAY := Transform3D(Basis(Vector3(0.001, 0, 0), Vector3(0, 0.001, 0), Vector3(0, 0, 0.001)), Vector3(0, -50, 0))

var track: Track
var _met := ""                 # Haus, vor dem der Spieler gerade steht
var walker: Walker              # optional: wird von der Lok weggeschubst
var _nodes := {}                # id -> {root, moves, smoke, n, x, z, r, door}
var _rev := -1                  # Stand von Bau.items, der gerade zu sehen ist
var _hide := {}                 # ids, an denen noch gehämmert wird
var _spots: Array = []
var _t := 0.0
var _check := 0.0
var _paths := Pfade.new()
var _paths_key := 0
var _mice: MultiMeshInstance3D            # Mäuse nah an der Kamera
var _mice_far: MultiMeshInstance3D        # und die übrigen, mit weniger Dreiecken
var _crew: Array = []
var _doors: Array = []          # ids der Gebäude, zu denen ein Weg führt
var _puff: MultiMeshInstance3D
var _puffs: Array = []
var _pi := 0
var _hammer: MeshInstance3D
var _coins: CPUParticles3D
var _bump := 0.0
var scene_t := 0.0              # > 0: die Kamera schaut beim Bauen zu, siehe shot()
var _shot: Array = [Vector3.ZERO, Vector3.FORWARD]
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_rng.seed = 11

func setup(t: Track) -> void:
	track = t
	add_child(_paths)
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

## Punkt vor der Tür in Weltkoordinaten (x, z), gap Meter vor der Vorderkante
static func front(id: String, gap := 1.5) -> Vector2:
	var i := Bau.first(id)
	if i.is_empty(): i = {"k": id, "x": Bau.homes(id)[0][0], "z": Bau.homes(id)[0][1], "r": Bau.homes(id)[0][2]}
	var p := Bau.front(i, gap)
	return Vector2(p.x, p.z)

## Gleicht die Darstellung mit Bau.items ab. Neu gebaut wird nur bei neuer Stufe, sonst wandert höchstens der Knoten.
func refresh() -> void:
	if _off(): Bau.sync()
	_rev = Bau.rev
	_spots = []
	var on: Array = []
	for id: String in Empire.LIST:
		var i := Bau.first(id)
		if i.is_empty():
			if _nodes.has(id): _nodes[id].root.queue_free()
			_nodes.erase(id)
			continue
		if _hide.has(id):                                     # wird gerade gehämmert: neu ist noch nichts da, sonst bleibt solange die alte Stufe
			if _nodes.has(id):
				on.append(i)
				_pose(id, i)
			continue
		on.append(i)
		if not _nodes.has(id) or _nodes[id].n != i.n:
			if _nodes.has(id): _nodes[id].root.queue_free()
			_nodes[id] = _raise(id, i.n)
			add_child(_nodes[id].root)
		_pose(id, i)
		_nodes[id].root.visible = i.uid != Bau.lifted
		var nm: String = Empire.LIST[id].name
		var txt := "%s bewundern   (voll ausgebaut)" % nm if Empire.maxed(id) else "%s ausbauen, Stufe %d   (%s Taler)" % [nm, i.n + 1, Farm.num(Empire.cost(id))]
		_spots.append({"pos": _nodes[id].door, "r": 6.0, "text": txt, "go": func() -> void: build_asked.emit(id)})
	_trails(on)

## Stufen direkt gesetzt (Test, alter Stand, Bot)?
func _off() -> bool:
	return Empire.LIST.keys().any(func(id: String) -> bool: return int(Bau.first(id).get("n", 0)) != Empire.level(id))

func _pose(id: String, i: Dictionary) -> void:
	var n: Dictionary = _nodes[id]
	if n.x == i.x and n.z == i.z and n.r == i.r: return
	n.x = i.x
	n.z = i.z
	n.r = i.r
	n.root.position = Vector3(i.x, 0, i.z)
	n.root.rotation.y = deg_to_rad(i.r) + PI            # die Modelle schauen nach +z
	var f := front(id, 0.6)
	n.door = track.world(-f.y, f.x)

func spots() -> Array: return _spots if visible else []

# --- Gebäude ---------------------------------------------------------------------

## Ein Haus als Knoten mit allem Beweglichen, Mitte im Ursprung, Vorderseite nach +z
static func _raise(id: String, lv: int, solid := true) -> Dictionary:
	var root := Node3D.new()
	var m := Buildings.make(id, lv)
	var n := {"root": root, "moves": [], "smoke": m.smoke, "n": lv, "x": INF, "z": INF, "r": INF, "door": Vector3.ZERO}
	_mi(root, m.mesh)
	if solid: _body(root, m.boxes)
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
		else:
			d.node = _mi(root, d.mesh)
			d.node.position = d.pos
		d.erase("mesh")
		n.moves.append(d)
	for s: Dictionary in m.smoke: s.wait = randf()
	return n

## Ein Gebäude als Vorschau: Mitte im Ursprung, Vorderseite nach -z, ohne Kollision, alles Bewegliche in Ruhestellung
static func bild(k: String) -> Node3D:
	var out := Node3D.new()
	var n := _raise(k, maxi(Empire.level(k), 1), false)
	n.root.rotation.y = PI
	out.add_child(n.root)
	for m: Dictionary in n.moves:
		if m.kind == "path":
			for i: int in m.n: m.mm.set_instance_transform(i, _along(m, i, 0.0))
		else: _move(m, 0.6)
	return out

static func _multi(p: Node3D, m: Mesh, n: int, colors := false, shadow := true) -> MultiMeshInstance3D:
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

static func _mi(p: Node3D, m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	p.add_child(mi)
	return mi

static func _label(p: Node3D, s: Dictionary) -> Label3D:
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

static func _body(p: Node3D, boxes: Array) -> void:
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

## Nach Bau.place oder Bau.up aufrufen: Hämmern, Staub, dann ploppt das Gebäude elastisch hoch.
func built(id: String) -> void:
	if _off(): Bau.sync()
	var it := Bau.first(id)
	if it.is_empty(): return
	_hide[id] = true
	refresh()                                                 # verschoben und gleich ausgebaut: erst an den richtigen Platz
	var at := Bau.xf(it)
	var sz := Bau.size(id)
	var hp := at * Vector3(2.5, 1.0, 1.0 - sz.y * 0.5)
	scene_t = 2.6 if visible else 0.0
	if visible: _shot = _look(id, it)
	_ring(at, sz, 26)
	_hammer.position = hp
	_hammer.rotation = Vector3(0, deg_to_rad(it.r), 0)
	_hammer.visible = true
	var tw := create_tween()
	for i in 3:
		tw.tween_property(_hammer, "rotation:z", -0.5, 0.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(_hammer, "rotation:z", 1.35, 0.09).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(func() -> void:
			sound.emit("klopf")
			if _nodes.has(id): _nodes[id].root.scale = Vector3(1.0 + 0.03 * (i + 1), 1.0 - 0.09 * (i + 1), 1.0 + 0.03 * (i + 1))
			_ring(Transform3D(at.basis, hp - at.basis * Vector3(2.5, 1, 0)), Vector2(3, 3), 5))
	tw.tween_callback(func() -> void:
		_hammer.visible = false
		_hide.erase(id)
		if _nodes.has(id): _nodes[id].n = -1                  # auf jeden Fall frisch aufbauen
		refresh()
		if not _nodes.has(id): return                         # inzwischen verkauft
		_jelly(_nodes[id].root, 0.95, 1.2, 9.0)
		var now: int = _nodes[id].n
		_ring(Bau.xf(Bau.first(id)), sz, 44)
		sound.emit("thud")
		sound.emit("fanfare" if now == 1 or Buildings.tier(now) > Buildings.tier(now - 1) else "coin"))

## Frisch hingestellt oder verschoben: kurzes Staub-Plopp. Geht mit jedem Ding aus Bau.items, Gebäude federn dazu.
func placed(uid: int) -> void:
	var i := Bau.by(uid)
	if i.is_empty(): return
	if i.k in Empire.LIST:
		refresh()
		if _nodes.has(i.k) and not _hide.has(i.k): _jelly(_nodes[i.k].root, 0.22, 0.8, 6.0)
	var sz := Bau.size(i.k, i.get("s", ""))
	_ring(Bau.xf(i), sz, clampi(int(sz.length()), 8, 30))
	sound.emit("thud")

## Verkauft: Staubwolke und Münzregen, wo es stand. lage = Bau.xf(i) von vor dem Verkauf (ein Punkt geht auch)
func sold(lage: Variant, groesse: Vector2) -> void:
	var at: Transform3D = lage if lage is Transform3D else Transform3D(Basis.IDENTITY, lage)
	refresh()
	_ring(at, groesse, clampi(int(groesse.length() * 1.5), 10, 44))
	for i in clampi(int(groesse.length() * 0.6), 4, 24):
		_smoke_puff(at * Vector3(_rng.randf_range(-0.4, 0.4) * groesse.x, _rng.randf_range(0.5, 4.0), _rng.randf_range(-0.4, 0.4) * groesse.y), Vector3(0, _rng.randf_range(1.0, 3.0), 0), _rng.randf_range(1.2, 2.4), Color("ecd9b4"), 1.3)
	if _coins == null:
		_coins = CPUParticles3D.new()
		var k := Buildings.Kit.new()
		k.cy(0, -0.05, 0, 0.3, 0.3, 0.1, Buildings.GOLD, Vector3.ZERO, 10)
		_coins.mesh = k.done()
		_coins.amount = 60
		_coins.one_shot = true
		_coins.explosiveness = 0.75
		_coins.lifetime = 1.7
		_coins.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		_coins.direction = Vector3.UP
		_coins.spread = 25.0
		_coins.initial_velocity_min = 7.0
		_coins.initial_velocity_max = 13.0
		_coins.gravity = Vector3(0, -17, 0)
		_coins.particle_flag_rotate_y = true
		_coins.angular_velocity_min = 200.0
		_coins.angular_velocity_max = 600.0
		_coins.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_coins)
	_coins.transform = at
	_coins.emission_box_extents = Vector3(groesse.x * 0.35, 0.3, groesse.y * 0.35)
	_coins.restart()
	sound.emit("coin")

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
	for id: String in _nodes:
		var d := Vector2(_nodes[id].door.x - walker.position.x, _nodes[id].door.z - walker.position.z).length()
		if d < (7.0 if id != _met else 14.0) and not _hide.has(id): near = id
	if near != _met and near != "" and _nodes.has(near): _jelly(_nodes[near].root, 0.09, 1.0, 4.5)
	_met = near

func _ring(at: Transform3D, sz: Vector2, n: int) -> void:
	for i in n:
		var a := i * TAU / n
		var p := at.basis * Vector3(cos(a) * sz.x * 0.5, 0.6, sin(a) * sz.y * 0.5)
		_smoke_puff(at.origin + p, p.normalized() * 5.0 + Vector3(0, _rng.randf_range(1.0, 4.0), 0), _rng.randf_range(0.8, 1.7), Color("ecd9b4"), 1.1)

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

# --- Trampelpfade und Arbeiter-Mäuse -------------------------------------------------

## Wege neu legen, aber nur, wenn wirklich etwas anders steht
func _trails(on: Array) -> void:
	var key := hash([on.map(func(i: Dictionary) -> String: return i.k), Bau.items.map(func(i: Dictionary) -> Array: return [i.k, i.x, i.z, i.r, i.get("s", ""), Bau.shown(i)])])
	if key != _paths_key:
		_paths_key = key
		_paths.build(track, on)
		_doors = on.map(func(i: Dictionary) -> String: return i.k).filter(func(id: String) -> bool: return _paths.way(id).size() > 1)
		var known := {}
		for id: String in _doors:
			for p in _paths.way(id): known[p] = true
		for c in _crew:                                       # wessen Weg es noch gibt, der läuft einfach weiter
			if not Array(c.path).all(func(p: Vector2) -> bool: return known.has(p)): _send(c, true)
	var n := mini(3 + int(total() * 0.7), CREW) if _doors.size() else 0
	if _crew.size() > n: _crew.resize(n)
	while _crew.size() < n:
		var c := {"yaw": 0.0, "k": _rng.randf_range(0.85, 1.15), "col": [Color.WHITE, Color("ffe0c8"), Color("d8e0ff")][_crew.size() % 3]}
		_send(c, true)
		_crew.append(c)

## Nächster Gang: von da, wo die Maus angekommen ist, zu einer anderen Tür oder zum Hof ("")
func _send(c: Dictionary, anew := false) -> void:
	c.path = PackedVector2Array()
	c.at = 0
	c.u = 0.0
	c.v = _rng.randf_range(2.6, 4.4)
	if _doors.is_empty(): return
	var a: String = c.get("to", "")
	if anew or a != "" and not a in _doors: a = _doors[_rng.randi() % _doors.size()]
	var e: String = _doors[_rng.randi() % _doors.size()] if a == "" or _rng.randf() < 0.75 else ""
	if e == a: e = ""
	if anew and _rng.randf() < 0.5:
		var s := a
		a = e
		e = s
	c.to = e
	c.path = _paths.trip(a, e)
	if anew: c.at = _rng.randi() % maxi(c.path.size() - 1, 1)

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
	for c: Dictionary in _crew:
		var path: PackedVector2Array = c.path
		if path.size() < 2: continue
		c.u += c.v * dt
		var a := path[c.at]
		var e := path[c.at + 1]
		var seg := a.distance_to(e)
		while c.u > seg:
			c.u -= seg
			c.at += 1
			if c.at >= path.size() - 1:
				_send(c)
				path = c.path
			a = path[c.at]
			e = path[c.at + 1]
			seg = a.distance_to(e)
		var q := a.lerp(e, c.u / maxf(seg, 0.01))
		if seg > 0.05: c.yaw = lerp_angle(c.yaw, atan2(a.x - e.x, a.y - e.y), minf(dt * 9.0, 1.0))
		q += Vector2(cos(c.yaw), -sin(c.yaw)) * 0.32              # rechts gehen, wie anständige Mäuse
		c.pos = q
		var p := Vector3(q.x, track.height(-q.y, q.x) + 0.08 if q.y < 0.0 else 0.08, q.y)      # Hüpfen und Beine: tier.gdshader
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
	if _rev != Bau.rev: refresh()
	elif _check <= 0.0:                                        # Stufen ohne Bau geändert?
		_check = 1.0
		if _off(): refresh()
	_greet()
	for id: String in _nodes:
		var n: Dictionary = _nodes[id]
		for m: Dictionary in n.moves: _animate(m, n.root, dt)
		for s: Dictionary in n.smoke:
			s.wait -= dt * s.get("rate", 1.3)
			if s.wait > 0.0: continue
			s.wait += 1.0
			var fall: bool = s.has("fall")
			var side := Vector3(_rng.randf_range(-1.6, 1.6), 0, _rng.randf_range(-1.6, 1.6)) if fall else Vector3(_rng.randf_range(0.2, 0.9), 0, _rng.randf_range(-0.4, 0.4))
			_smoke_puff(n.root.transform * (s.pos as Vector3), side + Vector3(0, s.get("up", 2.2), 0), s.size, s.col, 1.2 if fall else 2.8, fall)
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
		"path": _follow(m, root, dt)
		"launch": _launch(m, root, dt)
		_: _move(m, _t)

## Alles, was nur von der Uhr t abhängt
static func _move(m: Dictionary, t: float) -> void:
	match m.kind:
		"spin": m.node.basis = Basis(m.axis, fmod(t * m.speed, TAU))
		"swing": m.node.basis = Basis(m.axis, sin(t * m.speed) * m.amp)
		"tip": m.node.basis = Basis(m.axis, m.amp * smoothstep(0.1, 0.8, sin(t * m.speed)))
		"bob":
			m.node.position.y = m.pos.y + sin(t * m.speed) * m.amp
			m.node.rotation.z = sin(t * m.speed * 0.7) * m.get("tilt", 0.05)
		"stamp":                                             # Aufprall bei u = 0, zittert nach, hebt sich, holt aus, saust runter
			var u := fmod(t * m.speed / PI, 1.0)
			var h := smoothstep(0.12, 0.5, u) + 0.12 * sin(clampf((u - 0.6) / 0.32, 0.0, 1.0) * PI)
			m.node.position.y = m.pos.y + m.amp * 0.92 * (h * (1.0 - smoothstep(0.9, 1.0, u)) + 0.07 * absf(sin(u * 50.0)) * exp(-u * 20.0))
		"stir": m.node.basis = Basis.from_euler(Vector3(cos(t * m.speed) * m.amp * 0.5, sin(t * m.speed) * m.amp, 0))
		"orbit": m.node.basis = Basis.from_euler(m.tilt * PI / 180.0) * Basis(Vector3.UP, t * m.speed)
		"scroll":
			var i := int(t * 7.0) % int(m.len)
			if i != m.i:
				m.i = i
				m.label.text = m.text.substr(i, m.n)
		"spins":
			for i in m.at.size(): m.mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP if m.has("up") else Vector3.BACK, t * m.turn + i * 1.3), m.at[i]))

## Lage des i-ten Wagens auf seinem Weg, im Haus gemessen
static func _along(m: Dictionary, i: int, t: float) -> Transform3D:
	var full: float = m.acc[-1]
	var d := fposmod(m.d - i * m.get("gap", full / m.n) - m.get("lag", 0.0), full)
	var j: int = clampi(m.acc.bsearch(d, false) - 1, 0, m.pts.size() - 2)
	var a: Vector3 = m.pts[j]
	var e: Vector3 = m.pts[j + 1]
	var p := a.lerp(e, (d - m.acc[j]) / maxf(m.acc[j + 1] - m.acc[j], 0.001))
	var r := Vector3(0, atan2(a.x - e.x, a.z - e.z), 0)
	if m.has("swing"): r.z = sin(t * 1.7 + i) * 0.08
	if m.has("wob"): r.y += sin(t * 2.6 + i * 2.0) * m.wob
	if m.has("hop"): p.y += absf(sin(t * 6.0 + i)) * m.hop
	return Transform3D(Basis.from_euler(r), p)

func _follow(m: Dictionary, root: Node3D, dt: float) -> void:
	m.d = fmod(m.d + m.speed * dt, m.acc[-1])
	for i: int in m.n:
		var at := _along(m, i, _t)
		m.mm.set_instance_transform(i, at)
		if m.has("puff"):
			m.pw = m.get("pw", 0.0) - dt
			if m.pw <= 0.0:
				m.pw = 0.35
				_smoke_puff(root.transform * (at * (m.puff as Vector3)), Vector3(0, 2.4, 0), 0.8, Color.WHITE, 1.8)
		if m.has("train") and walker and walker.active and _bump <= 0.0:       # Bahn frei!
			var o := walker.position - root.transform * at.origin
			if absf(o.y) < 3.0 and Vector2(o.x, o.z).length() < 2.0:
				_bump = 1.0
				walker.velocity = Vector3(o.x, 0, o.z).normalized() * 11.0 + Vector3(0, 9.0, 0)
				sound.emit("juhu")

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

## Blick auf die Baustelle: [Kameraplatz, Blickziel]
func shot() -> Array: return _shot

## Schräg von vorn über die Dächer. Steht dort etwas im Weg oder beginnt der Fels, dann von der nächsten freien Seite.
func _look(id: String, i: Dictionary) -> Array:
	var sz := Bau.size(id)
	var big := maxf(sz.x, sz.y)
	var mid := Vector3(i.x, 4.0 + big * 0.08, i.z)
	var room := get_world_3d().direct_space_state
	for up: float in [9.0 + big * 0.5, 16.0 + big * 0.8]:
		for a: float in [25.0, -25.0, 0.0, 50.0, -50.0, 80.0, -80.0, 115.0, -115.0, 150.0, -150.0, 180.0]:
			var c := mid + Basis(Vector3.UP, deg_to_rad(i.r + a)) * Vector3(0, 0, -sz.y * 0.5 - big * 0.7)
			c.y = up
			if c.z > Track.BACK - 6.0 or absf(c.x) > Track.WIDE - 2.0: continue
			var hit := room.intersect_ray(PhysicsRayQueryParameters3D.create(c, mid, LAYER))
			if hit.is_empty() or _nodes.has(id) and hit.collider.get_parent() == _nodes[id].root or Vector2(hit.position.x - i.x, hit.position.z - i.z).length() < sz.y * 0.5: return [c, mid]
	return [mid + Vector3(0, 12.0 + big, 0.1 - big * 0.5), mid]

## Kamera nicht in Gebäude stecken lassen
var _kugel: PhysicsShapeQueryParameters3D
func unblock(from: Vector3, to: Vector3) -> Vector3:
	if not visible: return to
	var raum := get_world_3d().direct_space_state
	var hut := Bau.first("huette")
	if hut.is_empty() or Vector2(from.x - hut.x, from.z - hut.z).length() > 14.0:
		var hit := raum.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, LAYER | Track.SICHT))
		return to if hit.is_empty() else (hit.position as Vector3).lerp(from, 0.08)
	if _kugel == null:                         # Hütte: Kugel statt Strahl, sonst ragen Balkenköpfe ins Bild
		_kugel = PhysicsShapeQueryParameters3D.new()
		_kugel.shape = SphereShape3D.new()
		_kugel.shape.radius = 0.7
		_kugel.collision_mask = Track.SICHT | LAYER
	_kugel.transform.origin = from
	_kugel.motion = to - from
	var platz := from.lerp(to, raum.cast_motion(_kugel)[0])
	if platz.distance_to(from) < 1.1:          # der Spieler steht dicht an der Wand: von schräg oben schauen statt im Hut stecken
		if raum.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, Track.SICHT)).is_empty(): return to
		platz = from + from.direction_to(to) * 0.7 + Vector3.UP * 1.7
	return platz
