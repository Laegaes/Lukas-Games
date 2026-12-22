# godot --headless --fixed-fps 60 --path . --script res://tests/test_hand.gd
# Handarbeit: ganze Kette mit echten Zeiten, Takt, jede Maschine einzeln, Speichern, alter Stand, Offline, nichts geht verloren.
extends SceneTree

const MACHINES := ["robo", "leitung", "senn", "presse", "band", "helper"]
var failed := 0
var g: Node

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func wait(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	await process_frame
	await process_frame
	Profile.write = false
	if await run() != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func fresh(have := []) -> void:
	Farm.reset()
	Farm.sold = 0.0
	Farm.gold = 0
	Empire.reset()
	for id: String in have: Farm.lv[id] = 1

## Alles in Litern: Milch und jeder Käse, egal wo er gerade liegt
func total() -> float: return Farm.pail + Farm.can + Farm.milk + Farm.MILK * (Farm.raw + Farm.done + Farm.hands + Farm.stock + Farm.sold)

func key(down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_E
	e.physical_keycode = KEY_E
	e.pressed = down
	Input.parse_input_event(e)

func go(at: String) -> void:
	key(false)
	g.walker.place(Handwork.SPOTS[at].x - 1.5, Handwork.SPOTS[at].y)
	g.walker.velocity = Vector3.ZERO
	await wait(4)

## E gedrückt halten, bis es hier nichts mehr zu tun gibt. Gibt die Bilder zurück
func hold(at: String, most := 3000) -> int:
	await go(at)
	key(true)
	var n := 0
	while Handwork.step(at) != "" and n < most:
		await physics_frame
		n += 1
	key(false)
	await wait(2)
	return n

func run() -> bool:
	rules()
	saves()
	offline()
	fuzz()
	await world()
	await around()
	await tempo()
	return true

func says(at: String) -> String: return Handwork.text(at)

func rules() -> void:
	fresh()
	ok(Handwork.todo() == "cow" and Farm.cook() == -1.0 and Farm.press() == -1.0 and Farm.grab() == 0.0 and Farm.drop() == 0.0 and Farm.pour() == 0.0 and total() == 0.0, "aus nichts wird nichts")
	for i in 19: Farm.squeeze()
	ok(Handwork.step("cow") == "milk" and Farm.squeeze() > 0.0 and Farm.pail == 5.0 and Farm.squeeze() == 0.0 and Handwork.step("cow") == "", "20 Züge füllen den Eimer, mehr passt nicht")
	ok(Handwork.todo() == "kettle" and Handwork.slow() < 0.7, "voller Eimer: ab zum Kessel, und zwar langsam")
	ok(Farm.pour() == 5.0 and Farm.milk == 5.0 and Farm.pail == 0.0 and Handwork.slow() == 1.0, "gekippt")
	for i in Farm.STIRS - 1:
		if Farm.cook() != 0.0: ok(false, "zu früh fertig gerührt")
	ok(Farm.milk == 5.0 and Farm.cook() == 1.0 and Farm.raw == 1.0 and Farm.milk == 0.0, "%d Umdrehungen = 1 Rohkäse" % Farm.STIRS)
	for i in Farm.PUSHES - 1:
		if Farm.press() != 0.0: ok(false, "zu früh fertig gepresst")
	ok(Farm.raw == 1.0 and Farm.press() == 1.0 and Farm.done == 1.0 and Farm.raw == 0.0, "%d Hebelzüge = 1 Käse" % Farm.PUSHES)
	ok(Farm.grab() == 1.0 and Farm.grab() == 0.0 and Handwork.todo() == "ramp" and Handwork.slow() < 0.7, "ein Laib auf dem Kopf")
	ok(Farm.drop() == 1.0 and Farm.stock == 1.0 and total() == 5.0 and Farm.take_load() == 1.0, "im Lager, bereit zur Fahrt")

	# jede Maschine nimmt genau ihren Handgriff ab
	for m: String in MACHINES:
		fresh([m])
		Farm.milk = 100.0
		Farm.pail = 3.0
		Farm.raw = 4.0
		Farm.done = 3.0
		Farm.hands = 1.0
		Farm.stock = 2.0
		var before := total()
		for i in 20: Farm.tick(1.0)
		var got := {"robo": Farm.can > 0.0 and is_equal_approx(Farm.can, Farm.milk_rate() * 20.0), "leitung": Farm.pail == 0.0 and Farm.milk == 103.0,
			"senn": Farm.raw > 4.0 and Farm.milk < 100.0, "presse": Farm.raw == 0.0 and Farm.done == 7.0, "band": Farm.done == 0.0 and Farm.hands == 0.0 and Farm.stock == 6.0, "helper": Farm.sold > 0.0 and Farm.stock < 2.0}
		var bad := ""
		for k: String in got: if got[k] != (k == m): bad += " " + k
		var add := Farm.milk_rate() * 20.0 if m == "robo" else 0.0
		ok(bad == "" and absf(total() - before - add) < 0.001, "nur %s: tut genau das Seine%s" % [Farm.LIST[m].name, bad])
		var st := {"robo": "cow", "leitung": "cow", "senn": "kettle", "presse": "press"}
		Farm.pail = 0.0
		Farm.hands = 0.0
		Farm.milk = 50.0
		if m in st: ok(says(st[m]).contains("allein") or says(st[m]).contains("Roboter"), "Station sagt: " + says(st[m]))
	fresh(["robo"])
	Farm.can = 9.0
	ok(is_equal_approx(Farm.squeeze(true), 5.0) and is_equal_approx(Farm.can, 9.0 - (5.0 - Farm.squirt() * 5.0)), "Goldstrahl frisst keine Robotermilch")
	fresh(["leitung"])
	Farm.squeeze()
	ok(Farm.milk == Farm.squirt() and Farm.pail == 0.0, "mit Leitung fließt Handgemolkenes gleich in den Kessel")
	fresh(MACHINES)
	Farm.lv.robo = 20
	for i in 900: Farm.tick(1.0)
	ok(Farm.sold > 0.0 and Farm.bank > 0.0, "mit allen sechs läuft es ohne einen Handgriff (%.1f Käse)" % Farm.sold)
	for id in ["cow", "kettle", "press"]:
		Farm.milk = 50.0
		ok(says(id).begins_with("Läuft von allein"), id + ": Läuft von allein")

func saves() -> void:
	fresh()
	Farm.pail = 3.25
	Farm.can = 1.5
	Farm.milk = 12.0
	Farm.stir = 7
	Farm.raw = 2.0
	Farm.push = 4
	Farm.done = 3.0
	Farm.hands = 1.0
	Farm.stock = 6.0
	var all := total()
	var d = JSON.parse_string(JSON.stringify(Farm.data()))
	Farm.read(d)
	ok(is_equal_approx(total(), all) and Farm.pail == 3.25 and Farm.stir == 7 and Farm.push == 4 and Farm.hands == 1.0, "Speichern mitten in der Kette verliert nichts")
	Farm.read({"stir": 999, "push": -3, "pail": "x", "raw": -5, "hands": INF, "done": null, "can": NAN, "lv": 7})
	ok(Farm.stir == Farm.STIRS - 1 and Farm.push == 0 and total() == 0.0, "kaputte Kette stürzt nicht ab")
	var old := {}                              # Stand von vor der Fabrik
	for id: String in Farm.LIST: if not id in ["leitung", "presse", "band", "linien"]: old[id] = 2
	Farm.read({"milk": 50.0, "stock": 4.0, "bank": 77.0, "sold": 900.0, "lv": old})
	ok(Farm.has("leitung") and Farm.has("presse") and Farm.has("band") and Farm.stock == 4.0 and Farm.bank == 77.0, "alter Stand mit Senn: Automatik bleibt")
	Farm.tick(10.0)
	ok(Farm.sold > 900.0, "und liefert weiter")
	old.senn = 0
	Farm.read({"milk": 50.0, "stock": 4.0, "lv": old})
	ok(not Farm.has("band") and Farm.stock == 4.0 and Farm.milk == 50.0 and Handwork.todo() == "kettle", "alter Stand ohne Senn: von Hand weiter")

func offline() -> void:
	fresh(["robo", "senn"])
	Farm.pail = 2.0
	Farm.milk = 50.0
	Farm.hands = 1.0
	Farm.stamp = 1000.0
	Farm.offline(1000.0 + 7200.0)
	ok(Farm.sold == 0.0 and Farm.stock == 0.0 and Farm.hands == 1.0 and Farm.pail == 2.0 and is_equal_approx(Farm.raw, 10.0) and Farm.can <= Farm.pail_max() * 3.0 + 0.001, "offline ohne Leitung: Kanne läuft voll, Rohkäse wartet auf dich")
	fresh(MACHINES)
	Farm.stamp = 1000.0
	var r: Array = Farm.offline(1000.0 + 7200.0)
	ok(r[0] > 0.0 and total() <= Farm.milk_rate() * 7200.0 + 0.01, "offline mit allem: %.0f Käse, nicht mehr als Milch da war" % r[0])

## 40 zufällige Spieler: Vorrat wächst nur durch Kuh und Roboter, schrumpft nie, wird nie negativ
func fuzz() -> void:
	seed(5)
	var bad := ""
	for run_ in 40:
		fresh()
		for i in 600:
			var a := total()
			var may := 0.0
			var what: int = randi() % 9
			match what:
				0, 1:
					var crit := randf() < 0.2
					may = Farm.squirt() * (5.0 if crit else 1.0)
					Farm.squeeze(crit)
				2: Farm.pour()
				3: for k in 12: Farm.cook()
				4: for k in 7: Farm.press()
				5: Farm.grab()
				6: Farm.drop()
				7:
					var dt := randf() * 3.0
					may = Farm.milk_rate() * dt
					Farm.tick(dt)
				8:
					if randf() < 0.15: Farm.lv[(Farm.LIST.keys() as Array).pick_random()] = 1
			var b := total()
			if b < a - 1e-6 or b > a + may + 1e-6: bad = "Schritt %d: %.4f > %.4f" % [what, a, b]
			for v: float in [Farm.pail, Farm.can, Farm.milk, Farm.raw, Farm.done, Farm.hands, Farm.stock]:
				if v < 0.0 or not is_finite(v): bad = "negativ nach %d" % what
	ok(bad == "", "24.000 zufällige Handgriffe: nichts verschwindet, nichts entsteht %s" % bad)

func world() -> void:
	fresh()
	Profile.stats = {}
	Quests.active = []
	Quests.level = {}
	Quests.fill()
	seed(3)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	g.hud.title(false)
	var h: Handwork = g.hand
	var heard: Array = []
	h.worked.connect(func(st: String, _n: float) -> void: heard.append(st))
	var n := await hold("cow")
	ok(Farm.pail == 5.0 and n > 60 * 5 and n < 60 * 24, "gedrückt halten füllt den Eimer in %.1f s" % (n / 60.0))
	key(true)
	await wait(90)
	key(false)
	ok(Farm.pail == 5.0 and g._near.text.contains("Kessel"), "voll: " + g._near.text)
	await process_frame
	await process_frame
	ok(h._pail.visible != h._held.visible, "genau ein Eimer zu sehen")
	await go("ramp")
	ok(h._held.visible and g.hero.carry == 1 and g.walker.slow < 0.7, "Eimer an der Hand, Gang langsam")
	n = await hold("kettle")
	ok(Farm.raw == 1.0 and Farm.milk == 0.0 and Farm.pail == 0.0, "kippen und rühren am Stück in %.1f s" % (n / 60.0))
	n = await hold("press")
	ok(Farm.hands == 1.0 and Farm.done == 0.0 and Farm.raw == 0.0, "pressen und aufheben am Stück in %.1f s" % (n / 60.0))
	await process_frame
	await process_frame
	ok(h._load[0].visible and g.hero.carry == 2, "Laib auf dem Kopf")
	n = await hold("ramp")
	ok(Farm.stock == 1.0 and g.state == 4 and total() == 5.0, "abgelegt, nicht aus Versehen losgefahren")
	g.interact()
	ok(g.state == 4, "direkt nach dem Ablegen startet nichts")
	ok(heard.count("stir") == Farm.STIRS and heard.count("push") == Farm.PUSHES and heard.count("pour") == 1 and heard.count("grab") == 1 and heard[-1] == "drop", "Signal worked meldet jeden Handgriff")
	var s := {}
	for k in ["milk", "pour", "cook", "press", "carry"]: s[k] = Feats.value(k)
	ok(s.milk == heard.count("milk") and s.pour == 1.0 and s.cook == Farm.STIRS and s.press == Farm.PUSHES and s.carry == 1.0, "Aufträge zählen mit: %s" % s)
	Farm.lv.extra = 6
	Farm.done = 9.0
	h.act("press")
	var many := Farm.hands
	h.act("ramp")
	ok(many > 1.0 and Feats.value("carry") == 1.0 + many, "%d Laibe auf einmal zählen %d Mal" % [many, many])
	Farm.done = 0.0
	# mitten im Zug weg oder ins Menü: nichts passiert
	Farm.milk = 5.0
	await go("kettle")
	g.interact()
	await wait(10)
	ok(h.busy, "ein Zug läuft auch ohne Halten weiter")
	await go("cow")
	ok(not h.busy and Farm.stir == 0, "weggelaufen bricht ab, Milch bleibt (%d L)" % Farm.milk)
	g.interact()
	g.open_panel("shop")
	await process_frame
	await process_frame
	await process_frame
	ok(not h.busy, "Shop auf: Pause")
	g.panels.close()
	Farm.lv.senn = 1
	Farm.lv.presse = 1
	Farm.lv.band = 1
	g.works.refresh()
	await go("press")
	await process_frame
	await process_frame
	ok(g._near.text == "Läuft von allein" and not h._press_node.visible and not h._pallet.visible and not h._paddle.visible and g.works._mods.has("presse"), "Dampfpresse statt Handpresse: " + g._near.text)
	g.interact()
	ok(not h.busy, "und braucht dich nicht")
	for id in MACHINES: Farm.lv[id] = 3 if Farm.LIST[id].max > 1 else 1
	g.works.refresh()
	for way in [["ramp", "cow"], ["cow", "kettle"], ["kettle", "press"], ["press", "ramp"]]:
		await go(way[0])
		var to: Vector3 = h.pos(way[1])
		var steps := 0
		while g.walker.position.distance_to(to) > Handwork.REACH[way[1]] - 0.3 and steps < 400:
			var d: Vector3 = to - g.walker.position
			if way[1] == "kettle" and g.walker.position.x < 1.0: d = Vector3(1.5, 0, -3.0) - g.walker.position      # um den Käse an der Rampe herum
			g.touch = {0: {"start": Vector2(100, 400), "pos": Vector2(100, 400) + Vector2(d.x, d.z).rotated(g.yaw).normalized() * 60.0}}
			await physics_frame
			steps += 1
		g.touch = {}
		ok(steps < 400 and g.walker.position.distance_to(to) < Handwork.REACH[way[1]] + 0.5, "mit allen Maschinen im Hof: Weg %s > %s frei (%.1f s)" % [way[0], way[1], steps / 60.0])
	Farm.stock = 1.0
	Farm.hands = 0.0
	g.start_round()
	await process_frame
	await process_frame
	ok(not h.visible and g.hero.carry == 0, "auf der Fahrt ist alles weggeräumt")
	g._to_alm()
	await process_frame
	await process_frame
	ok(h.visible, "danach wieder da")

## Von jeder Seite an die Kuh: außen herum zum Schemel, nie durch den Bauch
func around() -> void:
	var h: Handwork = g.hand
	for from: Vector3 in [Vector3(1.3, 0, 0), Vector3(1.2, 0, 1.0), Vector3(1.2, 0, -0.9), Vector3(-1.3, 0, 0.6)]:
		fresh()
		await go("cow")
		var cow: Transform3D = g._cows[0].transform
		var at: Vector3 = cow * from
		g.walker.position = Vector3(at.x, g.walker.position.y, at.z)
		var inside := 0
		key(true)
		for i in 120:
			await physics_frame
			var c: Vector3 = cow.affine_inverse() * g.walker.position
			if absf(c.x) < 0.5 and c.z > -1.2 and c.z < 1.4: inside += 1
		key(false)
		var off: Vector3 = (g.walker.position - cow * Handwork.SEAT) * Vector3(1, 0, 1)
		ok(inside == 0 and off.length() < 0.3 and Farm.pail > 0.0, "melken von %s: außen herum (%d Bilder im Bauch, %.2f m daneben)" % [from, inside, off.length()])

## Halten, Hämmern, Takt: 12 Sekunden rühren
func tempo() -> void:
	var out: Array = []
	for mode in ["halten", "hämmern", "Takt"]:
		fresh()
		Farm.lv.kessel = 0
		Farm.milk = 1000.0
		await go("kettle")
		var h: Handwork = g.hand
		var c := [0]
		var f := func(_s: String, _n: float) -> void: c[0] += 1
		h.worked.connect(f)
		if mode == "halten": key(true)
		for i in 60 * 12:
			await physics_frame
			if mode == "hämmern" and i % 6 == 0: g.interact()
			if mode == "Takt" and (not h.busy or h.pull >= Handwork.BEAT + 0.05): g.interact()
		key(false)
		h.worked.disconnect(f)
		out.append(c[0])
	ok(out[0] >= 14 and out[2] > out[0] * 1.15 and out[2] < out[0] * 1.5 and out[1] >= out[0] * 0.85 and out[1] <= out[0] * 1.05, "Umdrehungen in 12 s: halten %d, hämmern %d, im Takt %d" % out)
