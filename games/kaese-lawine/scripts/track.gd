class_name Track
extends Node3D
## Der Berg: Höhenprofil, Mesh, Hindernisse. s = Strecke bergab (z = -s), lat = seitlich zur Bahnmitte.
## Gleicher Seed (Kalenderwoche) = gleicher Berg.

const FINISH := 610.0
const HALF := 16.0
const BACK := 175.0            # so weit reicht das Plateau hinter dem Start (s = -BACK)
const WIDE := 88.0             # halbe Breite des Plateaus
const SMASH := {"fence": 1.0, "hay": 2.0, "can": 3.0, "cow": 6.0, "tree": 4.0, "rock": 9.0, "coin": 2.0}
const RAD := {"fence": 1.6, "hay": 1.0, "can": 0.6, "cow": 1.1, "tree": 0.5, "rock": 1.3, "coin": 1.3}

const CLEAR := [Vector2(395, 22), Vector2(385, 26), Vector2(212, -22), Vector2(20, 21), Vector2(-3, -21), Vector2(10, 17), Vector2(-23, 2)]
const p_clear := 13.0

class Obj:
	var kind: String
	var s: float
	var lat: float
	var pos: Vector3
	var yaw: float
	var node: MeshInstance3D
	var gold := false
	var alive := true
	var vel := Vector3.ZERO

static var a1 := 14.0
static var a2 := 5.0

var buckets: Array = []       # je 10 m Strecke eine Liste
var objs: Array[Obj] = []
var line: Array[Vector2] = [] # sichere Linie (s, lat), an ihr liegen die Münzen
var flying: Array[Obj] = []
var _kit := {}
var stations: Array[MeshInstance3D] = []   # stehen auf den Startbahnen, in der Runde unsichtbar
var _h := PackedFloat32Array()
var _noise := FastNoiseLite.new()

func setup(seed_value: int) -> void:
	a1 = Maps.m().a1
	a2 = Maps.m().a2
	_noise.seed = seed_value
	_noise.frequency = 0.03
	var y := 0.0
	for i in 760:
		_h.append(y)
		y -= (0.30 + 0.12 * cos(i / 40.0)) * smoothstep(-5.0, 15.0, i) * (1.0 - smoothstep(600.0, 635.0, i))
	for i in 80:
		buckets.append([])
	_terrain()
	_layout(seed_value)
	_decor(seed_value)

static func cx(s: float) -> float:
	return (a1 * sin(s / 70.0) + a2 * sin(s / 37.0)) * smoothstep(0.0, 90.0, s) * (1.0 - smoothstep(560.0, 640.0, s))

static func dcx(s: float) -> float:
	return (cx(s + 1.0) - cx(s - 1.0)) * 0.5

## Halbe Breite der ebenen Fläche: oben das weite Plateau, am Start läuft es trichterförmig zur Piste zu
static func half(s: float) -> float:
	return HALF + (WIDE - HALF) * (1.0 - smoothstep(-14.0, 6.0, s))

func height(s: float, lat: float) -> float:
	var c := clampf(s, 0.0, 758.0)
	var i := int(c)
	var y := lerpf(_h[i], _h[i + 1], c - i)
	for r: float in Maps.m().ramps:
		var u := s - r
		if u > -16.0 and u <= 0.0:
			y += 2.6 * smoothstep(-16.0, 0.0, u)
		elif u > 0.0 and u < 3.0:
			y += 2.6 * (1.0 - u / 3.0)
	var d := absf(lat) - half(s)
	if d > 0.0:
		y += 0.055 * d * d if d < 9.0 else 4.455 + 0.99 * (d - 9.0)
		y += _noise.get_noise_2d(lat, s) * minf(d, 14.0) * 0.5
	if s < -BACK:
		y += (-BACK - s) * 1.1
	return y

func world(s: float, lat: float, up := 0.0) -> Vector3:
	return Vector3(cx(s) + lat, height(s, lat) + up, -s)

func _terrain() -> void:
	_ground(0.0, 288, 44)                                   # Piste
	_ground(-(BACK + 25.0), int((BACK + 25.0) / 2.5), 100)  # Plateau

func _ground(from: float, rows: int, cols: int) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows + 1:
		var s := from + r * 2.5
		for c in cols + 1:
			var lat := (c - cols / 2.0) * 2.3
			var d := absf(lat) - half(s) + HALF
			var g := Maps.col("g1") if posmod(floori(s / 7.5), 2) == 0 else Maps.col("g2")
			if s < 0.0: g = Maps.col("g1").lerp(Maps.col("g2"), 0.5 + _noise.get_noise_2d(lat, s))
			if s < -BACK: d += -BACK - s
			if d > HALF - 1.0:
				g = Maps.col("side").lerp(Maps.col("rock"), smoothstep(24.0, 38.0, d))
				g = g.lerp(Maps.col("peak"), smoothstep(40.0, 47.0, d + _noise.get_noise_2d(s * 2.0, lat) * 6.0))
			if s > FINISH - 3.0 and d < 24.0:
				g = Maps.col("goal")
			for ra: float in Maps.m().ramps:
				if s > ra - 15.0 and s < ra + 0.5 and d < HALF:
					g = Maps.col("ramp1") if int((s - ra + 20.0) / 5.0) % 2 == 0 else Maps.col("ramp2")
			st.set_color(g.lightened(absf(_noise.get_noise_2d(lat * 3.0, s * 3.0)) * 0.12))
			st.add_vertex(world(s, lat))
	for r in rows:
		for c in cols:
			var a := r * (cols + 1) + c
			var b := a + cols + 1
			for i: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(i)
	st.generate_normals()
	st.set_material(Meshes.mat("boden"))
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.4
	pm.bounce = 0.1
	body.physics_material_override = pm
	add_child(body)

func _add(meshes: Dictionary, kind: String, s: float, lat: float, yaw := 0.0) -> void:
	var o := Obj.new()
	o.kind = kind
	o.s = s
	o.lat = lat
	o.yaw = yaw
	o.pos = world(s, lat, 1.5 if kind == "coin" else 0.0)
	o.node = MeshInstance3D.new()
	o.node.mesh = meshes[kind]
	o.node.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(o.node)
	_reset(o)
	objs.append(o)
	buckets[int(s / 10.0)].append(o)

func _reset(o: Obj) -> void:
	o.alive = true
	o.node.visible = true
	o.node.transform = Transform3D(Basis(Vector3.UP, o.yaw), o.pos)
	if o.gold:
		o.gold = false
		o.node.material_override = null

func _layout(seed_value: int) -> void:
	if _kit.is_empty(): _kit = {"tree": Meshes.tree(), "rock": Meshes.rock(), "fence": Meshes.fence(), "hay": Meshes.hay(),
		"can": Meshes.can(), "cow": Meshes.cow(), "coin": Meshes.coin(), "gate": Meshes.gate()}
	var m := _kit
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var gap := 0.0
	line.append(Vector2(0, 0))
	var s := 38.0
	var bag: Array = []
	while s < FINISH - 16.0:
		var near_ramp := false
		for r: float in Maps.m().ramps:
			if s > r - 18.0 and s < r + 22.0:
				near_ramp = true
		if near_ramp:
			s += 6.0
			continue
		if bag.is_empty():
			bag = ["slalom", "fence", "cows", "slalom", "hay", "gate", "rocks", "cans"]
			for i in range(bag.size() - 1, 0, -1):
				var j := rng.randi_range(0, i)
				var tmp = bag[i]
				bag[i] = bag[j]
				bag[j] = tmp
		var prev := gap
		gap = clampf(gap + rng.randf_range(5.0, 11.0) * (1.0 if rng.randf() < 0.5 else -1.0), -10.5, 10.5)
		if absf(gap - prev) < 4.0:
			gap = -signf(prev) * 5.0
		var prev_s := line[-1].x
		line.append(Vector2(s, gap))
		for i in range(1, 4):    # Münzen zeigen den Weg
			var t := 0.4 + 0.15 * i
			_add(m, "coin", lerpf(prev_s, s, t), lerpf(prev, gap, smoothstep(0.0, 1.0, t)))
		var hard := 4.6 - minf(s / 600.0, 1.0) * 0.9
		match bag.pop_back():
			"slalom":
				var x := -HALF + 1.0
				while x < HALF:
					if absf(x - gap) > hard:
						_add(m, "tree", s + rng.randf_range(-2.0, 2.0), x, rng.randf() * TAU)
					x += rng.randf_range(3.4, 5.6)
			"rocks":
				for i in 5:
					var x := -14.0 + i * 7.0 + rng.randf_range(-1.5, 1.5)
					if absf(x - gap) > hard + 0.8:
						_add(m, "rock", s + rng.randf_range(-4.0, 4.0), x, rng.randf() * TAU)
			"fence":
				for i in 10:
					_add(m, "fence", s, -13.7 + i * 3.05)
			"cows":
				for i in 5:
					_add(m, "cow", s + rng.randf_range(-5.0, 5.0), clampf(gap + rng.randf_range(-7.0, 7.0), -15, 15), rng.randf() * TAU)
			"hay":
				for i in 7:
					_add(m, "hay", s + (i % 2) * 2.4, gap - 6.6 + i * 2.2)
			"cans":
				for i in 9:
					_add(m, "can", s + (i % 3) * 1.6, gap - 2.0 + (i / 3) * 2.0)
			"gate":
				_add(m, "gate", s, gap)
				for d: float in [-6.5, 6.5]:
					if absf(gap + d) < HALF:
						_add(m, "tree", s, gap + d)
		s += rng.randf_range(19.0, 24.0)
	line.append(Vector2(FINISH + 60.0, 0))

func _decor(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 1
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var tm := Meshes.tree()
	tm.surface_set_material(0, Meshes.mat("wind"))
	mm.mesh = tm
	mm.instance_count = 420
	for i in 420:
		var s := rng.randf_range(8.0, 700.0) if i > 90 else rng.randf_range(-BACK, -16.0)
		var lat := (rng.randf_range(26.0, 46.0) if s > 0.0 else rng.randf_range(WIDE + 2.0, WIDE + 20.0)) * (1.0 if i % 2 else -1.0)
		var k := rng.randf_range(0.8, 1.7)
		for p: Vector2 in CLEAR:       # Platz für Geheimnisse lassen
			if Vector2(s, lat).distance_to(p) < p_clear: lat = signf(lat) * rng.randf_range(38.0, 46.0)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * k), world(s, lat, -0.4)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
	_grass(rng)
	_sky(rng)
	_prop(Meshes.hut(), 3.0, -15.5, 0.5)
	stations.append(_prop(Meshes.closet(), 7.0, -7.5, 0.35))
	stations.append(_prop(Meshes.kaesomat(), 8.5, 6.0, -0.2))
	stations.append(_prop(Meshes.board(), 7.5, 11.0, -0.4))
	stations.append(_prop(Meshes.stall_barn(), 1.0, -7.0, 0.5))
	stations.append(_prop(Meshes.kettle(), 0.5, 5.0, 0.0))
	_prop(Meshes.hut(), 664.0, 21.0, -0.5)
	var cols := [Color("e0412f"), Color("3b82c4"), Color("e8a72e"), Color("4aa35a")]
	for i in 4:
		_prop(Meshes.stall(cols[i]), 636.0 + (i / 2) * 13.0, -14.0 if i % 2 else 14.0, PI / 2 if i % 2 else -PI / 2)

func _grass(rng: RandomNumberGenerator) -> void:   # Büschel und Blumen: man spürt das Tempo
	var tuft: Array = []
	for i in 4:
		tuft.append([Meshes.cyl(0.05, 0.0, 0.42, 3), Meshes.xf(Vector3((i - 1.5) * 0.12, 0.2, (i % 2) * 0.1), Vector3(i * 9 - 12, i * 50, (1.5 - i) * 14)), Maps.col("tuft")])
	var kinds := [[tuft, 1500], [tuft + [[Meshes.ball(0.1, 6), Meshes.at(0.05, 0.55, 0), Color("fffdf0")], [Meshes.ball(0.05, 5), Meshes.at(0.05, 0.6, -0.06), Color("ffcc33")]], 260],
		[tuft + [[Meshes.ball(0.1, 6), Meshes.at(0, 0.55, 0), Color("e0508c")]], 200], [tuft + [[Meshes.ball(0.09, 6), Meshes.at(0, 0.5, 0), Color("5a6fe0")]], 200]]
	for k in kinds:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var gm := Meshes.merge(k[0])
		gm.surface_set_material(0, Meshes.mat("gras"))
		mm.mesh = gm
		mm.instance_count = k[1]
		for i: int in k[1]:
			var s := rng.randf_range(-20.0, 605.0)
			var lat := rng.randf_range(-26.0, 26.0)
			mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.6, 1.2)), world(s, lat)))
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _sky(rng: RandomNumberGenerator) -> void:
	if Maps.cur == 3:
		return
	for i in 16:
		var p: Array = []
		for j in 5:
			p.append([Meshes.ball(rng.randf_range(5.0, 9.0), 8), Meshes.xf(Vector3((j - 2) * 7.0, rng.randf_range(-1.5, 1.5), rng.randf_range(-2, 2)), Vector3.ZERO, Vector3(1, 0.55, 1)), Color("ffffff") if Maps.cur < 2 else Color("5a3a4a")])
		var mi := MeshInstance3D.new()
		mi.mesh = Meshes.merge(p)
		mi.position = Vector3((1 if i % 2 else -1) * rng.randf_range(20, 170), _h[mini(i * 45, 700)] + rng.randf_range(75, 110), -i * 48.0 - 60.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _prop(mesh: Mesh, s: float, lat: float, yaw: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = Transform3D(Basis(Vector3.UP, yaw), world(s, lat))
	add_child(mi)
	return mi

func line_at(s: float) -> float:
	for i in range(1, line.size()):
		if line[i].x >= s:
			var a := line[i - 1]
			var b := line[i]
			return lerpf(a.y, b.y, smoothstep(0.0, 1.0, (s - a.x) / maxf(b.x - a.x, 0.01)))
	return 0.0

func near(s: float) -> Array:
	var out: Array = []
	var b := int(s / 10.0)
	for i in range(maxi(b - 1, 0), mini(b + 2, buckets.size())):
		out.append_array(buckets[i])
	return out

## Neue Hindernisse für die nächste Fahrt (gleiche Nummer = gleicher Aufbau)
func relay(seed_value: int) -> void:
	for o in objs: o.node.queue_free()
	objs.clear()
	flying.clear()
	line.clear()
	for b in buckets: b.clear()
	_layout(seed_value)

func revive() -> void:
	flying.clear()
	for o in objs:
		if not o.alive:
			_reset(o)

func gild(from: float) -> void:                 # eine Kuh wird golden
	var c := objs.filter(func(o: Obj) -> bool: return o.kind == "cow" and o.s > from)
	if c.is_empty():
		return
	var o: Obj = c.pick_random()
	o.gold = true
	var m: ShaderMaterial = Meshes.mat().duplicate()
	m.set_shader_parameter("tint", Color(1.6, 1.0, 0.15))
	m.set_shader_parameter("glow", 0.7)
	o.node.material_override = m

func fell(o: Obj, dir: Vector3) -> void:      # Baum kippt in Rollrichtung um
	o.alive = false
	var axis := Vector3.UP.cross(dir).normalized()
	var from := o.node.transform.basis
	var tilt := func(a: float) -> void:
		if not o.alive:
			o.node.transform.basis = Basis(axis, a) * from
	o.node.create_tween().tween_method(tilt, 0.0, 1.5, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

func launch(o: Obj, v: Vector3) -> void:      # Kuh fliegt
	o.alive = false
	o.vel = v
	flying.append(o)

## Bäume direkt vor der Kamera ausblenden, damit sie nie die Sicht verdecken
func clear_view(cam: Vector3) -> void:
	for o: Obj in near(-cam.z):
		if o.kind == "tree":
			o.node.visible = Vector2(o.pos.x - cam.x, o.pos.z - cam.z).length() > 4.5
	for o in flying:
		o.node.visible = o.node.position.distance_squared_to(cam) > 110.0

func _process(dt: float) -> void:
	var t := Time.get_ticks_msec() * 0.003
	for o in objs:
		if o.alive and o.kind == "coin":
			o.node.rotation.y = t + o.s
	for o in flying:
		o.vel.y -= Maps.m().grav * dt
		o.node.position += o.vel * dt
		o.node.rotate(Vector3(0.6, 0.3, 0.7).normalized(), 7.0 * dt)
