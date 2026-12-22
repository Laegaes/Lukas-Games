extends Node3D
## Ablauf: frei herumlaufen -> anschieben -> auf dem Käse reiten -> verkaufen -> aufrüsten. Es gibt keine Uhr: Jeder fährt, wann er will.

enum St { READY, ROLL, RESULT, END, WALK, DRESS, CASINO, MENU, BAU }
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
var panels := Panels.new()
var roulette := Roulette.new()
var party := Party.new()
var riders := Riders.new()     # die KI-Fahrer
var guide := Guide.new()
var _feat_in := 1.0
var empire := EmpireView.new()
var hand := Handwork.new()     # Melken, Schleppen, Rühren, Pressen
var works := Works.new()       # Maschinen und Fließbänder
var hof := Hof.new()           # Besuch, Bauschild, Begrüßung
var dinge := Hofdinge.new()    # Hütte, Stationen, Shop, Deko
var bauen := Bauen.new()       # Bauhammer: hinstellen, verschieben, verkaufen
var geschichte := Geschichte.new()   # Szenen, Post, Ziel, Käsefest
var _new_building := ""
var _glide := 1.0             # < 1: die Kamera fährt weich in den Baumodus oder heraus
var _glide_from := Transform3D()
var state := St.WALK
var cargo := 0.0              # Käse auf dieser Fahrt
var _bot_t := 0.0
var _cows: Array[Kuh] = []
const MOST_COWS := 23
var _props_key := []          # Stand des Hofs beim letzten _farm_props()
var _leben: Hofleben
var _pile_up: MultiMeshInstance3D       # Käselager auf dem Hof, 21 Laibe in einem Zug gezeichnet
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
var trauma := 0.0
var bot := false              # Testmodus: spielt sich selbst
var touch := {}               # Finger -> {start, pos}
var yaw := 0.0
var pitch := -0.28
var zoom := 5.6
var _t := 0.0
var _pile := 0
var _berge := {}               # Käseberg im Tal: je Laib und Rinde ein MultiMesh
var fx: Effekte                # Splitter, Staub, Konfetti
var _boost_t := 0.0            # so lange lodert die Turboflamme noch
var _stop_id := 0
var _hop_in := 0.0            # Sprung auf den Käse, 0..1
var _hero_from := Vector3.ZERO
var _fly := Vector3.ZERO      # Geschwindigkeit beim Sturz
var _thrown := false
var _spin := 0.0
var _drag := false
var _auto_cam := 0.0
var _intro := 0.0             # ganz am Anfang: erst Blick auf den Shop, dann Schwenk zur Kuh. Wer sich rührt, übernimmt
var _idle := 0.0
var _konami := 0
var _near: Dictionary = {}
var _cow: Track.Obj = null
var _rained := false
var _timed := false
var _mouse_mesh: ArrayMesh
var _dress_yaw := 0.0
var _dress := Transform3D.IDENTITY     # Anprobe vor dem Schrank, siehe Hofdinge
var _step := 0
var _trail: CPUParticles3D
var shiny := false            # dieser Laib glitzert
var sale := 0.0               # Wert des gerade verkauften Laibs, setzbar beim Roulette
var _fire: Gradient
var spatzen := Spatzen.new()
var stimmung := Stimmung.new()   # Licht, Himmel, Luft
var _infected_cd := 0.0
var ride := ""                # Besonderheit dieser Fahrt, siehe Rides
var _last_ride := ""
var _fuse := 0.0              # Bombenkäse
var _race := 0                # Wettrennen: 0 läuft, 1 gewonnen, -1 verloren
var _count := 0               # Torlauf: getroffene Tore, Vielfraß: Bissen
var _ava := 0.0               # Käselawine: so weit ist sie (s)
var _ava_node: Node3D
var _sky := stimmung.sky
var _sun := stimmung.sun
var _env := stimmung.env
var _lamp: OmniLight3D
var _save_in := 15.0
var _shove_cd := 0.0
var _map_next := -1           # Berg des Gastgebers, wartet bis zum Ende der Fahrt
var _seen := 0                # letztes Bild in ms, erkennt einen schlafenden Tab
var _stride := 0.0

func _ready() -> void:
	var a := InputEventJoypadButton.new()      # Godot bestätigt Knöpfe sonst nur mit der Tastatur
	a.button_index = JOY_BUTTON_A
	a.device = -1
	if not InputMap.action_has_event("ui_accept", a): InputMap.action_add_event("ui_accept", a)
	Engine.time_scale = 1.0       # falls die Szene mitten in einer Zeitlupe neu geladen wurde
	Profile.write = Profile.write and not bot
	if Profile.write and not Profile.loaded: Net.restore(Profile.PATH)
	Profile.load_file()
	Settings.apply()
	week = int((Time.get_unix_time_from_system() / 86400.0 + 3.0) / 7.0)   # Montag = neuer Berg
	Maps.cur = Maps.cur if Net.on() else Profile.map
	eco.pay = Maps.m().pay
	while _step < Farm.STEPS.size() and Farm.sold >= Farm.STEPS[_step][1]: _step += 1
	Quests.fill()
	Bau.sync()                    # neues Spiel: Hütte, Kessel und Rampe stehen von Anfang an auch im Spielstand
	PhysicsServer3D.area_set_param(get_world_3d().space, PhysicsServer3D.AREA_PARAM_GRAVITY, Maps.m().grav)
	_world()
	track.setup(week)
	track.zoned.connect(_on_zone)
	track.dorf.funken.connect(func(p: Vector3, c: Color) -> void: burst(p, c, 34, "stern", 3.0))
	add_child(track)
	add_child(sfx)
	sfx.muted = DisplayServer.get_name() == "headless"
	Settings.wire(sfx)
	guide.track = track
	add_child(guide)
	walker.track = track
	walker.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_ON
	walker.jumped.connect(func() -> void: sfx.play("whoosh", -6.0, 1.3))
	add_child(walker)
	Net.watch_tab(_on_tab)
	secrets.setup(track, sfx, walker)
	secrets.say.connect(func(who: String, text: String) -> void: hud.talk(who, text))
	secrets.found.connect(find_secret)
	add_child(secrets)
	empire.setup(track)
	empire.walker = walker
	walker.collision_mask |= EmpireView.LAYER
	empire.sound.connect(func(id: String) -> void: sfx.play({"klopf": "hammer", "coin": "fertig", "fanfare": "etappe"}.get(id, id)))
	empire.build_asked.connect(build)
	add_child(empire)
	works.setup(track)
	works.sound.connect(func(id: String) -> void: sfx.play({"klopf": "hammer"}.get(id, id), -4.0))
	add_child(works)
	dinge.setup(self)
	add_child(dinge)
	hero.dress(Profile.look)
	add_child(hero)
	Figure.star = hero
	add_child(hud)
	hud.jump.connect(_press_jump)
	hud.use.connect(interact)
	hud.to_alm.connect(func() -> void:
		save_now()                    # sonst zählt die Zeit seit dem letzten Speichern doppelt
		get_tree().reload_current_scene())
	hud.dress.connect(open_wardrobe)
	hud.feats.connect(open_panel.bind("feats"))
	hud.options.connect(open_panel.bind("options"))
	hud.go.connect(func() -> void:
		if state == St.READY and charge > 0.2: launch(power()))
	hud.friends.connect(open_panel.bind("friends"))
	hud.shop.connect(open_panel.bind("shop"))
	hud.bau.connect(open_build)
	hud.add_child(wardrobe)
	hud.add_child(panels)
	_wire_extras()
	wardrobe.changed.connect(func(l: Dictionary) -> void:
		hero.dress(l)
		hero.pose = "dance")
	wardrobe.sound.connect(func(id: String) -> void: sfx.play(id))
	wardrobe.closed.connect(func() -> void:
		state = St.WALK
		hud.mode(state)
		walker.active = true
		_auto_cam = 0.0
		hero.dress(Profile.look)
		party.hello())
	cam.fov = 70
	cam.far = 480
	cam.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(cam)
	cam.current = true
	_effects()
	_mouse_mesh = Looks.mouse(false, true)
	mesh = Meshes.cheese(Economy.SORTS[0])
	riders.setup(self)
	add_child(riders)
	_farm_props()
	add_child(spatzen)
	spatzen.setup(track)
	Settings.grafik(self)
	hand.setup(self)
	add_child(hand)
	hof.setup(self)
	add_child(hof)
	panels.closed.connect(hof.cheer)
	bauen.setup(self)
	add_child(bauen)
	bauen.closed.connect(func() -> void:
		if state != St.BAU: return
		glide()
		touch.clear()
		_drag = false
		state = St.WALK
		hud.mode(state)
		walker.active = true
		_auto_cam = 2.0
		works.parade())
	geschichte.setup(self)
	add_child(geschichte)
	_start_walk()
	_place_hero(1.0)
	_camera(1.0)
	var warm := Vorwaermen.new()
	cam.add_child(warm)
	warm.setup([Meshes.mat(), track.dorf._mat, Meshes.mat("wind"), Teile.puls(), Skins.material(""), Skins.material("", true), Tiere.herde(), works._mat, works._loaf_mat, Effekte.stoff("wolke")])
	if not bot:
		var away := Time.get_unix_time_from_system() - Farm.stamp if Farm.stamp > 0.0 else 0.0
		var got := Farm.offline(Time.get_unix_time_from_system())
		if got[0] >= 1.0: hud.toast("Während du weg warst: %s Käse verkauft, +%s Taler" % [Economy.fmt(got[0]), Economy.fmt(got[1])])
		hof.welcome(away)

func _effects() -> void:
	fx = Effekte.new()
	add_child(fx)
	_trail = _particles(Effekte.netz("flamme"), 0.6)
	_trail.amount = 60
	_trail.direction = Vector3.UP
	_trail.spread = 35
	_trail.initial_velocity_min = 2
	_trail.initial_velocity_max = 6
	_trail.gravity = Vector3(0, 4, 0)
	var g := Gradient.new()
	g.set_color(0, Color("fff27a"))
	g.set_color(1, Color("d8260e"))
	g.add_point(0.3, Color("ff9a1e"))
	_trail.angular_velocity_min = -70
	_trail.angular_velocity_max = 70
	_fire = g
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
	stimmung.aufbauen()
	add_child(stimmung)
	_lamp = OmniLight3D.new()
	_lamp.omni_range = 34.0
	_lamp.light_energy = 3.0
	_lamp.light_color = Color("ffe0a0")
	_lamp.visible = false
	_lamp.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_lamp)
	_mood(0, false)

# --- Zu Fuß ---------------------------------------------------------------

func _start_walk() -> void:
	hud.title(Profile.rounds == 0 or Engine.get_process_frames() < 600)
	_to_alm()
	if Profile.rounds > 0: sfx.play("jodel", -4.0)

func _to_alm() -> void:
	if _map_next >= 0:
		var i := _map_next
		_map_next = -1
		change_map(i, false)
		return
	for c in cheeses.duplicate():
		if c.role != "helper": _remove(c)
	_thrown = false
	sale = 0.0
	cargo = 0.0
	Farm.away = 0.0
	combo = 0
	_set_ride("")
	sfx.music_pitch = 1.0
	sfx.music("alm")
	track.relay(week * 1000 + Profile.rounds)
	empire.visible = true
	works.visible = true
	dinge.visible = true
	mesh = Meshes.cheese(eco.sort_def())
	shiny = false
	lead = _spawn("lead", 0.0, 0.0)
	lead.position = start_point() + Vector3.UP * (lead.r + 0.05)
	lead.reset_physics_interpolation()
	lead.freeze = true
	state = St.WALK
	hud.mode(state)
	hud.message("")
	hud.prompt("")
	var free := Bau.spot("laterne", _lane() * 0.4, 4.5)      # Freunde stehen nebeneinander, und niemand in einem Gebäude
	walker.place(-free[1], free[0])
	walker.face = Vector3.FORWARD
	walker.active = true
	yaw = 0.55 if Farm.sold < 1.0 else 0.0      # beim ersten Mal schaut man gleich zur Kuh
	if Farm.sold < 1.0 and Profile.rounds == 0 and not bot: _intro = 4.0
	pitch = -0.28
	if Farm.sold >= Farm.GOAL and not Farm.won: _win()

## Hier steht der Käse, mit dem die Fahrt beginnt: auf der Käserampe
func start_point() -> Vector3:
	return hand.pos("ramp") if hand.g else track.world(Handwork.spot("ramp").x, Handwork.spot("ramp").y)

func _spot(k: String) -> Vector3:
	var p := Bau.point(k)
	return track.world(p.x, p.y)

## Bauhammer: ohne k das Baumenü, sonst gleich dieses Ding hinstellen (Kühe gehen auch ohne Hammer)
func open_build(k := "") -> void:
	if k == "":
		if Farm.has("hammer"): open_panel("bau")
	else: start_build(k)

## In den Baumodus: k hinstellen, "" = umsehen und umbauen
func start_build(k: String) -> void:
	if state not in [St.WALK, St.MENU] or not Farm.has("hammer") and k != "kuh": return
	if state == St.MENU: panels.close()
	if state != St.WALK: return            # der Käsomat dreht noch
	glide()
	touch.clear()
	_drag = false
	state = St.BAU
	hud.mode(state)
	walker.active = false
	hud.title(false)
	hud.prompt("")
	if k == "": bauen.look()
	else: bauen.start(k)

func glide() -> void:
	_glide = 0.0
	_glide_from = cam.global_transform

func _find_near() -> void:
	var p := walker.position
	_near = {}
	_cow = null
	if geschichte.fesselt():               # E und Leertaste blättern gerade im Gespräch
		hud.prompt("")
		return
	var all: Array = [
		{"pos": _spot("schrank"), "r": 3.0, "text": "Kleiderschrank öffnen", "go": open_wardrobe},
		{"pos": _spot("automat"), "r": 3.0, "text": "Käsomat: Skin ziehen (%d Shiny)" % Profile.shinies, "go": open_panel.bind("slot")},
		{"pos": _spot("karte"), "r": 3.0, "text": "Bergkarte: Berg wählen", "go": open_panel.bind("maps")}] + hand.spots() + secrets.spots + empire.spots() + hof.spots() + dinge.spots()
	if Farm.hands <= 0.0:                  # erst ablegen, dann fahren
		all.append({"pos": start_point(), "r": 3.4, "text": "Lieferfahrt mit %s Käse starten!" % Economy.fmt(minf(floorf(Farm.stock), Farm.load_max())) if Farm.stock >= 1.0 else "Käse anschieben", "go": start_round})
	var best := 1.0
	for sp in all:
		var d: float = p.distance_to(sp.pos) / sp.r
		if d < best:
			best = d
			_near = sp
	if _near.is_empty():
		for o: Track.Obj in track.near(maxf(-p.z, 0.0)):
			if o.kind == "cow" and o.alive and p.distance_to(o.pos) < 3.0:
				_near = {"text": "Kuh streicheln", "go": secrets.pet.bind(o)}
				break
	hud.prompt(_near.get("text", ""))

func interact() -> void:
	if state == St.RESULT:
		if Roulette.open_yet(): open_roulette()
		elif result_t < 5.0: _to_alm()
		return
	if state == St.ROLL:
		bail()
		return
	if state == St.WALK and not _near.is_empty():
		_idle = 0.0
		hud.title(false)
		if _near.has("rep"): hand.tap(_near.rep)
		elif hand.rest <= 0.0: (_near.go as Callable).call()

## Vor einem Gebäude gedrückt: ausbauen, oder hinstellen, wenn es noch nicht steht
func build(id: String) -> void:
	if empire.scene_t > 1.6: return            # erst zu Ende hämmern
	var i := Bau.first(id)
	if not i.is_empty() and Bau.up(i.uid):
		quest("up", 1)
		empire.built(id)
		trauma = 0.5
	elif i.is_empty() and Bau.can_buy(id): open_build(id)
	elif Bau.locked(id) != "": hud.talk("Baustellen-Beat", Bau.locked(id) + ". Vorschrift ist Vorschrift.")
	else:
		hud.talk("Baustellen-Beat", Empire.LIST[id].joke if Empire.maxed(id) else "Da fehlen noch %s Taler. Ich warte. Bezahlte Pause." % Farm.num(Empire.cost(id) - Farm.bank))

func open_wardrobe() -> void:
	if state != St.WALK:
		return
	state = St.DRESS
	hud.mode(state)
	walker.active = false
	_dress = dinge.anprobe()
	walker.place(-_dress.origin.z, _dress.origin.x - Track.cx(-_dress.origin.z))
	_dress_yaw = 0.0
	hud.title(false)
	hud.prompt("")
	wardrobe.open()

func find_secret(id: String) -> void:
	if not Profile.find(id):
		return
	sfx.play("geheim", 4.0)
	hud.secret(id)

## Lieferfahrt: Lager aufladen und los
func start_round() -> void:
	if state != St.WALK:
		return
	if Farm.stock < 1.0:
		hud.talk("Käse", "Das ist nur der Ausstellungskäse. Du brauchst eigenen: melken, rühren, pressen und hierher tragen.")
		sfx.play("quak")
		return
	cargo = Farm.take_load()
	Farm.away = cargo
	Net.send({"t": "go"})
	walker.active = false
	hud.title(false)
	hud.prompt("")
	if is_instance_valid(lead): _remove(lead)
	empire.visible = false
	works.visible = false
	dinge.visible = false
	sfx.music("fahrt")
	if Profile.rounds > 0: _roll_shiny()
	if Profile.rounds == Rides.WILD_FROM: hud.toast("Jetzt wird es wild: %d neue Fahrt-Arten!" % Rides.WILD.size())
	_set_ride(Rides.pick(_last_ride, Profile.rounds) if Profile.rounds > 0 else "")
	_ready_roll()

func _deliver(n: float, value: float) -> void:
	Farm.away = 0.0
	Farm.sell(n, value)
	roll_money += value
	delivered += 1
	quest("sold", n)
	quest("score", roll_money)
	if Profile.ride_done(roll_money): hud.toast("Neuer Rekord: %s Taler in einer Fahrt!" % Economy.fmt(roll_money))

# --- Fahrt ----------------------------------------------------------------

func _ready_roll() -> void:
	state = St.READY
	hud.mode(state)
	mesh = Meshes.cheese(eco.sort_def())
	lead = _spawn("lead", 0.0, _lane())
	lead.freeze = true
	charge = 0.0
	sale = 0.0
	hud.prompt("")
	_thrown = false
	hud.message("")
	hud.hint("LEERTASTE, wenn der Zeiger im GRÜNEN steht" if not hud.is_touch else "LOS drücken, wenn der Zeiger im GRÜNEN steht")

func _spawn(role: String, s: float, lat: float) -> Cheese:
	var c := Cheese.new()
	c.shiny = shiny and role == "lead"
	if role == "lead" and ride != "":
		c.grow = 1.7 if ride == "riese" else 1.0
		c.plow = ride == "riese"
		c.turbo = 1.35 if ride == "turbo" else 1.0
		c.feather = ride == "feder"
		if ride == "wachs": c.grow = 0.7
	if role == "rival":
		c.ghost = true
		c.turbo = 0.9
	c.setup(track, eco, role, mesh)
	if role == "lead" and ride == "glas":
		c.dmg = 1000.0
		c.visual.material_override = Skins.material("platin", true)
	if role == "rival":
		c.visual.material_override = Skins.material("lava")
		var f := Figure.new()
		f.name = "Reiter"
		f.dress(Looks.CHARS[5][3])
		f.top_level = true
		f.pose = "ride"
		c.add_child(f)
	if ride != "" and role == "lead" or role == "rival": c.trim(ride)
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

func _give_mouse(c: Cheese, model: Mesh) -> void:
	if true:
		var m := MeshInstance3D.new()
		m.name = "Maus"
		m.mesh = model
		m.top_level = true
		m.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		c.add_child(m)

func _remove(c: Cheese) -> void:
	cheeses.erase(c)
	c.queue_free()

func launch(power: float) -> void:
	if state != St.READY:
		return
	state = St.ROLL
	hud.mode(state)
	rolls += 1
	roll_money = 0.0
	combo = 0
	rausch_t = 0.0
	next_rausch = 25 + 8 * _wheels()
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
		quest("perfect", 1)
	sfx.play("whoosh")
	sfx.play("thud")
	_race = 0
	_count = 0
	_ava = -32.0
	_fuse = Track.FINISH / (eco.top_speed() * 0.72)
	if ride == "rennen":
		var rv := _spawn("rival", 3.0, _lane() + 4.0)
		rv.offset = 3.0
		rv.linear_velocity = Vector3(0, 0, -v)
	for i in _wheels():
		var side: float = (1.0 if i % 2 == 0 else -1.0) * (1.0 + i / 2)
		var c := _spawn("extra", 4.0 + (i / 2) * 1.6, clampf(side * 1.9 * eco.radius(), -11.0, 11.0))
		c.offset = clampf(side * 1.5, -6.0, 6.0)
		c.linear_velocity = Vector3(0, 0, -v * randf_range(1.05, 1.2))
	hud.hint("A / D lenken  ·  LEERTASTE hüpfen" if not hud.is_touch else "Links / rechts drücken zum Lenken")

func hop() -> void:
	if state == St.ROLL and is_instance_valid(lead) and lead.hop():
		sfx.play("whoosh", -4.0, 1.4)

func _rausch() -> void:
	rausch_t = 4.0
	rausch_count += 1
	quest("rausch", 1)
	Net.send({"t": "r"})
	next_rausch = combo + 25 + 8 * _wheels()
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
	var k := {"cow": 4.0 if ride == "stampede" else 1.0, "coin": {"muenzen": 8.0, "magnet": 3.0}.get(ride, 1.0)}
	if o.kind == "gate":
		quest("gate", 1)
		sfx.play("gate")
		c.bump(4.0)
		burst(pos + Vector3.UP * 3.0, Color("ff86a8"), 22, "konfetti")
		pop("WERT x1,4", pos + Vector3.UP * 3, Color("ff8fb3"), 1.6)
		trauma = maxf(trauma, 0.3)
		return
	if mine:
		combo += 1
		combo_t = 1.6
		best_combo = maxi(best_combo, combo)
		if combo % 5 == 0: quest("combo", combo)
		if o.kind in ["cow", "fence", "tree", "coin"]: quest(o.kind, 1)
		if o.kind == "cow" and c.role == "lead": Net.send({"t": "b", "p": Party._r(pos), "h": 0.1})
		if state == St.ROLL and combo >= next_rausch:
			_rausch()
		if combo == 100 and not _rained:
			_rained = true
			secrets.cow_rain(func() -> Vector3: return lead.global_position if is_instance_valid(lead) else hero.position)
			hud.talk("Wetterbericht", "Heute: heiter bis wiederkäuend.")
			find_secret("kuhregen")
	smashed_total += 1
	var v: float = eco.smash(Track.SMASH[o.kind], combo, cargo) * float(k.get(o.kind, 1.0)) if mine else 0.0
	if o.gold:
		v = eco.smash(60.0, combo, cargo) + eco.sale(maxf(cargo, 1.0), 1.0, 0) * 0.5
		pop("GOLDENE KUH! +" + Economy.fmt(v), pos + Vector3.UP * 3, Color("ffd21e"), 2.0)
		sfx.play("fanfare", 2.0)
	Farm.bank += v
	roll_money += v
	var dir := c.linear_velocity.normalized()
	var visible_hit := mine or hero.position.distance_to(o.pos) < 50.0
	match o.kind:
		"coin":
			o.alive = false
			o.node.visible = false
			if visible_hit: sfx.play("coin", -3.0, 1.0 + mini(combo, 20) * 0.03)
			if ride == "schmelz" and c.role == "lead": c.hp = minf(c.hp + 0.025, 1.0)
		"cow":
			track.launch(o, dir * c.linear_velocity.length() * 1.15 + Vector3(randf_range(-6, 6), 13, 0))
			burst(pos, Color("fbf6ea"), 8, "wolke")
			if visible_hit:
				sfx.play("moo", 0.0, randf_range(0.85, 1.2))
				sfx.play("thud")
		"tree":
			track.fell(o, Vector3(dir.x, 0, dir.z).normalized())
			burst(pos + Vector3.UP * 2.0, Color(Maps.m().leaf[1]), 18, "blatt")
			if visible_hit: sfx.play("smash", 0.0, 0.7)
		"ring":
			o.alive = false
			track.plopp(o)
			burst(pos, Color("ffd83d"), 24, "stern")
			sfx.play("gate", 0.0, 1.3)
			pop("KÄSERING!", pos + Vector3.UP * 2, Color("ffd83d"), 1.6)
		_:
			var info: Array = Props.INFO[o.kind]
			if info[2]:
				track.launch(o, dir * c.linear_velocity.length() * 1.15 + Vector3(randf_range(-7, 7), 12, 0))
			else:
				o.alive = false
				o.node.visible = false
			var art: String = info[3]
			var col := Color(info[0])
			if o.kind == "hay" and Maps.cur > 0: art = ["", "flocke", "tropfen", "stein"][Maps.cur]; col = Color(["", "ffffff", "ffcc40", "cfd6de"][Maps.cur])
			if o.kind == "pinguin": col = Color("7886a6")
			elif o.kind == "can": col = Color("fffdf4") * 1.25      # Milch
			burst(pos, col, 14, art)
			if Track.HARD.has(o.kind) and visible_hit: burst(pos, Color("ffd23a"), 10, "funke")
			if visible_hit:
				sfx.play("smash", 0.0, info[1])
				if o.kind in ["schaf", "pinguin", "alien"]: sfx.play({"schaf": "moo", "pinguin": "quak", "alien": "fieps"}[o.kind], -3.0, randf_range(1.4, 1.8))
			if o.grp > 0 and mine and track.objs.all(func(x: Track.Obj) -> bool: return x.grp != o.grp or not x.alive):
				var w := eco.smash(25.0, combo, cargo)
				Farm.bank += w
				roll_money += w
				sfx.play("fanfare", -2.0)
				pop("STRIKE! +" + Economy.fmt(w), pos + Vector3.UP * 3, Color("ffffff"), 1.8)
	if ride == "wachs" and c.role == "lead" and o.kind != "coin": _feed(c)
	if c.role == "lead" and o.kind != "coin":
		hero.wobble = 0.3
		var fest: bool = Track.HARD.has(o.kind) or o.kind == "cow"
		c.bump(2.6 if fest else 1.2)
		if fest: fx.knall(pos.lerp(c.global_position, 0.4) + Vector3.UP * 0.6, 2.4 + c.r)
		trauma = minf(trauma + (0.4 if Track.HARD.has(o.kind) or o.kind == "cow" else 0.2), 0.8)
		if Track.HARD.get(o.kind, 0) == 2 or o.kind == "cow":
			hit_stop(0.05)
	if visible_hit and not o.gold and (c.role == "lead" or combo % 4 == 0) and (o.kind != "coin" or combo % 3 == 0):
		pop("+" + Economy.fmt(maxf(v, 1)), pos + Vector3(randf_range(-1, 1), 1, 0), Color("ffe26b"), 0.8 + minf(combo * 0.01, 0.5))

func _on_hurt(c: Cheese, amount: float, _o: Track.Obj) -> void:
	burst(c.global_position, eco.sort_def().col, 14)
	c.bump(3.0 + minf(amount * 20.0, 5.0))
	if c.role == "lead":
		burst(c.global_position, eco.sort_def().col, 4, "ecke", 0.6 + amount)
		fx.knall(c.global_position + c.dir * c.r + Vector3.UP * 0.5, 2.2 + c.r * 1.3)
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
		var staub: Array = Effekte.STAUB[Maps.cur]
		burst(c.global_position - Vector3.UP * c.r * 0.8, Color(staub[0]), 9, "wolke", (0.45 + minf(power, 1.2) * 0.45) * c.r)
		burst(c.global_position - Vector3.UP * c.r * 0.8, Color(staub[2]), 12, staub[3])
		if power > 0.7:
			quest("flight", 1)
			var v := eco.smash(4.0 * power, combo, cargo) * (6.0 if ride == "feder" else 1.0)
			Farm.bank += v
			roll_money += v
			pop("FLUG +" + Economy.fmt(v), c.global_position + Vector3.UP * 3, Color("9fe8ff"), 1.2)

func _on_finish(c: Cheese) -> void:
	if c.role == "rival":
		if _race == 0:
			_race = -1
			hud.toast("Graf Gouda war schneller. Er wird es ewig erzählen.")
			sfx.play("quak", 2.0, 0.7)
		return
	_stack()
	if c.role == "lead" and state == St.ROLL:
		var v := eco.sale(cargo, c.hp, c.gates)
		if c.shiny: v *= 2.0
		if ride == "rennen" and _race == 0:
			_race = 1
			v *= Rides.LIST[ride][3]
			hud.toast("Graf Gouda geschlagen! Dreifacher Wert")
			sfx.play("fanfare")
		elif ride != "" and ride != "rennen": v *= _ride_value()
		_deliver(cargo, v)
		track.dorf.ankunft()
		fx.konfetti(track.world(Track.FINISH + 10.0, c.lat, 1.0))
		var tw := create_tween()                # die Marktleute werfen auch noch welches
		for i in 4: tw.tween_callback(func() -> void: burst(track.world(636.0 + (i / 2) * 13.0, -12.0 if i % 2 else 12.0, 3.0), Color(Effekte.BUNT[i]), 26, "konfetti", 1.3)).set_delay(0.35)
		fx.knall(c.global_position + Vector3.UP * (c.r + 0.5), 3.0 + c.r)
		c.bump(6.0)
		trauma = maxf(trauma, 0.35)
		sfx.play("cash")
		sfx.play("jodel")
		pop("+" + Economy.fmt(v), c.global_position + Vector3.UP * 4, Color("ffe26b"), 1.8)
		_end_roll("%s Käse verkauft!" % Economy.fmt(cargo))
		if c.shiny:
			Profile.shinies += 1
			hud.toast("SHINY geliefert! Doppelter Wert und +1 Shiny-Käse für den Käsomaten")
			sfx.play("geheim", 3.0)
		if not bot:
			sale = v
			result_t = 6.0
			if Roulette.open_yet(): hud.prompt("Ab ins Käsino: %s Taler auf Roulette setzen" % Economy.fmt(v))
			hud.hint("LEERTASTE: zurück zur Alm" if not hud.is_touch else "Tippen: zurück zur Alm")
	else:
		var tw := c.create_tween()     # hängt am Laib, stirbt also mit ihm
		tw.tween_interval(1.2)
		tw.tween_callback(_remove.bind(c))

func _on_crumble(c: Cheese) -> void:
	if c.role == "lead" and ride == "glas": burst(c.global_position, Color("c8f0ff"), 40, "kristall", 1.2)
	burst(c.global_position, eco.sort_def().col, 40, "krume", 1.0 + c.r * 0.3)
	burst(c.global_position, eco.sort_def().col, 14, "ecke", 1.0 + c.r * 0.4)
	burst(c.global_position, Color("fff4dc"), 10, "wolke", 1.4)
	if c.role == "lead": fx.knall(c.global_position + Vector3.UP, 4.5 + c.r)
	if c.role == "lead" and state == St.ROLL:
		c.visible = false
		c.visual.visible = false
		_thrown = true
		quest("crash", 1)
		_deliver(floorf(cargo * 0.3), eco.sale(floorf(cargo * 0.3), 0.3, 0))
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
	hud.hint("LEERTASTE: zurück zur Alm" if not hud.is_touch else "Tippen: zurück zur Alm")

## Mitten in der Fahrt loslassen: Eine Maus übernimmt, je nach Strecke kommen bis zu 70 % an.
func bail() -> void:
	if state != St.ROLL or lead.s < 30.0 or lead.done:
		return
	var n := floorf(cargo * 0.7 * lead.s / Track.FINISH)
	Feats.count("bail", 1)
	lead.role = "helper"
	lead.rausch = false
	_give_mouse(lead, _mouse_mesh)
	_thrown = true
	_fly = lead.linear_velocity * 0.7 + Vector3(-7.0 if lead.lat > 0.0 else 7.0, 11, 0)
	_spin = 0.0
	sfx.play("juhu", 2.0)
	_deliver(n, eco.sale(n, lead.hp, lead.gates))
	_end_roll("Losgelassen! Die Maus rettet %s Käse" % Economy.fmt(n))

func _stack() -> void:            # der Käseberg im Tal wächst mit
	if _pile >= 44:           # eine Lage, dahinter soll man das Dorf sehen
		return
	var laib := Meshes.cheese(eco.sort_def(), -1)
	var mat := Skins.material(Profile.skin)
	var mi: MultiMeshInstance3D = _berge.get([laib, mat])
	if mi == null:
		mi = Meshes.many(laib, 44)
		mi.material_override = mat
		add_child(mi)
		_berge[[laib, mat]] = mi
	var n := _pile % 44
	var layer := _pile / 44
	var ring := 1 if n < 8 else (2 if n < 22 else 3)
	var a: float = n * TAU / [8, 14, 22][ring - 1]
	var at := Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3.ONE * 1.1), track.world(654.0, 0, 0.5 + layer * 1.05) + Vector3(cos(a), 0, sin(a)) * ring * 2.3)
	mi.multimesh.set_instance_transform(mi.multimesh.visible_instance_count, at)
	mi.multimesh.visible_instance_count += 1
	_pile += 1

func _win() -> void:
	Farm.won = true
	Profile.save()
	state = St.END
	walker.active = false
	hud.title(false)
	hero.position = track.world(643.0, 0.0)
	hero.rotation = Vector3(0, PI, 0)
	hero.pose = "dance"
	while _pile < 44: _stack()       # eine Lage, dahinter soll man das Fest sehen
	track.dorf.ankunft()          # Käsefest
	sfx.play("fanfare", 2.0)
	sfx.play("jodel")
	hud.mode(state)
	geschichte.fest(func() -> void:
		hud.win()
		sfx.play("jodel")
		secrets.cow_rain(func() -> Vector3: return hero.position))

# --- Eingabe --------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	_idle = 0.0 if not e is InputEventMouseMotion else _idle
	if state == St.BAU:
		if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_F11: Settings.toggle_full()
		else: bauen.event(e)
		return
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
				KEY_F: open_panel("friends")
				KEY_B: open_panel("shop")
				KEY_H: open_build()
				KEY_J: open_panel("feats")
				KEY_F11: Settings.toggle_full()
				KEY_T: yodel()
				KEY_R:
					if state == St.WALK: walker.place(-3.0, 0.0)
				KEY_ESCAPE:
					if state == St.WALK: open_panel("options")
					else: _back()
				KEY_F3: hud.debug.visible = not hud.debug.visible
	elif e is InputEventJoypadButton:
		if e.button_index == JOY_BUTTON_A:
			press = e.pressed
			release = not e.pressed
		elif e.button_index == JOY_BUTTON_X and e.pressed: interact()
		elif e.button_index == JOY_BUTTON_Y and e.pressed: open_panel("shop")
		elif e.button_index == JOY_BUTTON_DPAD_UP and e.pressed: open_build()
		elif e.button_index == JOY_BUTTON_START and e.pressed: open_panel("options")
		elif e.button_index == JOY_BUTTON_B and e.pressed: _back()
	elif e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and state in [St.READY, St.RESULT]:
		press = e.pressed
		release = not e.pressed
	if press:
		match state:
			St.READY:
				if charge > 0.2: launch(power())
			St.ROLL: hop()
			St.WALK: walker.jump()
			St.RESULT:
				if result_t < 5.6 if sale > 0.0 else result_t < 2.4: _to_alm()

## Escape und Knopf B: aus jedem Fenster kommt man auch ohne Maus wieder heraus
func _back() -> void:
	match state:
		St.DRESS: wardrobe.close()
		St.MENU: panels.close()
		St.CASINO: roulette.leave()
		St.BAU: bauen.back()
		St.END: hud.to_alm.emit()

func _press_jump() -> void:
	if state == St.WALK: walker.jump()
	else: hop()

func _look(d: Vector2) -> void:
	if _intro > 0.0:
		_intro = 0.0
		pitch = -0.28
		zoom = 5.6
	if state == St.DRESS:
		_dress_yaw += d.x * 0.012
		return
	yaw -= d.x * 0.005 * Profile.sens
	pitch = clampf(pitch - d.y * 0.004 * Profile.sens, -1.2, 0.35)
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
		_stride += Vector2(walker.velocity.x, walker.velocity.z).length() * dt if walker.is_on_floor() and not walker.slide else 0.0
		if _stride > 1.9:
			_stride = 0.0
			sfx.play("schritt", -7.0)
		_find_near()
		if bot: _bot_farm(dt)
		hand.work(dt, _near.get("rep", ""), Input.is_key_pressed(KEY_E) or Input.is_joy_button_pressed(0, JOY_BUTTON_X) or hud.use_held())
		if hand.busy: _idle = 0.0
		_idle += dt
		if _idle > 25.0 and _idle - dt <= 25.0:
			sfx.play("schnarch", 2.0)
			hud.talk("Du", "Zzzzz ... noch fünf Minuten ... und ein Käsebrot ...")
			find_secret("schlaf")
		return
	if not in_round():
		return
	_infected_cd -= dt
	_shove_cd -= dt
	eco.bonus = 1.25 if party.near else 1.0
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
		next_rausch = 25 + 8 * _wheels()
	match state:
		St.READY:
			if charge >= 0.0: charge += dt
			if bot: launch(0.85)
		St.ROLL:
			lead.steer = _steer_input()
			_ride_tick(dt)
			if state != St.ROLL: return
			if party.shove(lead, dt) and _shove_cd <= 0.0:
				_shove_cd = 0.6
				sfx.play("thud", 2.0, 1.3)
				trauma = maxf(trauma, 0.3)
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
			if _thrown: _throw(dt)
			if result_t <= 0.0: _to_alm()

## Wer mitten in der Fahrt neu lädt, findet die Ladung im Lager wieder, siehe Farm.away
func save_now() -> void:
	if bot: return
	Profile.save()
	if Profile.write: Net.keep(JSON.stringify(Profile.data()))

## Fenster zu oder App weggelegt: vorher sichern
func _notification(what: int) -> void:
	if what in [NOTIFICATION_WM_CLOSE_REQUEST, NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_APPLICATION_PAUSED] and is_node_ready(): save_now()

## Tab versteckt oder wieder da: sofort sichern und still sein
func _on_tab(hidden: bool) -> void:
	AudioServer.set_bus_mute(0, hidden)
	if hidden: save_now()

## Ein versteckter Tab malt keine Bilder. Danach holt der Betrieb die verpasste Zeit nach.
func _woke() -> bool:
	var now := Time.get_ticks_msec()
	var gap := (now - _seen) / 1000.0 if _seen > 0 else 0.0
	_seen = now
	if gap < 5.0 or bot or not Net.available(): return false
	var unix := Time.get_unix_time_from_system()
	Farm.stamp = unix - gap
	var got := Farm.offline(unix)
	if got[0] >= 1.0: hud.toast("Während du weg warst: %s Käse verkauft, +%s Taler" % [Economy.fmt(got[0]), Economy.fmt(got[1])])
	return true

## Größe des Imperiums 0..1: verkaufte Käse, Upgrades und Gebäude. Steuert, wie voll die Musik klingt.
func empire_size() -> float:
	var n := 0
	for id: String in Farm.lv: n += int(Farm.lv[id])
	var b := 0
	for id: String in Empire.lv: b += Empire.level(id)
	return clampf(log(1.0 + Farm.sold) / log(Farm.GOAL) * 0.5 + minf(n / 120.0, 1.0) * 0.25 + minf(b / 50.0, 1.0) * 0.25, 0.0, 1.0)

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
			burst(hero.position, Color(Effekte.STAUB[Maps.cur][0]), 12, "wolke")
			trauma = maxf(trauma, 0.4)
		else:
			_fly = Vector3(_fly.x, 0, _fly.z).move_toward(Vector3.ZERO, 16.0 * dt)
			hero.pose = "slide" if _fly.length() > 2.0 else "lie"
			_spin = 0.0
			return
	hero.pose = "fly"
	_spin -= dt * 9.0

func _bot_farm(dt: float) -> void:        # Testspieler: arbeitet die Kette ab, kauft das Billigste, fährt
	_bot_t += dt
	hand.bot(dt)
	while true:
		var best := ""
		for id: String in Farm.LIST:
			if Farm.can_buy(id) and (best == "" or Farm.cost(id) < Farm.cost(best)): best = id
		if best == "": break
		Farm.buy(best)
	if Farm.stock >= Farm.load_max() or (_bot_t > 20.0 and Farm.stock >= 1.0):
		_bot_t = 0.0
		start_round()

func _process(dt: float) -> void:
	var real := dt / maxf(Engine.time_scale, 0.001)
	trauma = maxf(trauma - 1.5 * real, 0.0)
	_place_hero(dt)
	for c in cheeses:
		if c.role == "rival":
			var f: Figure = c.get_node("Reiter")
			f.global_position = c.get_global_transform_interpolated().origin + c.up * c.r * 0.97
			f.global_rotation = Vector3(0, atan2(-c.dir.x, -c.dir.z), 0)
			f.speed = c.linear_velocity.length()
		if c.role == "helper" and c.has_node("Maus"):
			var m: Node3D = c.get_node("Maus")
			m.global_transform = Transform3D(Basis(Vector3.UP, atan2(-c.dir.x, -c.dir.z)).scaled(Vector3.ONE * Looks.MAUS), c.get_global_transform_interpolated().origin + c.up * c.r)
	track.held = lead.s if state == St.ROLL and is_instance_valid(lead) else INF
	_camera(minf(real * 7.0, 1.0))
	if _glide < 1.0:
		_glide = minf(_glide + real / 0.9, 1.0)
		cam.transform = _glide_from.interpolate_with(cam.transform, smoothstep(0.0, 1.0, _glide))
	var sp := lead.linear_velocity.length() if is_instance_valid(lead) and state in [St.ROLL, St.RESULT] and not _thrown else 0.0
	sfx.set_wind(sp)
	sfx.set_roll(sp if sp > 0.0 and lead.grounded else 0.0, lead.r if is_instance_valid(lead) else 1.0)
	var fancy: bool = Profile.skin != "" and Skins.LIST[Profile.skin][1] >= 3
	_boost_t = maxf(_boost_t - dt, 0.0)
	var heiss := rausch_t > 0.0 or _boost_t > 0.0
	fx.fahrt(lead if is_instance_valid(lead) and state in [St.ROLL, St.RESULT] and not _thrown else null, cam, sp, state == St.ROLL and Profile.shake)
	_trail.emitting = state == St.ROLL and (heiss or shiny or fancy)
	_trail.mesh = Effekte.netz("flamme" if heiss else "stern")
	_trail.color = Color.WHITE if heiss else (Skins.color(Skins.LIST[Profile.skin][1]) if fancy else Color("bff4ff"))
	_trail.scale_amount_min = 0.7 if heiss else 0.25
	_trail.scale_amount_max = 1.7 if heiss else 0.6
	_trail.color_ramp = _fire if heiss else null
	stimmung.folge(cam.position, real)
	if _trail.emitting:
		_trail.position = lead.get_global_transform_interpolated().origin + Vector3(0, -lead.r * 0.6, 0.5)
	if state != St.WALK: guide.visible = false
	hud.tick(self, sp)
	if hand.busy: guide.visible = false      # dort steht dann der Fortschrittsring
	if state == St.ROLL: Feats.count("tempo", sp * 3.6)
	_feat_in -= real
	if _feat_in <= 0.0 and not bot: _check_feats()
	_farm_life(0.0 if _woke() else real)
	if not bot:
		_save_in -= real
		if _save_in <= 0.0:
			_save_in = 15.0
			save_now()
	if _lamp.visible: _lamp.position = hero.position + Vector3(0, 5, -7)

func _check_feats() -> void:
	_feat_in = 1.0
	var got := Feats.check()
	if got.is_empty(): return
	sfx.play("fanfare", -2.0)
	if got.size() > 3: hud.toast("%d ERFOLGE auf einmal! Schau in die Erfolge" % got.size())
	else:
		for id: String in got: hud.toast("ERFOLG: %s   +%d Marken" % [Feats.LIST[id][0], Feats.LIST[id][4]])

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
			elif hand.pose() != "": hero.pose = hand.pose()
			elif _idle > 25.0: hero.pose = "sleep"
			else: hero.pose = "dance" if secrets.disco_t > 0.0 else "idle"
		St.DRESS:
			hero.position = _dress.origin
			hero.rotation = Vector3(0, _dress.basis.get_euler().y + PI - 0.35 + _dress_yaw, 0)
			if hero.pose != "dance": hero.pose = "idle"
		St.CASINO:
			hero.position = roulette.ball_pos + Vector3.UP * roulette.ball_r * 0.97
			hero.rotation = Vector3(0, atan2(-roulette.ball_dir.x, -roulette.ball_dir.z), 0)
			hero.lean = 0.0
			hero.speed = 20.0
			hero.pose = "ride" if roulette.spinning else ("dance" if roulette.won else ("lie" if roulette.stake <= 0.0 else "wave"))
		St.MENU, St.BAU:
			hero.position = walker.position      # beim Bauen kann man beiseite gestellt werden
			hero.pose = "idle"
			hero.speed = 0.0
		St.READY:
			hero.position = track.world(-lead.r - 0.75, _lane())
			hero.rotation = Vector3.ZERO
			hero.pose = "push"
			hero.speed = 5.0 if charge >= 0.0 else 0.0
		St.ROLL, St.RESULT:
			if _thrown:
				hero.rotation = Vector3(_spin, atan2(-_fly.x, -_fly.z), 0)
				return
			_hop_in = minf(_hop_in + dt * 2.8, 1.0)
			var p := lead.get_global_transform_interpolated().origin
			var top := p + lead.up * lead.seat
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
			if empire.scene_t > 0.0:           # beim Bauen zuschauen
				var view := empire.shot()
				cam.position = cam.position.lerp(view[0], minf(k * 1.2, 1.0))
				cam.look_at(view[1])
				return
			p = hero.position + Vector3(0, 1.5, 0)
			if _intro > 0.0:
				if not hud._title.visible: _intro -= get_process_delta_time()
				var u := smoothstep(1.8, 0.0, _intro)
				yaw = lerpf(-0.9, 0.55, u)
				pitch = lerpf(-0.05, -0.28, u)
				zoom = lerpf(3.3, 5.6, u)
				if hero.speed > 0.5 or hand.pose() != "": _look(Vector2.ZERO)
			_auto_cam -= get_process_delta_time()
			if _auto_cam < 0.0 and hero.speed > 2.0:
				var want_yaw := atan2(-walker.face.x, -walker.face.z)
				if absf(angle_difference(yaw, want_yaw)) < 2.4:
					yaw = lerp_angle(yaw, want_yaw, get_process_delta_time() * 1.3)
			var b := Basis.from_euler(Vector3(pitch, yaw, 0))
			var c := p + b * Vector3(0.0, 0.3, zoom)
			c.y = maxf(c.y, track.height(-c.z, c.x - Track.cx(-c.z)) + 0.5)
			c = empire.unblock(p, c)
			cam.position = c if cam.position.distance_to(c) > 25.0 else cam.position.lerp(c, minf(k * 2.5, 1.0))
			cam.look_at(p)
			cam.fov = lerpf(cam.fov, 64.0 + hero.speed * 0.6, k)
			track.clear_view(cam.position)
			return
		St.DRESS:
			p = hero.position
			cam.position = cam.position.lerp(p + _dress.basis * Vector3(-1.0, 1.5, 3.9), k)
			cam.look_at(cam.position + _dress.basis * Vector3(0.0, -0.1, -1.0))
			cam.fov = lerpf(cam.fov, 52.0, k)
			return
		St.MENU:
			return
		St.BAU:
			bauen.camera(cam, k)
			track.clear_view(cam.position)
			return
		St.CASINO:
			var mid := Roulette.PLACE
			var close := smoothstep(0.55, 0.95, roulette.t / Roulette.DUR) if roulette.spinning or roulette.result >= 0 else 0.0
			var out := (roulette.ball_pos - mid) * Vector3(1, 0, 1)
			var far_ := mid + Vector3(0, 16.5, 22.0)
			var near_ := mid + out * 1.55 + Vector3(0, 6.5, 0.0)
			cam.position = cam.position.lerp(far_.lerp(near_, close), minf(k * 0.6, 1.0)) if cam.position.distance_to(mid) < 60.0 else far_
			cam.look_at(mid + out * lerpf(0.12, 0.75, close) + Vector3(0, -1.0, lerpf(5.0, 0.0, close)))
			cam.h_offset = 0.0
			cam.v_offset = 0.0
			cam.fov = 62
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
	var sh := trauma * trauma if Profile.shake else 0.0
	var t := Time.get_ticks_msec() * 0.03
	cam.h_offset = sin(t * 1.7) * sh * 0.8
	cam.v_offset = sin(t * 2.3) * sh * 0.6
	cam.rotate_object_local(Vector3.BACK, sin(t * 1.1) * sh * 0.05)
	cam.fov = lerpf(cam.fov, 66.0 + clampf(speed - 12.0, 0.0, 35.0) * 0.75 + (8.0 if rausch_t > 0.0 else 0.0), k * 0.4)

# --- Käsino, Fenster, Freunde -----------------------------------------------

func _wire_extras() -> void:
	roulette.ui = Control.new()
	hud.add_child(roulette.ui)
	add_child(roulette)
	roulette.sound.connect(func(id: String, p: float) -> void: sfx.play(id, 0.0, p))
	roulette.placed.connect(save_now)
	roulette.paid.connect(func(delta: float, jackpot: bool) -> void:
		Farm.bank = maxf(Farm.bank + delta, 0.0)
		roll_money += delta
		save_now()
		if delta > 0.0: quest("casino", 1)
		if jackpot:
			Profile.shinies += 3
			Profile.save()
			hud.flash()
			hud.toast("JACKPOT! Käse-Null! +3 Shiny-Käse"))
	roulette.closed.connect(func() -> void:
		if state == St.CASINO: _to_alm())
	panels.sound.connect(func(id: String, p: float) -> void: sfx.play(id, 0.0, p))
	panels.closed.connect(func() -> void:
		if _new_building != "":
			empire.built(_new_building)
			trauma = 0.5
			_new_building = ""
		if state != St.MENU: return
		state = St.WALK
		hud.mode(state)
		walker.active = true
		party.hello())                # vielleicht mit neuem Namen
	panels.bought.connect(_farm_props)
	panels.counted.connect(quest)
	panels.bought.connect(works.refresh)
	panels.closed.connect(works.parade)
	panels.graphics.connect(func() -> void: Settings.grafik(self))
	panels.wiped.connect(func() -> void:
		save_now()                    # sonst holt die zweite Kopie im Browser den alten Stand zurück
		get_tree().reload_current_scene())
	panels.build_asked.connect(start_build)
	panels.building_bought.connect(func(id: String) -> void: _new_building = id)   # gebaut wird, sobald der Shop zu ist
	panels.skin_changed.connect(func() -> void:
		_pile_up.material_override = Skins.material(Profile.skin)
		if is_instance_valid(lead): lead.visual.material_override = Skins.material(Profile.skin, shiny)
		party.hello())
	panels.map_chosen.connect(func(i: int) -> void:
		if Net.on() and Net.id != 0:
			hud.toast("Den Berg wählt der Gastgeber")
			return
		Net.send({"t": "map", "m": i})
		change_map(i, true))
	panels.host_asked.connect(func() -> void: _connect(""))
	panels.join_asked.connect(_connect)
	panels.leave_asked.connect(func() -> void:
		Net.leave()
		for k in Party.mates.keys(): party.drop(k)
		party.home())
	party.g = self
	add_child(party)
	party.told.connect(hud.toast)
	party.start_asked.connect(func(d: Dictionary) -> void:
		if state == St.WALK: hud.toast("%s rollt los!" % d.who))
	party.infected.connect(func() -> void:
		if _infected_cd <= 0.0 and rausch_t <= 0.0:
			_infected_cd = 10.0
			rausch_t = 3.0
			hud.toast("Käserausch ist ansteckend!")
			sfx.play("juhu", 2.0))
	party.status.connect(func(t: String) -> void:
		if panels.page == "friends":
			panels.open_friends()
			panels.status(t)
		else: hud.toast(t))
	party.map_asked.connect(func(i: int) -> void:
		if in_round():                # die Ladung nicht mitten in der Fahrt wegnehmen
			_map_next = i
			hud.toast("Neuer Berg: %s. Nach deiner Fahrt geht es los!" % Maps.LIST[i].name)
		else: change_map(i, false))
	party.boom.connect(func(p: Vector3, c: Color) -> void: burst(p, c, 10))
	party.called.connect(func(p: Vector3) -> void:
		sfx.play("jodel", -2.0)
		pop("JOLOHO!", p + Vector3.UP * 3.5, Color("9fe8ff"), 1.2))

func _connect(c: String) -> void:
	if not Net.available():
		panels.status("Online geht im Moment nur in der Browser-Version.")
		return
	panels.status("Verbinde ...")
	if c == "": Net.host()
	else: Net.join(c)

func change_map(i: int, keep: bool) -> void:
	Maps.cur = i
	if keep: Profile.map = i
	save_now()                        # immer, sonst zählt die Zeit seit dem letzten Speichern doppelt
	get_tree().reload_current_scene.call_deferred()      # kommt auch mitten aus Party._process

func in_round() -> bool:
	return state in [St.READY, St.ROLL, St.RESULT, St.CASINO]

func _wheels() -> int:            # so viele Laibe rollen sichtbar mit
	return mini(eco.lv.extra, 14)

func _lane() -> float:              # mit Freunden startet jeder auf seiner eigenen Bahn
	return [0.0, 3.5, -3.5, 7.0, -7.0, 10.5][posmod(Net.id, 6)] if Net.on() else 0.0

func riding() -> bool:
	return state == St.ROLL and is_instance_valid(lead)

func yodel() -> void:
	sfx.play("jodel")
	pop("JOLOHO!", hero.position + Vector3.UP * 3.2, Color("ffe26b"), 1.0)
	Net.send({"t": "j"})

func mate_rows() -> Array:
	return Party.mates.values().map(func(m): return [m.name, m.score, false, true])

func mates_text() -> String:
	if not Net.on(): return ""
	var out := "Gruppe %s" % Net.code + ("   NÄHE-BONUS +25 %" if party.near else "")
	for m in Party.mates.values(): out += "\n%s   %s" % [m.name, Economy.fmt(m.score) + " Käse" + ("   (Pause)" if m.get("away", false) else "")]
	return out

func open_panel(id: String) -> void:
	if state != St.WALK:
		return
	state = St.MENU
	hud.mode(state)
	walker.active = false
	hud.title(false)
	hud.prompt("")
	match id:
		"slot": panels.open_slot()
		"shop":
			if Guide.tab() in Farm.TABS: panels.shop_tab = Guide.tab()
			panels.open_shop()
		"bau":
			if Guide.tab() in Farm.BUILD: panels.bau_tab = Guide.tab()
			panels.open_bau()
		"feats": panels.open_feats()
		"options": panels.open_options()
		"maps": panels.open_maps()
		"friends": panels.open_friends()

func open_roulette() -> void:
	if state != St.RESULT or sale <= 0.0 or not is_instance_valid(lead):
		return
	sale = minf(sale, Farm.bank)          # schon Ausgegebenes kann man nicht setzen
	if sale < 1.0:
		return
	state = St.CASINO
	hud.mode(state)
	hud.prompt("")
	sfx.music_pitch = 1.0
	roulette.open(sale, mesh, Skins.material(Profile.skin, shiny))
	for c in cheeses.duplicate():
		if c.role != "helper": _remove(c)

func quest(k: String, n: float) -> void:
	if bot: return
	Feats.count(k, n)
	for d in Quests.count(k, n):
		hud.toast("AUFTRAG ERLEDIGT: %s   +%d Marken, +1 Shiny" % d)
		sfx.play("fanfare", -2.0)

func _set_ride(id: String) -> void:
	ride = id
	if id != "": _last_ride = id
	var night := id == "nacht"
	_mood(Profile.rounds + week if id != "" else 0, night)
	_lamp.visible = night
	_count = 0
	if _ava_node: _ava_node.visible = false
	if id != "": track.dress(id)
	if id == "":
		hud.ride("", "", Color.WHITE)
		return
	var d: Array = Rides.LIST[id]
	hud.ride(d[0] + ("   Wert x%s" % Farm.num(d[3]).replace(",0", "") if d[3] > 1.0 else ""), d[1], Color(d[2]))

## Licht, Himmel und Nebel dieser Fahrt
func _mood(n: int, night: bool) -> void: stimmung.setze(Maps.sky(n, night))

## So viel ist die Ladung bei dieser Fahrt-Art am Ziel wert
func _ride_value() -> float:
	match ride:
		"torlauf": return 1.0 + 0.3 * _count
		"wachs": return 1.0 + 2.0 * minf(_count / 25.0, 1.0)
	return Rides.LIST[ride][3]

func _feed(c: Cheese) -> void:                 # Vielfraß: mit jedem Bissen dicker
	_count += 1
	if _count > 25: return
	c.r = eco.radius() * (0.7 + _count * 0.036)
	((c.get_child(0) as CollisionShape3D).shape as SphereShape3D).radius = c.r
	if _count == 15:
		c.plow = true
		pop("JETZT WIRD ALLES GEFRESSEN!", c.global_position + Vector3.UP * 4, Color("ffb03a"), 1.5)
		sfx.play("juhu")
	hud.ride("VIELFRASS   Wert x%s" % Farm.num(_ride_value()), "", Color("ffb03a"))

func _on_zone(c: Cheese, o: Track.Obj) -> void:
	if state != St.ROLL or c != lead: return
	var at := c.global_position + Vector3.UP * (2.4 + c.r)
	match o.kind:
		"boost":
			_boost_t = 0.8
			c.bump(-3.0)
			sfx.play("rakete", -8.0, 1.4)
			trauma = maxf(trauma, 0.25)
			pop("TURBO!", at, Color("7dfff0"), 1.1)
		"eis":
			sfx.play("whoosh", 0.0, 1.7)
			pop("GLATT!", at, Color("bfe8ff"), 1.0)
		"matsch":
			sfx.play("pups", -2.0)
			burst(c.global_position - Vector3.UP * c.r * 0.5, Color("7d5a3a"), 18, "tropfen")
			hero.wobble = 0.5
		"lava":
			sfx.play("blubb", 3.0, 0.7)
			burst(c.global_position - Vector3.UP * c.r * 0.5, Color("ffa02e"), 16, "flamme")
			pop("HEISS! HEISS!", at, Color("ff8a2e"), 1.1)
		"geysir", "trampolin":
			sfx.play("juhu")
			sfx.play("whoosh", 0.0, 1.3)
			burst(c.global_position, Color("ffd24a") if o.kind == "geysir" else Color("ff6ad0"), 20, "tropfen" if o.kind == "geysir" else "stern")
			c.bump(5.0)
			if o.kind == "trampolin": track.feder(o)
			pop("HUUUI!" if o.kind == "geysir" else "BOING!", at, Color("ffe26b"), 1.4)
		"flagge":
			if o.hit:
				_count += 1
				track.plopp(o)
				burst(c.global_position, Color("5ab4ff"), 16, "konfetti")
				sfx.play("gate", 0.0, 0.9 + _count * 0.05)
				pop("TOR %d!" % _count if _count < Rides.TORE else "ALLE TORE!", at, Color("7ac8ff"), 1.4)
			else:
				sfx.play("quak", -2.0)
				pop("DANEBEN", at, Color("ff8a7a"), 1.0)
			hud.ride("TORLAUF   Wert x%s" % Farm.num(_ride_value()), "", Color("5ab4ff"))

## Die Käselawine rollt als Hufeisen hinterher, die Flanken überholen den Blick zuerst
func _show_avalanche() -> void:
	if _ava_node == null:
		_ava_node = Node3D.new()
		_ava_node.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		add_child(_ava_node)
		var m := Meshes.merge(Props.parts("brocken"))
		for i in 18:
			var b := MeshInstance3D.new()
			b.mesh = m
			_ava_node.add_child(b)
	_ava_node.visible = _ava > -28.0
	for i in 18:
		var row := i / 9
		var u := (i % 9 - 4) / 4.0
		var s := maxf(_ava - 4.5 - row * 4.0 + u * u * 13.0, -30.0)
		var b: MeshInstance3D = _ava_node.get_child(i)
		b.position = track.world(s, u * 15.0, 1.4 + row * 2.2 + absf(sin(_t * 5.0 + i * 1.7)) * 1.6)
		b.rotation = Vector3(-_t * (4.0 + i % 3), i, 0)

func _ride_tick(dt: float) -> void:
	if ride == "bombe":
		_fuse -= dt
		hud.ride("BOMBENKÄSE   %d" % ceili(_fuse), "", Color("ff4a3a") if fmod(_fuse, 1.0) > 0.5 else Color.WHITE)
		if fmod(_fuse, 1.0) + dt >= 1.0:
			sfx.play("coin", -4.0, 0.6)
			if _fuse < 6.0: lead.bump(-3.5)          # der Laib bläht sich im Takt
		if _fuse <= 0.0 and not lead.done:
			lead.done = true
			sfx.play("rakete", 4.0)
			trauma = 1.0
			burst(lead.global_position, Color("ff8a2a"), 50, "flamme", 1.8)
			_on_crumble(lead)
	elif ride == "lawine":
		var gap := lead.s - _ava
		_ava += eco.top_speed() * 0.755 * dt * clampf((_ava + 60.0) / 40.0, 0.6, 1.0)
		_show_avalanche()
		hud.ride("KÄSELAWINE   %d m" % maxi(int(gap), 0), Rides.LIST.lawine[1] if lead.s < 90.0 else "", Color("ff4a3a") if gap < 15.0 else Color("ffe07a"))
		if gap < 18.0: trauma = maxf(trauma, 0.5 - gap * 0.015)
		if gap < 1.0 + lead.r and not lead.done:
			lead.done = true
			sfx.play("thud", 6.0, 0.5)
			trauma = 1.0
			hud.toast("Verschluckt! Die Lawine sagt danke für den Käse.")
			_on_crumble(lead)
	elif ride == "schmelz":
		lead.hp -= lead.linear_velocity.length() * dt / Track.FINISH * 1.15
		hud.ride("FONDUEKÄSE   noch %d %%" % maxi(ceili(lead.hp * 100.0), 0), Rides.LIST.schmelz[1] if lead.s < 90.0 else "", Color("ff4a3a") if lead.hp < 0.3 else Color("ff8a3e"))
		if fmod(_t, 0.35) < dt: burst(lead.global_position - Vector3.UP * lead.r * 0.5, eco.sort_def().col, 6, "tropfen")
		if lead.hp <= 0.0 and not lead.done:
			lead.done = true
			hud.toast("Komplett geschmolzen. Hat jemand Brot dabei?")
			_on_crumble(lead)
	elif ride == "magnet":
		var p := lead.global_position
		for o: Track.Obj in track.near(lead.s + 5.0):
			if o.kind == "coin" and o.alive and o.pos.distance_to(p) < 12.0 + lead.r:
				o.pos = o.pos.move_toward(p + lead.linear_velocity * dt, (lead.linear_velocity.length() + 16.0) * dt)
				o.node.position = o.pos
	elif ride == "dreh":
		if not bot: lead.steer = -lead.steer
	elif ride == "stampede":
		for o: Track.Obj in track.objs:
			if o.kind == "cow" and o.alive and absf(o.s - lead.s) < 90.0:
				o.pos = track.world(o.s, clampf(o.lat + sin(_t * 1.6 + o.s) * 6.0, -15.0, 15.0))
				o.node.position = o.pos + Vector3.UP * absf(sin(_t * 11.0 + o.s)) * 0.4
				o.node.rotation.y = lerp_angle(o.node.rotation.y, PI / 2 if cos(_t * 1.6 + o.s) > 0.0 else -PI / 2, minf(dt * 9.0, 1.0))
				if not o.gold: o.node.material_override = Tiere.herde(int(o.s), 1.0)

## Kühe und Käselager auf der Alm: jede Kuh behält ihren Platz, neu gebaut wird nur, was neu ist oder eine andere Rasse bekommt
func _farm_props() -> void:
	Bau.sync()
	_props_key = _props_now()
	var want := {0: Handwork.lay("cow") * Transform3D(Handwork.COW)}      # die Melkkuh
	for i: Dictionary in Bau.all("kuh"): want[i.uid] = Bau.xf(i) * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, 0.38))
	for i: Dictionary in Bau.all("robo"):                                 # in jedem Roboter steht eine Kuh von ihm
		if want.size() < MOST_COWS: want[i.uid] = Bau.xf(i) * Works.KUH
	var had := {}
	for m in _cows:
		if want.has(m.get_meta("uid")) and m.rasse == Farm.level("rasse"): had[m.get_meta("uid")] = m
		else: m.queue_free()
	_cows.clear()
	for uid: int in want:
		var m: Kuh = had.get(uid)
		if m == null:
			m = Kuh.new()
			m.set_meta("uid", uid)
			m.baue(_cows.size(), Farm.level("rasse"))
			add_child(m)
		m.transform = Handwork.ground(track, want[uid], Vector2(0.4, 1.1))
		m.position.y += want[uid].origin.y + (Handwork.sunk("cow") if uid == 0 else -60.0 if uid == Bau.lifted else 0.0)
		_cows.append(m)
	if _pile_up == null:
		_pile_up = Meshes.many(null, 21)
		_pile_up.lod_bias = 0.15
		_pile_up.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
		for i in 21: _pile_up.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.BACK, PI / 2).scaled(Vector3.ONE * 0.5), Vector3(-1.58 + ((i % 7) % 4) * 1.05, 0.25 + (i / 7) * 0.5, 0.5 - (i % 7) / 4 * 1.05)))
		add_child(_pile_up)
	_pile_up.multimesh.mesh = Meshes.cheese(eco.sort_def(), -1)
	_pile_up.material_override = Skins.material(Profile.skin)
	_pile_up.transform = Handwork.ground(track, Handwork.lay("pile"), Vector2(2.2, 1.1)).translated(Vector3.UP * Handwork.sunk("pile"))

func _props_now() -> Array: return [Bau.rev, Farm.level("kuh"), Farm.level("robo"), Farm.level("rasse"), Farm.level("sort"), Farm.level("presse"), Farm.level("helper")]

func milk_cow() -> void: hand.act("cow")
func cook() -> void: hand.act("kettle")

func _farm_life(dt: float) -> void:
	Farm.tick(dt)
	if _props_key != _props_now(): _farm_props()
	var walk := not in_round()
	var full := Farm.stock / Farm.load_max()
	_pile_up.visible = walk and Farm.stock >= 1.0
	_pile_up.multimesh.visible_instance_count = clampi(ceili(full * 21.0), 0, 21)
	spatzen.tick(dt, hero.global_position, walk)
	_cows[0].zug = hand.pull if walk and hand.busy and hand.at == "cow" else 0.0
	Tiere.schau(hero.global_position if walk or not is_instance_valid(lead) else lead.global_position)
	for k in _cows:
		k.visible = walk
		if walk and k.lebe(dt, hero.global_position, cam.global_position): sfx.play("moo", -13.0, 0.85 + 0.05 * (k.nr % 7))
	if not _leben:
		_leben = Hofleben.new()
		add_child(_leben)
	_leben.visible = walk
	if walk: _leben.tick(dt, _cows, hero.global_position, cam.global_position)
	sfx.size = empire_size()
	if walk: sfx.life(dt, Farm.cows(), Farm.level("robo"))
	while _step < Farm.STEPS.size() and Farm.sold >= Farm.STEPS[_step][1]:
		hud.toast("%s Käse! Du hast %s überholt   +1 Shiny, +50 Marken" % [Economy.fmt(Farm.STEPS[_step][1]), Farm.STEPS[_step][0]])
		for i in Maps.LIST.size():
			if Maps.LIST[i].need == Farm.STEPS[_step][1]: hud.toast("NEUER BERG FREI: %s! Schau auf die Bergkarte" % Maps.LIST[i].name)
		if Farm.STEPS[_step][1] == Roulette.FROM: hud.toast("NEU IM TAL: das Käsino! Nach der nächsten Fahrt ist die Tür offen")
		Profile.shinies += 1
		Profile.marks += 50
		sfx.play("etappe")
		_step += 1
	if state == St.WALK and Farm.sold >= Farm.GOAL and not Farm.won: _win()      # auch wenn die KI den letzten Käse fährt

func _roll_shiny() -> void:             # etwa jeder 8. Laib glitzert, spätestens der 10.
	Profile.since_shiny += 1
	shiny = randf() < 0.12 + 0.0 or Profile.since_shiny >= 10
	if shiny:
		Profile.since_shiny = 0
		hud.toast("SHINY-KÄSE! Bring ihn heil ins Tal")
		sfx.play("geheim", 2.0)

# --- Effekte --------------------------------------------------------------

func burst(pos: Vector3, col: Color, n: int, art := "krume", gross := 1.0) -> void: fx.burst(pos, col, n, art, gross)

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
