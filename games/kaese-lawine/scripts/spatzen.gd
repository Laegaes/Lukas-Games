class_name Spatzen
extends Node3D
## Fünf Spatzen auf dem Hof. Sie hüpfen und picken, flattern erschrocken auf, wenn jemand kommt, und lassen sich anderswo wieder nieder.
## Drei Haltungen (sitzt, Flügel oben, Flügel unten) sind drei MultiMeshes, mehr kostet das nicht.

## Lieblingsplätze: [Ding, x, z davon aus], "" = fester Fleck auf dem Hof. Wo etwas im Weg steht, suchen sie sich daneben etwas Freies.
const PLATZ := [["rampe", 5.5, 9.0], ["melkplatz", -2.5, 4.0], ["", 13.0, -10.0], ["automat", 3.0, -3.0], ["huette", 3.0, -6.0], ["kessel_hand", 3.5, -3.0], ["presse_hand", 3.0, -3.0], ["leine", 0.0, 2.5]]
const FARBE := [["c98d58", "f2dcb4", "8f5c3a"], ["7f9cc8", "ffffff", "e8683c"], ["d8502c", "ffb84a", "5a2430"], ["8a7ad8", "ffe08a", "5a48a8"]]           # Rücken, Bauch, Flügel je Berg
const NAH := 3.4

var track: Track
var _bilder: Array[MultiMeshInstance3D] = []
var _v: Array[Dictionary] = []
var _rev := -1
var _r := RandomNumberGenerator.new()

func setup(t: Track) -> void:
	track = t
	_r.seed = 11
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	for i in 3:
		var m := Meshes.many(_mesh(i), 5)
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.multimesh.custom_aabb = AABB(Vector3.ONE * -60.0, Vector3.ONE * 120.0)
		add_child(m)
		_bilder.append(m)
	for i in 5:
		var p := _nahe([0, 0, 0, 1, 2][i])
		_v.append({"pos": p, "von": p, "nach": p, "flug": 1.0, "dreh": _r.randf() * TAU, "t": _r.randf() * 3.0, "hop": 1.0, "ort": 0, "warte": 0.0})

static func _mesh(haltung: int) -> ArrayMesh:
	var f: Array = FARBE[Maps.cur]
	var p := [
		[Meshes.ball(0.17, 8), Meshes.xf(Vector3(0, 0.19, 0), Vector3(-14, 0, 0), Vector3(1, 0.95, 1.25)), Color(f[0])],
		[Meshes.ball(0.14, 8), Meshes.xf(Vector3(0, 0.15, 0.06), Vector3.ZERO, Vector3(1, 0.9, 1.15)), Color(f[1])],
		[Meshes.ball(0.12, 8), Meshes.at(0, 0.36, 0.13), Color(f[0])],
		[Meshes.cyl(0.035, 0.0, 0.1, 5), Meshes.xf(Vector3(0, 0.35, 0.28), Vector3(90, 0, 0)), Color("ffb02e")],
		[Meshes.box(0.1, 0.025, 0.2), Meshes.xf(Vector3(0, 0.24, -0.27), Vector3(18, 0, 0)), Color(f[2])]]
	for x: float in [-1.0, 1.0]:
		p.append([Meshes.ball(0.026, 6), Meshes.at(x * 0.075, 0.39, 0.215), Color("241a18")])
		p.append([Meshes.cyl(0.012, 0.012, 0.09, 4), Meshes.at(x * 0.055, 0.045, 0.02), Color("d88a2e")])
		var w: Transform3D = [Meshes.xf(Vector3(x * 0.155, 0.2, -0.03), Vector3(-14, 0, 0), Vector3(0.35, 0.75, 1.5)),
			Meshes.xf(Vector3(x * 0.24, 0.36, -0.02), Vector3(0, 0, x * 48), Vector3(2.0, 0.28, 1.1)),
			Meshes.xf(Vector3(x * 0.26, 0.16, -0.02), Vector3(0, 0, x * -28), Vector3(2.0, 0.28, 1.1))][haltung]
		p.append([Meshes.ball(0.11, 6), w, Color(f[2])])
	if Maps.cur == 3: p.append([Meshes.ball(0.06, 6), Meshes.at(0, 0.53, 0.08), Color(0.6, 1.0, 0.95, 0.5)])      # Fühlerlämpchen
	return Meshes.merge(p)

func _nahe(ort: int) -> Vector3:
	var p := _fleck(ort)
	for k in 6:
		var q := p + Vector2(_r.randf_range(-2.2, 2.2), _r.randf_range(-2.2, 2.2))
		if Bau.free_at(q.y, -q.x, 0.2): return track.world(q.x, q.y)
	var frei := Bau.spot("laterne", p.y, -p.x)
	return track.world(-frei[1], frei[0])

func _fleck(ort: int) -> Vector2:              # (s, quer)
	var a: Array = PLATZ[ort]
	return Bau.point(a[0], a[1], a[2]) if a[0] != "" else Vector2(-a[2], a[1])

func tick(dt: float, wer: Vector3, da: bool) -> void:
	visible = da
	if not da or track == null: return
	var t := Time.get_ticks_msec() * 0.001
	if _rev != Bau.rev:                       # umgebaut: wer jetzt mitten in einem Ding säße, fliegt auf
		_rev = Bau.rev
		for i in _v.size(): if _v[i].flug >= 1.0 and not Bau.free_at(_v[i].pos.x, _v[i].pos.z, 0.1) or _v[i].flug < 1.0 and not Bau.free_at(_v[i].nach.x, _v[i].nach.z, 0.1): _auf(i, wer)
	var n := [0, 0, 0]
	for i in _v.size():
		var v := _v[i]
		var h := 0.0
		var x := 0.0
		var bild := 0
		if v.flug < 1.0:
			v.flug = minf(v.flug + dt / 1.9, 1.0)
			var f := smoothstep(0.0, 1.0, maxf(v.flug, 0.0))
			v.pos = v.von.lerp(v.nach, f) + Vector3.UP * sin(maxf(v.flug, 0.0) * PI) * 3.4
			var d: Vector3 = v.nach - v.von
			v.dreh = atan2(d.x, d.z)
			bild = 0 if v.flug < 0.0 else 1 if fmod(t * 11.0 + i * 0.37, 1.0) < 0.5 else 2
		else:
			v.warte -= dt
			if v.pos.distance_to(wer) < NAH and v.warte < 0.0: _auf(i, wer)
			v.t -= dt
			if v.t < 0.0:                       # hüpfen oder picken
				v.t = _r.randf_range(0.5, 2.2)
				v.hop = 0.0
				v.pick = _r.randf() < 0.6
				if not v.pick: v.dreh += _r.randf_range(-1.2, 1.2)
			if v.hop < 1.0:
				v.hop = minf(v.hop + dt * (2.6 if v.pick else 4.5), 1.0)
				if v.pick: x = absf(sin(v.hop * TAU)) * 0.75
				else:
					h = sin(v.hop * PI) * 0.16
					var q: Vector3 = v.pos + Vector3(sin(v.dreh), 0, cos(v.dreh)) * dt * 1.2
					v.pos = track.world(-q.z, q.x - track.cx(-q.z))
		var mm := _bilder[bild].multimesh
		mm.set_instance_transform(n[bild], Transform3D(Basis(Vector3.UP, v.dreh) * Basis(Vector3.RIGHT, x), v.pos + Vector3.UP * h))
		n[bild] += 1
	for i in 3:
		_bilder[i].multimesh.visible_instance_count = n[i]
		_bilder[i].visible = n[i] > 0

func _auf(i: int, wer: Vector3) -> void:     # weg, und zwar dorthin, wo gerade niemand steht
	var ort := 0
	for k in 12:
		ort = _r.randi() % PLATZ.size()
		if track.world(_fleck(ort).x, _fleck(ort).y).distance_to(wer) > 8.0: break
	_v[i].von = _v[i].pos
	_v[i].nach = _nahe(ort)
	_v[i].flug = -0.05 * i                 # nicht alle im selben Augenblick
	_v[i].warte = 0.6
