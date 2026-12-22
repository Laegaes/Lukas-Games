class_name Party
extends Node3D
## Mitspieler: zeigt ihre Figuren und Laibe, schickt die eigene Lage, erkennt Nähe und Rempler.

signal told(text: String)
signal start_asked(d: Dictionary)
signal infected                       # Käserausch eines Freundes in der Nähe
signal status(text: String)
signal map_asked(i: int)
signal boom(pos: Vector3, col: Color)
signal called(pos: Vector3)

const RATE := 1.0 / 15.0
static var mates := {}                # Nummer -> {name, look, skin, score}; überlebt den Szenenwechsel
var g: Node
var near := false
var _n := {}                          # Nummer -> Knoten und Zielwerte
var _wait := 0.0
var _heard := {}                      # "Nummer Art" -> Zeit der letzten Nachricht

static func num(v, fallback := 0.0, top := 1e7) -> float:       # Netzdaten nie blind vertrauen
	return clampf(float(v), -top, top) if (v is float or v is int) and is_finite(float(v)) else fallback

static func vec(v, fallback := Vector3.ZERO) -> Vector3:
	return Vector3(num(v[0]), num(v[1]), num(v[2])) if v is Array and v.size() == 3 else fallback

func hello() -> void:
	Net.send({"t": "l", "name": Profile.pname, "look": Profile.look, "skin": Profile.skin})

func poll() -> void:
	for e in Net.poll():
		if e is Dictionary: event(e)

## Wieder allein: vom Berg des Gastgebers zurück auf den eigenen
func home() -> void:
	if Maps.cur != Profile.map: map_asked.emit(Profile.map)

func event(e: Dictionary) -> void:
	var id := int(num(e.get("id", 0)))
	match str(e.get("ev", "")):
		"ready":
			Net.id = id
			for k in mates.keys(): drop(k)
			hello()
			status.emit("Deine Gruppe ist offen. Schick den Code an deine Freunde!" if id == 0 else "Verbunden! Ihr seht euch auf der Alm.")
		"error":
			if not Net.on(): Net.leave()
			status.emit(str(e.get("d", "")).left(80))
		"join":
			hello()
			for k in mates: Net.send({"t": "l", "who": k, "name": mates[k].name, "look": mates[k].look, "skin": mates[k].skin})
			Net.send({"t": "w", "map": Maps.cur})
		"leave":
			if id == 0 and Net.id != 0:
				told.emit("Der Gastgeber ist weg. Du spielst allein weiter.")
				Net.leave()
				for k in mates.keys(): drop(k)
				home()
			elif mates.has(id):
				told.emit("%s ist nach Hause gegangen." % mates[id].name)
				drop(id)
		"msg":
			if e.get("d") is Dictionary: message(id, e.d)

## Jodeln und Losrollen: höchstens alle 0,4 s pro Freund, sonst legt ein Dauerfeuer das Spiel lahm
func _spam(id: int, t: String) -> bool:
	var now := Time.get_ticks_msec()
	var k := "%d %s" % [id, t]
	if now - int(_heard.get(k, -1000)) < 400: return true
	_heard[k] = now
	return false

func message(id: int, d: Dictionary) -> void:
	match str(d.get("t", "")):
		"l":
			if id == 0 and d.has("who"): id = int(num(d.who))
			if id == Net.id: return
			var fresh := not mates.has(id)
			if fresh and (id < 0 or mates.size() >= 8): return      # mehr als sechs Spieler gibt es nicht
			var look := Looks.default_look()
			var l = d.get("look")
			if l is Dictionary:
				for k: String in look:
					if k.begins_with("c_"): look[k] = clampi(int(num(l.get(k, 0))), 0, Looks.PALETTE.size() - 1)
					elif str(l.get(k, "")) in Looks.ITEMS[k]: look[k] = str(l[k])
			var skin := str(d.get("skin", ""))
			mates[id] = {"name": str(d.get("name", "Senn")).left(14), "look": look, "skin": skin if skin in Skins.LIST else "", "score": mates[id].score if not fresh else 0.0}
			if _n.has(id): _drop_node(id)
			if fresh:
				told.emit("%s ist dabei!" % mates[id].name)
				if Net.id != 0 and id != 0: hello()
		"w":
			if id == 0:
				var m := clampi(int(num(d.get("map", 0))), 0, Maps.LIST.size() - 1)
				if m != Maps.cur: map_asked.emit(m)
		"map":
			if id == 0: map_asked.emit(clampi(int(num(d.get("m", 0))), 0, Maps.LIST.size() - 1))
		"go":
			if mates.has(id) and not _spam(id, "go"): start_asked.emit({"who": mates[id].name})
		"r":
			if _n.has(id) and _n[id].cheese.visible and g.riding() and _n[id].pos.distance_to(g.lead.global_position) < 45.0: infected.emit()
		"b": boom.emit(vec(d.get("p")), Color.from_hsv(clampf(num(d.get("h")), 0, 1), 0.7, 0.95))
		"j": if mates.has(id) and not _spam(id, "j"): called.emit(_n[id].pos if _n.has(id) else Vector3.ZERO)
		"p":
			if mates.has(id): _state(id, d)

func _state(id: int, d: Dictionary) -> void:
	if not _n.has(id): _make(id)
	var n: Dictionary = _n[id]
	n.pos = vec(d.get("p"), n.pos)
	n.vel = vec(d.get("v")).limit_length(90.0)
	n.yaw = num(d.get("y"))
	n.age = 0.0
	n.fig.speed = clampf(num(d.get("s")), 0, 90)
	var pose := str(d.get("o", "idle"))
	n.fig.pose = pose if pose in ["idle", "run", "push", "ride", "air", "fly", "slide", "lie", "dance", "wave", "sleep", "sit", "milk", "stir", "lever", "pour", "lift", "drop"] else "idle"
	n.r = clampf(num(d.get("r")), 0.0, 5.0)
	n.cheese.visible = n.r > 0.0
	n.cheese.material_override = Skins.material(mates[id].skin, d.get("g", false) == true)
	mates[id].score = maxf(num(d.get("c"), 0.0, 1e15), 0.0)

func _make(id: int) -> void:
	var f := Figure.new()
	f.dress(mates[id].look)
	add_child(f)
	var c := MeshInstance3D.new()
	c.mesh = Meshes.cheese(Economy.SORTS[1])
	c.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(c)
	var l := Label3D.new()
	l.text = mates[id].name
	l.font_size = 60
	l.outline_size = 16
	l.pixel_size = 0.009
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.modulate = Color("9fe8ff")
	l.physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	add_child(l)
	_n[id] = {"fig": f, "cheese": c, "label": l, "pos": Vector3.ZERO, "vel": Vector3.ZERO, "yaw": 0.0, "age": 0.0, "r": 0.0, "roll": 0.0}

func _drop_node(id: int) -> void:
	for k in ["fig", "cheese", "label"]: _n[id][k].queue_free()
	_n.erase(id)

func drop(id: int) -> void:
	mates.erase(id)
	if _n.has(id): _drop_node(id)

func _process(dt: float) -> void:
	poll()
	near = false
	for id in _n:
		var n: Dictionary = _n[id]
		n.age += dt
		var want: Vector3 = n.pos + n.vel * minf(n.age, 0.25)
		var f: Figure = n.fig
		f.position = want if f.position.distance_to(want) > 30.0 else f.position.lerp(want, minf(dt * 14.0, 1.0))
		f.rotation.y = lerp_angle(f.rotation.y, n.yaw, minf(dt * 10.0, 1.0))
		f.visible = n.age < 4.0
		mates[id].away = not f.visible        # Tab im Hintergrund
		if not f.visible: n.cheese.visible = false
		n.label.position = f.position + Vector3.UP * 2.7
		n.label.visible = f.visible
		if n.cheese.visible:
			var push: bool = f.pose == "push"
			var b := Basis(Vector3.UP, f.rotation.y)
			n.roll -= n.vel.length() / maxf(n.r, 0.3) * dt
			n.cheese.global_transform = Transform3D(b * Basis(Vector3.RIGHT, n.roll).scaled(Vector3.ONE * n.r), f.position + (b * Vector3(0, 0, -n.r - 0.75) + Vector3.UP * n.r if push else Vector3.DOWN * n.r * 0.97))
			if g.riding() and not push:
				var d: Vector3 = g.lead.global_position - n.cheese.global_position
				near = near or d.length() < 22.0
	_wait -= dt
	if Net.on() and _wait <= 0.0:
		_wait = RATE
		_send()

func _send() -> void:
	var h: Figure = g.hero
	var v := Vector3.ZERO
	var r := 0.0
	if is_instance_valid(g.lead) and g.in_round() and not g._thrown and g.state <= 2:
		v = g.lead.linear_velocity
		r = g.lead.r
	elif g.state == 4: v = g.walker.velocity if not g.walker.is_on_floor() or g.hero.speed > 0.5 else Vector3.ZERO
	var d := {"t": "p", "p": _r(h.position), "v": _r(v), "y": snappedf(h.rotation.y, 0.01), "o": h.pose, "s": snappedf(h.speed, 0.1), "r": snappedf(r, 0.01), "c": floorf(Farm.sold), "g": g.shiny}
	Net.send(d)

static func _r(v: Vector3) -> Array:
	return [snappedf(v.x, 0.01), snappedf(v.y, 0.01), snappedf(v.z, 0.01)]

## Sanfter Rempler: fremde Laibe schubsen den eigenen zur Seite
func shove(c: Cheese, dt: float) -> bool:
	var hit := false
	for id in _n:
		var n: Dictionary = _n[id]
		if not n.cheese.visible or n.fig.pose == "push": continue
		var d: Vector3 = c.global_position - n.cheese.global_position
		d.y = 0.0
		if d.length() < c.r + n.r and d.length() > 0.01:
			c.linear_velocity += d.normalized() * 60.0 * dt
			hit = true
	return hit
