# godot --headless --fixed-fps 60 --path . --script res://tests/test_imperium.gd
# Prüft die Darstellung des Imperiums: Bauplätze, Bauschild, Bau-Szene, alle Stufen, Kollision, Fahrt, Tempo.
extends SceneTree

var failed := 0
var g: Node

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func wait(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	await process_frame
	Profile.write = false
	if await run() != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func run() -> bool:
	Farm.reset()
	Farm.sold = 0.0
	Empire.reset()
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	var ev: EmpireView = g.empire
	ok(ev.spots().is_empty() and ev._nodes.size() == 1, "am Anfang nur ein Schemen, nichts zu kaufen")
	Farm.sold = Empire.LIST.stall.unlock
	await wait(75)
	ok(ev.spots().size() == 1 and ev._state.stall == 0, "Kuhstall-Bauplatz erscheint von allein")
	var sp: Vector3 = ev.spots()[0].pos
	g.walker.place(-sp.z + 1.0, sp.x)
	await wait(5)
	ok(g._near.get("text", "").contains("Kuhstall bauen"), "Bauschild: " + g._near.get("text", "-"))
	Farm.bank = 0.0
	g.interact()
	ok(Empire.level("stall") == 0, "ohne Taler wird nicht gebaut")
	Farm.bank = 1e4
	var heard := []
	ev.sound.connect(func(id: String) -> void: heard.append(id))
	g.interact()
	await wait(150)
	ok(Empire.level("stall") == 1 and ev._state.stall == 1 and heard.count("klopf") == 3 and "fanfare" in heard, "gebaut mit Hammer und Fanfare: %s" % [heard])
	ok(ev._nodes.stall.root.scale.is_equal_approx(Vector3.ONE), "Gebäude steht wieder gerade")
	ok(ev._mice.multimesh.visible_instance_count + ev._mice_far.multimesh.visible_instance_count > 0, "Mäuse arbeiten")
	# durch die Vorderwand laufen geht nicht
	var c: Vector2 = Empire.LIST.stall.pos
	g.walker.place(-c.y + 10.0, c.x)
	g.walker.active = true
	for i in 120:
		g.walker.move = Vector2(0, 1)
		g.walker._physics_process(1.0 / 60.0)
	ok(g.walker.position.z < c.y + 1.0, "Wand hält: z %.1f bei Mitte %.1f" % [g.walker.position.z, c.y])
	ok(g.lead.collision_mask & EmpireView.LAYER == 0, "Käselaibe bleiben unberührt")
	Farm.sold = 5e5
	for lv: int in range(1, 11):
		for id: String in Empire.LIST: Empire.lv[id] = lv
		var t0 := Time.get_ticks_usec()
		ev.refresh()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		await wait(3)
		var bad := ""
		var moving := 0
		for id: String in Empire.LIST:
			var n: Dictionary = ev._nodes[id]
			moving += n.moves.size()
			var box: AABB = (n.root.get_child(0) as MeshInstance3D).get_aabb()
			var sz: Vector2 = Empire.LIST[id].size
			if box.size.y < 5.0 or (id not in ["bahnhof", "seilbahn"] and (box.size.x > sz.x + 3.5 or box.size.z > sz.y + 3.5)): bad += " %s %s" % [id, box.size]
			if n.moves.is_empty(): bad += " %s steht still" % id
		ok(bad == "", "Stufe %d: alle 14 stehen auf ihrem Platz, %d bewegte Teile, Aufbau %d ms%s" % [lv, moving, ms, bad])
	ok(ev.spots().size() == 14 and ev.spots()[0].text.contains("bewundern"), "voll ausgebaut nur noch bewundern")
	var t1 := Time.get_ticks_usec()
	for i in 200: ev._process(1.0 / 60.0)
	print("      Rechenzeit pro Bild: %.2f ms" % ((Time.get_ticks_usec() - t1) / 200000.0))
	# niemand steht in einem Gebäude oder auf der Bahn der Geheimnisse
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = EmpireView.LAYER
	var blocked := ""
	for s: Dictionary in g.secrets.spots + ev.spots():
		q.position = s.pos + Vector3.UP
		if g.get_world_3d().direct_space_state.intersect_point(q).size(): blocked += " " + s.text
	ok(blocked == "", "Geheimnisse und Bauschilder sind frei" + blocked)
	# Lok schubst den Spieler
	var w: Vector3 = Vector3.ZERO
	for m: Dictionary in ev._nodes.bahnhof.moves:
		if m.has("train"): w = m.world[0]
	g.walker.place(-w.z, w.x)
	ev._bump = 0.0
	ev._process(0.02)
	ok(g.walker.velocity.y > 5.0, "Bahn frei! Der Zug schubst dich von den Gleisen")
	# Vor der Tür knickst das Haus und steht danach wieder gerade
	var door: Vector2 = EmpireView.front("molkerei", 0.6)
	g.walker.place(-door.y, door.x)
	ev._met = ""
	ev._greet()
	var low := 1.0
	var till := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < till:
		await process_frame
		low = minf(low, ev._nodes.molkerei.root.scale.y)
	ok(ev._met == "molkerei" and low < 0.99, "Haus knickst vor dem Spieler (%s %.2f)" % [ev._met, low])
	await create_timer(1.2).timeout
	ok(ev._nodes.molkerei.root.scale.is_equal_approx(Vector3.ONE), "danach steht es wieder gerade")
	g._to_alm()
	Farm.stock = 50.0
	g.start_round()
	await wait(3)
	ok(not ev.visible and not ev.is_processing() and ev.spots().is_empty(), "auf der Fahrt ausgeblendet")
	g._to_alm()
	ok(ev.visible and ev.is_processing(), "zurück auf der Alm wieder da")
	Empire.reset()
	Farm.sold = 0.0
	await wait(75)
	ok(ev._nodes.size() == 1 and ev._doors.is_empty(), "neuer Spielstand räumt auf")
	return true
