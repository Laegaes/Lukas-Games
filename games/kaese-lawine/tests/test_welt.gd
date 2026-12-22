# godot --headless --fixed-fps 60 --path . --script res://tests/test_welt.gd
# Prüft Hof (hofdinge.gd), Figuren, Kleiderschrank, Speichern, Laufen, Sturz und alle Geheimnisse.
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
	g._intro = 0.0
	g.yaw = 0.0
	g.walker.place(10.0, 0.0)          # vor dem Käse, der steht sonst im Weg
	await wait(5)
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

	await hof()

	# Kleiderschrank
	await use(9.0, -7.0)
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
	await use(-170.0, 1.5)
	await use(20.0, 18.0, 4)
	await use(10.0, 14.0)
	await use(-g.secrets._bande.position.z, g.secrets._bande.position.x, 3)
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
	Farm.stock = 5.0
	g.walker.place(0.0, 1.0)
	await wait(4)
	g.interact()
	ok(g.state == 0, "Runde startet am Käse")
	g.launch(0.95)
	await wait(90)
	ok(not g.hud._bar.visible, "während der Fahrt kein Anschub-Balken")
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
	ok(g.state == 4 and Profile.rounds == 1 and Profile.marks > 0, "nach dem Sturz zurück auf die Alm, Marken gibt es trotzdem")
	return true

func knoten(i: Dictionary) -> Node3D: return g.dinge._an[i.uid].node if g.dinge._an.has(i.uid) else null

## Stimmt die Lage des Bildes mit Bau.items überein, und steht es weder in der Luft noch im Boden?
func steht(i: Dictionary) -> bool:
	var n := knoten(i)
	if n == null: return false
	var t := Bau.xf(i)
	var tief := 0.0
	for p in Bau.corners(Bau.size(i.k), i.x, i.z, i.r): tief = maxf(tief, n.position.y - g.dinge.boden(p.x, p.y).y)
	return Vector2(n.position.x - i.x, n.position.z - i.z).length() < 0.01 and (i.k in Hofdinge.SCHIEF or n.basis.is_equal_approx(t.basis)) and absf(n.position.y - g.dinge.boden(i.x, i.z).y) < 3.0 \
		and (tief < 0.65 or n.has_node("Sockel") or i.k in Hofdinge.SCHIEF + ["melkplatz", "kessel_hand"])

func menge(k: String) -> int: return g.dinge._mm[k].multimesh.visible_instance_count if g.dinge._mm.has(k) and g.dinge._mm[k].visible else 0

## Hof und Deko: Bilder folgen Bau.items
func hof() -> void:
	for k: String in Hofdinge.EINZELN + Hofdinge.VIELE + ["kuh", "presse_hand", "rampe"]:
		var b := Hofdinge.bild(k)
		var netze := b.find_children("*", "MeshInstance3D", true, false)
		if netze.is_empty() or netze.any(func(m: MeshInstance3D) -> bool: return m.mesh == null or m.mesh.get_surface_count() == 0): ok(false, "Bild von " + k)
		b.free()
	Bau.reset()
	Bau.sync()
	await wait(3)
	var stamm := Hofdinge.STATION + Hofdinge.KULISSE
	ok(stamm.all(func(k: String) -> bool: return steht(Bau.first(k))), "Hof steht am Stammplatz")
	for f: Array in Bau.FEST: ok(Bau.fits("laterne", f[0], f[1], 0.0) != "" and not Bau.free_at(f[0], f[1]), "%s bleibt frei" % f[3])
	g.dinge.visible = false
	ok(Hofdinge.STATION.all(func(k: String) -> bool: return not knoten(Bau.first(k)).is_visible_in_tree()), "Fahrt: Stationen weg")
	ok(Hofdinge.KULISSE.all(func(k: String) -> bool: return knoten(Bau.first(k)).is_visible_in_tree()), "Fahrt: Hütte, Garten, Leine und Bienen stehen noch da")
	g.dinge.visible = true
	ok(stamm.all(func(k: String) -> bool: return knoten(Bau.first(k)).is_visible_in_tree()), "nach der Fahrt ist alles wieder da")

	# Verschieben: jede Art, gedreht, oben am Hang und auf der flachen Wiese, und der Knoten bleibt derselbe
	var alt := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for k: String in stamm:
		var i := Bau.first(k)
		var n := knoten(i)
		for wo: Array in [[3.0, 30.0, 45.0], [-3.0, -11.0, 90.0], [8.0, 34.0, 200.0]]:
			var p := Bau.spot(k, wo[0], wo[1], wo[2], "", i.uid)
			if not Bau.move(i.uid, p[0], p[1], p[2]): ok(false, "%s nach %s" % [k, wo])
			await wait(2)
			if knoten(i) != n or not steht(i): ok(false, "%s folgt nicht nach %s" % [k, p])
			g.dinge.visible = false
			var soll: bool = not (k in Hofdinge.STATION or p[1] < 1.0 and absf(p[0]) < 16.0)
			if n.is_visible_in_tree() != soll: ok(false, "%s in der Fahrt bei %s" % [k, p])
			g.dinge.visible = true
			if k == "huette":
				var b: Node3D = g.secrets._bande
				if b.position.distance_to(n.position) > 11.0 or not Bau.free_at(b.position.x, b.position.z): ok(false, "Mafia zieht nicht mit um nach %s" % [p])
			if k == "schrank":
				var a: Transform3D = g.dinge.anprobe()
				if not Hofdinge._blickfrei(a.origin, a.basis): ok(false, "Anprobe verstellt bei %s" % [p])
		var h: Array = Bau.homes(k)[0]
		Bau.move(i.uid, h[0], h[1], h[2])
	await wait(3)
	ok(stamm.all(func(k: String) -> bool: return steht(Bau.first(k))), "alles lässt sich verschieben und zurückstellen")

	# Der Spieler steckt nie fest
	var hut := Bau.first("huette")
	g.walker.place(-30.0, 3.0)
	await wait(3)
	var p := Bau.spot("huette", 3.0, 30.0, 45.0, "", hut.uid)
	g.walker.place(-p[1], p[0])
	Bau.move(hut.uid, p[0], p[1], p[2])
	await wait(8)
	ok(Bau.free_at(g.walker.position.x, g.walker.position.z, 0.3), "Hütte auf den Kopf gestellt: man steht daneben")
	Bau.move(hut.uid, Bau.homes("huette")[0][0], Bau.homes("huette")[0][1], Bau.homes("huette")[0][2])
	await wait(3)
	ok(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= alt + 2, "Verschieben lässt keine Knoten liegen")

	# Deko kaufen, verschieben, verkaufen
	Farm.lv.hammer = 1
	Farm.bank = 1e12
	alt = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	for k: String in ["laterne", "kuebel", "zaun", "weg", "tor", "denkmal"]:
		var viele := k in Hofdinge.VIELE
		var wo := Bau.spot(k, 6.0, 32.0, 45.0)
		var i := Bau.place(k, wo[0], wo[1], wo[2])
		await wait(2)
		var art: String = k if k != "kuebel" else "kuebel%d" % (i.uid % Hofdinge.TOEPFE.size())
		var ort := func() -> Vector3: return g.dinge._orte[art][0].origin if viele else knoten(i).position
		ok(not i.is_empty() and (menge(art) == 1 if viele else steht(i)) and is_equal_approx(ort.call().x, wo[0]), k + " steht")
		wo = Bau.spot(k, 2.0, -11.0, 30.0, "", i.uid) if k != "tor" else Bau.spot(k, 0.0, 40.0, 0.0, "", i.uid)
		ok(Bau.move(i.uid, wo[0], wo[1], wo[2]), k + " verschoben")
		await wait(2)
		ok(is_equal_approx(ort.call().x, wo[0]) and is_equal_approx(ort.call().z, wo[1]), k + " folgt")
		if wo[1] < 1.0 and absf(wo[0]) < 15.0:
			g.dinge.visible = false
			ok(menge(art) == 0 if viele else not knoten(i).is_visible_in_tree(), k + " ist in der Fahrt von der Piste")
			g.dinge.visible = true
			ok(menge(art) == 1 if viele else knoten(i).is_visible_in_tree(), k + " ist danach wieder da")
		var uid: int = i.uid
		Bau.sell(uid)
		await wait(2)
		ok(menge(art) == 0 if viele else not g.dinge._an.has(uid), k + " ist verkauft und weg")
	Farm.lv.helper = 1
	await wait(40)
	ok(not Bau.first("helper").is_empty() and steht(Bau.first("helper")), "KI-Rampe steht")
	Farm.lv.helper = 0
	await wait(40)
	ok(Bau.first("helper").is_empty(), "KI-Rampe wieder weg")
	for j in 9:
		var wo := Bau.spot("laterne", 6.0, 32.0)
		Bau.place("laterne", wo[0], wo[1], 0.0)
	await wait(2)
	ok(menge("laterne") == mini(9, Bau.slots("laterne")), "viele Laternen, ein Netz (%d)" % menge("laterne"))
	for i: Dictionary in Bau.all("laterne"): Bau.sell(i.uid)
	await wait(3)
	ok(menge("laterne") == 0 and Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= alt + 12, "Deko lässt keine Knoten liegen")

	# Shop
	var t := Hofdinge.shop_xf()
	var vorn := t * Vector3(0.8, 0, -3.2)
	g.walker.place(-vorn.z, vorn.x)
	await wait(5)
	ok(g._near.get("text", "").begins_with("Shop"), "Shop: " + str(g._near.get("text", "nichts")))
	g.interact()
	ok(g.panels.visible, "Oma Resi macht den Laden auf")
	g.panels.close()
	var links := t * Vector3(-2.6, 0, -2.9)
	g.walker.place(-links.z, links.x)
	await wait(5)
	ok(g._near.get("text", "").contains("Oma Resi reden"), "Oma Resi erzählt auch noch was: " + str(g._near.get("text", "nichts")))
	ok(g.dinge._an.size() == Bau.items.filter(func(i: Dictionary) -> bool: return i.k in Hofdinge.EINZELN).size(), "zu jedem Ding genau ein Bild")
	Farm.lv.hammer = 0
	Farm.bank = 0.0
	Bau.reset()
	Bau.sync()
	await wait(3)
