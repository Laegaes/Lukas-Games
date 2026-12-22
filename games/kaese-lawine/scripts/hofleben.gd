class_name Hofleben
extends Node3D
## Kleinigkeiten rund um die Kühe: Herzen, wenn sie genießen, und ein Rotkehlchen, das von Kuh zu Kuh umzieht.

const RUECKEN := Vector3(0, 1.76, -0.25)     # Sitzplatz auf der Kuh

var _herz: Array[MeshInstance3D] = []
var _alter: Array[float] = []
var _vogel: MeshInstance3D
var _m: ShaderMaterial
var _sitz := 1                 # auf welcher Kuh
var _von := Vector3.ZERO
var _flug := 1.0               # 0..1 unterwegs, 1 = sitzt
var _ruhe := 6.0
var _rng := RandomNumberGenerator.new()

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_rng.seed = 7
	for i in 5:
		var h := MeshInstance3D.new()
		h.mesh = Tiere.netz("herz", ["herz"], Meshes.mat())
		h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		h.visible = false
		add_child(h)
		_herz.append(h)
		_alter.append(9.0)
	_vogel = MeshInstance3D.new()
	_m = Tiere.stoff("vogel", "vogel").duplicate()
	_vogel.mesh = Tiere.netz("vogel", ["vogel"], _m)
	_vogel.scale = Vector3.ONE * 1.6
	_vogel.visibility_range_end = 60.0
	add_child(_vogel)

func _platz(k: Kuh) -> Vector3: return k.global_transform * RUECKEN

func tick(dt: float, kuehe: Array[Kuh], held: Vector3, kamera: Vector3) -> void:
	for k in kuehe:
		if k.herz:
			k.herz = false
			steig(k.global_transform * Vector3(_rng.randf_range(-0.7, 0.7), 2.1, 1.7))
	for i in _herz.size():
		if _alter[i] >= 1.3: continue
		_alter[i] += dt
		var a := _alter[i] / 1.3
		var h := _herz[i]
		h.visible = a < 1.0
		h.position += Vector3(sin(_alter[i] * 6.0 + i) * 0.35, 0.9 - 0.5 * a, 0) * dt
		h.scale = Vector3.ONE * 1.15 * maxf(minf(a * 7.0, 1.0) * (1.0 + 0.35 * maxf(0.0, 1.0 - absf(a - 0.16) * 9.0)) * (1.0 - smoothstep(0.7, 1.0, a)), 0.01)
		h.rotation = Vector3(0, atan2(kamera.x - h.position.x, kamera.z - h.position.z), 0.25 * sin(_alter[i] * 5.0 + i))
	_vogel.visible = kuehe.size() > 2
	if not _vogel.visible: return
	_sitz = mini(_sitz, kuehe.size() - 1)
	_ruhe -= dt
	if _flug >= 1.0:                          # sitzt: hüpft weg, wenn jemand kommt, die Kuh sich schüttelt oder ihm langweilig wird
		var p := _platz(kuehe[_sitz])
		if _ruhe < 0.0 or (p.distance_to(held) < 3.2 and _ruhe < 9.0) or kuehe[_sitz].tut == "schuetteln":
			_von = _vogel.position
			var ziel := 1 + _rng.randi() % (kuehe.size() - 1)
			if ziel == _sitz: ziel = 1 + ziel % (kuehe.size() - 1)
			_sitz = ziel
			_flug = 0.0
			_ruhe = _rng.randf_range(10.0, 22.0)
			return
		_vogel.position = p + Vector3.UP * maxf(sin(_ruhe * 9.0), 0.0) * 0.12 * float(fmod(_ruhe, 4.0) < 0.7)      # hopst auf der Stelle
		_vogel.rotation = Vector3(0, kuehe[_sitz].rotation.y + PI * 0.5 * sin(floorf(_ruhe / 1.7) * 2.1), 0)
		_m.set_shader_parameter("gang", 0.0)
		return
	var nach := _platz(kuehe[_sitz])
	_flug = minf(_flug + dt * 5.0 / maxf(_von.distance_to(nach), 4.0), 1.0)
	var u := smoothstep(0.0, 1.0, _flug)
	var neu := _von.lerp(nach, u) + Vector3.UP * sin(u * PI) * 2.6
	var v := neu - _vogel.position
	_vogel.position = neu
	if Vector2(v.x, v.z).length() > 0.0001: _vogel.rotation = Vector3(-0.35 * cos(u * PI), atan2(v.x, v.z), 0)
	_m.set_shader_parameter("gang", 1.0)

func steig(p: Vector3) -> void:
	var alt := 0
	for i in _herz.size(): if _alter[i] > _alter[alt]: alt = i
	_alter[alt] = 0.0
	_herz[alt].position = p
