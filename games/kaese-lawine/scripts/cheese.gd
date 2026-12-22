class_name Cheese
extends RigidBody3D
## Ein rollender Laib. Der Physik-Körper ist eine Kugel (stabil), sichtbar ist ein Laib, der mitrollt.

signal smashed(cheese: Cheese, obj: Track.Obj)
signal hurt(cheese: Cheese, amount: float, obj: Track.Obj)
signal landed(cheese: Cheese, power: float)
signal finished(cheese: Cheese)
signal crumbled(cheese: Cheese)

const LAT_SPEED := 14.0
const LAT_ACCEL := 46.0

var track: Track
var role := "lead"          # lead | extra | helper
var steer := 0.0
var r := 0.8
var top := 23.0
var dmg := 1.0
var size_level := 0
var hp := 1.0
var gates := 0
var offset := 0.0
var done := false
var grounded := true
var s := 0.0
var lat := 0.0
var visual: MeshInstance3D
var rausch := false         # Käserausch: schneller, unverwundbar, walzt alles nieder
var up := Vector3.UP
var shiny := false
var grow := 1.0            # Riesenkäse
var plow := false          # walzt alles platt
var ghost := false         # Rennkonkurrent: berührt keine Hindernisse
var turbo := 1.0
var feather := false
var brain := Callable()    # lenkt KI-Fahrer, siehe Riders.think
var slip := 1.0            # < 1 auf Glatteis
var _air := 0.0
var _hop_cd := 0.0
var _hit_cd := 0.0
var _roll := 0.0
var _lean := 0.0
var _squash := 0.0         # > 0 platt, < 0 gestreckt; federt nach
var _sq_v := 0.0
var _wear := 0             # wie angebissen der Laib aussieht
var _trim: MeshInstance3D  # Anbau der Fahrt-Art
var _flap := 0.0
var seat := 0.8            # so hoch über der Mitte sitzt der Reiter
var dir: Vector3:
	get: return _dir
var _dir := Vector3.FORWARD

func setup(t: Track, eco: Economy, role_: String, mesh: Mesh) -> void:
	track = t
	role = role_
	r = eco.radius() * (1.0 if role == "lead" else 0.7) * grow
	top = eco.top_speed() * (1.0 if role == "lead" else 1.05) * turbo
	dmg = eco.damage_mult()
	size_level = eco.lv.size
	mass = r * r * (6.0 if role == "lead" else 1.5)
	var cs := CollisionShape3D.new()
	var sh := SphereShape3D.new()
	sh.radius = r
	cs.shape = sh
	add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.1
	pm.bounce = 0.15
	physics_material_override = pm
	continuous_cd = true
	can_sleep = false
	linear_damp_mode = DAMP_MODE_REPLACE
	linear_damp = 0.0
	visual = MeshInstance3D.new()
	visual.lod_bias = 2.0
	visual.mesh = mesh
	visual.material_override = Skins.material(Profile.skin, shiny)
	visual.top_level = true
	visual.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(visual)

## Anbau der Fahrt-Art: Raketen, Flügel, Laternen ... (models/gefaehrte.glb)
func trim(id: String) -> void:
	_trim = MeshInstance3D.new()
	_trim.mesh = Teile.raw("gefaehrte", id)
	_trim.material_override = Meshes.inked()
	_trim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_trim.top_level = true
	_trim.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_trim.name = id
	add_child(_trim)

## Stoß: der Laib staucht sich und federt nach (minus = streckt sich). Nur fürs Auge.
func bump(power: float) -> void:
	_sq_v = clampf(_sq_v + power, -8.0, 9.0)

func hop() -> bool:
	if not grounded or _hop_cd > 0.0 or done:
		return false
	linear_velocity.y += 14.0 if feather else 8.5
	_hop_cd = 0.6
	bump(-3.5)
	return true

func _physics_process(dt: float) -> void:
	s = -global_position.z
	lat = global_position.x - Track.cx(s)
	_hop_cd -= dt
	_hit_cd -= dt
	var v := linear_velocity
	var gap := global_position.y - r - track.height(s, lat)
	if gap < -1.5:    # Sicherheitsnetz, falls doch etwas durchrutscht
		global_position.y = track.height(s, lat) + r + 0.1
		v.y = 0.0
	var was := grounded
	grounded = gap < 0.35 + r * 0.12
	if grounded and not was and _air > 0.35:
		bump(clampf(_air * 7.0, 3.0, 8.0))
		landed.emit(self, _air)
	_air = 0.0 if grounded else _air + dt
	var fwd := -v.z
	if s < Track.FINISH + 8.0:
		fwd += (16.0 - Maps.m().grav) * 0.3 * dt      # auf dem Mond schiebt der Hang zu wenig
		fwd -= 5.4 / pow(top * (1.3 if rausch else 1.0), 2.0) * fwd * absf(fwd) * dt
		if rausch or turbo > 1.0:
			fwd += 7.0 * dt
		if fwd < 9.0 and s > 6.0:
			fwd += 9.0 * dt
	else:
		fwd = move_toward(fwd, 0.0, (22.0 + 9.0 * maxf(s - 652.0, 0.0)) * dt)      # vor dem Käsebrunnen ist spätestens Schluss
		steer = move_toward(steer, 0.0, 2.0 * dt)      # sonst driftet er mit der letzten Lenkung in die Zuschauer
	if role != "lead":
		steer = brain.call(self, fwd, dt) if brain.is_valid() else clampf((track.line_at(s + 6.0 + fwd * 0.3) + offset - lat) * 0.25, -1.0, 1.0)
	var want := Track.dcx(s) * fwd + steer * LAT_SPEED
	if absf(lat) > Track.HALF + 2.5:
		want = Track.dcx(s) * fwd - signf(lat) * 9.0
	var grip: float = Maps.m().grip if grounded else 0.35
	slip = move_toward(slip, 1.0, dt * 1.5)
	v.x = move_toward(v.x, want, LAT_ACCEL * grip * slip / (1.0 + 0.05 * size_level) * dt)
	v.z = -fwd
	linear_velocity = v
	_hits(dt)
	if not done and s >= Track.FINISH:
		done = true
		finished.emit(self)

func _hits(dt: float) -> void:
	if done or ghost:
		return
	var p := global_position + linear_velocity * dt
	for o: Track.Obj in track.near(s):
		if not o.alive:
			continue
		if o.kind == "gate":
			if role == "lead" and s >= o.s and s - o.s < 3.0 and absf(lat - o.lat) < 3.2:
				o.alive = false
				gates += 1
				smashed.emit(self, o)
			continue
		if o.kind in Track.ZONE:
			track.zone(self, o, dt)
			continue
		var dx := p.x - o.pos.x
		var dz := p.z - o.pos.z
		var rr: float = r * 0.9 + Track.RAD[o.kind]
		if dx * dx + dz * dz > rr * rr:
			continue
		if p.y - r > o.pos.y + (5.0 if o.kind == "tree" else 2.0):
			continue
		if o.pos.y > p.y + r + 2.2:            # hängt zu hoch in der Luft
			continue
		if rausch or plow or Track.breaks(o.kind, size_level):
			if o.kind != "coin" or role == "lead":
				smashed.emit(self, o)
			continue
		var n := Vector3(dx, 0, dz)
		n = n.normalized() if n.length() > 0.01 else Vector3.BACK
		var into := -linear_velocity.dot(n)
		if into <= 0.0:
			continue
		linear_velocity += n * into * 1.35
		linear_velocity.y += minf(into * 0.12, 3.0)
		if _hit_cd <= 0.0 and into > 4.0:
			_hit_cd = 0.25
			var a := (into - 3.0) * 0.022 * dmg
			hp -= a
			hurt.emit(self, a, o)
			if hp <= 0.0:
				done = true
				crumbled.emit(self)
				return

func _process(dt: float) -> void:
	var p := get_global_transform_interpolated().origin
	var flat := Vector3(linear_velocity.x, 0, linear_velocity.z)
	if flat.length() > 0.5:
		_dir = _dir.lerp(flat.normalized(), minf(dt * 14.0, 1.0)).normalized()
	_roll += flat.length() / r * dt
	_lean = lerpf(_lean, steer * 0.42, minf(dt * 9.0, 1.0))
	var h := minf(dt, 0.033)
	var rest := 0.0 if grounded else -clampf(absf(linear_velocity.y) * 0.012, 0.0, 0.14)     # im Flug etwas gestreckt
	_sq_v += ((rest - _squash) * 300.0 - _sq_v * 12.0) * h
	_squash = clampf(_squash + _sq_v * h, -0.28, 0.42)
	var w := 0 if hp > 0.7 else 1 if hp > 0.35 else 2
	if w != _wear and visual.mesh.has_meta("sort"):
		_wear = w
		visual.mesh = Meshes.cheese(visual.mesh.get_meta("sort"), w)
	var side := _dir.cross(Vector3.UP).normalized()
	var k := r * (0.88 + 0.12 * maxf(hp, 0.0))
	var b := Basis(_dir, _lean) * Basis(side, Vector3.UP, -_dir) * Basis(Vector3.RIGHT, -_roll)
	b = Basis.from_scale(Vector3(1.0 + _squash * 0.5, 1.0 - _squash, 1.0 + _squash * 0.5) * k) * b
	up = Basis(_dir, _lean) * Vector3.UP
	visual.global_transform = Transform3D(b, p - Vector3(0, r - k + _squash * r, 0))
	seat = 2.0 * k - r - _squash * (r + k) - 0.03 * r
	if _trim:
		_flap += dt * (9.0 if grounded else 26.0)
		var tb := Basis(_dir, _lean * 0.7) * Basis(side, Vector3.UP, -_dir)
		var sc := Vector3(1.0 + _squash * 0.5, 1.0 - _squash * 0.6, 1.0 + _squash * 0.3) * r
		match String(_trim.name):
			"feder": sc.y *= 0.9 + (0.25 if grounded else 0.75) * sin(_flap)      # Flügelschlag
			"dreh": tb = tb * Basis(Vector3.UP, _flap * 0.35)
			_: tb = tb * Basis(Vector3.RIGHT, sin(_roll * 2.0) * 0.05)             # wackelt im Takt der Räder
		_trim.global_transform = Transform3D(tb * Basis.from_scale(sc), p - Vector3(0, _squash * r, 0))
		_trim.visible = visual.visible
