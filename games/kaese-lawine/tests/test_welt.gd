# godot --headless --fixed-fps 60 --path . --script res://tests/test_welt.gd
# Prüft Figuren, Kleiderschrank, Speichern, Laufen, Sturz und alle Geheimnisse.
extends SceneTree

var failed := 0
var g: Node

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		failed += 1

func wait(n: int) -> void:
	for i in n: await physics_frame

func use(s: float, lat: float, times := 1) -> void:
	g.walker.place(s, lat)
	for i in times:
		await wait(4)
		g.interact()

func _initialize() -> void:
	await process_frame
	Profile.write = false
	if await run() != true:
		ok(false, "Test abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func run() -> bool:
	var n := 0
	for slot: String in Looks.ITEMS:
		for id: String in Looks.ITEMS[slot]:
			var l := Looks.default_look()
			l[slot] = id
			var p := Looks.build(l)
			for j: String in p:
				if p[j].is_empty() or Meshes.merge(p[j]).get_surface_count() != 1: ok(false, "Modell %s/%s/%s" % [slot, id, j])
			n += 1
	ok(n > 70, "%d Kleidungsstücke lassen sich bauen" % n)
	for c in Looks.CHARS:
		for k: String in Looks.default_look():
			if not c[3].has(k) or (not k.begins_with("c_") and not c[3][k] in Looks.ITEMS[k]): ok(false, "Figur %s: %s" % [c[0], k])
	for id: String in Profile.SECRETS:
		var r: Array = Profile.SECRETS[id][2]
		if r.size() and Looks.ITEMS[r[0]][r[1]][1] != -1: ok(false, "Belohnung " + id)

	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(30)
	ok(g.state == 4 and g.walker.is_on_floor(), "Start: Figur steht auf der Alm")
	var z: float = g.walker.position.z
	g.walker.move = Vector2(0, -1)
	g.touch = {0: {"start": Vector2(100, 400), "pos": Vector2(100, 300)}}
	await wait(60)
	ok(z - g.walker.position.z > 4.0, "Laufen bergab (%.1f m)" % (z - g.walker.position.z))
	g.touch = {}
	await wait(20)
	g.walker.jump()
	await wait(8)
	ok(not g.walker.is_on_floor(), "Springen")
	for sl in [-26.0, 100.0, 300.0, 600.0]:     # ganzer Berg begehbar, niemand fällt durch
		for la in [-38.0, 0.0, 38.0]:
			g.walker.place(sl, la)
			await wait(20)
			if g.walker.position.y < g.track.height(sl, la) - 4.0 or not g.walker.position.is_finite(): ok(false, "Boden bei %s/%s" % [sl, la])

	# Kleiderschrank
	await use(5.0, -5.2)
	ok(g.state == 5, "Kleiderschrank geht auf")
	var w = g.wardrobe
	await wait(3)
	var cell: Control = w._grid.get_child(0)
	ok(cell.get_global_rect().size.x > 100 and w._grid.get_parent().size.y > 200, "Auswahl im Schrank ist sichtbar (%s)" % w._grid.get_parent().size)
	var before: Dictionary = Profile.look.duplicate()
	w.tab = "hat"
	w.pick("krone")
	ok(g.hero.look.hat == "krone" and Profile.look.hat == before.hat, "Anprobieren ohne Kauf")
	w.buy()
	ok(not Profile.has("hat", "krone"), "ohne Marken kein Kauf")
	Profile.marks = 1500
	w.buy()
	ok(Profile.has("hat", "krone") and Profile.look.hat == "krone" and Profile.marks == 900, "Krone gekauft")
	w.pick_char(4)
	w.close()
	ok(g.hero.look == Profile.look and Profile.look.hat == "krone" and g.state == 4, "nicht Gekauftes wird wieder ausgezogen")
	w.open(); w.pick_char(6); w.buy(); w.randomize_look(); w.close()
	ok(Profile.has_char(6) and Profile.has("top", "held"), "Figur kaufen bringt ihr Outfit")

	# Geheimnisse
	await use(-23.0, 1.5)
	await use(20.0, 18.0, 4)
	await use(10.0, 14.0)
	await use(-1.5, -17.5, 3)
	for p in [Vector2(95, 20.0), Vector2(262, -20.5), Vector2(505, 21.0)]: await use(p.x, p.y)
	await use(211.0, -22.0)
	g.walker.place(395.0, 22.0)
	await wait(200)
	var cow = null
	for o in g.track.objs:
		if o.kind == "cow": cow = o; break
	await use(cow.s - 1.2, cow.lat, 5)
	for k in g.KONAMI: g._code(k)
	g.walker.place(0.0, 5.0)
	g._idle = 24.9
	await wait(20)
	for id in ["schild", "klo", "ente", "mafia", "zwerg", "yeti", "ufo", "disco", "konami", "schlaf"]:
		ok(Profile.secrets.has(id), "Geheimnis " + id)

	# Speichern
	var d = JSON.parse_string(JSON.stringify(Profile.data()))
	var marks := Profile.marks
	var look: Dictionary = Profile.look.duplicate()
	Profile.read({"look": {"hat": "gibtsnicht", "c_hat": 99}, "owned": 5})
	ok(Profile.look.hat == "tirol" and Profile.marks == 0, "kaputter Spielstand stürzt nicht ab")
	Profile.read(d)
	ok(Profile.marks == marks and Profile.look == look and Profile.secrets.size() == 10, "Spielstand kommt gleich zurück")

	# Runde, Sturz, Tempo, Kombo
	g.walker.place(0.0, 2.0)
	await wait(4)
	g.interact()
	ok(g.state == 0, "Runde startet am Käse")
	g.launch(0.95)
	await wait(90)
	ok(not g.hud._bar.visible and g.hud._shop.visible, "während der Fahrt kein Anschub-Balken")
	ok(g.hero.position.y > g.lead.global_position.y + g.lead.r * 0.5, "Figur reitet oben auf dem Käse")
	g.lead.linear_velocity = Vector3(0, 0, -40)
	await wait(3)
	ok(Profile.secrets.has("zeit"), "Geheimnis zeit")
	g.combo = 99
	g.combo_t = 5.0
	var coin = g.track.objs.filter(func(o): return o.kind == "coin" and o.alive)[-1]
	g._on_smash(g.lead, coin)
	ok(Profile.secrets.has("kuhregen") and g.rausch_t > 0.0, "Kuhregen und Käserausch")
	g.lead.hp = 0.0
	g._on_crumble(g.lead)
	await wait(100)
	ok(g.state == 2 and g.hero.position.y >= g.track.height(-g.hero.position.z, g.hero.position.x - Track.cx(-g.hero.position.z)) - 0.1, "Sturz endet auf dem Boden (%s)" % g.hero.pose)
	await wait(120)
	ok(g.state == 0, "nächste Fahrt beginnt von selbst")
	g.eco.earn(9000)
	g.time_left = 0.01
	g.launch(0.5)
	await wait(5)
	ok(g.state == 3 and Profile.best > 9000 and Profile.rounds == 1, "Runde zählt für Rekord und Marken")
	await wait(30)
	return true
