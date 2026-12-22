extends Node3D
## Rundenablauf: anschieben -> rollen -> verkaufen -> aufrüsten, 5 Minuten lang.

enum St { READY, ROLL, RESULT, END }
const SAVE := "user://bestenliste.json"

var eco := Economy.new()
var track := Track.new()
var hud := Hud.new()
var sfx := Sfx.new()
var cam := Camera3D.new()
var state := St.READY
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
var rolls := 0
var delivered := 0
var smashed_total := 0
var helper_t := 0.0
var trauma := 0.0
var bot := false              # Testmodus: spielt sich selbst
var save_scores := true
var touch := {}
var _t := 0.0
var _pile := 0
var _parts: Array[CPUParticles3D] = []
var _pi := 0
var _stop_id := 0

func _ready() -> void:
	week = int((Time.get_unix_time_from_system() / 86400.0 + 3.0) / 7.0)   # Montag = neuer Berg
	_world()
	track.setup(week)
	add_child(track)
	add_child(sfx)
	sfx.muted = DisplayServer.get_name() == "headless"
	add_child(hud)
	hud.bought.connect(buy)
	hud.jump.connect(hop)
	hud.restart.connect(func() -> void: get_tree().reload_current_scene())
	cam.fov = 70
	cam.far = 420
	cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.current = true
	var bm := BoxMesh.new()
	bm.size = Vector3.ONE * 0.35
	bm.material = Meshes.mat()
	for i in 12:
		var p := CPUParticles3D.new()
		p.mesh = bm
		p.emitting = false
		p.one_shot = true
		p.explosiveness = 1.0
		p.lifetime = 0.9
		p.direction = Vector3(0, 0.7, -1)
		p.spread = 55
		p.initial_velocity_min = 7
		p.initial_velocity_max = 19
		p.gravity = Vector3(0, -22, 0)
		p.angular_velocity_min = -400
		p.angular_velocity_max = 400
		p.scale_amount_min = 0.5
		p.scale_amount_max = 1.5
		p.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		add_child(p)
		_parts.append(p)
	_ready_roll()
	_camera(1.0)
	hud.refresh(eco)

func _world() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 0.6
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 75
	add_child(sun)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("4f9be0")
	sky.sky_horizon_color = Color("d3ebf7")
	sky.ground_horizon_color = Color("d3ebf7")
	sky.ground_bottom_color = Color("a8cfe0")
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("cfe3ff")
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_light_color = Color("cfe6f3")
	env.fog_density = 0.0028
	env.fog_sky_affect = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

# --- Ablauf ---------------------------------------------------------------

func _ready_roll() -> void:
	state = St.READY
	mesh = Meshes.cheese(Economy.SORTS[eco.lv.sort])
	lead = _spawn("lead", 0.0, 0.0)
	lead.freeze = true
	charge = -1.0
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
	rolls += 1
	roll_money = 0.0
	combo = 0
	charge = -1.0
	track.revive()
	lead.freeze = false
	var v: float = 8.0 + power * (10.0 + eco.lv.speed)
	lead.linear_velocity = Vector3(0, 0, -v)
	var perfect := power > 0.88
	if perfect:
		pop("PERFEKT!", lead.global_position + Vector3.UP * 3, Color("7dff8a"), 1.4)
		trauma = maxf(trauma, 0.35)
	sfx.play("whoosh")
	sfx.play("thud")
	for i in eco.lv.extra:
		var side: float = (1.0 if i % 2 == 0 else -1.0) * (1.0 + i / 2)
		var c := _spawn("extra", 0.5 + (i % 3), clampf(side * 1.9 * eco.radius(), -11.0, 11.0))
		c.offset = clampf(side * 1.5, -6.0, 6.0)
		c.linear_velocity = Vector3(0, 0, -v * randf_range(0.8, 1.0))
	hud.hint("A / D lenken   ·   LEERTASTE hüpfen   ·   1–6 aufrüsten" if not hud.is_touch else "Links / rechts drücken zum Lenken")

func hop() -> void:
	if state == St.ROLL and is_instance_valid(lead) and lead.hop():
		sfx.play("whoosh", -4.0, 1.4)

func buy(id: String) -> void:
	if state == St.END or not eco.buy(id):
		return
	sfx.play("buy")
	hud.refresh(eco)
	if state == St.READY:         # neuer Laib sofort sichtbar
		var keep := charge
		_remove(lead)
		_ready_roll()
		charge = keep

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
	smashed_total += 1
	var v := eco.smash(Track.SMASH[o.kind], combo if mine else 0) * (1.0 if mine else Economy.HELPER_SHARE)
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
		trauma = minf(trauma + (0.4 if o.kind in ["rock", "tree", "cow"] else 0.2), 0.8)
		if o.kind in ["rock", "cow"]:
			hit_stop(0.05)
	if visible_hit and (o.kind != "coin" or combo % 3 == 0):
		pop("+" + Economy.fmt(maxf(v, 1)), pos + Vector3(randf_range(-1, 1), 1, 0), Color("ffe26b"), 0.8 + minf(combo * 0.02, 0.6))

func _on_hurt(c: Cheese, amount: float, _o: Track.Obj) -> void:
	burst(c.global_position, Economy.SORTS[eco.lv.sort].col, 14)
	if c.role == "lead":
		combo = 0
		trauma = minf(trauma + 0.35 + amount * 1.5, 1.0)
		sfx.play("thud", 4.0)
		hit_stop(0.07)
		pop("-%d %%" % ceili(amount * 100), c.global_position + Vector3.UP * 2, Color("ff6a5a"), 1.2)

func _on_land(c: Cheese, power: float) -> void:
	if c.role == "lead":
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
		_end_roll("%d %% heil angekommen" % roundi(c.hp * 100))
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
		c.set_deferred("freeze", true)
		_end_roll("Zerbröselt!")
	else:
		_remove.call_deferred(c)

func _end_roll(text: String) -> void:
	state = St.RESULT
	result_t = 2.0
	hud.message(text, "+" + Economy.fmt(roll_money))
	hud.hint("LEERTASTE: sofort nach oben" if not hud.is_touch else "Tippen: sofort nach oben")

func _next_roll() -> void:
	for c in cheeses.duplicate():
		if c.role != "helper":
			_remove(c)
	_ready_roll()

func _stack() -> void:            # der Käseberg im Tal wächst mit
	if _pile >= 220:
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
	for c in cheeses:
		c.set_deferred("freeze", true)
	var list := _scores()
	var mark := -1
	if save_scores:
		var e := {"score": eco.earned, "week": week, "date": Time.get_date_string_from_system()}
		list.append(e)
		list.sort_custom(func(a, b): return a.score > b.score)
		mark = list.find(e)
		var f := FileAccess.open(SAVE, FileAccess.WRITE)
		if f:
			f.store_string(JSON.stringify(list.slice(0, 50)))
	sfx.play("gate")
	hud.end(eco, list, mark, {"rolls": rolls, "delivered": delivered, "smashed": smashed_total, "combo": best_combo})

func _scores() -> Array:
	if not FileAccess.file_exists(SAVE):
		return []
	var d = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	return d.filter(func(e): return e is Dictionary and int(e.get("week", 0)) == week) if d is Array else []

# --- Eingabe --------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventScreenTouch:
		hud.set_touch()
		if e.pressed: touch[e.index] = e.position.x
		else: touch.erase(e.index)
		return
	if e is InputEventScreenDrag:
		touch[e.index] = e.position.x
		return
	var press := false
	var release := false
	if e is InputEventKey and not e.echo:
		if e.keycode == KEY_SPACE:
			press = e.pressed
			release = not e.pressed
		elif e.pressed and e.keycode >= KEY_1 and e.keycode <= KEY_6:
			buy(Economy.UPS[e.keycode - KEY_1].id)
		elif e.pressed and e.keycode == KEY_F3:
			hud.debug.visible = not hud.debug.visible
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		press = e.pressed
		release = not e.pressed
	if press:
		match state:
			St.READY: charge = 0.0
			St.ROLL:
				if e is InputEventKey: hop()
			St.RESULT: _next_roll()
	elif release and state == St.READY and charge >= 0.0:
		launch(power())

func power() -> float:            # pendelt 0 -> 1 -> 0
	return 1.0 - absf(fposmod(charge * 1.25, 2.0) - 1.0)

func _steer_input() -> float:
	if bot:
		var look := lead.s + 7.0 + lead.linear_velocity.length() * 0.3
		return clampf((track.line_at(look) + sin(_t * 0.9) * 2.2 - lead.lat) * 0.2, -1, 1)
	var x := 0.0
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): x += 1
	for px: float in touch.values():
		x += -1.0 if px < get_viewport().get_visible_rect().size.x * 0.5 else 1.0
	return clampf(x, -1, 1)

# --- Takt -----------------------------------------------------------------

func _physics_process(dt: float) -> void:
	_t += dt
	if state == St.END:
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
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
	match state:
		St.READY:
			if charge >= 0.0:
				charge += dt
			if bot:
				_bot_shop()
				launch(0.85)
		St.ROLL:
			lead.steer = _steer_input()
			if bot and lead.grounded and randf() < 0.002: hop()
		St.RESULT:
			result_t -= dt
			if result_t <= 0.0:
				_next_roll()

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
	_camera(minf(real * 7.0, 1.0))
	var sp := lead.linear_velocity.length() if is_instance_valid(lead) and state != St.READY else 0.0
	sfx.set_roll(sp if is_instance_valid(lead) and lead.grounded and state != St.END else 0.0, lead.r if is_instance_valid(lead) else 1.0)
	hud.tick(self, sp)

func _camera(k: float) -> void:
	if not is_instance_valid(lead):
		return
	var p := lead.get_global_transform_interpolated().origin
	var s := -p.z
	var speed := lead.linear_velocity.length()
	var back := 6.5 + lead.r * 3.2 + speed * 0.08
	var want := p + Vector3(-Track.dcx(s) * -back * 0.6, 4.0 + lead.r * 2.1, back)
	var mid := Track.cx(-want.z)
	want.x = clampf(want.x, mid - 17.0, mid + 17.0)
	want.y = maxf(want.y, track.height(-want.z, want.x - Track.cx(-want.z)) + 2.0)
	if cam.position.distance_to(want) > 60.0:
		k = 1.0
	cam.position = Vector3(lerpf(cam.position.x, want.x, k), lerpf(cam.position.y, want.y, k), lerpf(cam.position.z, want.z, minf(k * 2.2, 1.0)))
	var look := track.world(s + 14.0, lerpf(0.0, p.x - Track.cx(s), 0.75), 1.0 + lead.r * 0.5)
	track.clear_view(cam.position)
	cam.look_at(look)
	var sh := trauma * trauma
	var t := Time.get_ticks_msec() * 0.03
	cam.h_offset = sin(t * 1.7) * sh * 0.8
	cam.v_offset = sin(t * 2.3) * sh * 0.6
	cam.rotate_object_local(Vector3.BACK, sin(t * 1.1) * sh * 0.05)
	cam.fov = lerpf(cam.fov, 66.0 + clampf(speed - 12.0, 0.0, 35.0) * 0.75, k * 0.4)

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
