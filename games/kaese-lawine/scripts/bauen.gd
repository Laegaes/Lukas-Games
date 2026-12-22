class_name Bauen
extends Node3D
## Der Bauhammer in Aktion: Blick schräg von oben, Vorschau am Zeiger, hinstellen, verschieben, drehen, ausbauen, verkaufen.
## main reicht im Zustand BAU alle Eingaben an event() weiter und fragt camera() nach dem Blick. Regeln und Geld stehen in Bau.

signal closed

const SNAP := 0.5             # Einrasten in Metern, mit Strg oder Alt frei
const TAP := 12.0             # so viele Pixel darf ein Tipp verrutschen
const AGAIN := 350            # ms nach dem Hinstellen: ein Doppelklick baut nicht zweimal
const FOV := 50.0
const NEAR := 14.0
const FAR := 120.0
const GREEN := Color("59e06a")
const RED := Color("ff5040")
## Ungefähre Höhe zum Antippen, sonst 2 m, Gebäude 8 m
const TALL := {"robo": 3.0, "leitung": 3.5, "presse": 3.5, "band": 6.0, "senn": 2.6, "linien": 5.0, "huette": 5.0, "tor": 6.0, "denkmal": 7.0, "laterne": 3.0, "zaun": 1.2, "weg": 0.1, "windrad": 16.0, "rakete": 24.0, "seilbahn": 12.0, "tempel": 11.0}

var g: Node3D
var what := ""                # "" aus, "look" umsehen, "place" Neues hinstellen, "move" verschieben
var k := ""
var form := ""
var uid := -1                 # ausgewähltes oder gerade verschobenes Ding
var x := 0.0                  # Vorschau: Mitte und Drehung wie in Bau.items
var z := 0.0
var r := 0.0
var why := ""                 # warum es hier nicht geht, "" = passt
var pad := false              # Gamepad in der Hand: Fadenkreuz und Rahmen um Knöpfe
var _raw := Vector2.ZERO      # Vorschau ohne Einrasten
var _follow := false          # Vorschau klebt am Mauszeiger
var _mouse := Vector2.ZERO
var _stray := 0.0             # Mausweg, bis die Vorschau wieder folgt
var _btn := 0                 # gedrückte Maustaste, die in der Welt begann
var _drag := false
var _fingers := {}            # Finger -> {start, pos, grab, off}
var _pinch := 0.0
var _last := 0                # ms, letztes Hinstellen
var _mid := Vector3.ZERO      # Blickpunkt: Ziel und weich nachgeführt
var _eye := Vector3.ZERO
var _dist := 30.0
var _d := 30.0
var _turn := 0.0
var _tilt := -0.95
var _ghost: Node3D
var _tint := StandardMaterial3D.new()      # rötet die Vorschau, wo es nicht geht: Große Dinge verdecken die Bodenfläche
var _red := false
var _tile: MeshInstance3D     # Bodenfläche in echter Größe
var _arrow: MeshInstance3D    # liegt über allem, sonst verdeckt ihn die Vorschau
var _lines: MeshInstance3D    # Umrisse und Grenze
var _mark: MeshInstance3D     # Umriss des ausgewählten Dings
var _rev := -1
var _ui: Control
var _cash: Label
var _title: Label
var _text: Label
var _hint: Label
var _cross: Control
var _keys := {}               # Knöpfe
var _name: Label
var _bar: PanelContainer
var _sure := 0                # ms, erster Druck auf VERKAUFEN
var _note := ""
var _note_t := 0.0
var _hold := 0.0              # DREHEN gedrückt halten dreht weiter

func setup(main: Node3D) -> void:
	g = main
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	Bau.lifted = -1
	_tile = _flat(0)
	_lines = _flat(0)
	_mark = _flat(2)
	_arrow = _flat(3)
	for m in [_mark, _arrow]: m.material_override.no_depth_test = true
	_tint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_tint.albedo_color = Color(RED, 0.45)
	_build_ui()
	visible = false

func _flat(prio: int) -> MeshInstance3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.render_priority = prio
	var mi := MeshInstance3D.new()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Das echte Ding als Vorschau, Mitte im Ursprung, Vorderseite nach -z
static func model(kind: String, shape := "") -> Node3D:
	if kind in Empire.LIST: return _bild(EmpireView, [kind], kind, shape)
	if Bau.src(kind) == "farm" and kind not in ["kuh", "helper"]: return _bild(Works, [kind, shape], kind, shape)
	return _bild(Hofdinge, [kind], kind, shape)

## Bis alle Teile zusammengefügt sind: Fehlt ein Bild noch, steht dort eine Kiste in der richtigen Größe
static func _bild(s: Script, a: Array, kind: String, shape: String) -> Node3D:
	var n: Node3D = null
	if s.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == "bild"): n = s.callv("bild", a)
	if n != null and n.get_child_count() > 0: return n
	if n == null: n = Node3D.new()
	var b := MeshInstance3D.new()
	b.mesh = BoxMesh.new()
	b.mesh.size = Vector3(Bau.size(kind, shape).x * 0.9, tall(kind) * 0.6, Bau.size(kind, shape).y * 0.9)
	b.position.y = b.mesh.size.y / 2
	n.add_child(b)
	return n

static func tall(kind: String) -> float: return TALL.get(kind, 8.0 if kind in Empire.LIST else 2.0)

# --- Anfangen und aufhören -------------------------------------------------------

## Hinstellen starten (kind = Art aus Bau.KINDS oder Empire.LIST)
func start(kind: String) -> void:
	_open()
	k = kind
	what = "place"
	_dist = clampf(Bau.size(k, Bau.next_form() if k == "linien" else "").length() * 1.7 + 14.0, 24.0, 66.0)
	_suggest()
	_turn = wrapf(deg_to_rad(r) + PI, -PI, PI)      # man schaut auf die Vorderseite
	_mid = _at(x, z)
	_eye = _mid
	_d = _dist

## Umsehen ohne Vorschau: Dinge anklicken
func look() -> void:
	var fresh := what == ""
	if fresh: _open()
	_drop_ghost()
	what = "look"
	uid = -1
	if fresh:
		var p: Vector3 = g.walker.position
		_mid = _at(clampf(p.x, -80.0, 80.0), clampf(p.z, -12.0, 165.0))
		_eye = _mid
		_dist = 44.0
		_d = _dist
	_show_ui()

func _open() -> void:
	_turn = snappedf(g.yaw, PI / 2)
	_tilt = -0.95
	_fingers.clear()
	_btn = 0
	_note = ""
	uid = -1
	_rev = -1
	_last = 0
	visible = true
	_ui.visible = true

func leave() -> void:
	if what == "": return
	_put_back()
	_drop_ghost()
	what = ""
	uid = -1
	visible = false
	_ui.visible = false
	closed.emit()

## Escape und Knopf B: ein Schritt zurück, aus jedem Zustand
func back() -> void:
	match what:
		"move":
			var had := uid
			look()
			_pick(had)
		"place":
			if Farm.has("hammer"): look()
			else: leave()
		"look":
			if uid >= 0: _pick(-1)
			else: leave()

## Zurück ins Baumenü, um etwas anderes auszusuchen
func menu() -> void:
	if not Farm.has("hammer"): return
	leave()
	g.open_build()

func _drop_ghost() -> void:
	_put_back()
	if is_instance_valid(_ghost): _ghost.queue_free()
	_ghost = null
	_tile.mesh = null
	_arrow.mesh = null
	_follow = false

## Ein hochgehobenes Ding steht wieder, wo Bau es hat
func _put_back() -> void:
	if Bau.lifted < 0: return
	Bau.lifted = -1
	Bau.rev += 1
	_refresh()

# --- Vorschau ----------------------------------------------------------------------

func _suggest() -> void:
	form = Bau.next_form() if k == "linien" else ""
	var p := Bau.suggest(k)
	r = p[2]
	_show_ghost()
	_lay(p[0], p[1], false)
	_follow = false
	_stray = 0.0
	_show_ui()

func _show_ghost() -> void:
	if is_instance_valid(_ghost): _ghost.queue_free()
	_ghost = model(k, form)
	_red = false
	_ghost.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_ghost)

func _at(px: float, pz: float, up := 0.0) -> Vector3: return g.track.world(-pz, px, up)

func _lay(nx: float, nz: float, snap := true) -> void:
	if not is_finite(nx + nz): return
	nx = clampf(nx, -Track.WIDE, Track.WIDE)
	nz = clampf(nz, -18.0, Track.BACK)
	if k == "helper":               # die Rampe gehört an die Bergkante, also bleibt sie gleich dort
		nx = clampf(nx, -13.0, 13.0)
		nz = clampf(nz, 3.0, 7.0)
	_raw = Vector2(nx, nz)
	if snap and not Input.is_key_pressed(KEY_CTRL) and not Input.is_key_pressed(KEY_ALT):
		nx = snappedf(nx, SNAP)
		nz = snappedf(nz, SNAP)
	x = nx
	z = nz
	_check()

func turn(steps: int) -> void:
	if what not in ["place", "move"]: return
	if k == "helper":
		say("Die Startrampe schaut immer ins Tal. Sonst fährt die KI in den Shop.")
		return
	r = fposmod(r + Bau.STEP * steps, 360.0)
	g.sfx.play("coin", -10.0, 0.8)
	_check()

func _check() -> void:
	why = Bau.fits(k, x, z, r, form, uid if what == "move" else -1)
	if why == "" and what == "place" and not Bau.can_buy(k):
		why = Bau.locked(k)
		if why == "": why = "Da fehlen noch %s Taler" % Economy.fmt(ceilf(Bau.price(k) - Farm.bank))
	if _ghost:
		_ghost.position = _at(x, z)
		_ghost.rotation.y = deg_to_rad(r)
		if _red != (why != ""):
			_red = not _red
			for m in _ghost.find_children("*", "GeometryInstance3D", true, false): m.material_overlay = _tint if _red else null
	_floor()

## Punkt unter dem Zeiger, als (x, z) wie in Bau.items. INF = Himmel
func ground(p: Vector2) -> Vector2:
	var o: Vector3 = g.cam.project_ray_origin(p)
	var d: Vector3 = g.cam.project_ray_normal(p)
	if d.y > -0.05: return Vector2.INF
	var deep := func(t: float) -> float:
		var p3 := o + d * t
		return p3.y - g.track.height(-p3.z, p3.x - Track.cx(-p3.z))
	var a := 0.0                     # vor der Bergkante fällt der Boden ab: den Strahl entlang, bis er drunter ist, dann eingrenzen
	var b := 2.0
	while deep.call(b) > 0.0:
		a = b
		b += 2.0
		if b > 400.0: return Vector2.INF
	for i in 12:
		var m := (a + b) / 2
		if deep.call(m) > 0.0: a = m
		else: b = m
	var at := o + d * b
	return Vector2(at.x - Track.cx(-at.z), at.z)

func _to(p: Vector2, off := Vector2.ZERO) -> void:
	var v := ground(p)
	if v.is_finite(): _lay(v.x + off.x, v.y + off.y)

## Liegt der Punkt auf der Vorschau? Kleine Dinge bekommen einen großzügigen Rand
func _on_ghost(p: Vector2) -> bool:
	if not is_instance_valid(_ghost): return false
	var v := ground(p)
	return g.cam.unproject_position(_at(x, z)).distance_to(p) < 64.0 or v.is_finite() and Bau.hit(Bau.corners(Vector2(0.1, 0.1), v.x, v.y, 0.0), Bau.corners(Bau.size(k, form), x, z, r))

# --- Tun ----------------------------------------------------------------------------

## Klick, A oder HINSTELLEN
func act() -> void:
	if what == "look": pick_at(_ui.size / 2)
	elif Time.get_ticks_msec() - _last < AGAIN: return
	elif why != "":
		g.sfx.play("quak")
		_text.scale = Vector2.ONE * 1.15
		_text.create_tween().tween_property(_text, "scale", Vector2.ONE, 0.25)
	elif what == "place": _place()
	elif what == "move": _move()

func _place() -> void:
	var fresh := Calc.index(k) if Farm.level(k) == 0 else -1       # der erste Roboter, das erste Rührwerk ...
	var i := Bau.place(k, x, z, r)
	if i.is_empty():
		_check()
		return
	_last = Time.get_ticks_msec()
	Feats.count("buys", 1)
	if fresh >= 0: g.quest("auto", 1)
	if k == "linien": g.quest("line", 1)
	if Bau.src(k) != "deko" and k != "kuh": g.quest("bau", 1)
	elif k == "kuh": g.quest("hand", 1)
	Quests.fill()                    # was jetzt eine Maschine macht, ist kein Auftrag mehr
	g.sfx.play("cash")
	_settle(i)
	if Bau.room(k) and Bau.can_buy(k):
		_suggest()
		if why == "":
			if _at(x, z).distance_to(_mid) > _dist * 0.3: _mid = _at(x, z)
			if fresh >= 0: g.panels.party(fresh)
			return
	if Farm.has("hammer"):
		look()
		say("Steht! Tipp etwas an, um es umzubauen.")
		if fresh >= 0: g.panels.party(fresh)
	else: leave()

func _move() -> void:
	var i := Bau.by(uid)
	var same: bool = i.x == x and i.z == z and i.r == r
	Bau.lifted = -1
	if not Bau.move(uid, x, z, r):
		Bau.lifted = uid
		_check()
		return
	_last = Time.get_ticks_msec()
	if not same: g.quest("move", 1)
	look()
	_settle(i)
	say("%s steht jetzt hier." % Bau.title(i.k, i.get("s", "")))

## Hochheben: Das Original verschwindet (Bau.shown), die Vorschau übernimmt
func lift() -> void:
	var i := Bau.by(uid)
	if i.is_empty(): return
	what = "move"
	_note = ""
	k = i.k
	form = i.get("s", "")
	r = i.r
	Bau.lifted = uid
	Bau.rev += 1
	_refresh()
	_show_ghost()
	_lay(i.x, i.z, false)
	_follow = false
	_stray = 0.0
	g.sfx.play("whoosh", -6.0, 1.3)
	_show_ui()

func up() -> void:
	var i := Bau.by(uid)
	if not Bau.up(uid):
		g.sfx.play("quak")
		return
	Feats.count("buys", 1)
	g.quest("up", 1)
	g.sfx.play("cash")
	_settle(i)
	_show_ui()

## Erst nachfragen, dann verkaufen. Ein Doppelklick ist noch keine Antwort.
func sell() -> void:
	var i := Bau.by(uid)
	if not Bau.can_sell(i): return
	var now := Time.get_ticks_msec()
	if _sure == 0 or now - _sure > 4000:
		_sure = now
		g.sfx.play("coin", 0.0, 0.7)
		_show_ui()
		return
	if now - _sure < 450: return
	var at := Bau.xf(i)
	var sz := Bau.size(i.k, i.get("s", ""))
	var v := Bau.worth(i)
	if not Bau.sell(uid): return
	uid = -1
	g.quest("sell", 1)
	Quests.fill()
	_refresh()
	if g.empire.has_method("sold"): g.empire.sold(at, sz)
	else: g.burst(at.origin + Vector3.UP, Color("e8dcc4"), 20, "wolke", 1.4)
	g.pop("+%s Taler" % Economy.fmt(v), at.origin + Vector3.UP * 3.0, Color("ffe26b"), 1.6)
	g.sfx.play("cash", 0.0, 0.8)
	if i.k == "presse": _step_aside(Bau.first("presse_hand"))
	say("%s verkauft: +%s Taler" % [Bau.title(i.k, i.get("s", "")), Economy.fmt(v)])
	_show_ui()

## Nach jeder Änderung: Bilder, Staub, Ton, und die Figur steht niemandem im Weg
func _settle(i: Dictionary) -> void:
	_refresh()
	if g.empire.has_method("placed"): g.empire.placed(i.uid)
	else: g.burst(_at(i.x, i.z, 0.5), Color("e8dcc4"), 16, "wolke", 1.2)
	g.sfx.play("hammer")
	_step_aside(i)

func _refresh() -> void:
	g.works.refresh()
	g.empire.refresh()
	g._farm_props()
	if g.dinge.has_method("refresh"): g.dinge.refresh()

func _step_aside(i: Dictionary) -> void:
	if i.is_empty() or i.k in ["weg", "tor"]: return
	var p: Vector3 = g.walker.position
	var lat := p.x - Track.cx(-p.z)
	if not Bau.hit(Bau.corners(Vector2.ONE * 0.8, lat, p.z, 0.0), Bau.corners(Bau.size(i.k, i.get("s", "")), i.x, i.z, i.r)): return
	var s := Bau.spot("laterne", lat, p.z)
	g.walker.place(-s[1], s[0])

func say(t: String) -> void:
	_note = t
	_note_t = 3.2

# --- Auswählen ------------------------------------------------------------------------

## Was steht unter diesem Bildpunkt? uid, -2 = Shop, -1 = nichts
func under(p: Vector2) -> int:
	var o: Vector3 = g.cam.project_ray_origin(p)
	var d: Vector3 = g.cam.project_ray_normal(p)
	var best := INF
	var out := -1
	for i in Bau.items + [{"uid": -2, "k": "shop", "x": Bau.SHOP[0], "z": Bau.SHOP[1], "r": Bau.SHOP[2]}]:
		if not Bau.shown(i): continue
		var sz: Vector2 = Bau.SHOP[3] if i.uid == -2 else Bau.size(i.k, i.get("s", ""))
		var h := 4.0 if i.uid == -2 else tall(i.k)
		var inv := Transform3D(Basis(Vector3.UP, deg_to_rad(i.r)), _at(i.x, i.z)).affine_inverse()
		var hit = AABB(Vector3(-sz.x / 2 - 0.2, 0, -sz.y / 2 - 0.2), Vector3(sz.x + 0.4, h, sz.y + 0.4)).intersects_ray(inv * o, inv.basis * d)
		if hit != null and (inv * o).distance_to(hit) < best:
			best = (inv * o).distance_to(hit)
			out = i.uid
	if out == -1:                    # knapp daneben ist auch getroffen: Laternen sind dünn
		best = 34.0
		for i in Bau.items:
			var c := _at(i.x, i.z, tall(i.k) / 2)
			if Bau.shown(i) and not g.cam.is_position_behind(c) and g.cam.unproject_position(c).distance_to(p) < best:
				best = g.cam.unproject_position(c).distance_to(p)
				out = i.uid
	return out

func pick_at(p: Vector2) -> void:
	var hit := under(p)
	_pick(maxi(hit, -1))
	if hit == -2:
		say("Der Shop bleibt. Oma Resi auch.")
		g.sfx.play("quak")

func _pick(id: int) -> void:
	if id >= 0 and id != uid: g.sfx.play("coin", -4.0, 1.2)
	uid = id
	_sure = 0
	_show_ui()

# --- Eingaben: Maus, Tasten, Finger, Gamepad ---------------------------------------------

func event(e: InputEvent) -> void:
	if what == "": return
	if g.panels.partying():          # der Jubel zuerst, Klicks und Gamepad fängt er selbst ab
		if e is InputEventKey and e.pressed and not e.echo and g.panels._party_t < 4.6: g.panels._party_end()
		return
	if e is InputEventScreenTouch:
		if e.pressed: _finger_down(e)
	elif e is InputEventScreenDrag: _finger_move(e)
	elif e is InputEventMouse:
		if e.device == InputEvent.DEVICE_ID_EMULATION: return
		if e is InputEventMouseMotion: _mouse_move(e)
		elif e.pressed: _mouse_down(e)
	elif e is InputEventMagnifyGesture: _zoom(1.0 / maxf(e.factor, 0.2))
	elif e is InputEventKey and e.pressed: _key(e)
	elif e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.4: _use_pad(true)
	elif e is InputEventJoypadButton and e.pressed:
		_use_pad(true)
		match e.button_index:
			JOY_BUTTON_A: act()
			JOY_BUTTON_B: back()
			JOY_BUTTON_LEFT_SHOULDER: turn(1)
			JOY_BUTTON_RIGHT_SHOULDER: turn(-1)
			JOY_BUTTON_DPAD_UP: menu()
			JOY_BUTTON_START: leave()

## Loslassen zählt auch über einem Knopf, sonst bliebe ein Finger hängen
func _input(e: InputEvent) -> void:
	if what == "": return
	if e is InputEventScreenTouch and not e.pressed and _fingers.has(e.index):
		var f: Dictionary = _fingers[e.index]
		_fingers.erase(e.index)
		_pinch = 0.0
		if f.grab or f.far or not _fingers.is_empty() or e.canceled: return
		if what == "look": pick_at(e.position)
		else: _to(e.position)
	elif e is InputEventMouseButton and not e.pressed and e.button_index == _btn:
		var was := _btn
		_btn = 0
		if was != MOUSE_BUTTON_LEFT: return
		if what == "look":
			if not _drag: pick_at(e.position)
		else: act()

func _key(e: InputEventKey) -> void:
	match e.keycode:
		KEY_Q: turn(1)
		KEY_R: turn(-1)
		KEY_SPACE, KEY_ENTER, KEY_KP_ENTER, KEY_E:
			if not e.echo and what != "look": act()
		KEY_ESCAPE:
			if not e.echo: back()
		KEY_H:
			if not e.echo: menu()

func _mouse_down(e: InputEventMouseButton) -> void:
	_use_pad(false)
	_mouse = e.position
	var way := {MOUSE_BUTTON_WHEEL_UP: 1, MOUSE_BUTTON_WHEEL_LEFT: 1, MOUSE_BUTTON_WHEEL_DOWN: -1, MOUSE_BUTTON_WHEEL_RIGHT: -1}.get(e.button_index, 0) as int
	if way != 0:                     # mit Umschalt wird aus dem Rad mancherorts ein Querrad
		if e.shift_pressed or e.button_index in [MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]: turn(way)
		else: _zoom(0.88 if way > 0 else 1.0 / 0.88)
		return
	_btn = e.button_index
	_drag = false
	if _btn == MOUSE_BUTTON_LEFT and what != "look" and not _follow and not _on_ghost(e.position) and Time.get_ticks_msec() - _last >= AGAIN:
		_follow = true
		_to(e.position)

func _mouse_move(e: InputEventMouseMotion) -> void:
	_mouse = e.position
	if _btn != 0 and not _drag:
		_stray += e.relative.length()
		if _stray < TAP * 0.6 and _btn == MOUSE_BUTTON_LEFT: return
		_drag = true
		_stray = 0.0
	if _btn == MOUSE_BUTTON_RIGHT or _btn == MOUSE_BUTTON_LEFT and what == "look": _pan(e.relative)
	elif _btn == MOUSE_BUTTON_MIDDLE: _swing(e.relative * 0.005)
	elif what != "look" and g._glide >= 1.0:
		if not _follow:
			_stray += e.relative.length()
			if _stray < 24.0: return
			_follow = true
			_use_pad(false)
		_to(_mouse)

func _finger_down(e: InputEventScreenTouch) -> void:
	g.hud.set_touch()
	_use_pad(false)
	_follow = false
	var grab: bool = _fingers.is_empty() and what != "look" and _on_ghost(e.position)
	var v := ground(e.position)
	_fingers[e.index] = {"start": e.position, "pos": e.position, "grab": grab, "far": false, "off": Vector2(x, z) - v if v.is_finite() else Vector2.ZERO}
	_pinch = 0.0
	if _fingers.size() > 1:
		for f in _fingers.values():
			f.grab = false
			f.far = true

func _finger_move(e: InputEventScreenDrag) -> void:
	if not _fingers.has(e.index): return
	var f: Dictionary = _fingers[e.index]
	f.pos = e.position
	if f.pos.distance_to(f.start) > TAP: f.far = true
	if _fingers.size() > 1:
		var p: Array = _fingers.values()
		var wide: float = p[0].pos.distance_to(p[1].pos)
		if _pinch > 1.0 and wide > 1.0: _zoom(_pinch / wide)
		_pinch = wide
		_pan(e.relative / _fingers.size())
	elif f.grab: _to(f.pos, f.off)
	elif f.far: _pan(e.relative)

func _use_pad(on: bool) -> void:
	if pad == on: return
	pad = on
	_show_ui()

# --- Kamera ----------------------------------------------------------------------------

## Meter je Bildpunkt in Bildmitte
func _scale() -> float: return 2.0 * _d * tan(deg_to_rad(FOV / 2)) / maxf(_ui.size.y, 1.0)

func _pan(d: Vector2) -> void: _shift(-Vector2(d.x, d.y / sin(-_tilt)) * _scale())

## v in Metern: rechts und nach unten im Bild
func _shift(v: Vector2) -> void:
	var w := v.rotated(-_turn)
	_mid = _at(clampf(_mid.x + w.x, -84.0, 84.0), clampf(_mid.z + w.y, -16.0, 172.0))

func _zoom(f: float) -> void: _dist = clampf(_dist * f, NEAR, FAR)

func _swing(v: Vector2) -> void:
	_turn = wrapf(_turn - v.x, -PI, PI)
	_tilt = clampf(_tilt - v.y, -1.35, -0.5)

func camera(cam: Camera3D, blend: float) -> void:
	var f := minf(blend * 1.6, 1.0)
	_eye = _eye.lerp(_mid, f)
	_d = lerpf(_d, _dist, f)
	var b := Basis.from_euler(Vector3(_tilt, _turn, 0))
	cam.transform = Transform3D(b, _eye + b * Vector3(0, 0, _d))
	cam.fov = lerpf(cam.fov, FOV, f)
	cam.h_offset = 0.0
	cam.v_offset = 0.0

func _axes(a: JoyAxis, b: JoyAxis) -> Vector2:
	var v := Vector2(Input.get_joy_axis(0, a), Input.get_joy_axis(0, b))
	return v if v.length() > 0.2 else Vector2.ZERO

func _process(dt: float) -> void:
	if what == "": return
	dt = minf(dt / maxf(Engine.time_scale, 0.001), 0.1)
	_note_t -= dt
	if Bau.lifted >= 0 and Bau.by(uid).is_empty(): look()
	var before := _mid
	if not g.panels.partying(): _steer(dt)
	if what != "look":
		if _follow and not pad and _btn != MOUSE_BUTTON_RIGHT and (_mid != before or _eye.distance_to(_mid) > 0.05) and g._glide >= 1.0: _to(_mouse)
		if _keys.turn.button_pressed:
			_hold += dt
			if _hold > 0.4:
				_hold -= 0.12
				turn(1)
		else: _hold = 0.0
	if _rev != Bau.rev:
		_rev = Bau.rev
		_outlines()
		if what != "look": _check()
	_tick_ui()

## Was gehalten wird: Tasten schieben die Kamera, der linke Stick die Vorschau
func _steer(dt: float) -> void:
	var fast := _dist * 0.9 * dt
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): v.x -= 1
	if Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): v.x += 1
	if Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): v.y -= 1
	if Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): v.y += 1
	if v != Vector2.ZERO: _shift(v.normalized() * fast)
	for f in _fingers.values():      # Finger mit Ding am Bildrand: die Kamera kommt mit
		if not f.grab or not f.far: continue
		var s := _ui.size
		var edge := Vector2(float(f.pos.x > s.x - 60.0) - float(f.pos.x < 60.0), float(f.pos.y > s.y - 60.0) - float(f.pos.y < 60.0))
		if edge != Vector2.ZERO:
			_shift(edge * fast * 0.7)
			_to(f.pos, f.off)
	var l := _axes(JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y)
	var c := _axes(JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y)
	if l != Vector2.ZERO or c != Vector2.ZERO: _use_pad(true)
	if l != Vector2.ZERO:
		if what == "look":
			if uid < 0: _shift(l * fast)      # mit Auswahl wählt der Stick zwischen den Knöpfen
		else:
			var w := (l * l.length() * fast * 0.7).rotated(-_turn)
			_lay(_raw.x + w.x, _raw.y + w.y)
	if pad and what != "look": _mid = _at(x, z)
	if c != Vector2.ZERO: _swing(c * dt * Vector2(1.8, 1.0))
	var t := Input.get_joy_axis(0, JOY_AXIS_TRIGGER_LEFT) - Input.get_joy_axis(0, JOY_AXIS_TRIGGER_RIGHT)
	if absf(t) > 0.1: _zoom(1.0 + t * dt * 1.5)

# --- Bodenlinien ---------------------------------------------------------------------------

func _strip(st: SurfaceTool, a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var n := maxi(ceili(a.distance_to(b) / 2.0), 1) if minf(a.y, b.y) < 0.0 else 1      # nur am Hang braucht es Zwischenpunkte
	var q := (b - a).normalized().orthogonal() * w * 0.5
	for i in n: _quad(st, [a.lerp(b, float(i) / n) - q, a.lerp(b, float(i + 1) / n) - q, a.lerp(b, float(i + 1) / n) + q, a.lerp(b, float(i) / n) + q], col, 0.14)

func _quad(st: SurfaceTool, p: Array, col: Color, up: float) -> void:
	st.set_color(col)
	for i in [0, 1, 2, 0, 2, 3]: st.add_vertex(_at(p[i].x, p[i].y, up))

func _frame(st: SurfaceTool, q: PackedVector2Array, w: float, col: Color) -> void:
	for i in 4: _strip(st, q[i], q[(i + 1) % 4], w, col)

func _begin() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

## Umrisse aller Dinge und die Grenze, bis zu der man bauen darf: ein einziges Netz, neu nur nach Änderungen
func _outlines() -> void:
	var st := _begin()
	for i in Bau.items:
		if Bau.shown(i): _frame(st, Bau.corners(Bau.size(i.k, i.get("s", "")), i.x, i.z, i.r), 0.14, Color(1, 1, 1, 0.42))
	_frame(st, Bau.corners(Bau.SHOP[3], Bau.SHOP[0], Bau.SHOP[1], Bau.SHOP[2]), 0.2, Color(1, 0.75, 0.3, 0.6))
	var edge := Color(1, 0.85, 0.35, 0.5)
	var front := -15.5 if what == "look" or Bau.src(k) in ["hof", "deko"] or k == "kuh" else -5.0
	var wide := func(d: float) -> float: return maxf(minf(Track.half(-d) - 1.0, Track.WIDE - 2.0), 24.0 if d <= 0.0 else 0.0)
	var d := front
	while d < Track.BACK - 3.0:
		var e := minf(d + (2.0 if d < 16.0 else 200.0), Track.BACK - 3.0)
		for side in [-1.0, 1.0]: _strip(st, Vector2(side * wide.call(d), d), Vector2(side * wide.call(e), e), 0.3, edge)
		d = e
	for y in [front, Track.BACK - 3.0]: _strip(st, Vector2(-wide.call(y), y), Vector2(wide.call(y), y), 0.3, edge)
	_lines.mesh = st.commit()
	_show_mark()

func _show_mark() -> void:
	_mark.mesh = null
	var i := Bau.by(uid)
	if i.is_empty(): return
	var st := _begin()
	var sz := Bau.size(i.k, i.get("s", ""))
	if what == "move": _frame(st, Bau.corners(sz, i.x, i.z, i.r), 0.16, Color(1, 1, 1, 0.5))      # hier stand es
	else: _frame(st, Bau.corners(sz + Vector2.ONE * 0.3, i.x, i.z, i.r), 0.3, Color("ffe14a"))
	_mark.mesh = st.commit()

func _floor() -> void:
	var st := _begin()
	var col := GREEN if why == "" else RED
	var sz := Bau.size(k, form)
	var q := Bau.corners(sz, x, z, r)
	var nx := maxi(ceili(sz.x / 2.0), 1) if minf(minf(q[0].y, q[1].y), minf(q[2].y, q[3].y)) < 0.0 else 1
	var nz := maxi(ceili(sz.y / 2.0), 1) if nx > 1 or q[0].y < 0.0 else 1
	var at := func(u: float, v: float) -> Vector2: return q[0].lerp(q[1], u).lerp(q[3].lerp(q[2], u), v)
	for a in nx:
		for b in nz: _quad(st, [at.call(float(a) / nx, float(b) / nz), at.call(float(a + 1) / nx, float(b) / nz), at.call(float(a + 1) / nx, float(b + 1) / nz), at.call(float(a) / nx, float(b + 1) / nz)], Color(col, 0.42), 0.1)
	_frame(st, q, 0.2, col)
	_tile.mesh = st.commit()
	st = _begin()
	var fwd := (q[0] - q[3]).normalized()                 # Pfeil: dort ist vorn
	var side := (q[1] - q[0]).normalized()
	var tip := (q[0] + q[1]) / 2 + fwd * 2.3
	var base := tip - fwd * 1.5
	st.set_color(Color.WHITE)
	for p: Vector2 in [tip, base + side * 1.1, base - side * 1.1]: st.add_vertex(_at(p.x, p.y, 0.18))
	_strip(st, base - fwd * 0.6, base, 0.7, Color.WHITE)
	_arrow.mesh = st.commit()

# --- Knöpfe ------------------------------------------------------------------------------

func _build_ui() -> void:
	_ui = Control.new()
	_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.visible = false
	g.hud.add_child(_ui)
	g.hud.move_child(_ui, g.panels.get_index())            # Jubel und Fenster liegen darüber
	_ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var money := _box(Control.PRESET_TOP_LEFT, Vector2(12, 12))
	_cash = _line(money, 26, Color("ffe26b"))
	var head := _box(Control.PRESET_CENTER_TOP, Vector2(0, 12))
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	head.add_child(v)
	_title = _line(v, 21, Color.WHITE)
	_text = _line(v, 18, GREEN)
	for l: Label in [_title, _text]:
		l.custom_minimum_size.x = 470
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	_ui.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	top.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	top.offset_right = -12
	top.offset_top = 12
	_key_button(top, "menu", "BAUMENÜ", 17, Vector2(112, 56), Color("2f6fb0"), menu)
	_key_button(top, "done", "FERTIG", 19, Vector2(112, 56), Color("3f8f46"), leave)
	var low := VBoxContainer.new()
	low.mouse_filter = Control.MOUSE_FILTER_IGNORE
	low.alignment = BoxContainer.ALIGNMENT_END
	low.add_theme_constant_override("separation", 8)
	_ui.add_child(low)
	low.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	low.grow_vertical = Control.GROW_DIRECTION_BEGIN
	low.offset_bottom = -14
	_hint = _line(low, 17, Color.WHITE)
	_hint.add_theme_color_override("font_outline_color", Color(0.12, 0.09, 0.06, 0.9))
	_hint.add_theme_constant_override("outline_size", 9)
	_bar = PanelContainer.new()
	_bar.add_theme_stylebox_override("panel", Hud.style(Color(0.08, 0.08, 0.12, 0.82), 9))
	_bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	low.add_child(_bar)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_bar.add_child(h)
	_name = _line(h, 19, Color("ffe98a"))
	_key_button(h, "move", "VERSCHIEBEN", 19, Vector2(150, 64), Color("2f6fb0"), lift)
	_key_button(h, "up", "", 18, Vector2(170, 64), Color("3f8f46"), up)
	_key_button(h, "sell", "", 18, Vector2(170, 64), Color("a03a34"), sell)
	_key_button(h, "no", "ABBRECHEN", 20, Vector2(170, 64), Color("a03a34"), back)
	_key_button(h, "turn", "DREHEN", 20, Vector2(150, 64), Color("2f6fb0"), func() -> void: pass)
	_keys.turn.button_down.connect(turn.bind(1))
	_key_button(h, "ok", "HINSTELLEN", 22, Vector2(210, 64), Color("3f8f46"), act)
	_cross = Control.new()           # Fadenkreuz fürs Gamepad
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(_cross)
	_cross.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_cross.draw.connect(func() -> void:
		_cross.draw_arc(Vector2.ZERO, 20, 0, TAU, 32, Color("2b2430"), 7, true)
		_cross.draw_arc(Vector2.ZERO, 20, 0, TAU, 32, Color("ffe14a"), 4, true)
		_cross.draw_circle(Vector2.ZERO, 4, Color("ffe14a")))

func _box(preset: int, at: Vector2) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Hud.style(Color(0.08, 0.08, 0.12, 0.72), 9))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui.add_child(p)
	p.set_anchors_and_offsets_preset(preset)
	p.grow_horizontal = Control.GROW_DIRECTION_BOTH if at.x == 0.0 else Control.GROW_DIRECTION_END
	p.offset_left = at.x
	p.offset_right = at.x
	p.offset_top = at.y
	return p

func _line(p: Control, size: int, col: Color) -> Label:
	var l := Hud.text("", size, col)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(l)
	return l

func _key_button(p: Control, id: String, t: String, size: int, least: Vector2, col: Color, go: Callable) -> void:
	var b := Hud.button(t, size, least, col)
	b.pressed.connect(go)
	var sb := Hud.style(Color.TRANSPARENT, 8)
	sb.draw_center = false
	sb.set_border_width_all(4)
	sb.border_color = Color("fff2a0")
	b.add_theme_stylebox_override("focus", sb)
	p.add_child(b)
	_keys[id] = b

## Welche Knöpfe es gerade gibt
func _show_ui() -> void:
	if what == "": return
	var i := Bau.by(uid)
	var picked := what == "look" and not i.is_empty()
	var carry := what != "look"
	_keys.menu.visible = Farm.has("hammer")
	_keys.menu.text = "BAUMENÜ" if g.hud.is_touch or pad else "BAUMENÜ\n(H)"
	_bar.visible = picked or carry
	_name.visible = picked
	for id in ["move", "up", "sell"]: _keys[id].visible = picked
	for id in ["no", "turn", "ok"]: _keys[id].visible = carry
	_keys.ok.text = "HIERHIN" if what == "move" else "HINSTELLEN"
	if picked:
		_name.text = "%s%s" % [Bau.title(i.k, i.get("s", "")), "\nStufe %d" % i.n if Bau.src(i.k) in ["farm", "empire"] and i.k != "linien" else ""]
		_keys.up.visible = Bau.src(i.k) in ["farm", "empire"] and i.k != "linien"
		_keys.sell.visible = Bau.can_sell(i)
	_cross.visible = pad and what == "look" and not picked
	var focus: bool = pad and picked
	for id in ["move", "up", "sell"]: _keys[id].focus_mode = Control.FOCUS_ALL if focus else Control.FOCUS_NONE
	if focus and get_viewport().gui_get_focus_owner() == null: _keys.move.grab_focus()
	_rev = -1                        # Umrisse und Grenze passen zu dem, was man gerade tut
	_tick_ui()

func _tick_ui() -> void:
	_cash.text = Economy.fmt(Farm.bank) + " Taler"
	var i := Bau.by(uid)
	var tell := _note_t > 0.0 and _note != ""
	_text.pivot_offset = _text.size / 2
	if what == "look":
		_title.text = "UMBAUEN"
		_text.text = _note if tell else "Tipp ein Ding an" if i.is_empty() else "Was soll damit passieren?" if Bau.src(i.k) != "hof" else "Gehört zum Hof: verschieben ja, verkaufen nein"
		_hint.text = "Stick: umsehen  ·  A: auswählen  ·  Trigger: Zoom  ·  B: zurück" if pad else "Ziehen: Kamera  ·  Zwei Finger: Zoom" if g.hud.is_touch else "Klick: auswählen  ·  Ziehen oder WASD: Kamera  ·  Mausrad: Zoom  ·  Esc: zurück"
		if not i.is_empty():
			_keys.up.disabled = not Bau.can_up(i)
			_keys.up.text = "VOLL\nAUSGEBAUT" if Bau.maxed(i.k) else "AUSBAUEN\n%s Taler" % Economy.fmt(Bau.price(i.k))
			if _sure > 0 and Time.get_ticks_msec() - _sure > 4000: _sure = 0
			_keys.sell.text = ("Sicher?" if _sure > 0 else "VERKAUFEN") + "\n+%s Taler" % Economy.fmt(Bau.worth(i))
	else:
		if what == "place" and why.begins_with("Da fehlen") and Bau.can_buy(k): _check()      # das Geld kam gerade herein
		_title.text = "%s%s" % [Bau.title(k, form), "  ·  %s Taler" % Economy.fmt(Bau.price(k)) if what == "place" else " verschieben"]
		_text.text = _note if tell else why if why != "" else "Passt! Der Pfeil zeigt nach vorn."
		_hint.text = "Stick: bewegen  ·  L1 / R1: drehen  ·  A: hinstellen  ·  B: zurück" if pad else "Vorschau ziehen  ·  Daneben ziehen: Kamera  ·  Zwei Finger: Zoom" if g.hud.is_touch else "Klick: hinstellen  ·  Q / R: drehen  ·  Mausrad: Zoom  ·  WASD: Kamera  ·  Esc: zurück"
		_keys.ok.modulate = Color.WHITE if why == "" else Color(0.6, 0.6, 0.6)
	_text.add_theme_color_override("font_color", Color("ffe98a") if tell or what == "look" else GREEN if why == "" else Color("ff8a7a"))
