extends Node3D
## Ablauf: frei herumlaufen -> anschieben -> auf dem Käse reiten -> verkaufen -> aufrüsten, 5 Minuten lang.

enum St { READY, ROLL, RESULT, END, WALK, DRESS }
const KONAMI := [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT, KEY_B, KEY_A]

var eco := Economy.new()
var track := Track.new()
var hud := Hud.new()
var sfx := Sfx.new()
var cam := Camera3D.new()
var walker := Walker.new()
var hero := Figure.new()
var secrets := Secrets.new()
var wardrobe := Wardrobe.new()
var state := St.WALK
var time_left := Economy.ROUND_TIME
var started := false
var lead: Cheese
var cheeses: Array[Cheese] = []
var mesh: ArrayMesh
var week := 0
var charge := -1.0            # < 0 = lädt nicht
var result_t := 0.0
var roll_money := 0.0
var combo := 0
var combo_t := 0.0
var best_combo := 0
var next_rausch := 25
var rausch_t := 0.0
var rausch_count := 0
var rolls := 0
var delivered := 0
var smashed_total := 0
var helper_t := 0.0
var trauma := 0.0
var bot := false              # Testmodus: spielt sich selbst
var touch := {}               # Finger -> {start, pos}
var yaw := 0.0
var pitch := -0.28
var zoom := 5.6
var _t := 0.0
var _pile := 0
var _parts: Array[CPUParticles3D] = []
var _pi := 0
var _stop_id := 0
var _hop_in := 0.0            # Sprung auf den Käse, 0..1
var _hero_from := Vector3.ZERO
var _fly := Vector3.ZERO      # Geschwindigkeit beim Sturz
var _thrown := false
var _spin := 0.0
var _drag := false
var _auto_cam := 0.0
var _idle := 0.0
var _konami := 0
var _near: Dictionary = {}
var _cow: Track.Obj = null
var _rained := false
var _timed := false
var _mouse_mesh: ArrayMesh
var _dress_yaw := 0.0
var _overtaken := 0
var _trail: CPUParticles3D

func _ready() -> void:
	Profile.write = Profile.write and not bot
	Profile.load_file()
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Profile.volume, 0.0001)))
	week = int((Time.get_unix_time_from_system() / 86400.0 + 3.0) / 7.0)   # Montag = neuer Berg
	_world()
	track.setup(week)
	add_child(track)
	add_child(sfx)
	sfx.muted = DisplayServer.get_name() == "headless"
	walker.track = track
	walker.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	walker.jumped.connect(func() -> void: sfx.play("whoosh", -6.0, 1.3))
	add_child(walker)
	secrets.setup(track, sfx, walker)
	secrets.say.connect(func(who: String, text: String) -> void: hud.talk(who, text))
	secrets.found.connect(find_secret)
	add_child(secrets)
	hero.dress(Profile.look)
	add_child(hero)
	add_child(hud)
	hud.bought.connect(buy)
	hud.jump.connect(_press_jump)
	hud.use.connect(interact)
	hud.restart.connect(func() -> void:
		Profile.quick = true
		get_tree().reload_current_scene())
	hud.to_alm.connect(func() -> void: get_tree().reload_current_scene())
	hud.dress.connect(open_wardrobe)
	hud.volume.connect(func() -> void:
		Profile.volume = 0.0 if Profile.volume > 0.7 else Profile.volume + 0.5
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(Profile.volume, 0.0001)))
		Profile.save())
	hud.add_child(wardrobe)
	wardrobe.changed.connect(func(l: Dictionary) -> void:
		hero.dress(l)
		hero.pose = "dance")
	wardrobe.sound.connect(func(id: String) -> void: sfx.play(id))
	wardrobe.closed.connect(func() -> void:
		state = St.WALK
		hud.mode(state)
		walker.active = true
		_auto_cam = 0.0
		hero.dress(Profile.look))
	cam.fov = 70
	cam.far = 480
	cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.current = true
	_effects()
	_mouse_mesh = Looks.mouse()
	mesh = Meshes.cheese(Economy.SORTS[0])
	walker.place(-2.0, 3.2)
	if bot or Profile.quick:
		Profile.quick = false
		start_round()
	else:
		_start_walk()
	_place_hero(1.0)
	_camera(1.0)
	hud.refresh(eco)

func _effects() -> void:
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.35
	bm.material = Meshes.mat()
	for i in 12:
		var p := _particles(bm, 0.9)
		p.one_shot = true
		p.explosiveness = 1.0
		p.direction = Vector3(0, 0.7, -1)
		p.spread = 55
		p.initial_velocity_min = 7
		p.initial_velocity_max = 19
		p.gravity = Vector3(0, -22, 0)
		_parts.append(p)
	var fm := BoxMesh.new()
	fm.size = Vector3.ONE * 0.7
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	fm.material = mat
	_trail = _particles(fm, 0.7)
	_trail.amount = 60
	_trail.direction = Vector3.UP
	_trail.spread = 35
	_trail.initial_velocity_min = 2
	_trail.initial_velocity_max = 6
	_trail.gravity = Vector3(0, 4, 0)
	var g := Gradient.new()
	g.set_color(0, Color("fff27a"))
	g.set_color(1, Color("ff3a1e"))
	_trail.color_ramp = g
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(1, 0))
	_trail.scale_amount_curve = c

func _particles(m: Mesh, life: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = m
	p.emitting = false
	p.lifetime = life
	p.angular_velocity_min = -400
	p.angular_velocity_max = 400
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.5
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(p)
	return p

func _world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.62
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("3f8fdc")
	sky.sky_horizon_color = Color("cfe9f7")
	sky.ground_horizon_color = Color("cfe9f7")
	sky.ground_bottom_color = Color("a8cfe0")
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("d3e4ff")
	env.ambient_light_energy = 0.46
	env.fog_enabled = true
	env.fog_light_color = Color("cfe6f3")
	env.fog_density = 0.0022
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

# --- Zu Fuß ---------------------------------------------------------------

func _start_walk() -> void:
	state = St.WALK
	walker.active = true
	lead = _spawn("lead", 0.0, 0.0)
	lead.freeze = true
	hud.mode(state)
	hud.title(true)
	sfx.music("alm")
	if Profile.rounds > 0:
		sfx.play("jodel", -4.0)

func _find_near() -> void:
	var p := walker.position
	_near = {}
	_cow = null
	if p.distance_to(lead.global_position) < 3.4:
		_near = {"text": "Käse anschieben: Runde starten!", "go": start_round}
	elif p.distance_to(track.world(3.0, -6.6)) < 3.6:
		_near = {"text": "Kleiderschrank öffnen", "go": open_wardrobe}
	else:
		for sp in secrets.spots:
			if p.distance_to(sp.pos) < sp.r:
				_near = sp
				break
	if _near.is_empty():
		for o: Track.Obj in track.near(maxf(-p.z, 0.0)):
			if o.kind == "cow" and o.alive and p.distance_to(o.pos) < 3.0:
				_near = {"text": "Kuh streicheln", "go": secrets.pet.bind(o)}
				break
	hud.prompt(_near.get("text", ""))

func interact() -> void:
	if state == St.WALK and not _near.is_empty():
		_idle = 0.0
		hud.title(false)
		(_near.go as Callable).call()

func open_wardrobe() -> void:
	if state != St.WALK:
		return
	state = St.DRESS
	hud.mode(state)
	walker.active = false
	walker.place(7.5, -1.5)
	_dress_yaw = 0.0
	hud.title(false)
	hud.prompt("")
	wardrobe.open()

func find_secret(id: String) -> void:
	if not Profile.find(id):
		return
	sfx.play("geheim", 4.0)
	hud.secret(id)
	hud.refresh(eco)

func start_round() -> void:
	walker.active = false
	hud.title(false)
	hud.prompt("")
	if is_instance_valid(lead):
		_remove(lead)
	track.revive()
	sfx.music("fahrt")
	_ready_roll()

# --- Fahrt ----------------------------------------------------------------

func _ready_roll() -> void:
	state = St.READY
	hud.mode(state)
	mesh = Meshes.cheese(Economy.SORTS[eco.lv.sort])
	lead = _spawn("lead", 0.0, 0.0)
	lead.freeze = true
	charge = -1.0
	_thrown = false
	hud.message("")
	hud.hint("LEERTASTE halten und im grünen Bereich loslassen" if not hud.is_touch else "Bildschirm halten und im grünen Bereich loslassen")

func _spawn(role: String, s: float, lat: float) -> Cheese:
	var c := Cheese.new()
	c.setup(track, eco, role, mesh)
	c.position = track.world(s, lat, c.r + 0.05)
	c.smashed.connect(_on_smash)
	c.hurt.connect(_on_hurt)
	c.landed.connect(_on_land)
	c.finished.connect(_on_finish)
	c.crumbled.connect(_on_crumble)
	add_child(c)
	if role == "helper":          # Lehrlinge sind Mäuse
		var m := MeshInstance3D.new()
		m.name = "Maus"
		m.mesh = _mouse_mesh
		m.top_level = true
		m.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		c.add_child(m)
	c.reset_physics_interpolation()
	cheeses.append(c)
	return c

func _remove(c: Cheese) -> void:
	cheeses.erase(c)
	c.queue_free()

func launch(power: float) -> void:
	if state != St.READY:
		return
	started = true
	state = St.ROLL
	hud.mode(state)
	rolls += 1
	roll_money = 0.0
	combo = 0
	rausch_t = 0.0
	next_rausch = 25 + 8 * eco.lv.extra
	charge = -1.0
	track.revive()
	if rolls >= 2 and randf() < 0.4:
		track.gild(120.0)
	lead.freeze = false
	_hop_in = 0.0
	_hero_from = hero.position
	var v: float = 8.0 + power * (10.0 + eco.lv.speed)
	lead.linear_velocity = Vector3(0, 0, -v)
	if power > 0.88:
		pop("PERFEKT!", lead.global_position + Vector3.UP * 4, Color("7dff8a"), 1.4)
		trauma = maxf(trauma, 0.35)
		sfx.play("juhu")
	sfx.play("whoosh")
	sfx.play("thud")
	for i in eco.lv.extra:
		var side: float = (1.0 if i % 2 == 0 else -1.0) * (1.0 + i / 2)
		var c := _spawn("extra", 4.0 + (i / 2) * 1.6, clampf(side * 1.9 * eco.radius(), -11.0, 11.0))
		c.offset = clampf(side * 1.5, -6.0, 6.0)
		c.linear_velocity = Vector3(0, 0, -v * randf_range(1.05, 1.2))
	hud.hint("A / D lenken   ·   LEERTASTE hüpfen   ·   1–6 aufrüsten" if not hud.is_touch else "Links / rechts drücken zum Lenken")

func hop() -> void:
	if state == St.ROLL and is_instance_valid(lead) and lead.hop():
		sfx.play("whoosh", -4.0, 1.4)

func buy(id: String) -> void:
	if state in [St.END, St.WALK, St.DRESS] or not eco.buy(id):
		return
	sfx.play("buy")
	hud.refresh(eco)
	if state == St.READY:         # neuer Laib sofort sichtbar
		var keep := charge
		_remove(lead)
		_ready_roll()
		charge = keep

func _rausch() -> void:
	rausch_t = 4.0
	rausch_count += 1
	next_rausch = combo + 25 + 8 * eco.lv.extra
	lead.rausch = true
	lead.hp = minf(lead.hp + 0.15, 1.0)
	pop("KÄSERAUSCH!", lead.global_position + Vector3(0, 4 + lead.r, -6), Color("ff9a2e"), 2.2)
	sfx.play("juhu", 3.0)
	sfx.play("rakete", -2.0)
	sfx.music_pitch = 1.12
	trauma = maxf(trauma, 0.5)

func _on_smash(c: Cheese, o: Track.Obj) -> void:
	var pos := o.pos + Vector3.UP * 1.2
	var mine := c.role != "helper"
	if o.kind == "gate":
		sfx.play("gate")
		pop("WERT x1,4", pos + Vector3.UP * 3, Color("ff8fb3"), 1.6)
		trauma = maxf(trauma, 0.3)
		return
	if mine:
		combo += 1
		combo_t = 1.6
		best_combo = maxi(best_combo, combo)
		if state == St.ROLL and combo >= next_rausch:
			_rausch()
		if combo == 100 and not _rained:
			_rained = true
			secrets.cow_rain(func() -> Vector3: return lead.global_position if is_instance_valid(lead) else hero.position)
			hud.talk("Wetterbericht", "Heute: heiter bis wiederkäuend.")
			find_secret("kuhregen")
	smashed_total += 1
	var v := eco.smash(Track.SMASH[o.kind], combo if mine else 0) * (1.0 if mine else Economy.HELPER_SHARE)
	if o.gold:
		v = eco.smash(60.0, combo) + eco.sale(1.0, 0)
		pop("GOLDENE KUH! +" + Economy.fmt(v), pos + Vector3.UP * 3, Color("ffd21e"), 2.0)
		sfx.play("fanfare", 2.0)
	eco.earn(v)
	roll_money += v if mine else 0.0
	var dir := c.linear_velocity.normalized()
	var visible_hit := mine or (is_instance_valid(lead) and lead.global_position.distance_to(o.pos) < 60)
	match o.kind:
		"coin":
			o.alive = false
			o.node.visible = false
			if visible_hit: sfx.play("coin", -3.0, 1.0 + mini(combo, 20) * 0.03)
		"cow":
			track.launch(o, dir * c.linear_velocity.length() * 1.15 + Vector3(randf_range(-6, 6), 13, 0))
			if visible_hit:
				sfx.play("moo", 0.0, randf_range(0.85, 1.2))
				sfx.play("thud")
		"tree":
			track.fell(o, Vector3(dir.x, 0, dir.z).normalized())
			burst(pos, Color("43995a"), 14)
			if visible_hit: sfx.play("smash", 0.0, 0.7)
		_:
			o.alive = false
			o.node.visible = false
			burst(pos, {"fence": Color("c98d52"), "hay": Color("e8c04a"), "can": Color("cfd6de"), "rock": Color("8b8f98")}[o.kind], 12)
			if visible_hit: sfx.play("smash", 0.0, {"fence": 1.1, "hay": 0.8, "can": 1.6, "rock": 0.6}[o.kind])
	if c.role == "lead" and o.kind != "coin":
		hero.wobble = 0.3
		trauma = minf(trauma + (0.4 if o.kind in ["rock", "tree", "cow"] else 0.2), 0.8)
		if o.kind in ["rock", "cow"]:
			hit_stop(0.05)
	if visible_hit and not o.gold and (c.role == "lead" or combo % 4 == 0) and (o.kind != "coin" or combo % 3 == 0):
		pop("+" + Economy.fmt(maxf(v, 1)), pos + Vector3(randf_range(-1, 1), 1, 0), Color("ffe26b"), 0.8 + minf(combo * 0.01, 0.5))

func _on_hurt(c: Cheese, amount: float, _o: Track.Obj) -> void:
	burst(c.global_position, Economy.SORTS[eco.lv.sort].col, 14)
	if c.role == "lead":
		combo = 0
		hero.wobble = 0.9
		trauma = minf(trauma + 0.35 + amount * 1.5, 1.0)
		sfx.play("thud", 4.0)
		sfx.play("aua", 0.0)
		hit_stop(0.07)
		pop("-%d %%" % ceili(amount * 100), c.global_position + Vector3.UP * 2, Color("ff6a5a"), 1.2)

func _on_land(c: Cheese, power: float) -> void:
	if c.role == "lead":
		hero.wobble = 0.5
		trauma = minf(trauma + power * 0.4, 0.8)
		sfx.play("thud", 2.0, 0.8)
		burst(c.global_position - Vector3.UP * c.r, Color("8fce69"), 10)
		if power > 0.7:
			var v := eco.smash(4.0 * power, combo)
			eco.earn(v)
			roll_money += v
			pop("FLUG +" + Economy.fmt(v), c.global_position + Vector3.UP * 3, Color("9fe8ff"), 1.2)

func _on_finish(c: Cheese) -> void:
	delivered += 1
	var v := eco.sale(c.hp, c.gates, 1.0 if c.role == "lead" else Economy.HELPER_SHARE)
	eco.earn(v)
	_stack()
	if c.role != "helper":
		roll_money += v
		sfx.play("cash", 0.0 if c.role == "lead" else -8.0)
		pop("+" + Economy.fmt(v), c.global_position + Vector3.UP * (3 + randf() * 2), Color("ffe26b"), 1.8 if c.role == "lead" else 1.0)
	if c.role == "lead" and state == St.ROLL:
		sfx.play("jodel")
		_end_roll("Makellos!" if c.hp > 0.99 else "%d %% heil angekommen" % roundi(c.hp * 100))
	else:
		var tw := c.create_tween()     # hängt am Laib, stirbt also mit ihm
		tw.tween_interval(1.2)
		tw.tween_callback(_remove.bind(c))

func _on_crumble(c: Cheese) -> void:
	burst(c.global_position, Economy.SORTS[eco.lv.sort].col, 40)
	burst(c.global_position, Economy.SORTS[eco.lv.sort].rind, 20)
	if c.role == "lead" and state == St.ROLL:
		c.visible = false
		c.visual.visible = false
		_thrown = true
		_fly = c.linear_velocity * 0.9 + Vector3(randf_range(-4, 4), 13, 0)
		_spin = 0.0
		sfx.play("schrei", 2.0)
		c.set_deferred("freeze", true)
		_end_roll(["Zerbröselt!", "Das war mal Käse.", "Autsch!", "Haltungsnote: 9,5", "Jetzt ist es Streukäse."].pick_random())
		result_t = 3.0
	else:
		_remove.call_deferred(c)

func _end_roll(text: String) -> void:
	state = St.RESULT
	hud.mode(state)
	result_t = 2.2
	rausch_t = 0.0
	hud.message(text, "+" + Economy.fmt(roll_money))
	hud.hint("LEERTASTE: sofort nach oben" if not hud.is_touch else "Tippen: sofort nach oben")

func _next_roll() -> void:
	for c in cheeses.duplicate():
		if c.role != "helper":
			_remove(c)
	_ready_roll()

func _stack() -> void:            # der Käseberg im Tal wächst mit
	if _pile >= 160:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var n := _pile % 44
	var layer := _pile / 44
	var ring := 1 if n < 8 else (2 if n < 22 else 3)
	var a: float = n * TAU / [8, 14, 22][ring - 1]
	mi.transform = Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3.ONE * 1.1), track.world(654.0, 0, 0.5 + layer * 1.05) + Vector3(cos(a), 0, sin(a)) * ring * 2.3)
	add_child(mi)
	_pile += 1

func _end_round() -> void:
	state = St.END
	Engine.time_scale = 1.0
	_stop_id += 1
	rausch_t = 0.0
	for c in cheeses:
		c.set_deferred("freeze", true)
		c.visible = false
		c.visual.visible = false
		if c.has_node("Maus"): c.get_node("Maus").visible = false
	_thrown = false
	hero.position = track.world(643.0, 0.0)
	hero.rotation = Vector3(0, PI, 0)
	hero.pose = "dance"
	var res := Profile.round_done(eco.earned)
	sfx.play("fanfare", 2.0)
	sfx.music("alm")
	sfx.music_pitch = 1.0
	hud.mode(state)
	hud.end(eco, res, {"rolls": rolls, "delivered": delivered, "smashed": smashed_total, "combo": best_combo})

# --- Eingabe --------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	_idle = 0.0 if not e is InputEventMouseMotion else _idle
	if e is InputEventScreenTouch:
		hud.set_touch()
		if e.pressed: touch[e.index] = {"start": e.position, "pos": e.position}
		else: touch.erase(e.index)
		return
	if e is InputEventScreenDrag:
		if touch.has(e.index):
			touch[e.index].pos = e.position
			if state == St.DRESS or touch[e.index].start.x > _width() * 0.5: _look(e.relative)
		return
	var real := e.device != InputEvent.DEVICE_ID_EMULATION
	if e is InputEventMouseMotion:
		if _drag and real: _look(e.relative)
		return
	if e is InputEventMouseButton:
		if e.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT] and real:
			_drag = e.pressed
		if e.button_index == MOUSE_BUTTON_WHEEL_UP: zoom = maxf(zoom - 0.5, 3.0)
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: zoom = minf(zoom + 0.5, 11.0)
	var press := false
	var release := false
	if e is InputEventKey and not e.echo:
		if e.pressed: _code(e.keycode)
		if e.keycode == KEY_SPACE:
			press = e.pressed
			release = not e.pressed
		elif e.pressed:
			match e.keycode:
				KEY_E, KEY_ENTER: interact()
				KEY_K: open_wardrobe()
				KEY_R:
					if state == St.WALK: walker.place(-2.0, 3.2)
				KEY_ESCAPE:
					if state == St.DRESS: wardrobe.close()
				KEY_F3: hud.debug.visible = not hud.debug.visible
				_:
					if e.keycode >= KEY_1 and e.keycode <= KEY_6: buy(Economy.UPS[e.keycode - KEY_1].id)
	elif e is InputEventJoypadButton:
		if e.button_index == JOY_BUTTON_A:
			press = e.pressed
			release = not e.pressed
		elif e.button_index == JOY_BUTTON_X and e.pressed: interact()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and state in [St.READY, St.RESULT]:
		press = e.pressed
		release = not e.pressed
	if press:
		match state:
			St.READY: charge = 0.0
			St.ROLL: hop()
			St.WALK: walker.jump()
			St.RESULT:
				if result_t < 2.4: _next_roll()
	elif release and state == St.READY and charge >= 0.0:
		launch(power())

func _press_jump() -> void:
	if state == St.WALK: walker.jump()
	else: hop()

func _look(d: Vector2) -> void:
	if state == St.DRESS:
		_dress_yaw += d.x * 0.012
		return
	yaw -= d.x * 0.005
	pitch = clampf(pitch - d.y * 0.004, -1.2, 0.35)
	_auto_cam = 2.0

func _code(k: Key) -> void:
	_konami = _konami + 1 if k == KONAMI[_konami] else (1 if k == KONAMI[0] else 0)
	if _konami == KONAMI.size():
		_konami = 0
		hero.head_scale(2.3)
		hud.talk("Dein Kopf", "Ich fühle mich plötzlich so ... bedeutend.")
		sfx.play("quak", 3.0, 0.6)
		find_secret("konami")

func power() -> float:            # pendelt 0 -> 1 -> 0
	return 1.0 - absf(fposmod(charge * 1.25, 2.0) - 1.0)

func _width() -> float:
	return get_viewport().get_visible_rect().size.x

func _stick() -> Vector2:
	var v := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if v.length() < 0.2: v = Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1
	return v

func _steer_input() -> float:
	if bot:
		var look := lead.s + 7.0 + lead.linear_velocity.length() * 0.3
		return clampf((track.line_at(look) + sin(_t * 0.9) * 2.2 - lead.lat) * 0.2, -1, 1)
	var x := _stick().x
	for f in touch.values():
		x += -1.0 if f.pos.x < _width() * 0.5 else 1.0
	return clampf(x, -1, 1)

func _walk_input() -> void:
	var v := _stick()
	for f in touch.values():
		if f.start.x <= _width() * 0.5:
			v += ((f.pos - f.start) / 70.0).limit_length(1.0)
	v = v.limit_length(1.0)
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if j.length() > 0.2: _look(j * 9.0)
	walker.move = v.rotated(-yaw)
	walker.sprint = Input.is_key_pressed(KEY_SHIFT) or Input.is_joy_button_pressed(0, JOY_BUTTON_RIGHT_SHOULDER) or (hud.is_touch and v.length() > 0.95)
	walker.slide = Input.is_physical_key_pressed(KEY_C) or Input.is_joy_button_pressed(0, JOY_BUTTON_B)
	if v.length() > 0.1:
		_idle = 0.0
		hud.title(false)

# --- Takt -----------------------------------------------------------------

func _physics_process(dt: float) -> void:
	_t += dt
	if state == St.WALK:
		_walk_input()
		_find_near()
		_idle += dt
		if _idle > 25.0 and _idle - dt <= 25.0:
			sfx.play("schnarch", 2.0)
			hud.talk("Du", "Zzzzz ... noch fünf Minuten ... und ein Käsebrot ...")
			find_secret("schlaf")
		return
	if state in [St.END, St.DRESS]:
		return
	if started:
		time_left -= dt
		if time_left <= 0.0:
			time_left = 0.0
			_end_round()
			return
		if eco.lv.helper > 0:
			helper_t += dt
			if helper_t >= eco.helper_interval(eco.lv.helper):
				helper_t = 0.0
				var c := _spawn("helper", 2.0, randf_range(5.0, 9.0) * (1 if randf() < 0.5 else -1))
				c.offset = randf_range(-3.0, 3.0)
				c.linear_velocity = Vector3(0, 0, -12)
		while _overtaken < Profile.RIVALS.size() and eco.earned > Profile.RIVALS[_overtaken][1]:
			hud.toast("Platz %d! Du hast %s überholt" % [Profile.RIVALS.size() - _overtaken, Profile.RIVALS[_overtaken][0]])
			sfx.play("fanfare", -4.0)
			_overtaken += 1
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
		next_rausch = 25 + 8 * eco.lv.extra
	match state:
		St.READY:
			if charge >= 0.0:
				charge += dt
			if bot:
				_bot_shop()
				launch(0.85)
		St.ROLL:
			lead.steer = _steer_input()
			rausch_t -= dt
			lead.rausch = rausch_t > 0.0
			if rausch_t <= 0.0: sfx.music_pitch = 1.0
			if lead.linear_velocity.length() > 39.17 and not _timed:    # 141 km/h
				_timed = true
				hud.flash()
				rausch_t = maxf(rausch_t, 3.0)
				sfx.play("rakete", 3.0)
				hud.talk("Doktor Brause", "Großer Gouda! Wir sind drei Sekunden in der Zukunft! Es ... es ist genau wie jetzt!")
				find_secret("zeit")
			if bot and lead.grounded and randf() < 0.002: hop()
		St.RESULT:
			result_t -= dt
			if _thrown:
				_throw(dt)
			if result_t <= 0.0:
				_next_roll()

func _throw(dt: float) -> void:
	_fly.y -= 20.0 * dt
	hero.position += _fly * dt
	var g := track.height(-hero.position.z, hero.position.x - Track.cx(-hero.position.z))
	if hero.position.y < g:
		hero.position.y = g
		if _fly.y < -7.0:
			_fly.y *= -0.45
			sfx.play("thud", 2.0, 1.2)
			sfx.play("aua")
			burst(hero.position, Color("8fce69"), 12)
			trauma = maxf(trauma, 0.4)
		else:
			_fly = Vector3(_fly.x, 0, _fly.z).move_toward(Vector3.ZERO, 16.0 * dt)
			hero.pose = "slide" if _fly.length() > 2.0 else "lie"
			_spin = 0.0
			return
	hero.pose = "fly"
	_spin -= dt * 9.0

func _bot_shop() -> void:         # kauft immer das Billigste
	while true:
		var best := ""
		for u in Economy.UPS:
			if eco.can_buy(u.id) and (best == "" or eco.cost(u.id) < eco.cost(best)):
				best = u.id
		if best == "" or state != St.READY:
			return
		buy(best)

func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)
	trauma = maxf(trauma - 1.5 * real, 0.0)
	_place_hero(dt)
	for c in cheeses:
		if c.role == "helper":
			var m: Node3D = c.get_node("Maus")
			m.global_transform = Transform3D(Basis(Vector3.UP, atan2(-c.dir.x, -c.dir.z)).scaled(Vector3.ONE * (1.0 + absf(sin(_t * 14.0)) * 0.1)), c.get_global_transform_interpolated().origin + c.up * c.r)
	_camera(minf(real * 7.0, 1.0))
	var sp := lead.linear_velocity.length() if is_instance_valid(lead) and state in [St.ROLL, St.RESULT] and not _thrown else 0.0
	sfx.set_roll(sp if sp > 0.0 and lead.grounded else 0.0, lead.r if is_instance_valid(lead) else 1.0)
	_trail.emitting = state == St.ROLL and rausch_t > 0.0
	if _trail.emitting:
		_trail.position = lead.get_global_transform_interpolated().origin + Vector3(0, -lead.r * 0.6, 0.5)
	hud.tick(self, sp)

func _place_hero(dt: float) -> void:
	match state:
		St.WALK:
			hero.position = walker.get_global_transform_interpolated().origin
			hero.rotation = Vector3(0, atan2(-walker.face.x, -walker.face.z), 0)
			var sp := Vector2(walker.velocity.x, walker.velocity.z).length()
			hero.speed = sp
			if walker.lifted > 0.0: hero.pose = "fly"
			elif not walker.is_on_floor() and walker.velocity.y > -30.0 and absf(walker.velocity.y) > 2.5: hero.pose = "air"
			elif walker.slide and sp > 1.0: hero.pose = "slide"
			elif sp > 0.5: hero.pose = "run"
			elif _idle > 25.0: hero.pose = "sleep"
			else: hero.pose = "dance" if secrets.disco_t > 0.0 else "idle"
		St.DRESS:
			hero.position = track.world(7.5, -1.5)
			hero.rotation = Vector3(0, PI - 0.35 + _dress_yaw, 0)
			if hero.pose != "dance": hero.pose = "idle"
		St.READY:
			hero.position = track.world(-lead.r - 0.75, 0.0)
			hero.rotation = Vector3.ZERO
			hero.pose = "push"
			hero.speed = 5.0 if charge >= 0.0 else 0.0
		St.ROLL, St.RESULT:
			if _thrown:
				hero.rotation = Vector3(_spin, atan2(-_fly.x, -_fly.z), 0)
				return
			_hop_in = minf(_hop_in + dt * 2.8, 1.0)
			var p := lead.get_global_transform_interpolated().origin
			var top := p + lead.up * lead.r * 0.97
			hero.position = top if _hop_in >= 1.0 else _hero_from.lerp(top, _hop_in) + Vector3.UP * sin(_hop_in * PI) * 1.6
			hero.rotation = Vector3(0, atan2(-lead.dir.x, -lead.dir.z), 0)
			hero.lean = lead.steer * 0.5
			hero.speed = lead.linear_velocity.length()
			if _hop_in < 1.0: hero.pose = "air"
			elif state == St.RESULT: hero.pose = "dance"
			else: hero.pose = "ride" if lead.grounded else "air"

func _camera(k: float) -> void:
	var p := Vector3.ZERO
	match state:
		St.WALK:
			p = hero.position + Vector3(0, 1.5, 0)
			_auto_cam -= get_process_delta_time()
			if _auto_cam < 0.0 and hero.speed > 2.0:
				var want_yaw := atan2(-walker.face.x, -walker.face.z)
				if absf(angle_difference(yaw, want_yaw)) < 2.4:
					yaw = lerp_angle(yaw, want_yaw, get_process_delta_time() * 1.3)
			var b := Basis.from_euler(Vector3(pitch, yaw, 0))
			var c := p + b * Vector3(0.0, 0.3, zoom)
			c.y = maxf(c.y, track.height(-c.z, c.x - Track.cx(-c.z)) + 0.5)
			cam.position = c if cam.position.distance_to(c) > 25.0 else cam.position.lerp(c, minf(k * 2.5, 1.0))
			cam.look_at(p)
			cam.fov = lerpf(cam.fov, 64.0 + hero.speed * 0.6, k)
			track.clear_view(cam.position)
			return
		St.DRESS:
			p = hero.position
			cam.position = cam.position.lerp(p + Vector3(-1.0, 1.5, 3.9), k)
			cam.look_at(cam.position + Vector3(0.0, -0.1, -1.0))
			cam.fov = lerpf(cam.fov, 52.0, k)
			return
		St.END:
			var a := _t * 0.25
			p = hero.position + Vector3(0, 1.4, 0)
			cam.position = p + Vector3(sin(a) * 1.5 - 1.5, 0.6, 5.2)
			cam.look_at(p + Vector3(-1.7, 0, 0))
			cam.fov = 55
			return
	if not is_instance_valid(lead):
		return
	p = hero.position if _thrown else lead.get_global_transform_interpolated().origin
	var r := lead.r
	var s := -p.z
	var speed := lead.linear_velocity.length()
	var back := 7.0 + r * 3.4 + speed * 0.08
	var want := p + Vector3(Track.dcx(s) * back * 0.6, 4.6 + r * 2.3, back)
	if state == St.READY:
		want = p + Vector3(2.6 + r, 2.6 + r * 1.4, 6.0 + r * 3.0)
	var mid := Track.cx(-want.z)
	want.x = clampf(want.x, mid - 17.0, mid + 17.0)
	want.y = maxf(want.y, track.height(-want.z, want.x - mid) + 2.0)
	if cam.position.distance_to(want) > 60.0:
		k = 1.0
	cam.position = Vector3(lerpf(cam.position.x, want.x, k), lerpf(cam.position.y, want.y, k), lerpf(cam.position.z, want.z, minf(k * 2.2, 1.0)))
	track.clear_view(cam.position)
	cam.look_at(p + Vector3.UP if _thrown else track.world(s + 14.0, lerpf(0.0, p.x - Track.cx(s), 0.75), 1.0 + r * 0.5))
	var sh := trauma * trauma
	var t := Time.get_ticks_msec() * 0.03
	cam.h_offset = sin(t * 1.7) * sh * 0.8
	cam.v_offset = sin(t * 2.3) * sh * 0.6
	cam.rotate_object_local(Vector3.BACK, sin(t * 1.1) * sh * 0.05)
	cam.fov = lerpf(cam.fov, 66.0 + clampf(speed - 12.0, 0.0, 35.0) * 0.75 + (8.0 if rausch_t > 0.0 else 0.0), k * 0.4)

# --- Effekte --------------------------------------------------------------

func burst(pos: Vector3, col: Color, n: int) -> void:
	var p := _parts[_pi]
	_pi = (_pi + 1) % _parts.size()
	p.position = pos
	p.color = col
	p.amount = n
	p.restart()

func pop(text: String, pos: Vector3, col: Color, size := 1.0) -> void:
	var l := Label3D.new()
	l.text = text
	l.modulate = col
	l.outline_modulate = Color(0.15, 0.1, 0.05)
	l.outline_size = 16
	l.font_size = 72
	l.pixel_size = 0.017 * size
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	l.position = pos
	add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position", pos + Vector3(0, 3.5, -10), 0.9).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.35).set_delay(0.55)
	tw.tween_callback(l.queue_free)

func hit_stop(duration: float) -> void:
	if bot:
		return
	_stop_id += 1
	var id := _stop_id
	Engine.time_scale = 0.08
	await get_tree().create_timer(duration, true, false, true).timeout
	if id == _stop_id:
		Engine.time_scale = 1.0
