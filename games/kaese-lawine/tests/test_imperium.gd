# godot --headless --fixed-fps 60 --path . --script res://tests/test_imperium.gd
# Prüft die Darstellung des Imperiums: Gebäude an freien Plätzen, Ausbauen, Bau-Szene, alle Stufen, Grundflächen, Verschieben, Verkaufen,
# Trampelpfade, Mäusewege, Kollision, Lok, Fahrt, Reifen, alter Spielstand, Tempo.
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

## Gebäude an diesen Platz, ohne Rücksicht auf Kosten
func put(id: String, x: float, z: float, r: float) -> bool: return Bau.move(Bau.first(id).uid, x, z, r)

## Steht jedes Haus genau da, wo Bau es sagt?
func right_place(ev: EmpireView) -> String:
	var bad := ""
	for id: String in Empire.LIST:
		var i := Bau.first(id)
		if i.is_empty() != not ev._nodes.has(id): bad += " %s fehlt oder ist zu viel" % id
		if i.is_empty(): continue
		var t: Transform3D = ev._nodes[id].root.transform
		if t.origin.distance_to(Vector3(i.x, 0, i.z)) > 0.01 or (t.basis * Vector3.BACK).distance_to(Bau.xf(i).basis * Vector3.FORWARD) > 0.01 or ev._nodes[id].n != i.n: bad += " %s steht falsch" % id
	return bad

## Kein Wegpunkt und keine Maus in etwas, das der Spieler hingestellt hat
func in_way(ev: EmpireView) -> String:
	var bad := ""
	var solid: Array = []
	for i in Bau.items:
		if i.k in ["weg", "tor"] or not Bau.shown(i): continue
		solid.append([i, Bau.xf(i).affine_inverse(), Bau.size(i.k, i.get("s", "")) * 0.5])
	var pts := {}
	for id: String in ev._doors:
		var w := ev._paths.way(id)
		var d3 := Bau.xf(Bau.first(id)).affine_inverse() * Vector3(w[0].x, 0, w[0].y)
		var sz := Bau.size(id) * 0.5 + Vector2.ONE * 0.4
		if absf(d3.x) > sz.x or absf(d3.z) > sz.y: bad += " %s beginnt nicht an der Tür" % id
		for q in w.size() - 1:
			if w[q].distance_to(w[q + 1]) > 6.0: bad += " %s springt" % id
			for u: float in [0.0, 0.5]: pts[w[q].lerp(w[q + 1], u)] = true
	for turn in 60:                                            # und die Mäuse beim Laufen
		ev._walk_mice(0.1)
		for mm: MultiMeshInstance3D in [ev._mice, ev._mice_far]:
			for j in mm.multimesh.visible_instance_count:
				var o := mm.multimesh.get_instance_transform(j).origin
				pts[Vector2(o.x, o.z)] = true
	for p: Vector2 in pts:
		for h: Array in solid:
			var l: Vector3 = h[1] * Vector3(p.x, 0, p.y)
			if absf(l.x) < h[2].x and absf(l.z) < h[2].y: bad += " %s bei %s" % [h[0].k, p.round()]
	return bad.left(200)

func run() -> bool:
	Farm.reset()
	Farm.sold = 0.0
	Empire.reset()
	Bau.reset()
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	var ev: EmpireView = g.empire
	ok(ev.spots().is_empty() and ev._nodes.is_empty() and ev._paths.mesh == null, "am Anfang steht nichts und wartet nichts")
	Farm.sold = Empire.LIST.stall.unlock
	Farm.bank = 1e4
	await wait(75)
	ok(ev.spots().is_empty() and ev._nodes.is_empty(), "freigeschaltet reicht nicht: gebaut wird im Bauhammer-Menü")
	var heard := []
	ev.sound.connect(func(id: String) -> void: heard.append(id))
	Farm.lv.hammer = 1
	var cost := Empire.cost("stall")
	var it := Bau.place("stall", -30.0, 40.0, 45.0)
	ok(not it.is_empty() and is_equal_approx(Farm.bank, 1e4 - cost), "Kuhstall schräg auf die Wiese gestellt und bezahlt")
	ev.built("stall")
	ok(ev._nodes.is_empty(), "erst hämmern, dann steht er")
	var cam_at: Vector3 = ev.shot()[0]
	ok((cam_at - Bau.xf(it).origin).normalized().dot(Bau.xf(it).basis * Vector3.FORWARD) > 0.3, "Bau-Szene schaut auf die Vorderseite")
	await wait(150)
	ok(ev._nodes.stall.n == 1 and heard.count("klopf") == 3 and "fanfare" in heard, "gebaut mit Hammer und Fanfare: %s" % [heard])
	ok(ev._nodes.stall.root.scale.is_equal_approx(Vector3.ONE) and right_place(ev) == "", "er steht gerade, am gewählten Platz, gedreht" + right_place(ev))
	ok(ev._mice.multimesh.visible_instance_count + ev._mice_far.multimesh.visible_instance_count > 0, "Mäuse arbeiten")
	# ausbauen direkt vor der Tür
	var f := Bau.front(it, 1.0)
	ok(ev.spots().size() == 1 and ev.spots()[0].pos.distance_to(Bau.front(it, 0.6)) < 0.1, "man bedient ihn vor der gedrehten Tür")
	g.walker.place(-f.z, f.x)
	await wait(5)
	ok(g._near.get("text", "").contains("Kuhstall ausbauen, Stufe 2"), "Hinweis: " + g._near.get("text", "-"))
	Farm.bank = 0.0
	g.interact()
	ok(Empire.level("stall") == 1, "ohne Taler wird nicht ausgebaut")
	Farm.bank = 1e4
	cost = Empire.cost("stall")
	ev.scene_t = 0.0
	g.interact()
	ok(Empire.level("stall") == 2 and it.n == 2 and is_equal_approx(Farm.bank, 1e4 - cost), "Stufe 2 gekauft und richtig bezahlt")
	await wait(150)
	# durch die gedrehte Vorderwand laufen geht nicht
	f = Bau.front(it, 3.0)
	g.walker.place(-f.z, f.x)
	g.walker.active = true
	var in_ := Bau.xf(it).basis * Vector3.BACK
	for i in 120:
		g.walker.move = Vector2(in_.x, in_.z)
		g.walker._physics_process(1.0 / 60.0)
	g.walker.move = Vector2.ZERO
	ok((Bau.xf(it).affine_inverse() * g.walker.position).z < -1.0, "Wand hält auch schräg: %s" % (Bau.xf(it).affine_inverse() * g.walker.position))
	ok(g.lead.collision_mask & EmpireView.LAYER == 0, "Käselaibe bleiben unberührt")
	# verschieben: gleicher Knoten, alles kommt mit
	var node: Node3D = ev._nodes.stall.root
	ok(put("stall", 40.0, 60.0, 270.0), "verschoben")
	ev.placed(it.uid)
	await wait(60)
	var q := PhysicsPointQueryParameters3D.new()
	q.collision_mask = EmpireView.LAYER
	var space: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	q.position = Vector3(40, 1.5, 60)
	var there := space.intersect_point(q).size()
	q.position = Vector3(-30, 1.5, 40)
	ok(ev._nodes.stall.root == node and right_place(ev) == "" and there > 0 and space.intersect_point(q).is_empty(), "Verschieben bewegt nur den Knoten, die Kollision kommt mit")
	ok(ev.spots()[0].pos.distance_to(Bau.front(it, 0.6)) < 0.1 and ev._paths.way("stall")[0].distance_to(EmpireView.front("stall", 0.2)) < 0.01, "Tür und Weg auch")
	# verkaufen
	Farm.bank = 0.0
	var worth := Bau.worth(it)
	var lage := Bau.xf(it)
	ok(worth > 0.0 and Bau.sell(it.uid), "verkauft")
	ev.sold(lage, Bau.size("stall"))
	await wait(3)
	ok(Farm.bank == worth and Empire.level("stall") == 0 and ev._nodes.is_empty() and ev.spots().is_empty() and ev._crew.is_empty() and ev._paths.mesh == null, "für %d Taler, Haus, Weg und Mäuse sind weg" % worth)
	# Vorschau geht für alle, auch ungebaut, und zeigt nach -z
	var bad := ""
	for id: String in Empire.LIST:
		var b := EmpireView.bild(id)
		if b.find_children("*", "CollisionObject3D", true, false).size() or b.find_children("*", "MeshInstance3D", true, false).is_empty(): bad += " " + id
		if (b.get_child(0) as Node3D).transform.basis.z.z > -0.99: bad += " %s falsch herum" % id
		b.free()
	ok(bad == "", "Vorschau aller Gebäude" + bad)
	# Farm hat jetzt nichts Automatisches, nur die Gebäude in allen Stufen
	Farm.sold = 5e5
	for lv: int in range(1, 11):
		for id: String in Empire.LIST: Empire.lv[id] = lv
		var t0 := Time.get_ticks_usec()
		ev.refresh()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		await wait(3)
		bad = right_place(ev)
		var moving := 0
		for id: String in Empire.LIST:
			var n: Dictionary = ev._nodes[id]
			moving += n.moves.size()
			var sz: Vector2 = Empire.LIST[id].size * 0.5 + Vector2.ONE * 0.06
			var mesh: Mesh = (n.root.get_child(0) as MeshInstance3D).mesh
			if mesh.get_aabb().size.y < 5.0: bad += " %s zu flach" % id
			if n.moves.is_empty(): bad += " %s steht still" % id
			for v: Vector3 in mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
				if v.y < 2.5 and (absf(v.x) > sz.x or absf(v.z) > sz.y):
					bad += " %s ragt über sein Grundstück %s" % [id, v]
					break
			for m: Dictionary in n.moves:                          # Lok und Wagen bleiben auf dem Grundstück
				if m.has("train") and m.pts.any(func(v: Vector3) -> bool: return absf(v.x) > sz.x - 1.4 or absf(v.z) > sz.y - 1.4): bad += " Gleis"
		ok(bad == "", "Stufe %d: alle 14 stehen auf ihrem Platz, %d bewegte Teile, Aufbau %d ms%s" % [lv, moving, ms, bad.left(200)])
	ok(ev.spots().size() == 14 and ev.spots()[0].text.contains("bewundern"), "voll ausgebaut nur noch bewundern")
	ok(ev._doors.size() == 14 and in_way(ev) == "", "von allen 14 Türen führt ein freier Weg zum Hof" + in_way(ev))
	# zufällig umräumen
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var slow := 0.0
	var ways := 0
	bad = ""
	for round_ in 12:
		var moved := 0
		for n in 250:
			var id: String = Empire.LIST.keys()[rng.randi() % 14]
			if put(id, rng.randf_range(-80, 80), rng.randf_range(5, 165), rng.randi() % 24 * 15.0): moved += 1
		for n in 8: Bau.place(["laterne", "kuebel", "zaun", "weg"][n % 4], rng.randf_range(-40, 40), rng.randf_range(5, 80), rng.randi() % 24 * 15.0)
		ev._rev = Bau.rev
		ev.refresh()
		var on: Array = Bau.items.filter(func(i: Dictionary) -> bool: return i.k in Empire.LIST)
		var t0 := Time.get_ticks_usec()
		ev._paths.build(g.track, on)
		slow = maxf(slow, (Time.get_ticks_usec() - t0) / 1000.0)
		ways += ev._doors.size()
		bad += right_place(ev) + in_way(ev)
		if moved < 1: bad += " nichts bewegt"
	ok(bad == "", "zwölfmal umgeräumt und gedreht: alles am Platz, Wege und Mäuse frei" + bad.left(300))
	ok(ways >= 12 * 11, "fast alle Türen erreichbar (%d von %d)" % [ways, 12 * 14])
	ok(slow < 100.0, "Wege neu legen dauert höchstens %.0f ms" % slow)
	var mesh_was := ev._paths.mesh
	Bau.rev += 1
	ev.refresh()
	ok(ev._paths.mesh == mesh_was, "steht alles wie vorher, bleiben die Wege liegen")
	# volle Alm mit allen Hallen: nichts läuft durch Maschinen
	for id: String in Farm.LIST: Farm.lv[id] = 8
	for id: String in ["leitung", "presse", "band"]: Farm.lv[id] = 1
	Bau.sync()
	ev.refresh()
	ok(in_way(ev) == "" and ev._doors.size() >= 8, "volle Fabrik dazwischen: Wege von %d Türen, alle frei%s" % [ev._doors.size(), in_way(ev)])
	var t1 := Time.get_ticks_usec()
	for i in 200: ev._process(1.0 / 60.0)
	print("      Rechenzeit pro Bild: %.2f ms" % ((Time.get_ticks_usec() - t1) / 200000.0))
	# Lok schubst den Spieler, auch am gedrehten Bahnhof
	var w: Vector3 = Vector3.ZERO
	for m: Dictionary in ev._nodes.bahnhof.moves:
		if m.has("train"): w = ev._nodes.bahnhof.root.transform * EmpireView._along(m, 0, 0.0).origin
	g.walker.place(-w.z, w.x)
	ev._bump = 0.0
	ev._process(0.02)
	ok(g.walker.velocity.y > 5.0, "Bahn frei! Der Zug schubst dich von den Gleisen")
	# Vor der Tür knickst das Haus und steht danach wieder gerade
	await wait(2)
	var door: Vector2 = EmpireView.front("molkerei", 0.6)
	g.walker.place(-door.y, door.x)
	ev._met = ""
	ev._greet()
	var met := ev._met
	var low := 1.0
	var till := Time.get_ticks_msec() + 500
	while Time.get_ticks_msec() < till:
		await process_frame
		low = minf(low, ev._nodes[met].root.scale.y if ev._nodes.has(met) else 1.0)
	ok(ev._nodes.has(met) and low < 0.99, "Haus knickst vor dem Spieler (%s %.2f)" % [met, low])
	await create_timer(1.2).timeout
	ok(ev._nodes[met].root.scale.is_equal_approx(Vector3.ONE), "danach steht es wieder gerade")
	g._to_alm()
	Farm.stock = 50.0
	g.start_round()
	await wait(3)
	ok(not ev.visible and not ev.is_processing() and ev.spots().is_empty(), "auf der Fahrt ausgeblendet")
	g._to_alm()
	ok(ev.visible and ev.is_processing(), "zurück auf der Alm wieder da")
	# Reifen: Gebäude bleiben genau stehen
	var was := Bau.items.filter(func(i: Dictionary) -> bool: return i.k in Empire.LIST).map(func(i: Dictionary) -> Array: return [i.k, i.x, i.z, i.r, i.n])
	var nodes := ev._nodes.values().map(func(n: Dictionary) -> Node3D: return n.root)
	Farm.run = 1e9
	ok(Farm.prestige() > 0, "gereift")
	Bau.sync()
	await wait(75)
	ok(Bau.items.filter(func(i: Dictionary) -> bool: return i.k in Empire.LIST).map(func(i: Dictionary) -> Array: return [i.k, i.x, i.z, i.r, i.n]) == was and right_place(ev) == "" and nodes == ev._nodes.values().map(func(n: Dictionary) -> Node3D: return n.root), "Reifen rührt kein Gebäude an" + right_place(ev))
	# Speichern und Laden, dann ein alter Stand ohne Plätze
	var saved: Array = JSON.parse_string(JSON.stringify(Bau.data()))
	Bau.read(saved)
	await wait(3)
	ok(right_place(ev) == "" and ev._nodes.size() == 14, "nach dem Laden steht alles, wo es war" + right_place(ev))
	Empire.read({"lv": {"stall": 2, "molkerei": 1, "rakete": 9}})
	Bau.read(null)
	await wait(3)
	ok(ev._nodes.size() == 3 and ev._nodes.rakete.n == 9 and right_place(ev) == "" and Bau.first("stall").x == Empire.LIST.stall.pos.x, "alter Spielstand: Gebäude am Stammplatz" + right_place(ev))
	Empire.reset()
	Farm.sold = 0.0
	await wait(75)
	ok(ev._nodes.is_empty() and ev._doors.is_empty(), "neuer Spielstand räumt auf")
	return true
