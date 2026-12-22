# godot --headless --fixed-fps 60 --path . --script res://tests/test_hud.gd
# Bedienung: nichts ragt aus dem Bild oder überdeckt sich (alle Auflösungen), Mengenkauf, Einstieg, Bauhammer, Baumodus mit Maus, Finger und Gamepad, Erfolge, Speichern.
extends SceneTree

const SIZES := [[1280, 720, false], [1920, 1080, false], [3440, 1440, false], [2340, 1080, true], [1334, 750, true], [2048, 1536, true]]
var failed := 0
var g: Node

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func wait(n: int) -> void:
	for i in n: await physics_frame
	await process_frame

func _initialize() -> void:
	await process_frame
	Profile.write = false
	if await run() != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

## Rechteck des sichtbaren Inhalts (bei Text nur die Schrift, nicht der leere Kasten)
func rect(c: Control) -> Rect2:
	var r: Rect2 = c.get_global_transform() * Rect2(Vector2.ZERO, c.size)      # stimmt auch für gedrehte Pfeile
	if c is Label and c.autowrap_mode == TextServer.AUTOWRAP_OFF:
		var w := 0.0
		for line in c.text.split("\n"): w = maxf(w, c.get_theme_font("font").get_string_size(line, 0, -1, c.get_theme_font_size("font_size")).x)
		var h: float = c.get_line_count() * c.get_line_height()
		r.position.x += {0: 0.0, 1: (r.size.x - w) / 2, 2: r.size.x - w}.get(c.horizontal_alignment, 0.0)
		r.size = Vector2(w, h)
	return r

func parts() -> Array:
	var out: Array = []
	for c in g.hud._root.get_children() + g.hud._title.get_children() + g.hud._mid.get_children():
		if not c is Control or not c.is_visible_in_tree() or c in [g.hud._title, g.hud._white, g.hud._mid, g.hud._ptr]: continue
		if c is Label and c.text == "": continue
		if rect(c).size.x > 1.0: out.append(c)
	return out

func clean(label: String) -> void:
	await wait(4)
	var full: Rect2 = Rect2(Vector2.ZERO, g.hud._root.size)
	var list := parts()
	var bad := ""
	for i in list.size():
		if not full.grow(1).encloses(rect(list[i])): bad += "\n      Rand: %s %s" % [name_of(list[i]), rect(list[i])]
		for j in range(i + 1, list.size()):
			if rect(list[i]).grow(-3).intersects(rect(list[j]).grow(-3)): bad += "\n      Überdeckt: %s %s  mit  %s %s" % [name_of(list[i]), rect(list[i]), name_of(list[j]), rect(list[j])]
	ok(bad == "", "%s (%d Teile)%s" % [label, list.size(), bad])

## Zahl auf der Kette, Chip oder Karte
func card(id: String) -> Dictionary:
	for c in g.panels._cards:
		if c.id == id: return c
	return {}

func chips() -> Array: return g.hud._chips.keys().filter(func(k): return g.hud._chips[k].visible)

func say(at: String, text: String) -> void:
	ok(Guide.step().at == at and g.hud.todo().contains(text), g.hud.todo().replace("\n", " / "))

func name_of(c: Control) -> String:
	if "text" in c: return c.text.left(24)
	return "links" if c == g.hud._panel else "Menü" if c == g.hud._menu else c.get_class()

func key(k: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = down
	root.push_input(e, true)

func mouse(p: Vector2, b := 0, down := true, shift := false) -> void:
	var e: InputEventMouse = InputEventMouseButton.new() if b else InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	e.shift_pressed = shift
	if b:
		e.button_index = b
		e.pressed = down
	else:
		e.relative = p - g.bauen._mouse
	root.push_input(e, true)

func click(p: Vector2) -> void:
	mouse(p, MOUSE_BUTTON_LEFT)
	mouse(p, MOUSE_BUTTON_LEFT, false)

func press(id: String) -> void:           # Knopf im Baumodus, mit der Maus wirklich getroffen
	await process_frame
	click(g.bauen._keys[id].get_global_rect().get_center())

func finger(i: int, p: Vector2, down := true) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = down
	root.push_input(e, true)

func slide(i: int, a: Vector2, b: Vector2) -> void:
	for n in 5:
		var e := InputEventScreenDrag.new()
		e.index = i
		e.position = a.lerp(b, (n + 1) / 5.0)
		e.relative = (b - a) / 5.0
		root.push_input(e, true)

func joy(b: JoyButton) -> void:
	for down in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = down
		root.push_input(e, true)

func stick(a: JoyAxis, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func at(x: float, z: float) -> Vector2: return g.cam.unproject_position(g.track.world(-z, x))      # Bildpunkt über einem Fleck auf der Alm
func settled() -> void: await wait(75)       # die Kamera ist angekommen
func later() -> void: g.bauen._last = -9999  # der Schutz gegen Doppelklicks ist vorbei
func stand(k: String) -> Dictionary: return Bau.first(k)

## Bauhammer mit Maus, Finger und Gamepad: Das Geld stimmt nach jedem Schritt, und man kommt überall wieder heraus
func build_mode() -> void:
	var b: Bauen = g.bauen
	Profile.read({})
	Farm.reset()
	Empire.reset()
	Farm.sold = 1000.0
	Profile.feats = {}
	Bau.sync()
	g.works.refresh()
	g.empire.refresh()
	g.walker.place(0.0, 0.0)

	# Kuh aus dem Shop, ohne Hammer
	Farm.bank = 100.0
	g.open_panel("shop")
	g.panels.jump_to("kuh")
	card("kuh").b.pressed.emit()
	ok(g.state == g.St.BAU and b.what == "place" and not g.panels.visible and Farm.bank == 100.0 and Farm.level("kuh") == 0, "Kuh gekauft: Der Shop geht zu, das Hinstellen beginnt, bezahlt ist noch nichts")
	key(KEY_ESCAPE)
	ok(g.state == g.St.WALK and g.walker.active and Farm.bank == 100.0 and Bau.all("kuh").is_empty(), "Esc bricht ab, das Geld ist noch da")
	g.open_build("kuh")
	key(KEY_H)
	ok(b.what == "place", "ohne Hammer kein Baumenü, auch nicht von hier")
	await settled()
	key(KEY_SPACE)
	ok(Farm.level("kuh") == 1 and Bau.all("kuh").size() == 1 and Farm.bank == 40.0 and g.state == g.St.WALK, "Kuh steht, 60 Taler weg, für die nächste reicht es nicht: fertig")
	Farm.bank = 1e6
	g.open_build("kuh")
	b.act()
	var second := stand("kuh")
	ok(Farm.level("kuh") == 2 and b.what == "place" and b.why == "" and Farm.bank == 1e6 - 168.0, "Geld reicht: gleich die nächste, die Vorschau steht auf einem freien Platz")
	b.act()
	ok(Farm.level("kuh") == 2, "Doppelklick stellt nicht zwei hin")
	await press("done")
	ok(g.state == g.St.WALK and not second.is_empty(), "FERTIG beendet")
	Farm.lv.kuh = 13
	Bau.sync()
	Farm.bank = 1e9
	g.open_panel("shop")
	g.panels.jump_to("kuh")
	card("kuh").b.pressed.emit()
	ok(g.state == g.St.MENU and Farm.level("kuh") == 14 and Bau.all("kuh").size() == 13, "13 Kühe stehen: Der Kauf baut direkt aus (%d Stufen, %d Kühe, %d)" % [Farm.level("kuh"), Bau.all("kuh").size(), g.state])
	g.panels.close()
	Farm.lv.kuh = 0
	Farm.lv.hammer = 1
	Bau.sync()

	# Maus
	Farm.bank = 1e6
	g.start_build("presse")
	await settled()
	var m := at(2.0, 22.0)
	ok(b.ground(m).distance_to(Vector2(2.0, 22.0)) < 0.05 and b.ground(at(3.0, -9.0)).distance_to(Vector2(3.0, -9.0)) < 0.2, "Zeiger und Boden passen zusammen, auch am Hang")
	mouse(m + Vector2(40, 0))
	mouse(m)
	ok(Vector2(b.x, b.z) == Vector2(2.0, 22.0) and b.why == "", "Vorschau folgt der Maus und rastet ein")
	var r: float = b.r
	key(KEY_Q)
	mouse(m, MOUSE_BUTTON_WHEEL_UP, true, true)
	ok(b.r == fposmod(r + 30.0, 360.0), "Q und Umschalt mit Mausrad drehen je 15 Grad")
	key(KEY_R)
	var far: float = b._dist
	mouse(m, MOUSE_BUTTON_WHEEL_DOWN)
	ok(b._dist > far and b.r == fposmod(r + 15.0, 360.0), "Mausrad zoomt, R dreht zurück")
	var mid: Vector3 = b._mid
	mouse(m, MOUSE_BUTTON_RIGHT)
	mouse(m + Vector2(90, 40))
	mouse(m + Vector2(90, 40), MOUSE_BUTTON_RIGHT, false)
	ok(b._mid.distance_to(mid) > 1.0 and Farm.bank == 1e6 and not Farm.has("presse"), "rechte Maustaste schiebt nur die Kamera")
	await wait(40)
	mouse(at(14.0, 2.0) + Vector2(3, 0))
	mouse(at(14.0, 2.0))
	ok(b.why == "Der Shop bleibt, wo er ist", "rot: " + b.why)
	click(at(14.0, 2.0))
	ok(not Farm.has("presse") and Farm.bank == 1e6, "wo es rot ist, wird nichts gebaut und nichts bezahlt")
	mouse(at(2.0, 22.0))
	click(at(2.0, 22.0))
	var i := stand("presse")
	ok(i.x == 2.0 and i.z == 22.0 and i.r == fposmod(r + 15.0, 360.0) and Farm.bank == 1e6 - Farm.LIST.presse.cost and b.what == "look", "Klick stellt hin, bezahlt genau einmal, danach umsehen")
	ok(g.panels.partying(), "erste Presse: Jubel")
	key(KEY_ESCAPE)
	g.panels._party_t = 3.0
	key(KEY_ESCAPE)
	await wait(2)
	ok(not g.panels.partying() and b.what == "look", "Esc schließt zuerst den Jubel")

	# Umbauen mit der Maus: auswählen, verschieben, abbrechen, ausbauen, verkaufen
	await wait(30)
	click(at(2.0, 22.0))
	ok(b.uid == i.uid and b._bar.visible and b._keys.up.disabled and b._keys.sell.text.contains(Farm.num(Farm.LIST.presse.cost * 0.75)), "angetippt: " + b._name.text.replace("\n", ", ") + ", " + b._keys.sell.text.replace("\n", " "))
	await press("move")
	ok(b.what == "move" and not Bau.shown(i), "VERSCHIEBEN: Das Original ist in der Hand")
	var where := at(12.0, 26.0)
	mouse(where + Vector2(30, 0))
	mouse(where)
	ok(Vector2(b.x, b.z) == Vector2(12.0, 26.0) and i.x == 2.0 and Farm.data().bau.any(func(q): return q.k == "presse" and q.x == 2.0), "Vorschau wandert, im Spielstand steht noch der alte Platz")
	key(KEY_ESCAPE)
	ok(b.what == "look" and i.x == 2.0 and Bau.shown(i) and Bau.lifted == -1, "Esc stellt alles zurück")
	await press("move")
	mouse(where + Vector2(30, 0))
	mouse(where)
	mouse(where, MOUSE_BUTTON_WHEEL_RIGHT)
	later()
	click(where)
	ok(Vector2(i.x, i.z) == Vector2(12.0, 26.0) and i.r == fposmod(r, 360.0) and Bau.shown(i) and Farm.bank == 1e6 - Farm.LIST.presse.cost and Farm.level("presse") == 1, "verschoben und gedreht, kostet nichts")
	ok(Feats.value("move") >= 1.0 and "umzug1" in Feats.check(), "Erfolg Möbelpacker")
	later()
	click(at(12.0, 26.0))
	ok(b.uid == i.uid, "wieder ausgewählt")
	await press("sell")
	ok(b._keys.sell.text.begins_with("Sicher?") and Farm.has("presse"), "VERKAUFEN fragt nach")
	await press("sell")
	ok(Farm.has("presse"), "Doppelklick verkauft nicht")
	b._sure -= 1000
	await press("sell")
	ok(not Farm.has("presse") and stand("presse").is_empty() and Farm.bank == 1e6 - Farm.LIST.presse.cost * 0.25 and b.uid == -1, "zweiter Klick verkauft für 75 %")
	ok("weg1" in Feats.check() and Bau.shown(stand("presse_hand")), "Erfolg, und die Handpresse ist wieder da")
	b.pick_at(at(14.0, 2.0) - Vector2(0, 10))
	ok(b.uid == -1 and b._text.text != "" and b._note == "Der Shop bleibt. Oma Resi auch.", b._note)
	b._pick(stand("rampe").uid)
	ok(not b._keys.sell.visible and not b._keys.up.visible and b._keys.move.visible, "Käserampe: nur verschieben")
	b.sell()
	b.up()
	ok(not stand("rampe").is_empty() and Farm.bank == 1e6 - Farm.LIST.presse.cost * 0.25, "Hofdinge lassen sich nicht verkaufen")
	Farm.bank = 1e6
	b.start("robo")
	later()
	b.act()
	g.panels._party_end()
	b.look()
	b._pick(stand("robo").uid)
	await press("up")
	ok(stand("robo").n == 2 and Farm.level("robo") == 2 and Farm.bank == 1e6 - roundf(Farm.LIST.robo.cost) - roundf(Farm.LIST.robo.cost * Farm.LIST.robo.grow) and b.uid == stand("robo").uid, "AUSBAUEN: Stufe 2, bezahlt")
	key(KEY_ESCAPE)
	ok(b.what == "look" and b.uid == -1, "Esc: erst abwählen")
	key(KEY_ESCAPE)
	ok(g.state == g.St.WALK, "Esc: dann zurück auf die Alm")
	await wait(80)
	ok(g.cam.position.distance_to(g.hero.position) < 12.0, "die Kamera ist wieder bei dir")

	# Finger
	g.hud.set_touch()
	await wait(3)
	Farm.bank = 1e6
	g.start_build("band")
	await settled()
	var from := at(b.x, b.z)
	var old := Vector2(b.x, b.z)
	var aim := from + Vector2(-140, -50)
	finger(0, from)
	slide(0, from, aim)
	finger(0, aim, false)
	ok(Vector2(b.x, b.z).distance_to(old) > 2.0 and Vector2(b.x, b.z).distance_to(b.ground(aim)) < 0.6 and not Farm.has("band"), "ein Finger auf der Vorschau zieht sie, Loslassen baut noch nicht")
	mid = b._mid
	old = Vector2(b.x, b.z)
	var side := Vector2(100, 560)
	finger(0, side)
	slide(0, side, side + Vector2(120, -60))
	finger(0, side, false)
	ok(b._mid.distance_to(mid) > 1.0 and Vector2(b.x, b.z) == old, "daneben schiebt der Finger die Kamera")
	far = b._dist
	finger(0, Vector2(400, 300))
	finger(1, Vector2(500, 300))
	slide(1, Vector2(500, 300), Vector2(700, 300))
	finger(1, Vector2(700, 300), false)
	finger(0, Vector2(400, 300), false)
	ok(b._dist < far * 0.8 and b._fingers.is_empty() and Vector2(b.x, b.z) == old, "zwei Finger zoomen")
	finger(0, from)
	finger(0, b._keys.ok.get_global_rect().get_center(), false)
	ok(b._fingers.is_empty(), "Finger, der über einem Knopf loslässt, bleibt nicht hängen")
	await wait(30)
	var free: Array = Bau.spot("band", -6.0, 26.0)
	b._mid = g.track.world(-free[1], free[0])
	b._lay(free[0], free[1])
	await wait(40)
	r = b.r
	await press("turn")
	ok(b.r == fposmod(r + 15.0, 360.0), "Knopf DREHEN")
	await press("ok")
	ok(Farm.has("band") and Farm.bank == 1e6 - Farm.LIST.band.cost, "Knopf HINSTELLEN " + b.why)
	g.panels._party_end()
	g.start_build("")
	await wait(50)
	b._mid = g.track.world(-free[1], free[0])
	await wait(50)
	var tap := at(free[0], free[1])
	finger(0, tap)
	finger(0, tap, false)
	ok(b.uid == stand("band").uid, "Antippen wählt aus")
	await press("move")
	await press("no")
	ok(b.what == "look" and Bau.lifted == -1 and stand("band").x == free[0], "ABBRECHEN stellt zurück")
	b.leave()

	# Gamepad
	Farm.bank = 1e6
	joy(JOY_BUTTON_DPAD_UP)
	ok(g.panels.page == "bau", "Steuerkreuz hoch öffnet das Baumenü")
	joy(JOY_BUTTON_B)
	ok(g.state == g.St.WALK, "B schließt es")
	g.start_build("senn")
	await settled()
	old = Vector2(b.x, b.z)
	stick(JOY_AXIS_LEFT_X, 1.0)
	await wait(30)
	stick(JOY_AXIS_LEFT_X, 0.0)
	await wait(40)
	ok(Vector2(b.x, b.z).distance_to(old) > 3.0 and b.pad and at(b.x, b.z).distance_to(g.hud._root.size / 2) < 60.0, "linker Stick bewegt die Vorschau, die Kamera folgt")
	var turned: float = b._turn
	stick(JOY_AXIS_RIGHT_X, 1.0)
	await wait(20)
	stick(JOY_AXIS_RIGHT_X, 0.0)
	far = b._dist
	stick(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await wait(20)
	stick(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	r = b.r
	joy(JOY_BUTTON_LEFT_SHOULDER)
	ok(b._turn != turned and b._dist < far and b.r == fposmod(r + 15.0, 360.0), "rechter Stick schwenkt, Trigger zoomt, Schultertaste dreht")
	joy(JOY_BUTTON_B)
	ok(b.what == "look" and not Farm.has("senn") and Farm.bank == 1e6, "B bricht ab")
	b.start("senn")
	later()
	joy(JOY_BUTTON_A)
	ok(Farm.level("senn") == 1 and Farm.bank == 1e6 - Farm.LIST.senn.cost, "A stellt hin")
	g.panels._party_t = 3.0
	joy(JOY_BUTTON_A)
	await wait(2)
	ok(not g.panels.partying() and Farm.level("senn") == 1, "A schließt den Jubel, ohne gleich weiterzubauen")
	b.look()
	b._mid = Bau.xf(stand("senn")).origin
	await wait(60)
	joy(JOY_BUTTON_A)
	await wait(2)
	ok(b.uid == stand("senn").uid and root.gui_get_focus_owner() == b._keys.move, "A wählt das Ding in der Bildmitte, der erste Knopf hat den Rahmen")
	joy(JOY_BUTTON_A)
	await wait(2)
	ok(b.what == "move", "A auf VERSCHIEBEN")
	joy(JOY_BUTTON_B)
	joy(JOY_BUTTON_B)
	ok(b.what == "look" and b.uid == -1, "B, B: zurückgestellt und abgewählt")
	joy(JOY_BUTTON_B)
	ok(g.state == g.St.WALK, "B: zurück auf die Alm")

	# Kein Ding begräbt dich, und der Spielstand bleibt heil
	g.walker.place(-45.0, 0.0)
	g.start_build("tor")
	b._lay(0.0, 45.0)
	b.act()
	ok(Bau.all("tor").size() == 1 and g.walker.position.distance_to(g.track.world(-45.0, 0.0)) < 0.3, "unter dem Tor darf man stehen")
	b.start("leitung")
	b._lay(0.0, 45.0)
	ok(b.why.begins_with("Hier steht schon"), b.why)
	b.leave()
	g.walker.place(-55.0, 0.0)
	g.start_build("leitung")
	b._lay(0.0, 55.0)
	b.act()
	var p: Vector3 = g.walker.position
	ok(Farm.has("leitung") and Bau.free_at(p.x, p.z, 0.35) and p.distance_to(g.track.world(-55.0, 0.0)) < 5.0, "beiseite gestellt statt eingemauert")
	g.panels._party_end()
	b._pick(stand("leitung").uid)
	b.lift()
	key(KEY_H)
	ok(g.state == g.St.MENU and g.panels.page == "bau" and Bau.lifted == -1 and Bau.shown(stand("leitung")), "H mitten im Verschieben: zurückgestellt, Baumenü offen")
	g.panels.find_children("*", "Button", true, false).filter(func(x): return x.get_meta("id", "") == "umbauen")[0].pressed.emit()
	ok(g.state == g.St.BAU and b.what == "look", "UMBAUEN")
	for how in [func(): b.look(), func(): b.start("laterne"), func(): b._pick(stand("rampe").uid), func():
		b._pick(stand("rampe").uid)
		b.lift()]:
		if g.state != g.St.BAU: g.start_build("")
		b.look()
		how.call()
		var n := 0
		while g.state == g.St.BAU and n < 5:
			key(KEY_ESCAPE)
			n += 1
		ok(g.state == g.St.WALK and n <= 3 and Bau.lifted == -1 and not b.visible and not b._ui.visible, "Esc führt immer hinaus (%d Mal)" % n)
	g.start_build("laterne")
	b.menu()
	g.panels.close()
	Farm.bank = 100.0
	g.start_build("laterne")
	Farm.bank = 10.0
	await wait(2)
	b._check()
	b.act()
	ok(b.why.contains("50 Taler") and Bau.all("laterne").is_empty() and Farm.bank == 10.0, "ohne Geld: " + b.why)
	b.leave()

## Anzeige im Baumodus: alles im Bild, nichts übereinander
func build_ui(tag: String) -> void:
	var b: Bauen = g.bauen
	Farm.bank = 1.23e13
	Farm.lv.presse = 0
	Farm.lv.senn = 3
	Bau.sync()
	for v in [["place", "presse"], ["place", "fahrschule"], ["look", ""], ["pick", "senn"], ["pick", "rampe"], ["pick", "linien"], ["move", "leitung"]]:
		if g.state != g.St.BAU: g.start_build("")
		if v[0] == "place": b.start(v[1])
		else: b.look()
		if v[0] in ["pick", "move"]: b._pick(Bau.first(v[1]).uid)
		if v[0] == "move": b.lift()
		if v[0] == "look": b.say("Die Startrampe schaut immer ins Tal. Sonst fährt die KI in den Shop.")
		g.hud.toast("Während du weg warst: 123.456 Käse verkauft, +12,34 Mio. Taler")
		await wait(4)
		var full: Rect2 = Rect2(Vector2.ZERO, g.hud._root.size)
		var parts: Array = b._ui.get_children().filter(func(c): return c.visible and c != b._cross).slice(0, 3) + b._ui.get_child(3).get_children().filter(func(c): return c.visible)
		if g.hud._toast_box.visible: parts.append(g.hud._toast_box)
		var bad := ""
		for i in parts.size():
			if not full.grow(1).encloses(rect(parts[i])): bad += "\n      Rand: %s %s" % [parts[i], rect(parts[i])]
			for j in range(i + 1, parts.size()):
				if rect(parts[i]).grow(-2).intersects(rect(parts[j]).grow(-2)): bad += "\n      Überdeckt: %s %s mit %s %s" % [parts[i], rect(parts[i]), parts[j], rect(parts[j])]
		for q: Button in b._keys.values():
			if q.is_visible_in_tree() and q.get_minimum_size().x > q.size.x + 1.0: bad += "\n      Knopf zu eng: " + q.text
		var mid: Vector2 = full.size / 2 + Vector2(120, 40)
		var there: Vector2 = b.ground(mid)
		if at(there.x, there.y).distance_to(mid) > 1.0: bad += "\n      Zeiger daneben: %s statt %s" % [at(there.x, there.y), mid]
		ok(bad == "", "%s Baumodus %s %s%s" % [tag, v[0], v[1], bad])
	b.leave()
	g.hud._toasts.clear()
	g.hud._toast_t = 0.0
	g.hud._toast.text = ""

## Fenster: Rahmen im Bild, alles außerhalb von Rolllisten im Rahmen, Knopftexte passen
func window(label: String) -> void:
	await wait(3)
	var full := Rect2(Vector2.ZERO, g.hud._root.size)
	var bad := ""
	for c in g.panels.find_children("*", "Control", true, false):
		if not c.is_visible_in_tree() or c.top_level: continue
		var up: Node = c.get_parent()
		var rolls := false
		while up != g.panels:
			if up is ScrollContainer or up == g.panels._reel: rolls = true
			up = up.get_parent()
		var r: Rect2 = c.get_global_rect()
		if not rolls and not full.grow(1).encloses(r): bad += "\n      Rand: %s %s" % [name_of(c), r]
		if rolls and (r.position.x < -1.0 or r.end.x > full.end.x + 1.0) and not g.panels.page == "slot": bad += "\n      Breite: %s %s" % [name_of(c), r]
		if c is Label and c.autowrap_mode == TextServer.AUTOWRAP_OFF and not c.clip_text and c.get_parent() is Button and rect(c).size.x > c.size.x + 1: bad += "\n      Text zu lang: " + c.text
	if g.panels.page in ["shop", "bau"]:
		for b: Button in g.panels.find_children("*", "Button", true, false).filter(func(x): return x.has_meta("tab")):
			var room: float = b.size.x - b.get_theme_stylebox("normal").content_margin_left - 8 - (28 if g.panels._tabs[b.get_meta("tab")].visible else 0)
			var need: float = b.get_theme_font("font").get_string_size(b.text, 0, -1, 18).x
			if need > room: bad += "\n      Reiter zu eng: %s braucht %d, hat %d" % [b.text, need, room]
		if g.panels._hammer.has("bars"):
			for x in g.panels._hammer.bars.values():
				if rect(x[1]).size.x > x[1].size.x: bad += "\n      Balken zu eng: " + x[1].text
		for c in g.panels._chain:
			if rect(c.name).intersects(c.how.get_global_rect()): bad += "\n      Kette: %s unter dem Zeichen" % c.name.text
			for l in [c.name, c.rate]:
				if rect(l).size.x > l.size.x: bad += "\n      Kette zu eng: " + l.text
		for c in g.panels._cards:
			var end: float = (c.next if c.next.text != "" else c.now).get_global_rect().end.x
			var top: float = (c.tip if c.tip.text != "" else c.lvl).get_global_rect().end.x
			if maxf(end, top) > minf(rect(c.cost).position.x, rect(c.wait).position.x): bad += "\n      Karte zu voll: %s %s" % [c.id, c.now.text + " > " + c.next.text]
	ok(bad == "", label + bad)

func run() -> bool:
	Farm.reset()
	Farm.sold = 0.0
	Empire.reset()
	Quests.level = {}
	Quests.active = []
	Quests.fill()
	Profile.stats = {}
	Profile.feats = {}

	# Mengenkauf
	Farm.bank = 1000.0
	var o := Calc.offer(false, "trage", 10)
	var sum := 0.0
	for i in 10: sum += roundf(Farm.LIST.trage.cost * pow(Farm.LIST.trage.grow, i))
	ok(o == [10, sum], "x10 kostet genau die zehn Stufen (%s)" % Economy.fmt(sum))
	ok(Calc.buy(false, "trage", 10) == 0 and Farm.level("trage") == 0 and Farm.bank == 1000.0, "x10 ohne genug Geld kauft nichts")
	o = Calc.offer(false, "trage", 0)
	var e := Calc.effect(false, "trage", o[0])
	ok(e == ["Laibe auf einmal tragen: 1", Farm.num(Farm.hands_max(o[0]))] and Farm.level("trage") == 0, "Max zeigt %s > %s, ohne etwas zu ändern" % e)
	ok(Calc.buy(false, "trage", 0) == o[0] and o[0] > 1 and Farm.level("trage") == o[0] and is_equal_approx(Farm.bank, 1000.0 - o[1]) and not Farm.can_buy("trage"), "Max kauft %d Stufen, danach reicht es für keine mehr" % o[0])
	Farm.lv.trage = Farm.LIST.trage.max
	Farm.bank = 1e30
	ok(Calc.offer(false, "trage", 0)[0] == 0 and Calc.buy(false, "trage", 0) == 0 and Calc.effect(false, "trage", 0)[1] == "", "voll ausgebaut: nichts mehr zu kaufen")
	Bau.sync()
	ok(Calc.offer(false, "kuh", 10) == [1, 60.0] and Calc.buy(false, "kuh", 0) == 0 and Farm.level("kuh") == 0, "Kühe stellt man einzeln hin, keine Menge")
	Farm.lv.kuh = 13
	Bau.sync()
	ok(Calc.buy(false, "kuh", 10) == 10 and Farm.level("kuh") == 23 and Bau.all("kuh").size() == 13 and Bau.all("kuh").all(func(i): return i.n <= 2), "alle 13 Plätze voll: x10 baut die schwächsten aus")
	ok(Calc.buy(false, "robo", 1) == 0 and Calc.buy(false, "hammer", 1) == 0 and Farm.bank == 1e30, "ohne Hammer keine Maschine, ohne Übung kein Hammer")
	Farm.lv.hammer = 1
	Farm.sold = 0.0
	ok(Calc.buy(true, "stall", 1) == 0, "gesperrtes Gebäude lässt sich nicht kaufen")
	Farm.sold = 1e6
	ok(Calc.buy(true, "stall", 0) == 0 and not Bau.place.callv(["stall"] + Bau.suggest("stall")).is_empty() and Calc.buy(true, "stall", 0) == Empire.MAX - 1 and Empire.maxed("stall"), "Gebäude: erst hinstellen, dann Max")
	for id: String in Farm.LIST: Calc.effect(false, id, 3)
	Empire.reset()

	# Einkommen gegen die echte Automatik: 60 Sekunden, alle 64 Kombinationen der Maschinen, leer und mit Vorrat
	var worst := 0.0
	var where := ""
	for bits in 64:
		for store in [0.0, 37.0, 5000.0]:
			Farm.reset()
			for i in 6:
				if bits & (1 << i): Farm.lv[Calc.CHAIN[i].id] = 1 if Farm.LIST[Calc.CHAIN[i].id].max == 1 else 3
			Farm.lv.linien = bits % 3
			Farm.milk = store * 5.0
			Farm.stock = store
			Farm.raw = store
			Farm.done = store
			Farm.tick(0.0)
			var say_inc := Calc.income()
			var before := Farm.bank
			for i in 600: Farm.tick(0.1)
			var real := (Farm.bank - before) / 60.0
			var off := absf(real - say_inc) / maxf(real, 0.01)
			if off > worst:
				worst = off
				where = "Maschinen %s, Vorrat %d: %.3f gezeigt, %.3f echt" % [String.num_int64(bits, 2), store, say_inc, real]
			if store == 0.0 and bits != 63 and say_inc > 0.0: ok(false, "ohne alle sechs Maschinen fließt nichts (%d)" % bits)
	ok(worst < 0.03, "Taler/s stimmt über 60 Sekunden, größte Abweichung %.1f %%   %s" % [worst * 100, where])
	Farm.reset()
	Farm.lv.hammer = 1
	for x in Calc.CHAIN: Farm.lv[x.id] = 1
	ok(Calc.income() > 0.0 and Calc.wait(Farm.bank + Calc.income() * 90.0) == "in 2 Min.", "Wartezeit: " + Calc.wait(Farm.bank + Calc.income() * 90.0))
	for x in Calc.CHAIN:
		Farm.reset()
		Farm.lv.hammer = 1
		for y in Calc.CHAIN: Farm.lv[y.id] = 0 if x == y else 1
		var jam := Calc.jam()
		ok(jam[2] == Calc.index(x.id) and Calc.tip() == x.id and Calc.autos() == 5 and Calc.income() == 0.0, "nur %s fehlt: %s" % [x.name, jam[0]])
	Farm.reset()
	ok(Calc.next() == "hammer" and Calc.jam()[1].all(func(id): return Farm.LIST[id].tab == Calc.lazy()[0]) and Calc.jam()[2] == -1, "ohne Hammer: " + Calc.jam()[0])
	Farm.lv.hammer = 1
	ok(Calc.next() == "leitung", "mit Hammer: die billigste Maschine")
	for x in Calc.CHAIN: Farm.lv[x.id] = 1
	Farm.lv.robo = 30
	Farm.lv.senn = 20
	ok(Calc.jam()[2] == 5, "alles automatisch, Fahrer bremsen: " + Calc.jam()[0])
	Farm.lv.helper = 40
	Farm.lv.senn = 1
	ok(Calc.jam()[2] == 2, "alles automatisch, Käserei bremst: " + Calc.jam()[0])
	Farm.lv.senn = 40
	Farm.lv.robo = 1
	ok(Calc.jam()[2] == 0, "alles automatisch, Milch bremst: " + Calc.jam()[0])
	ok(Calc.goal(1) == "linien" and Calc.goal(3) == "linien", "Tipp auf eine fertige Maschine führt zur Fabrikhalle")

	# Einmalige Käufe: nur ein Stück, egal welche Menge
	Farm.reset()
	Farm.bank = 1e9
	Farm.lv.hammer = 1
	Bau.sync()
	for a in [1, 10, 0]: ok(Calc.offer(false, "leitung", a) == [1, Farm.cost("leitung")], "Milchtank gibt es nur einmal (Menge %d)" % a)
	ok(not Bau.place("leitung", -11.0, 3.5, 0.0).is_empty() and Calc.buy(false, "leitung", 0) == 0 and Calc.effect(false, "leitung", 0) == ["Eimer schleppen: nie wieder", ""], "danach: Eimer schleppen: nie wieder")

	# Einstieg: Schritt für Schritt bis zur Automatik
	Farm.reset()
	Farm.sold = 0.0
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	say("cow", "1. Melk die Kuh")
	g.hud.title(false)
	g.walker.place(-4.0, -4.0)
	await wait(10)
	ok(g.guide.visible and Vector2(g.guide.position.x, g.guide.position.z).distance_to(Vector2(g.track.world(1.0, -7.0).x, g.track.world(1.0, -7.0).z)) < 0.5, "Pfeil steht über der Kuh")
	ok(chips() == ["pail"] and not g.hud._auto.visible, "links nur der Eimer")
	# Die ganze Kette mit den echten Handgriffen, bis der erste Käse auf der Rampe liegt
	var tries := 0
	while Guide.step().at == "cow" and tries < 500:
		Farm.squeeze()
		tries += 1
	ok(tries > 5 and tries < 500, "%d Mal gemolken, Eimer voll" % tries)
	say("kettle", "2. Leer den Eimer")
	Farm.pour()
	say("kettle", "3. Rühr")
	for i in Farm.STIRS - 1: Farm.cook()
	await wait(3)
	ok(g.hud._chips.milk.get_child(1).text.begins_with("Rühren"), "links: " + g.hud._chips.milk.get_child(1).text)
	say("kettle", "%d / %d" % [Farm.STIRS - 1, Farm.STIRS])
	Farm.cook()
	say("press", "4. Zieh")
	await wait(3)
	ok(g.guide.position.distance_to(g.track.world(-9.0, -3.0)) < 6.0 and "raw" in chips(), "Pfeil steht über der Presse")
	for i in Farm.PUSHES: Farm.press()
	say("press", "5. Hol")
	Farm.grab()
	say("start", "5. Trag")
	await wait(3)
	ok(chips().has("hands") and not chips().has("done"), "links: Käse in der Hand")
	Farm.drop()
	say("start", "6. Schieb")
	Farm.take_load()
	Farm.sold = 1.0
	Farm.bank = 4.0
	say("cow", "7. Spar auf dein erstes Upgrade: 4 / 30 Taler")
	Farm.bank = 30.0
	await wait(5)
	ok(Guide.step().at == "shop:melken" and g.hud._down.visible and g.hud._badge.visible and not g.hud._bau_btn.visible, g.hud.todo().replace("\n", " / "))
	ok(g.hud._auto_text.text == "Bauhammer verdient: 0/12", g.hud._auto_text.text)
	g.panels.shop_tab = "fahrt"
	g.open_panel("shop")
	ok(g.panels.shop_tab == "melken" and g.panels._chain.is_empty(), "Shop öffnet gleich den richtigen Reiter")
	card("griff").b.pressed.emit()
	ok(Farm.level("griff") == 1 and Farm.bank == 0.0 and not g.panels.partying(), "Klick im Shop kauft die Handverbesserung")
	g.panels.close()

	# Weg zum Bauhammer: Der Einstieg führt zu jeder Handarbeit, bis alle Balken voll sind
	Quests.level = {"milk": 1}
	Profile.stats = {"pour": 1.0, "press": 1.0, "carry": 1.0}
	Quests.active = [{"k": "hand", "goal": 11, "p": 0}, {"k": "press", "goal": 9, "p": 0}, {"k": "carry", "goal": 9, "p": 0}]
	var seen := {}
	for nr in 11:
		Farm.bank = 0.0
		ok(Guide.step().at in ["cow", "kettle", "press", "start"] and not Farm.earned(), "sparen: " + g.hud.todo().get_slice("\n", 0))
		Farm.bank = 700.0
		var st := Guide.step()
		if not st.at.begins_with("shop:"): ok(false, "Einstieg führt nicht zum Shop: " + st.text)
		seen[st.at] = seen.size()
		g.open_panel("shop")
		if nr == 0: ok(g.panels._hammer.wait.text == "erst besser werden", "Hammer-Karte ist gesperrt")
		g.panels._hammer.b.pressed.emit()
		ok(not Farm.has("hammer") and Farm.bank == 700.0, "Hammer noch nicht verdient, nichts bezahlt") if nr == 5 else null
		g.panels.jump_to(Calc.cheapest(Calc.of(st.at.trim_prefix("shop:"))))
		card(Calc.cheapest(Calc.of(st.at.trim_prefix("shop:")))).b.pressed.emit()
		if g.state == g.St.BAU:             # eine Kuh stellt man hin
			later()
			g.bauen.act()
			g.bauen.leave()
		g.panels.close()
	ok(Farm.earned() and seen.size() == 3 and Quests.level.get("hand", 0) == 1, "je vier Verbesserungen, Auftrag Handverbesserungen erledigt")
	Farm.bank = Farm.cost("hammer") - 1.0
	say(Guide.work()[0], "Spar auf den Bauhammer: %s / %s" % [Economy.fmt(Farm.bank), Economy.fmt(Farm.cost("hammer"))])
	g.open_build()
	ok(g.state == g.St.WALK, "Taste H ohne Hammer: nichts passiert")
	g.start_build("robo")
	ok(g.state == g.St.WALK, "ohne Hammer kein Baumodus")
	Farm.bank = Farm.cost("hammer")
	say("shop:hammer", "BAUHAMMER")
	g.open_panel("shop")
	ok(g.panels._hammer.wait.text == "KAUFEN", "Hammer-Karte ist kaufbar")
	g.panels._hammer.b.pressed.emit()
	await wait(3)
	ok(Farm.has("hammer") and Farm.bank == 0.0 and g.panels.partying(), "Hammer gekauft und gefeiert")
	g.panels._party_end()
	await wait(2)
	g.panels._hammer.b.pressed.emit()
	ok(g.panels.page == "bau" and g.panels._chain.size() == 6, "BAUHAMMER BENUTZEN öffnet das Baumenü")
	g.panels.close()
	await wait(3)
	ok(g.hud._bau_btn.visible and "hammer1" in Feats.check(), "Knopf BAUEN ist da, Erfolg auch")

	# Von Maschine zu Maschine: jede einzeln hingestellt, billigste zuerst, mit Jubel
	Farm.sold = 20.0
	var heard: Array = []
	g.panels.building_bought.connect(func(id: String) -> void: heard.append(id))
	Quests.active = [{"k": "pour", "goal": 9, "p": 0}, {"k": "press", "goal": 9, "p": 0}, {"k": "carry", "goal": 9, "p": 0}]
	for nr in 6:
		Farm.bank = 0.0
		var id := Calc.next()
		if id == "" or Farm.LIST.keys().any(func(k): return Calc.index(k) >= 0 and not Farm.has(k) and Farm.cost(k) < Farm.cost(id)): ok(false, "nächste Maschine ist nicht die billigste")
		if nr == 1:
			say("bau:", "UMBAUEN")
			g.quest("move", 1)
			say(Guide.work()[0], "Spar auf dein erstes Gebäude")
			Farm.bank = Empire.cost("stall")
			say("bau:haeuser", "Bau dein erstes Gebäude")
			g.open_build()
			ok(g.panels.bau_tab == "haeuser", "Baumenü öffnet gleich den richtigen Reiter")
			card("stall").b.pressed.emit()
			ok(g.state == g.St.BAU and g.bauen.k == "stall" and Farm.bank == Empire.cost("stall"), "hinstellen läuft, bezahlt ist noch nichts")
			g.bauen.act()
			ok(Empire.level("stall") == 1 and Farm.bank == 0.0 and g.bauen.what == "look", "erstes Gebäude steht")
			g.bauen.leave()
			Farm.bank = Empire.cost("stall")
			g.open_build()
			g.panels.jump_to("stall")
			card("stall").b.pressed.emit()
			ok(Empire.level("stall") == 2 and heard == ["stall"] and g.state == g.St.MENU, "steht es schon, wird direkt ausgebaut")
			g.panels.close()
			Farm.bank = 0.0
		if nr == 5:                        # Rührwerk und Band stehen: Die Halle wäre teurer, also zuerst die Maschine
			ok(Farm.open("linien"), "Fabrikhalle ist frei")
		say(Guide.work()[0], "Spar auf deine erste Maschine" if nr == 0 else "Maschine %d/6: Spar auf %s" % [nr + 1, Calc.thing(id)])
		Farm.bank = Farm.cost(id)
		say("bau:" + Farm.LIST[id].tab, "Bau deine erste Maschine" if nr == 0 else "Maschine %d/6: Bau %s" % [nr + 1, Calc.thing(id)])
		g.open_build()
		var i := Calc.index(id)
		ok(g.panels._chain[i].how.id == "hand" and g.panels._chain[i].rate.text == "von Hand" and card(id).wait.text == "HINSTELLEN", "Kette zeigt die Hand bei " + Calc.CHAIN[i].name)
		card(id).b.pressed.emit()
		ok(g.state == g.St.BAU and not Farm.has(id), "Karte startet das Hinstellen")
		g.bauen.act()
		await wait(3)
		ok(Farm.has(id) and Farm.bank < 1.0 and g.panels.partying(), "%s steht: %s" % [Farm.LIST[id].name, Calc.CHAIN[i].cheer])
		ok(not Quests.active.any(func(q): return Quests.HAND.get(q.k, "") == id and q.k in ["pour", "press", "carry"]) and Quests.active.size() == 3, "kein unmöglicher Auftrag")
		g.panels._party_end()
		ok(not g.panels.visible, "nach dem Jubel ist das Bild frei")
		g.bauen.leave()
		ok(g.state == g.St.WALK, "fertig gebaut")
		g.open_build()
		g.panels.jump_to(id)
		if Calc.once(false, id): ok(card(id).cost.text == "GEBAUT" and card(id).b.disabled and card(id).lvl.text == "", "Karte sagt GEBAUT")
		g.panels.close()
		await wait(3)
		ok(g.hud._auto_text.text == ("Automatisiert %d/6" % (nr + 1) if nr < 5 else "Alles automatisch!"), g.hud._auto_text.text)
	say(Guide.work()[0], "Spar auf deine erste Fabrikhalle")
	g.open_build()
	for i in 6:
		if g.panels.page != "bau": g.panels.open_bau()      # Handverbesserungen zeigt der Shop
		g.panels._chain[i].b.pressed.emit()
		await wait(2)
		ok(not card(Calc.goal(i)).is_empty(), "Tipp auf %s zeigt %s" % [Calc.CHAIN[i].name, Farm.LIST[Calc.goal(i)].name])
	Farm.bank = Farm.cost("linien")
	Quests.active[0] = {"k": "line", "goal": 1, "p": 0}
	g.panels.jump_to("linien")
	ok(card("linien").name.text == "Fabrikhalle: Stempelwerk", card("linien").name.text)
	card("linien").b.pressed.emit()
	g.bauen.act()
	ok(Farm.level("linien") == 1 and Quests.level.get("line", 0) == 1, "Auftrag Fabrikhalle erledigt")
	ok(["masch1", "masch3", "masch6", "linie1"].all(func(x): return x in Feats.check() or Profile.feats.has(x)), "Erfolge für Maschinen und Fabrikhalle")
	g.bauen.leave()
	ok(g.hud.todo() == "", "danach ist der Einstieg vorbei")
	Farm.tick(1.0)
	await wait(3)
	ok(chips().all(func(k): return k == "milk") and g.hud._jam.visible, "links steht nur noch der Kessel, Engpass: " + g.hud._jam.text)

	await build_mode()
	g.hud.is_touch = false              # wieder am PC
	Guide.touch = false
	root.content_scale_factor = 1.0
	g.hud._captions()

	# Knöpfe mit dem Finger, auch mit dem zweiten
	Farm.stock = 5.0
	g.start_round()
	g.charge = 0.3
	var t := InputEventScreenTouch.new()
	t.pressed = true
	t.index = 1
	g.hud._go._gui_input(t)
	ok(g.state == 1, "LOS!-Knopf schiebt den Käse an")
	g.lead.global_position = g.track.world(300.0, 0.0, g.lead.r + 0.2)
	await wait(3)
	ok(g.hud._drop.visible, "Loslassen-Knopf ist da: " + g.hud._drop.text.replace("\n", " "))
	g.hud._drop._gui_input(t)
	ok(g.state == 2 and Feats.value("bail") == 1.0, "Loslassen-Knopf springt ab")
	g._to_alm()

	# Auflösungen
	Farm.lv = {}
	for id: String in Farm.LIST: Farm.lv[id] = mini(12, Farm.LIST[id].max - 1)
	for s in SIZES:
		root.size = Vector2i(s[0], s[1])
		if s[2]: g.hud.set_touch()
		await wait(3)
		var tag := "%dx%d%s" % [s[0], s[1], " Touch" if s[2] else ""]
		var want := Vector2(s[0], s[1]) / minf(s[0] / 1280.0, s[1] / 720.0) / (1.2 if s[2] else 1.0)
		if not g.hud._root.size.is_equal_approx(want.round()) and g.hud._root.size.distance_to(want) > 3.0: ok(false, "Bildgröße %s statt %s" % [g.hud._root.size, want])
		g._to_alm()
		Farm.sold = 0.0
		Farm.stock = 0.0
		Farm.milk = 0.0
		g.walker.place(0.0, -5.0)
		g.hud.title(true)
		g.hud.toast("Während du weg warst: 123.456 Käse verkauft, +12,34 Mio. Taler")
		await clean(tag + " Titel")
		g.hud.title(false)
		Farm.sold = 987654.0
		Farm.bank = 1.23e13
		Farm.stock = 3.2e5
		Empire.reset()
		for id in ["robo", "senn", "helper"]: Farm.lv[id] = 0
		g.hud.talk("Kessel", "Zu wenig Milch! Ein Käse braucht 5 Liter. Ab zur Kuh. Und zwar ein bisschen flott, bitte!")
		# Schlimmster Fall links: alles gleichzeitig unterwegs
		for id in ["leitung", "presse", "band"]: Farm.lv[id] = 0
		Farm.lv.robo = 1
		Farm.pail = 123.4
		Farm.can = 12345.0
		Farm.milk = 54321.0
		Farm.stir = 7
		Farm.raw = 1234.0
		Farm.push = 3
		Farm.done = 2345.0
		Farm.hands = 12.0
		await clean(tag + " Alm mit vollen Händen")
		Farm.pail = 0.0
		Farm.can = 0.0
		Farm.milk = 0.0
		Farm.raw = 0.0
		Farm.done = 0.0
		Farm.hands = 0.0
		Farm.stir = 0
		Farm.push = 0
		Farm.lv.robo = 0
		await clean(tag + " Alm mit Aufgabe, Meldung, Gespräch")
		for id in ["robo", "senn", "helper"]: Farm.lv[id] = 12
		for id in ["leitung", "presse", "band"]: Farm.lv[id] = 1
		Empire.lv = {"stall": 3}
		await clean(tag + " Alm spät")
		g.open_panel("shop")
		for bank in [0.0, 1.0e14]:
			for tab in Farm.TABS.keys() + Farm.BUILD.keys():
				for a in [1, 0]:
					Farm.bank = bank
					g.panels.amount = a
					Farm.lv.hammer = a
					if tab in Farm.TABS:
						g.panels.shop_tab = tab
						g.panels.open_shop()
					else:
						g.panels.bau_tab = tab
						g.panels.open_bau()
					await window("%s %s %s Menge %d, Konto %s" % [tag, g.panels.page, tab, a, Economy.fmt(bank)])
		Farm.lv.hammer = 1
		g.panels.amount = 1
		g.panels._big_party("DER BAUHAMMER!", ["hand", "eimer"], "Alles von Hand. Aua, Rücken.", ["hammer", "auto"], "Maschinen schuften. Du zeigst nur, wo.", "Schluss mit Schuften: Jetzt baust du!", "Drück auf BAUHAMMER BENUTZEN")
		await window(tag + " Jubel Hammer")
		for i in 6:
			g.panels._machine_party(i)
			await window("%s Jubel %s" % [tag, Calc.CHAIN[i].cheer])
		g.panels._party_end()
		for page in ["open_feats", "open_options", "open_maps", "open_slot", "open_friends"]:
			g.panels.call(page)
			await window("%s %s" % [tag, page])
		g.panels.feat_tab = "stats"
		g.panels.open_feats()
		await window(tag + " Statistik")
		g.panels.feat_tab = "feats"
		g.panels.close()
		await build_ui(tag)
		Farm.stock = 1e6
		g.start_round()
		g._set_ride("stampede")
		await clean(tag + " Anschieben")
		g.launch(0.95)
		g.lead.global_position = g.track.world(320.0, 0.0, g.lead.r + 0.2)
		g.combo = 12
		g.combo_t = 9.0
		g.hud.toast("SHINY-KÄSE! Bring ihn heil ins Tal")
		await clean(tag + " Fahrt")
		g._on_finish(g.lead)
		await clean(tag + " Ergebnis")
	g._to_alm()

	# Erfolge
	Profile.feats = {}
	Profile.stats = {}
	Farm.sold = 0.0
	Farm.reset()
	Empire.reset()
	Quests.level = {}
	Profile.secrets = {}
	Profile.rounds = 0
	Farm.gold = 0
	ok(Feats.LIST.size() >= 25 and Feats.check().is_empty(), "%d Erfolge, am Anfang keiner geschafft" % Feats.LIST.size())
	var m := Profile.marks
	for i in 10: g.quest("milk", 1)
	ok(Feats.check() == ["milch1"] and Profile.marks == m + 20 and Feats.check().is_empty(), "Erfolg gibt genau einmal Marken")
	Feats.count("combo", 60)
	Feats.count("combo", 10)
	ok(Feats.value("combo") == 60.0 and "kombo" in Feats.check(), "Bestwerte werden nicht kleiner")
	for id: String in Feats.LIST:
		if Feats.value(Feats.LIST[id][2]) < 0.0: ok(false, "Zähler " + id)

	# Gamepad: der erste Knopfdruck gibt einem Knopf den Fokus
	g.open_panel("shop")
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_DPAD_DOWN
	j.pressed = true
	g.panels._input(j)
	await wait(2)
	ok(root.gui_get_focus_owner() is Button and g.panels.is_ancestor_of(root.gui_get_focus_owner()), "Shop geht auch mit Gamepad")
	g.panels.pad = false
	g.panels.close()

	# Einstellungen
	g.open_panel("options")
	g.panels.find_child("vol_music", true, false).value = 0.5
	ok(is_equal_approx(Profile.vol_music, 0.5) and absf(AudioServer.get_bus_volume_db(Settings.bus("Musik")) + 6.02) < 0.1, "Musikregler wirkt nur auf die Musik")
	ok(g.sfx._music.alm.bus == &"Musik" and g.sfx.roll.bus == &"Effekte", "Musik und Effekte getrennt")
	g.panels.find_child("sens", true, false).value = 2.0
	var y: float = g.yaw
	g._look(Vector2(100, 0))
	ok(is_equal_approx(y - g.yaw, 1.0), "Kamera-Tempo wirkt")

	# Speichern: neue Felder, alte und kaputte Stände
	Empire.lv = {"stall": 4}
	Profile.shake = false
	var d = JSON.parse_string(JSON.stringify(Profile.data()))
	Profile.read({})
	ok(Empire.level("stall") == 0 and Profile.shake and Profile.feats.is_empty() and Profile.sens == 1.0, "alter Stand ohne neue Felder: Grundwerte")
	var junk := {}
	for k: String in d: junk[k] = [1, {"x": null}]
	Profile.read(junk)
	for k: String in d: junk[k] = {"q": []}
	junk.quests = [{"k": "milk", "goal": "viel", "p": []}]
	Profile.read(junk)
	ok(Quests.active.size() == 3 and Profile.marks == 0, "kaputter Stand stürzt nicht ab")
	Profile.read(d)
	ok(Empire.level("stall") == 4 and not Profile.shake and Profile.feats.has("milch1") and Feats.value("combo") == 60.0 and is_equal_approx(Profile.vol_music, 0.5), "alles kommt gleich zurück")

	# Grafikstufen: drei Knöpfe, wirken sofort und bleiben gespeichert
	g.panels.open_options()
	var weit := {}
	for i in 3:
		(g.panels.find_child("grafik%d" % i, true, false) as Button).pressed.emit()
		weit[i] = g.track.objs[0].node.visibility_range_end
		ok(Profile.grafik == i and Profile.data().get("grafik") == i and is_equal_approx(root.scaling_3d_scale, [0.6, 0.8, 1.0][i]), "Grafik %s wirkt" % Settings.STUFEN[i])
	ok(weit[0] < weit[1] and weit[1] < weit[2], "höhere Stufe sieht weiter")

	# Löschen braucht drei Klicks
	Farm.sold = 777.0
	g.panels.open_options()
	var w: Button = g.panels.find_child("wipe", true, false)
	w.pressed.emit()
	w.pressed.emit()
	ok(Farm.sold == 777.0, "zweimal klicken löscht noch nichts")
	g.panels.wiped.disconnect(g.panels.wiped.get_connections()[0].callable)
	w.pressed.emit()
	ok(Farm.sold == 0.0 and Empire.lv.is_empty() and Profile.feats.is_empty() and is_equal_approx(Profile.vol_music, 0.5), "dritter Klick löscht alles, Einstellungen bleiben")

	# Datei: Sicherung greift, wenn die Hauptdatei kaputt ist (nur wenn hier kein echter Stand liegt)
	if not FileAccess.file_exists(Profile.PATH):
		Profile.write = true
		Profile.marks = 11
		Profile.save()
		Profile.marks = 22
		Profile.save()
		var f := FileAccess.open(Profile.PATH, FileAccess.WRITE)
		f.store_string("{kaputt")
		f.close()
		Profile.loaded = false
		Profile.marks = 0
		Profile.load_file()
		ok(Profile.marks == 11, "kaputte Datei: Sicherung geladen")
		Profile.write = false
		for x in [Profile.PATH, Profile.PATH + ".alt"]: DirAccess.remove_absolute(x)
	return true
