class_name Walker
extends CharacterBody3D
## Zu Fuß über den Berg: laufen, rennen, springen, Bauchrutscher.

var track: Track
var move := Vector2.ZERO      # Welt-Richtung (x, z)
var sprint := false
var slide := false
var slow := 1.0               # voller Eimer oder Laib auf dem Kopf
var active := false
var face := Vector3.FORWARD
var lifted := 0.0             # > 0: wird gerade vom Ufo angesaugt
signal jumped

func _init() -> void:
	var cs := CollisionShape3D.new()
	var c := CapsuleShape3D.new()
	c.radius = 0.35
	c.height = 1.7
	cs.shape = c
	cs.position.y = 0.85
	add_child(cs)
	floor_max_angle = deg_to_rad(54)
	floor_snap_length = 0.5
	collision_layer = 0

func place(s: float, lat: float) -> void:
	position = track.world(s, lat, 0.1)
	velocity = Vector3.ZERO
	reset_physics_interpolation()

func jump() -> void:
	if active and is_on_floor():
		velocity.y = 8.0
		jumped.emit()

func _physics_process(dt: float) -> void:
	if not active:
		return
	var s := -position.z
	var lat := position.x - Track.cx(s)
	if lifted > 0.0:
		lifted -= dt
		velocity = Vector3(0, 3.2, 0)
		move_and_slide()
		return
	var flat := Vector3(velocity.x, 0, velocity.z)
	var dir := Vector3(move.x, 0, move.y)
	if slide and is_on_floor():
		var n := get_floor_normal()
		flat += Vector3(n.x, 0, n.z) * 17.0 * dt
		flat += dir * 9.0 * dt
		flat -= flat * 0.45 * dt
	elif not slide:
		var want := dir * (11.5 if sprint else 6.5) * Farm.walk() * slow
		flat = flat.move_toward(want, (55.0 if is_on_floor() else 18.0) * dt)
	velocity.x = flat.x
	velocity.z = flat.z
	velocity.y -= 1.25 * Maps.m().grav * dt
	move_and_slide()
	if flat.length() > 0.6:
		face = face.slerp(flat.normalized(), minf(dt * 12.0, 1.0)).normalized() if face.dot(flat.normalized()) > -0.98 else flat.normalized().rotated(Vector3.UP, 0.1)
	for o: Track.Obj in track.near(maxf(s, 0.0)):     # nicht durch Bäume, Felsen, Kühe laufen
		if o.alive and not o.kind in Track.ZONE and not o.kind in ["coin", "gate", "fence"]:
			var d := Vector2(position.x - o.pos.x, position.z - o.pos.z)
			var rr: float = Track.RAD[o.kind] + 0.35
			if d.length() < rr and position.y < o.pos.y + 2.2:
				d = d.normalized() * rr if d.length() > 0.01 else Vector2(rr, 0)
				position.x = o.pos.x + d.x
				position.z = o.pos.z + d.y
	s = -position.z
	var cs := clampf(s, -Track.BACK + 1.0, 744.0)      # bis vor die Kirchentür
	var cl := clampf(position.x - Track.cx(s), -Track.half(s) - 24.0, Track.half(s) + 24.0) if s > -14.0 else clampf(position.x, -Track.WIDE, Track.WIDE)
	if cs != s or cl != position.x - Track.cx(s):
		position.z = -cs
		position.x = Track.cx(cs) + cl
	if position.y < track.height(cs, cl) - 2.0:
		position.y = track.height(cs, cl) + 0.2
		velocity.y = 0.0
