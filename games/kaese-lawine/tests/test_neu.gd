# godot --headless --fixed-fps 60 --path . --script res://tests/test_neu.gd
# Prüft Roulette, Käsomat, Aufträge, Bergwahl und Mitspieler.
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
	if await run() != true: ok(false, "Test abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func run() -> bool:
	# Rad: Felder, Auszahlung, Hausvorteil
	var sorted := Roulette.ORDER.duplicate()
	sorted.sort()
	ok(sorted == range(37), "37 verschiedene Felder")
	for id: String in Roulette.BETS:
		var hits := range(37).filter(func(n): return Roulette.wins(id, n)).size()
		var ev := 0.0
		for n in 37: ev += Roulette.payout(id, n, 1.0) / 37.0
		ok(hits == Roulette.BETS[id][2] and absf(ev - 36.0 / 37.0) < 0.0001, "%s: %d Felder, Erwartung %.4f" % [id, hits, ev])

	# Käsomat: Chancen, Garantie, Doppelte
	ok(absf(Skins.RARITY.reduce(func(a, r): return a + r[2], 0.0) - 100.0) < 0.001, "Chancen ergeben 100 %")
	seed(1)
	var cnt := [0, 0, 0, 0, 0]
	for i in 100000: cnt[Skins.pick_rarity(randf() * 100.0, 0, 0)] += 1
	for i in 5: ok(absf(cnt[i] / 1000.0 - Skins.RARITY[i][2]) < 0.6, "%s: %.2f %% von %.0f %%" % [Skins.RARITY[i][0], cnt[i] / 1000.0, Skins.RARITY[i][2]])
	ok(Skins.pick_rarity(0.0, Skins.EPIC_PITY - 1, 0) == 3 and Skins.pick_rarity(0.0, 0, Skins.LEGEND_PITY - 1) == 4, "Garantien greifen")
	for r in 5: ok(Skins.LIST.values().any(func(d): return d[1] == r), "Stufe %d hat Skins" % r)
	Profile.shinies = 1
	ok(not Skins.pull().is_empty() and Profile.shinies == 0 and Profile.skins.size() == 1 and Skins.pull().is_empty(), "Zug kostet genau einen Shiny")
	Profile.shinies = 500
	var gap := 0
	var worst := 0
	for i in 500:
		gap += 1
		if Skins.pull().rarity >= 3: gap = 0
		worst = maxi(worst, gap)
	ok(worst < Skins.EPIC_PITY and Profile.skins.size() >= 24, "längste Pechsträhne %d Züge, %d Skins" % [worst, Profile.skins.size()])
	Profile.skin = "lava"
	var d = JSON.parse_string(JSON.stringify(Profile.data()))
	Profile.read({"skins": ["x"], "skin": "lava", "quests": [5, {"k": "quatsch"}], "map": 77})
	ok(Profile.skin == "" and Profile.map == 0 and Quests.active.size() == 3, "kaputte neue Felder stürzen nicht ab")
	Profile.read(d)
	ok(Profile.skin == "lava" and Profile.skins.size() >= 24, "Skins kommen gleich zurück")

	# Aufträge
	Quests.level = {}
	Quests.active = []
	Quests.fill()
	var q: Dictionary = Quests.active[0]
	var sh := Profile.shinies
	var res := Quests.count(q.k, q.goal)
	ok(res.size() == 1 and Quests.active.size() == 3 and Profile.shinies == sh + 1 and Quests.goal(q.k) > q.goal, "Auftrag erledigt, neuer ist größer")
	for k: String in Quests.LIST:
		Quests.level[k] = 40
		if Quests.goal(k) <= 0: ok(false, "Ziel " + k)
	Farm.reset()
	ok(Quests.fits("hand") and not ["auto", "line", "bau", "up", "move"].any(func(k): return Quests.fits(k)), "ohne Bauhammer nur Aufträge für die Hand")

	# Spielwelt: Fenster, Roulette
	Farm.reset()
	Farm.sold = 0.0
	ok(Maps.open(0) and not Maps.open(1), "Berge sind anfangs gesperrt")
	Profile.marks = 0
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(10)
	Profile.shinies = 1
	for sp in [[8.5, 6.0, "slot"], [7.5, 11.0, "maps"]]:
		g.walker.place(sp[0] - 1.5, sp[1])
		await wait(5)
		g.interact()
		await wait(2)
		ok(g.state == 7 and g.panels.page == sp[2], "Fenster " + sp[2])
		if sp[2] == "slot":
			g.panels.pull()
			await wait(340)
			var w: float = g.panels._reel.size.x
			var center: float = (w / 2 - g.panels._strip.position.x) / Panels.CELL
			ok(not g.panels.pulling and int(center) == Panels.STOP and Profile.shinies == 0, "Walze hält auf dem Gewinn (%.1f)" % center)
		g.panels.close()
		ok(g.state == 4, "Fenster zu")
	Farm.stock = 5.0
	g.start_round()
	ok(g.track.stations.size() == 5 and g.track.stations.all(func(m): return not m.visible), "Startbahnen sind frei")
	g.launch(0.95)
	Farm.sold = 100.0                  # das Käsino macht erst nach ein paar Fahrten auf
	for v in [["rot", 1, 2.0], ["schwarz", 1, 0.0]]:
		g.state = 1
		Farm.bank = 1000.0
		g._on_finish(g.lead)
		g.sale = 500.0
		var m: float = Farm.bank
		g.interact()
		ok(g.state == 6 and g.roulette.visible, "Käsino offen")
		g.roulette.place(v[0], v[1])
		await wait(int((Roulette.DUR + 0.8) * 60))
		var rel: Vector3 = g.roulette._rotor.global_transform.affine_inverse() * g.roulette.ball_pos
		var idx := posmod(roundi(atan2(rel.z, rel.x) / TAU * 37.0), 37)
		ok(Roulette.ORDER[idx] == v[1], "Kugel liegt im gezogenen Fach (%d)" % Roulette.ORDER[idx])
		ok(is_equal_approx(Farm.bank, m - 500.0 + 500.0 * v[2]), "Auszahlung stimmt")
		g.roulette.leave()
		ok(g.state == 4 and not g.roulette.visible, "zurück zur Alm")
		Farm.stock = 5.0
		g.start_round()
		g.launch(0.9)

	# Mitspieler, auch mit absichtlich kaputten Daten
	Net.testing = true
	Net.id = 0
	Net.fake = []
	var p = g.party
	p.event({"ev": "join", "id": 1.0})
	ok(Net.fake.any(func(x): return x.t == "w"), "Gastgeber schickt den Berg")
	p.event({"ev": "msg", "id": 1.0, "d": {"t": "l", "name": "Testsenn mit viel zu langem Namen", "look": {"hat": "krone", "c_hat": 1e30}, "skin": "gibtsnicht"}})
	for bad in [{"t": "p", "p": "x"}, {"t": "p", "p": [NAN, 1, 2], "r": "groß", "c": {}}, {"t": "b", "p": null}, {"t": "zzz"}, {}, {"t": "p", "p": [1, 2, 3], "o": 5}]:
		p.event({"ev": "msg", "id": 1.0, "d": bad})
	await wait(3)
	ok(p._n[1].fig.position.is_finite() and Party.mates[1].name.length() <= 14 and Party.mates[1].skin == "", "kaputte Netzdaten richten nichts an")
	g.state = 1
	g.lead.freeze = true
	await wait(2)
	var c: Vector3 = g.lead.global_position
	p.event({"ev": "msg", "id": 1.0, "d": {"t": "p", "p": [c.x + g.lead.r + 0.7, c.y + 1, c.z], "v": [0, 0, 0], "y": 0, "o": "ride", "s": 20, "r": 0.9, "c": 1234}})
	await wait(30)
	ok(p.near and p.shove(g.lead, 0.016), "Nähe-Bonus und Rempler")
	p.event({"ev": "msg", "id": 1.0, "d": {"t": "r"}})
	ok(g.rausch_t > 0.0, "Käserausch steckt an")
	ok(g.mate_rows()[0][1] == 1234.0, "Punkte des Freundes")
	ok(Net.fake.any(func(x): return x.t == "p" and x.p.size() == 3), "eigene Lage wird gesendet")
	g.state = g.St.WALK
	g.walker.place(-3.0, 1.0)
	Farm.lv.hammer = 1
	g.start_build("laterne")
	Net.fake.clear()
	await wait(20)
	var seen: Array = Net.fake.filter(func(x): return x.t == "p")
	ok(seen.size() > 0 and Vector3(seen[-1].p[0], 0, seen[-1].p[2]).distance_to(g.walker.position * Vector3(1, 0, 1)) < 1.0, "beim Bauen sehen dich die anderen auf der Alm stehen")
	g.bauen.leave()
	p.event({"ev": "leave", "id": 1.0})
	ok(Party.mates.is_empty() and p._n.is_empty(), "Abgang räumt auf")
	Net.id = -1
	Net.testing = false
	return true
