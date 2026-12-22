# godot --headless --fixed-fps 60 --path . --script res://tests/test_farm.gd
# Prüft Melken, Käse, Shop, KI, Offline-Einkommen, Reifekeller, alle Fahrt-Arten, Loslassen und Sieg.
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

func ride_on(id: String) -> void:
	if g.state != 4: g._to_alm()
	Farm.stock = 100.0
	g.start_round()
	g._set_ride(id)
	g._remove(g.lead)
	g._ready_roll()
	g.launch(0.9)
	await wait(5)

func run() -> bool:
	Farm.reset()
	for id: String in Farm.LIST:
		if id in Farm.AUTO:                        # Maschinen gibt es erst mit Bauhammer, und manche brauchen eine andere davor
			Farm.bank = 1e30
			if Farm.buy(id): ok(false, id + " ohne Hammer gekauft")
			for k in ["hammer", "band", "senn", "helper"]: Farm.lv[k] = 1 if k != id else 0
			Farm.bank = 0.0
		if id == "hammer":
			Farm.bank = 1e30
			if Farm.buy(id): ok(false, "Hammer ohne Handarbeit gekauft")
			for t: String in Farm.NEED: Farm.lv[{"melken": "griff", "kaese": "loeffel", "tragen": "trage"}[t]] = Farm.NEED[t]
			Farm.bank = 0.0
		ok(Farm.effect(id) != "" and (Farm.LIST[id].tab in Farm.TABS or Farm.LIST[id].tab in Farm.BUILD or id == "hammer") and not Farm.buy(id), "%s: %s" % [Farm.LIST[id].name, Farm.effect(id)])
		Farm.bank = 1e30
		for i in 3: Farm.buy(id)
		if Farm.level(id) != mini(3, Farm.LIST[id].max): ok(false, "Kauf " + id)
		Farm.reset()
	Farm.sold = 0.0
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(20)
	ok(Farm.cows() == 1 and g._cows.size() == 1 and g.hud.todo().begins_with("1."), "Start mit genau einer Kuh")
	g.walker.place(0.0, 0.0)
	await wait(5)
	g.interact()
	ok(g.state == 4, "ohne Käse keine Fahrt")
	g.walker.place(-1.5, -5.5)
	await wait(5)
	ok(g._near.get("rep", "") == "cow", "an der Kuh")
	var pulls := 0
	while Farm.pail < 5.0 and pulls < 100:
		g._near.go.call()
		pulls += 1
	ok(Farm.pail == 5.0 and Farm.milk == 0.0 and pulls >= 5 and pulls <= 20 and g.hud.todo().begins_with("2."), "%d Mal melken = %d Liter im Eimer" % [pulls, Farm.pail])
	g.walker.place(-0.5, 4.5)
	await wait(5)
	g._near.go.call()
	ok(Farm.pail == 0.0 and Farm.milk == 5.0 and g.hud.todo().begins_with("3."), "Eimer im Kessel")
	Farm.milk = 26.0
	for i in 5 * Farm.stirs(): g._near.go.call()
	ok(Farm.raw == 5.0 and is_equal_approx(Farm.milk, 1.0) and Farm.stock == 0.0 and g.hud.todo().begins_with("4."), "5 Rohkäse aus 25 Litern")
	g.walker.place(-8.0, -1.5)
	await wait(5)
	for i in Farm.pushes(): g._near.go.call()
	ok(Farm.done == 1.0 and Farm.raw == 4.0 and g.hud.todo().begins_with("5."), "erster Käse gepresst")
	for i in 5:                                    # am Anfang passt nur einer auf den Kopf
		g.walker.place(-8.0, -1.5)
		await wait(5)
		if i > 0: for k in Farm.pushes(): g._near.go.call()
		g._near.go.call()
		if Farm.hands != 1.0: ok(false, "mehr als ein Laib auf dem Kopf")
		g.walker.place(-1.0, 0.0)
		await wait(5)
		g._near.go.call()
	ok(Farm.stock == 5.0 and Farm.done == 0.0 and Farm.hands == 0.0 and g.hud.todo().begins_with("6."), "5 Käse im Lager")
	g.walker.place(-1.0, 0.0)
	await wait(60)                                 # kurz nach dem Ablegen fährt man nicht aus Versehen los
	g.interact()
	ok(g.state == 0 and g.cargo == 5.0 and Farm.stock == 0.0, "Fahrt lädt 5 Käse")
	g.launch(0.9)
	await wait(10)
	g._on_finish(g.lead)
	ok(Farm.sold == 5.0 and Farm.bank >= 19.9 and g.sale > 0.0, "verkauft: 5 Käse, %.1f Taler" % Farm.bank)
	g._to_alm()
	await wait(5)
	ok(g.state == 4 and g.walker.active and Hofdinge.STATION.all(func(k): return g.dinge._an[Bau.first(k).uid].node.visible), "zurück auf der Alm")

	for id: String in Rides.LIST:                  # jede Fahrt-Art bis zum Ziel
		await ride_on(id)
		g.lead.hp = 1.0
		ok(g.state == 1 and g.ride == id, "Fahrt " + Rides.LIST[id][0])
		await wait(50)
	await ride_on("bombe")
	g._fuse = 0.01
	await wait(4)
	ok(g.state == 2 and g._thrown, "Bombenkäse platzt")
	await ride_on("rennen")
	var bank := Farm.bank
	g._on_finish(g.lead)
	ok(g._race == 1 and Farm.bank - bank > g.eco.sale(g.cargo, 1.0, 0) * 2.9, "Wettrennen gewonnen = dreifach")
	await ride_on("")
	g.lead.global_position = g.track.world(300.0, 0.0, g.lead.r + 0.2)
	await wait(3)
	var sold := Farm.sold
	g.interact()
	ok(g.state == 2 and g._thrown and Farm.sold > sold and Farm.sold - sold < 5.0, "Loslassen rettet einen Teil (%d)" % (Farm.sold - sold))
	await wait(200)
	ok(g.state == 4, "danach wieder Alm")

	Farm.reset()                                   # Automatik
	for id in ["robo", "senn", "helper"]: Farm.lv[id] = 5
	for id in ["leitung", "presse", "band"]: Farm.lv[id] = 1
	var s0 := Farm.sold
	for i in 600: Farm.tick(1.0)
	ok(Farm.sold > s0 and Farm.bank > 0.0, "läuft ganz allein: %.1f Käse in 10 Minuten" % (Farm.sold - s0))
	await wait(400)
	ok(g.cheeses.any(func(c): return c.role == "helper"), "KI-Fahrer sind auf dem Berg zu sehen")
	Farm.stamp = 1000.0
	var off: Array = Farm.offline(1000.0 + 3600.0)
	ok(off[0] > 0.0 and Farm.offline(500.0)[0] == 0.0, "Offline-Stunde: %.0f Käse, Uhr zurückdrehen bringt nichts" % off[0])
	var d = JSON.parse_string(JSON.stringify(Farm.data()))
	Farm.read({"milk": "x", "lv": {"kuh": -5, "size": 9e9}, "bank": -3})
	ok(Farm.level("kuh") == 0 and Farm.level("size") == 10 and Farm.bank == 0.0, "kaputter Farm-Spielstand stürzt nicht ab")
	Farm.read(d)
	ok(Farm.level("robo") == 5, "Farm kommt gleich zurück")
	Farm.run = 8000.0
	var p0 := Farm.price()
	var n := Farm.prestige()
	ok(n == 4 and Farm.level("robo") == 0 and Farm.sold > 0.0 and Farm.price() > p0, "Reifekeller: +%d goldene Laibe" % n)

	g.open_panel("shop")
	await wait(3)
	for t: String in Farm.TABS:
		g.panels.shop_tab = t
		g.panels.open_shop()
		await wait(3)
		for b in g.panels._box.get_children():
			if b.get_global_rect().end.y > g.get_viewport().get_visible_rect().size.y: ok(false, "Shop läuft unten raus: " + t)
	g.panels.close()
	Farm.sold = Farm.GOAL
	g._to_alm()
	await wait(5)
	ok(g.state == 3 and Farm.won, "Sieg bei 1 Million")
	return true
