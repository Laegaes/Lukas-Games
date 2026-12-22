class_name Secrets
extends Node3D
## Alles Versteckte und Verrückte auf dem Berg.

signal found(id: String)
signal say(who: String, text: String)

var track: Track
var sfx: Sfx
var walker: Walker
var spots: Array = []         # {pos, r, text, go}
var npcs: Array[Figure] = []
var disco_t := 0.0
var _ufo: Node3D
var _beam: MeshInstance3D
var _ufo_ground := Vector3.ZERO
var _door: MeshInstance3D
var _knocks := 0
var _pets := 0
var _gnomes := 0
var _hint := 0
var _mafia := 0
var _yeti := 0
var _duck: MeshInstance3D
var _rain: Array = []
var _light: OmniLight3D
var _t := 0.0
var _said_ufo := false

func setup(t: Track, s: Sfx, w: Walker) -> void:
	track = t
	sfx = s
	walker = w
	_resi()
	_klo()
	_fountain()
	_mafia_mice()
	_sign(-170.0, 1.5, "HIER GEHT ES\nNICHT WEITER")
	_spot(-170.0, 1.5, 3.2, "Schild lesen", func() -> void:
		say.emit("Schild", "Hinter diesem Berg kommt nichts. Der Entwickler hatte Hunger und ist Käse holen gegangen.")
		found.emit("schild"))
	_sign(30.0, -18.5, "ACHTUNG!\nFREILAUFENDER\nKÄSE")
	_sign(-2.0, 13.0, "HÜTTENREGEL 1:\nNICHT BREMSEN")
	_sign(360.0, 21.0, "ANANAS-VERBOT\nAUF 1200 m")
	_yeti_cave()
	_ufo_scene()
	var g := Meshes.merge([[Meshes.cyl(0.28, 0.2, 0.5, 10), Meshes.at(0, 0.3, 0), Color("3d78c9")], [Meshes.ball(0.2, 10), Meshes.at(0, 0.7, 0), Color("f3c7a2")],
		[Meshes.cyl(0.2, 0.0, 0.5, 10), Meshes.at(0, 1.02, 0), Color("d8302f")], [Meshes.ball(0.17, 8), Meshes.at(0, 0.58, -0.1), Color("f7f5ee")], [Meshes.ball(0.05, 6), Meshes.at(0, 0.71, -0.2), Color("e08a70")]])
	for p: Vector2 in [Vector2(95, 20.5), Vector2(262, -21), Vector2(505, 21.5)]:
		var m := _mesh(g, p.x, p.y, randf() * TAU)
		m.scale = Vector3.ONE * 1.3
		var spot := _spot(p.x, p.y, 2.4, "Gartenzwerg einsammeln", Callable())
		spot.go = func() -> void:
			m.visible = false
			spots.erase(spot)
			_gnomes += 1
			sfx.play("fieps")
			say.emit("Gartenzwerg", ["Mist. Erwischt.", "Freiheit war schön, solange sie dauerte.", "Na gut. Aber ich will Urlaub!"][_gnomes - 1] + "  (%d/3)" % _gnomes)
			if _gnomes == 3: found.emit("zwerg")
	_light = OmniLight3D.new()
	_light.omni_range = 16.0
	_light.visible = false
	add_child(_light)

func _mesh(m: Mesh, s: float, lat: float, yaw := 0.0, up := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	mi.position = track.world(s, lat, up)
	mi.rotation.y = yaw
	add_child(mi)
	return mi

func _spot(s: float, lat: float, r: float, text: String, go: Callable) -> Dictionary:
	var d := {"pos": track.world(s, lat), "r": r, "text": text, "go": go}
	spots.append(d)
	return d

func _npc(look: Dictionary, s: float, lat: float, yaw: float, pose := "idle") -> Figure:
	var f := Figure.new()
	f.dress(look)
	f.pose = pose
	f.position = track.world(s, lat)
	f.rotation.y = yaw
	add_child(f)
	npcs.append(f)
	return f

func _sign(s: float, lat: float, text: String) -> void:
	_mesh(Meshes.merge([[Meshes.box(0.18, 2.2, 0.18), Meshes.at(0, 0.9, 0), Color("8a5a34")], [Meshes.box(2.7, 1.4, 0.14), Meshes.at(0, 2.2, -0.02), Color("c98d52")]]), s, lat, PI)
	var l := Label3D.new()
	l.text = text
	l.font_size = 56
	l.pixel_size = 0.0062
	l.modulate = Color("3a2412")
	l.outline_size = 0
	l.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var back := s < -100.0        # am hinteren Rand kommt man von vorne
	l.position = track.world(s, lat, 2.2) + Vector3(0, 0, -0.12 if back else 0.1)
	l.rotation.y = PI if back else 0.0
	add_child(l)

func _resi() -> void:
	var f := _npc(Looks.CHARS[2][3], -3.5, 9.5, PI, "wave")
	_spot(-3.5, 9.5, 3.0, "Mit Oma Resi reden", func() -> void:
		f.look_at_from_position(f.position, Vector3(walker.position.x, f.position.y, walker.position.z))
		var open: Array = Profile.SECRETS.keys().filter(func(k): return not Profile.secrets.has(k))
		if open.is_empty():
			say.emit("Oma Resi", "Du hast alles gefunden. Jetzt kennst du den Berg besser als ich. Und ich bin mit ihm verheiratet.")
		else:
			say.emit("Oma Resi", Profile.SECRETS[open[_hint % open.size()]][1])
			_hint += 1)

func _klo() -> void:
	var s := 20.0
	var lat := 20.5
	_mesh(Meshes.merge([[Meshes.box(2.0, 3.0, 2.0), Meshes.at(0, 1.4, 0), Color("a8743c")], [Meshes.box(2.4, 0.2, 2.5), Meshes.at(0, 3.0, 0), Color("7a4f2c")]]), s, lat, -PI / 2)
	_door = _mesh(Meshes.merge([[Meshes.box(0.12, 2.3, 1.3), Meshes.at(0, 1.3, 0), Color("c98d52")], [Meshes.ball(0.16, 8), Meshes.at(-0.08, 1.95, 0), Color("4a2f1c")]]), s, lat - 1.05)
	var spot := _spot(s, lat - 1.8, 2.6, "Anklopfen", Callable())
	spot.go = func() -> void:
		sfx.play("klopf")
		_knocks += 1
		if _knocks < 4:
			say.emit("Plumpsklo", ["Besetzt!", "BESETZT! Was ist an dem Wort unklar?", "Ich zähle jetzt bis drei. Eins. Zwei ..."][_knocks - 1])
			return
		spots.erase(spot)
		sfx.play("pups", 4.0)
		sfx.play("rakete", 3.0)
		say.emit("Mann auf dem Klo", "DAS WAR DIE BOHNENSUPPEEEEEE!")
		_door.rotation.y = -2.0
		var l: Dictionary = Looks.CHARS[3][3].duplicate()
		l.merge({"legs": "bade", "face": "schnauz", "hair": "glatze", "body": "hell", "top": "shirt", "c_top": 9}, true)
		var f := _npc(l, s, lat, PI, "sit")
		var tw := f.create_tween()
		tw.tween_property(f, "position", f.position + Vector3(-12, 90, -40), 3.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(f, "rotation:y", 22.0, 3.0)
		tw.tween_callback(func() -> void:
			npcs.erase(f)
			f.queue_free())
		found.emit("klo")

func _fountain() -> void:
	_mesh(Meshes.merge([[Meshes.cyl(1.7, 1.7, 0.8, 16), Meshes.at(0, 0.35, 0), Color("a9a59b")], [Meshes.cyl(1.45, 1.45, 0.05, 16), Meshes.at(0, 0.76, 0), Color("49a9dd")],
		[Meshes.cyl(0.18, 0.18, 1.7, 8), Meshes.at(1.5, 0.9, 0), Color("8a5a34")], [Meshes.cyl(0.08, 0.08, 0.7, 8), Meshes.xf(Vector3(1.15, 1.5, 0), Vector3(0, 0, 90)), Color("8a8f99")]]), 10.0, 16.5)
	_duck = _mesh(Meshes.merge([[Meshes.ball(0.26, 12), Meshes.xf(Vector3(0, 0.12, 0.05), Vector3.ZERO, Vector3(1, 0.75, 1.3)), Color("ffd62e")], [Meshes.ball(0.18, 12), Meshes.at(0, 0.42, -0.14), Color("ffd62e")],
		[Meshes.box(0.15, 0.05, 0.16), Meshes.at(0, 0.4, -0.36), Color("ff7a1e")]]), 10.0, 16.5, 0.0, 0.8)
	_spot(10.0, 16.5, 3.4, "Ente drücken", func() -> void:
		sfx.play("quak", 3.0, randf_range(0.8, 1.3))
		_duck.scale = Vector3(1.5, 0.45, 1.5)
		_duck.create_tween().tween_property(_duck, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		say.emit("Ente", ["Quak.", "Quak?", "QUAK!", "Ich bin eigentlich Anwältin."].pick_random())
		found.emit("ente"))

func _mafia_mice() -> void:
	for i in 3:
		var m := _mesh(Looks.mouse(true), -2.5 - (i % 2) * 1.2, -20.5 + i * 1.3, PI + (i - 1) * 0.4)
		m.scale = Vector3.ONE * (1.5 if i == 1 else 1.1)
	_mesh(Meshes.merge([[Meshes.cyl(0.7, 0.7, 0.6, 12), Meshes.at(0, 0.3, 0), Color("8a5a34")], [Meshes.box(0.4, 0.06, 0.25), Meshes.at(0, 0.64, 0), Color("58a846")]]), -1.0, -19.2)
	_spot(-2.0, -19.2, 3.8, "Mit den Mäusen reden", func() -> void:
		sfx.play("fieps", 0.0, 0.7)
		say.emit("Don Camembert", ["Schöne Käserei hast du da. Wäre doch schade, wenn sie jemand ... anknabbert.", "Der Emmentaler von letzter Woche hatte Löcher. Wir waren das nicht. Wir waren NIE da.",
			"Du redest zu viel. Das gefällt mir. Hier, nimm den Hut."][_mafia % 3])
		_mafia += 1
		if _mafia >= 3: found.emit("mafia"))

func _yeti_cave() -> void:
	var l: Dictionary = Looks.CHARS[0][3].duplicate()
	l.merge({"body": "yeti", "hair": "lang", "c_hair": 9, "hat": "ohne", "face": "ohne", "top": "muskel", "legs": "bade", "c_legs": 7, "shoes": "hase", "c_shoes": 7}, true)
	var f := _npc(l, 212.0, -20.5, 2.2, "sit")
	f.scale = Vector3.ONE * 1.7
	_mesh(Meshes.rock(), 214.0, -25.5).scale = Vector3.ONE * 3.0
	_spot(212.0, -20.5, 5.0, "Den Yeti ansprechen", func() -> void:
		f.pose = "wave"
		sfx.play("moo", 3.0, 0.5)
		say.emit("Yeti", ["Hast du ... Raclette?", "Alle suchen mich. Keiner bringt Kartoffeln mit.", "Die Hausschuhe sind ein Geschenk. Von mir. An mich.", "Bitte sag niemandem, wo ich wohne. Die Miete ist hier noch bezahlbar."][_yeti % 4])
		_yeti += 1
		found.emit("yeti"))

func _ufo_scene() -> void:
	_ufo_ground = track.world(395.0, 22.0)
	_ufo = Node3D.new()
	_ufo.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_ufo.position = _ufo_ground + Vector3(0, 13, 0)
	add_child(_ufo)
	var parts := [[Meshes.ball(4.0, 20), Meshes.xf(Vector3.ZERO, Vector3.ZERO, Vector3(1, 0.22, 1)), Color("aeb8c8")], [Meshes.ball(1.7, 14), Meshes.xf(Vector3(0, 0.7, 0)), Color("8df0ff")]]
	for i in 10:
		parts.append([Meshes.ball(0.28, 6), Meshes.at(cos(i * TAU / 10) * 3.4, -0.35, sin(i * TAU / 10) * 3.4), Color("ffe94a") if i % 2 else Color("ff5ad0")])
	var m := MeshInstance3D.new()
	m.mesh = Meshes.merge(parts)
	_ufo.add_child(m)
	_beam = MeshInstance3D.new()
	_beam.mesh = Meshes.cyl(2.8, 1.0, 13.0, 16)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.5, 1.0, 0.5, 0.28)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_beam.material_override = mat
	_beam.position.y = -6.5
	_beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ufo.add_child(_beam)
	var cow := MeshInstance3D.new()
	cow.name = "Kuh"
	cow.mesh = Meshes.cow()
	cow.position = Vector3(0, -6, 0)
	_ufo.add_child(cow)

func pet(o: Track.Obj) -> void:
	_pets += 1
	sfx.play("moo", 2.0, randf_range(0.9, 1.3))
	var y := o.pos.y
	var tw := o.node.create_tween()
	tw.tween_property(o.node, "position:y", y + 0.9, 0.16).set_ease(Tween.EASE_OUT)
	tw.tween_property(o.node, "position:y", y, 0.2).set_ease(Tween.EASE_IN)
	if _pets < 5:
		say.emit("Kuh", ["Muh. (Weiter links.)", "Muuuh! (Da. Genau da.)", "Muh muh. (Ich spür den Beat.)", "MUUUH! (Gleich passiert's!)"][_pets - 1])
	elif disco_t <= 0.0:
		disco_t = 14.0
		_pets = 0
		say.emit("DJ Muh", "UND JETZT ALLE HUFE IN DIE LUFT!")
		found.emit("disco")

func cow_rain(center: Callable) -> void:
	for i in 34:
		var m := MeshInstance3D.new()
		m.mesh = Meshes.cow() if _rain.is_empty() else _rain[0].node.mesh
		m.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		m.visible = false
		add_child(m)
		_rain.append({"node": m, "wait": i * 0.16, "vel": Vector3.ZERO, "center": center, "life": 4.0})

func _process(dt: float) -> void:
	_t += dt
	_ufo.position.y = _ufo_ground.y + 13.0 + sin(_t * 1.3) * 0.5
	_ufo.rotation.y += dt * 0.8
	var cow: Node3D = _ufo.get_node("Kuh")
	cow.position.y = -7.0 + sin(_t * 0.8) * 3.0
	cow.rotation = Vector3(_t * 0.7, _t, 0)
	_duck.position.y = track.height(10.0, 16.5) + 0.8 + sin(_t * 2.0) * 0.05
	if walker.active:
		var d := Vector2(walker.position.x - _ufo_ground.x, walker.position.z - _ufo_ground.z).length()
		if d < 24.0 and not _said_ufo:
			_said_ufo = true
			sfx.play("ufo", 0.0)
			say.emit("Lautsprecher", "MITARBEITER GESUCHT. BITTE IN DEN STRAHL TRETEN.")
		if d < 2.4 and walker.lifted <= 0.0 and walker.position.y < _ufo_ground.y + 3.0:
			walker.lifted = 2.6
			sfx.play("ufo", 4.0)
			get_tree().create_timer(2.5).timeout.connect(_ufo_reject)
	if disco_t > 0.0:
		disco_t -= dt
		_light.visible = disco_t > 0.0
		_light.position = walker.position + Vector3(0, 5, 0)
		_light.light_color = Color.from_hsv(fmod(_t * 1.6, 1.0), 0.9, 1.0)
		_light.light_energy = 5.0
		for o: Track.Obj in track.near(maxf(-walker.position.z, 0.0)):
			if o.kind == "cow" and o.alive:
				o.node.position.y = o.pos.y + absf(sin(_t * 9.0 + o.s)) * 0.9
				o.node.rotation.y = o.yaw + _t * 5.0
				if disco_t <= 0.0: track._reset(o)
	for r in _rain.duplicate():
		r.wait -= dt
		if r.wait > 0.0:
			continue
		var n: MeshInstance3D = r.node
		if not n.visible:
			n.visible = true
			n.position = r.center.call() + Vector3(randf_range(-13, 13), randf_range(16, 24), randf_range(-45, -15))
			n.rotation = Vector3(randf() * TAU, randf() * TAU, 0)
			if randf() < 0.3: sfx.play("moo", -4.0, randf_range(0.8, 1.4))
		r.vel.y -= 20.0 * dt
		n.position += r.vel * dt
		n.rotate(Vector3(0.6, 0.5, 0.6).normalized(), 5.0 * dt)
		var g := track.height(-n.position.z, n.position.x - Track.cx(-n.position.z)) + 0.8
		if n.position.y < g:
			n.position.y = g
			r.vel = Vector3(randf_range(-4, 4), absf(r.vel.y) * 0.55, -8)
		r.life -= dt
		if r.life <= 0.0:
			_rain.erase(r)
			n.queue_free()

func _ufo_reject() -> void:
	sfx.play("quak", 2.0, 0.5)
	say.emit("Außerirdischer", "Riecht nach Käse. Zurück damit.")
	walker.lifted = 0.0
	walker.velocity = Vector3(-14, 6, -4)
	found.emit("ufo")
