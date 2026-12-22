# godot --headless --fixed-fps 60 --path . --script res://tests/test_hof.gd
# Leben auf dem Hof: Besuch und sein Weg, Sparziel-Schild, Begrüßung, Postkarte, kleine Käufe in der Anleitung, sanfter Einstieg in Fahrten und Käsino.
extends SceneTree

var failed := 0
var g: Node

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func wait(n: int) -> void:
	for i in n: await physics_frame
	await process_frame

func key(down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_E
	e.pressed = down
	root.push_input(e)

func _initialize() -> void:
	await process_frame
	Profile.write = false
	if await run() != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func visit() -> void:
	g.hof.wait_in = 0.0
	await wait(260)

func run() -> bool:
	Farm.reset()
	Farm.sold = 0.0
	Empire.reset()
	Profile.stats = {}
	Profile.rounds = 0
	Quests.level = {}
	Quests.active = []

	# Begrüßung
	ok(Hof.breakfast(9e9) == 0.0, "ganz neu: keine Begrüßung")
	Farm.sold = 5.0
	ok(Hof.breakfast(600.0) == 0.0 and Farm.milk == 0.0, "kurze Pause: nichts")
	ok(Hof.breakfast(7200.0) == Farm.load_max() * Farm.MILK and Farm.milk == Farm.load_max() * Farm.MILK, "nach 2 Stunden: Milch für eine Fuhre")
	ok(Hof.breakfast(7200.0) == 0.0, "voller Kessel wird nicht voller")
	for c in Calc.CHAIN: Farm.lv[c.id] = 1
	Farm.milk = 0.0
	ok(Hof.breakfast(7200.0) == 0.0 and Calc.snack().is_empty(), "läuft alles von allein, gibt es dafür den Betrieb")
	Farm.reset()

	# Kleine Käufe
	Farm.bank = 0.0
	Farm.lv.leitung = 1
	Farm.lv.hammer = 1
	Feats.count("move", 1)
	ok(Calc.snack().is_empty(), "ohne Geld kein Vorschlag")
	Farm.bank = Farm.cost("kuh")
	ok(Calc.snack().size() == 2 and Calc.snack()[1] in Farm.TABS and Guide.step().text.contains(Calc.snack()[0]) and not Guide.step().at.begins_with("shop") and Guide.tab() == Calc.snack()[1], Guide.step().text.replace("\n", " / "))
	for id: String in Farm.LIST:
		if Calc.index(id) < 0: Farm.lv[id] = Farm.LIST[id].max if Farm.LIST[id].tab != "fahrt" else 4
	Farm.bank = Farm.cost(Calc.next()) - 1.0
	ok(Calc.snack().is_empty(), "was mehr als halb so teuer ist wie die Maschine, lenkt nur ab")
	Farm.reset()

	# Fahrten und Käsino
	var seen := {}
	for i in 300: seen[Rides.pick("", 1)] = true
	ok(seen.size() == Rides.LIST.size() - Rides.WILD.size() and Rides.WILD.all(func(x): return x in Rides.LIST and not seen.has(x)), "am Anfang nur die %d freundlichen Fahrt-Arten" % seen.size())
	for i in 300: seen[Rides.pick("", 6)] = true
	ok(seen.size() == Rides.LIST.size(), "danach alle %d" % seen.size())
	ok(not Quests.fits("casino") and not Roulette.open_yet(), "am Anfang kein Käsino und kein Auftrag dafür")

	# Im Spiel
	Farm.sold = 0.0
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	g.hud.title(false)
	g.hof.wait_in = 0.0
	await wait(5)
	ok(g.yaw < -0.5, "ganz am Anfang: Blick auf den Shop")
	await wait(255)
	ok(g.hof.kind == "" and not g.hof._sign.visible and g.yaw > 0.3, "vor dem ersten Verkauf: kein Besuch, kein Schild, Blick zur Kuh")
	Farm.stock = 1.0
	g.start_round()
	g.launch(0.9)
	g._on_finish(g.lead)
	ok(g.state == 2 and not g.hud._prompt.visible, "erste Fahrt: niemand will den Lohn verspielen")
	g.interact()
	g.result_t = 3.0
	g.interact()
	ok(g.state == 4 and g.roulette.visible == false, "E führt zurück zur Alm")
	ok(g.yaw == 0.0, "danach schaut man wieder ins Tal")
	await wait(3)
	ok(g.hof._sign.visible and g.hof._sign_text.text.contains(goal()), "Sparziel: " + g.hof._sign_text.text.replace("\n", " "))
	ok(clear(Hof.board()), "es steht neben dem Shop und verdeckt nichts")
	g.walker.position = g.hof._sign.position + Vector3(-1.5, 0.2, 0)
	await wait(8)
	ok(g._near.get("text", "").contains("Sparziel"), "am Schild: " + g._near.get("text", ""))
	g.interact()
	await wait(3)
	ok(g.panels.page != "", "Schild öffnet den Shop")
	Farm.bank = Farm.cost("griff")
	g.panels.jump_to("griff")
	var pops: int = g.find_children("*", "Label3D", false, false).size()
	for c in g.panels._cards:
		if c.id == "griff": c.b.pressed.emit()
	g.panels.close()
	await wait(20)
	ok(Farm.level("griff") == 1 and g.find_children("*", "Label3D", false, false).size() > pops, "Kauf zeigt sich an der Kuh")
	g.panels.closed.emit()
	ok(g.hof._had == Farm.lv, "und nur einmal")

	# Post mit Postkarte
	g.walker.place(-9.0, -8.0)
	await visit()
	ok(g.hof.kind == "post" and g.hof._walk >= 1.0 and g.hof.spots().size() == 2, "die Postmaus ist da")
	await wait(1200)
	ok(g.hof.kind == "post" and not g.hof._going, "und wartet, bis man Zeit hat")
	g.walker.place(-Hof.PLACE.y, Hof.PLACE.x + 1.5)
	await wait(8)
	ok(g._near.get("text", "") == "Paket annehmen", "Taste E: " + g._near.get("text", ""))
	var bank := Farm.bank
	var v := Hof.worth("post")
	g.interact()
	ok(is_equal_approx(Farm.bank, bank + v) and v > 0.0 and g.hof._card != null, "Paket: +%d Taler und eine Postkarte" % v)
	key(true)
	ok(g.hof._card != null, "der Tastendruck vom Annehmen wischt sie nicht weg")
	key(false)
	for s in [Vector2i(1280, 720), Vector2i(1334, 750), Vector2i(3440, 1440)]:
		root.size = s
		await wait(40)
		var r: Rect2 = g.hof._card.get_child(0).get_child(0).get_global_rect()
		ok(Rect2(Vector2.ZERO, g.hud._root.size).encloses(r), "Postkarte passt ins Bild %s" % s)
	root.size = Vector2i(1280, 720)
	await wait(40)
	key(true)
	key(false)
	ok(g.hof._card == null and g.walker.active, "eine Taste schließt sie")
	g.interact()
	ok(is_equal_approx(Farm.bank, bank + v), "Paket gibt es nur einmal")
	await wait(260)
	ok(g.hof.kind == "" and g.hof.wait_in > Hof.PAUSE - 5.0, "sie geht wieder, der Nächste kommt später")

	# Kundschaft
	await visit()
	ok(g.hof.kind == "kunde" and g.hof._guest is Figure, "Kundschaft: " + g.hof._who)
	Farm.stock = 0.0
	g.hof.take()
	ok(not g.hof._going and Farm.sold == 1.0, "ohne Käse wartet sie")
	Farm.stock = 5.0
	bank = Farm.bank
	g.hof.take()
	ok(Farm.stock == 5.0 - Hof.order() and Farm.sold == 1.0 + Hof.order() and Farm.bank > bank and g.hof._going, "verkauft: %d Käse für %d Taler" % [Hof.order(), Farm.bank - bank])
	await wait(260)
	await visit()
	ok(g.hof.kind == "kuh", "Nachbars Kuh kommt vorbei")
	Farm.milk = 0.0
	g.hof.take()
	ok(Farm.milk == Hof.worth("kuh") and Farm.milk > 0.0, "%d Liter in den Kessel" % Farm.milk)
	Farm.stock = 5.0
	g.start_round()
	await wait(3)
	ok(not g.hof.visible and g.hof.spots().is_empty(), "auf der Fahrt ist der Hof weg")
	g._to_alm()
	await wait(260)
	await visit()
	bank = Farm.bank
	g.hof.take()
	ok(g.hof.kind == "post" and g.hof._card == null and Farm.bank > bank, "zweites Paket ohne Postkarte")

	# Meilensteine und Begrüßung
	g._step = 0
	Farm.sold = 25.0
	var m := Profile.shinies
	await wait(3)
	ok(Profile.shinies == m + 2 and Roulette.open_yet() and Quests.fits("casino"), "Etappen bei 5 und 25 Käse, das Käsino macht auf")
	Farm.milk = 0.0
	g.hof.welcome(7200.0)
	ok(g.hud._talk_text.text.contains(Farm.LIST[Calc.next()].name) or g.hud._talk_text.text.contains(Calc.thing(Calc.next())), g.hud._talk_text.text)
	for id: String in Farm.LIST: Farm.lv[id] = 1
	await wait(3)
	ok(not g.hof._sign.visible, "alles automatisch: Schild ist weg")
	await ways()
	return true

## Passt jedes Sparziel aufs Brett?
func fits() -> bool:
	return Farm.LIST.keys().all(func(id: String) -> bool:
		for l: Label3D in [g.hof._sign_text, g.hof._sign_sum]:
			l.text = Farm.LIST[id].name.to_upper() if l == g.hof._sign_text else Farm.why(id)
			Hof._fit(l, 0.0056)
			if Hof._wide(l) * l.pixel_size > 2.5: return false
		return true)

func goal() -> String: return Farm.LIST[Calc.next()].name.to_upper()

## Schild steht frei und nicht vor der Theke
func clear(t: Transform3D) -> bool:
	var local := Bau.xf({"x": Bau.SHOP[0], "z": Bau.SHOP[1], "r": Bau.SHOP[2]}).affine_inverse() * t.origin
	return absf(local.x) > Bau.SHOP[3].x * 0.5 + 1.4 and (t.basis * Vector3.BACK).dot(Bau.xf({"x": 0, "z": 0, "r": Bau.SHOP[2]}).basis * Vector3.FORWARD) > 0.9 and Bau.free_at(t.origin.x, t.origin.z, 0.4)

## Steht ein Punkt in einem Ding?
func inside(p: Vector3) -> bool: return not Bau.free_at(p.x, p.z, 0.3)

## Verbaute Wege: der Besuch geht außen herum, wartet am nächsten freien Platz und weicht aus, wenn man umbaut
func ways() -> void:
	Farm.reset()
	Empire.reset()
	Farm.lv.hammer = 1
	Bau.sync()
	g.panels.close()
	g._to_alm()
	await wait(3)
	var plans := {"Riegel quer über die Straße": [["linien", -14.0, 16.0, 0.0], ["linien", 12.5, 16.0, 0.0]], "Platz zugebaut": [["denkmal", 3.9, 4.0, 0.0]], "Startpunkt zugebaut": [["linien", 1.5, 30.0, 0.0]],
		"ringsum eingezäunt": range(24).map(func(i): return ["zaun", 3.9 + 6.0 * cos(i * TAU / 24.0), 4.0 + 6.0 * sin(i * TAU / 24.0), -i * 15.0 + 90.0])}
	for name: String in plans:
		for i in Bau.items.duplicate(): if Bau.src(i.k) != "hof": Bau.items.erase(i)
		for q: Array in plans[name]: Bau._add(q[0], q[1], q[2], q[3], 0.0, 1, "A" if q[0] == "linien" else "")
		g.hof.arrive("kunde")
		var bad := 0
		var most := 0
		while g.hof._walk < 1.0 and most < 1200:
			await physics_frame
			most += 1
			if inside(g.hof._guest.position): bad += 1
		await wait(2)
		var at: Vector3 = g.hof._guest.position
		var off := Vector2(at.x, at.z).distance_to(Hof.PLACE)
		ok(bad == 0 and most < 600 and off < 9.0 and not inside(at) and g.hof.spots().any(func(s): return s.pos.distance_to(at) < 0.1), "%s: Besuch da nach %.1f s, %.1f m neben seinem Platz" % [name, most / 60.0, off])
		Bau._add("kuebel", at.x, at.z, 0.0, 0.0)       # jemand baut ihm etwas auf die Füße
		await wait(500)
		at = g.hof._guest.position
		ok(g.hof._walk >= 1.0 and not inside(at), "  und tritt beiseite, wenn man ihn zubaut")
		g.hof._going = true
		await wait(700)
		ok(g.hof.kind == "", "  und findet wieder heim")
		g.hof.wait_in = 1e9
	Farm.reset()
	Bau.sync()
	await wait(3)
	var first := Hof.board()
	Bau._add("kuebel", first.origin.x, first.origin.z, 0.0, 0.0)
	await wait(3)
	ok(clear(Hof.board()) and Hof.board().origin.distance_to(first.origin) > 1.0 and g.hof._sign.position.distance_to(Hof.board().origin) < 0.5, "Schildplatz verbaut: es rückt weiter")
	ok(g.hof._sign.visible and g.hof._sign_text.text.contains(goal()), g.hof._sign_text.text.replace("\n", " ") + " " + g.hof._sign_sum.text)
	ok(fits(), "alle Namen passen aufs Schild")
