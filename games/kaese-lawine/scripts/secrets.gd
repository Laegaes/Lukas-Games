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
var _bande := Node3D.new()     # Mäuse-Mafia, lungert hinter der Hütte herum
var _regel := Node3D.new()     # Hüttenregel vor der Hütte
var _bande_spot: Dictionary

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
	add_child(_regel)
	_sign(0.0, 0.0, "HÜTTENREGEL 1:\nNICHT BREMSEN", _regel)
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

func _sign(s: float, lat: float, text: String, halt: Node3D = null) -> void:      # halt = daran hängt es, dann ohne eigenen Platz
	var l := Label3D.new()
	l.text = text
	l.font_size = 56
	l.pixel_size = 0.0062
	l.modulate = Color("3a2412")
	l.outline_size = 0
	l.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var back := s < -100.0        # am hinteren Rand kommt man von vorne
	var fuss := track.world(s, lat) if halt == null else Vector3.ZERO
	l.position = fuss + Vector3(0, 2.2, -0.12 if back else 0.1)
	l.rotation.y = PI if back else 0.0
	var m := _mesh(Meshes.snowy("schild", 2.0), s, lat, l.rotation.y)
	if halt:
		m.reparent(halt, false)
		m.position = fuss
	(halt if halt else self).add_child(l)

## Was zur Hütte gehört, zieht mit ihr um. hof = false: Lieferfahrt, dann ist auf der Piste niemand
func folge(hof: bool) -> void:
	var i := Bau.first("huette")
	if i.is_empty(): return
	var h := Bau.xf(i)
	var sz := Bau.size("huette") * 0.5
	var auf := func(wer: Node3D, wo: Array) -> void:          # der erste freie Platz: [x, z, Drehung, Radius] von der Hütte aus
		var nimm: Array = wo[0]
		for w: Array in wo:
			var p := h * Vector3(w[0], 0, w[1])
			if Bau.fits_round(p.x, p.z, w[3]):
				nimm = w
				break
		var q := h * Vector3(nimm[0], 0, nimm[1])
		wer.position = track.world(-q.z, q.x - Track.cx(-q.z))
		wer.rotation.y = h.basis.get_euler().y + nimm[2]
		wer.visible = hof or not Hofdinge.piste(q.x, q.z)
		for c: Node3D in wer.get_children():                    # am Hang steht jeder auf seinem eigenen Fleck
			if c is MeshInstance3D and wer == _bande:
				var e := wer.transform * Vector3(c.position.x, 0, c.position.z)
				c.position.y = track.height(-e.z, e.x - Track.cx(-e.z)) - wer.position.y
	auf.call(_bande, [[sz.x + 2.4, 0.5, -PI / 2, 1.9], [-sz.x - 2.4, 0.5, PI / 2, 1.9], [0.0, sz.y + 2.4, PI, 1.9], [sz.x + 2.4, 3.5, -PI / 2, 1.9], [-sz.x - 2.4, 3.5, PI / 2, 1.9], [sz.x + 2.4, sz.y + 2.4, PI, 1.9]])
	_bande_spot.pos = _bande.position
	auf.call(_regel, [[-sz.x + 0.6, -sz.y - 1.2, PI, 0.9], [sz.x - 0.6, -sz.y - 1.2, PI, 0.9], [-sz.x - 1.6, -sz.y + 0.5, PI, 0.9], [sz.x + 1.6, -sz.y + 0.5, PI, 0.9]])

func _resi() -> void:
	var shop := Hofdinge.shop_xf()             # sie steht hinter ihrer Theke, man redet mit ihr am rechten Ende davor
	var ort := shop * Vector3(-0.55, 0, 0.25)
	var f := _npc(Looks.CHARS[2][3], -ort.z, ort.x, shop.basis.get_euler().y, "wave")
	f.position.y = track.height(-shop.origin.z, shop.origin.x) + 0.14
	var davor := shop * Vector3(-1.7, 0, -Bau.SHOP[3].y * 0.5 - 0.7)
	_spot(-davor.z, davor.x, 2.0, "Mit Oma Resi reden", func() -> void:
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
	_mesh(Meshes.snowy("klo", 2.8), s, lat, -PI / 2)
	_door = _mesh(Models.mesh("klotuer"), s, lat - 1.05)
	_door.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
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
	_mesh(Models.mesh("brunnen"), 10.0, 16.5)
	_duck = _mesh(Tiere.netz("ente", ["ente"], Meshes.mat()), 10.0, 16.5, 0.0, 0.8)
	_duck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot(10.0, 16.5, 3.4, "Ente drücken", func() -> void:
		sfx.play("quak", 3.0, randf_range(0.8, 1.3))
		_duck.scale = Vector3(1.5, 0.45, 1.5)
		_duck.create_tween().tween_property(_duck, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		say.emit("Ente", ["Quak.", "Quak?", "QUAK!", "Ich bin eigentlich Anwältin."].pick_random())
		found.emit("ente"))

func _mafia_mice() -> void:
	add_child(_bande)
	for i in 3:                                # im Halbkreis um den Stumpf, Blick zu dem, der kommt
		var m := _mesh(Looks.mouse(true), 0, 0, (i - 1) * 0.4)
		m.reparent(_bande, false)
		m.position = Vector3((i - 1) * 1.2, 0, 0.9 if i == 1 else 0.4)
		m.scale = Vector3.ONE * (1.5 if i == 1 else 1.1) * Looks.MAUS
	var tisch := _mesh(Models.mesh("stumpf"), 0, 0)
	tisch.reparent(_bande, false)
	tisch.position = Vector3(0, 0, -0.7)
	_bande_spot = _spot(0, 0, 3.8, "Mit den Mäusen reden", func() -> void:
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
	var m := MeshInstance3D.new()
	m.mesh = Models.mesh("ufo")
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
	_duck.rotation.y = 0.6 + sin(_t * 0.35) * 0.9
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
