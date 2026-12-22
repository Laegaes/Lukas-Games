# godot --headless --fixed-fps 60 --path . --script res://tests/test_bau.gd
# Freies Bauen: hinstellen, verschieben, drehen, ausbauen, verkaufen, Spielstand alt und neu.
extends SceneTree

var failed := 0
func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func overlaps() -> Array:
	var bad := []
	for i in Bau.items:
		if Bau.src(i.k) == "hof" and not Bau.shown(i): continue
		var why := Bau.fits(i.k, i.x, i.z, i.r, i.get("s", ""), i.uid)
		if why != "": bad.append("%s %s (%d,%d): %s" % [i.k, i.get("s", ""), i.x, i.z, why])
	return bad

func fresh() -> void:
	Profile.write = false
	Farm.reset()
	Farm.sold = 0.0
	Farm.gold = 0
	Empire.reset()
	Bau.sync()

func plan() -> String: return str(Bau.items.map(func(i): return [i.k, i.x, i.z, i.r, i.n, i.get("s", ""), snappedf(log(1.0 + i.paid), 0.001)]))

func levels() -> bool:
	for k: String in Bau.KINDS:
		if Bau.KINDS[k].src == "farm" and Bau.all(k).reduce(func(a, i): return a + i.n, 0) != Farm.level(k): return false
	for k: String in Empire.LIST:
		if Bau.all(k).reduce(func(a, i): return a + i.n, 0) != Empire.level(k): return false
	return true

func _initialize() -> void:
	fresh()
	ok(overlaps().is_empty(), "am Anfang steht nichts ineinander %s" % [overlaps()])
	ok(Bau.free_at(0.0, 4.5), "der Startplatz ist frei")
	Farm.bank = 1e9
	for id: String in Farm.AUTO: ok(not Farm.can_buy(id) and not Bau.can_buy(id) if id in Bau.KINDS else not Farm.can_buy(id), id + " ohne Hammer gesperrt")
	ok(not Farm.can_buy("hammer") and not Empire.buy("stall"), "Hammer muss verdient werden, Gebäude auch")
	for id in ["griff", "eimer", "griff", "eimer", "loeffel", "hebel", "loeffel", "hebel", "trage", "trage", "stiefel", "polster"]: Farm.buy(id)
	ok(Farm.earned() and Farm.buy("hammer") and Farm.has("hammer"), "Hammer nach je vier Verbesserungen")
	Farm.bank = 1e9
	var p := Bau.suggest("presse")
	var i := Bau.place("presse", p[0], p[1], p[2])
	ok(not i.is_empty() and Farm.has("presse") and Farm.bank == 1e9 - i.paid, "Presse steht und ist bezahlt")
	ok(Bau.place("band", i.x, i.z, 0.0).is_empty() and Farm.level("band") == 0 and Farm.bank == 1e9 - i.paid, "nichts ineinander, dann auch nichts bezahlt")
	ok(Bau.move(i.uid, 20.0, 30.0, 45.0) and i.x == 20.0 and i.r == 45.0, "verschieben und drehen")
	ok(not Bau.move(i.uid, Bau.SHOP[0], Bau.SHOP[1], 0.0) and i.x == 20.0, "nicht auf den Shop")
	ok(not Bau.move(i.uid, 0.0, 300.0, 0.0) and not Bau.move(i.uid, 0.0, -30.0, 0.0) and not Bau.move(i.uid, NAN, 0.0, 0.0), "nicht vom Berg")
	var had := Farm.bank
	ok(Bau.sell(i.uid) and Farm.bank == had + floorf(i.paid * 0.75) and not Farm.has("presse"), "verkaufen gibt 75 %")
	ok(not Bau.sell(Bau.first("rampe").uid) and Bau.move(Bau.first("rampe").uid, 30.0, 30.0, 90.0), "Rampe: verschieben ja, verkaufen nein")
	Farm.bank = 1e30
	Farm.sold = 1e6
	for n in 3: Farm.buy("senn")
	var s := Bau.first("senn")
	var c := Bau.price("senn")
	ok(Bau.up(s.uid) and s.n == 2 and Farm.level("senn") == 4 and s.paid > c, "ausbauen zählt als Stufe")
	Bau.sell(s.uid)
	ok(Farm.level("senn") == 2 and levels(), "Verkauf nimmt alle seine Stufen mit")
	# mit Kaufen und Verkaufen darf man nie Geld gewinnen
	seed(5)
	fresh()
	Farm.lv.hammer = 1
	Farm.sold = 1e6
	Farm.bank = 1e12
	for n in 1500:
		if randf() < 0.55:
			var k: String = (Bau.KINDS.keys().filter(func(x): return Bau.src(x) != "hof") + Empire.LIST.keys()).pick_random()
			if Bau.room(k):
				var q := Bau.suggest(k)
				Bau.place(k, q[0], q[1], q[2])
			elif Bau.all(k).size(): Bau.up(Bau.all(k).pick_random().uid)
		else: Bau.sell(Bau.items.pick_random().uid)
	ok(levels(), "nach 1500 Käufen und Verkäufen stimmen die Stufen")
	for x in Bau.items.duplicate(): Bau.sell(x.uid)
	ok(Farm.bank < 1e12 and Farm.lv.values().reduce(func(a, b): return a + b, 0) == 1 and Empire.lv.is_empty(), "alles verkauft: weniger Geld, keine Stufe übrig (%s)" % Farm.bank)
	# volles Gelände und Spielstand
	fresh()
	for k: String in Farm.LIST: Farm.lv[k] = Farm.LIST[k].max
	for k: String in Empire.LIST: Empire.lv[k] = 10
	var t := Time.get_ticks_msec()
	Bau.sync()
	print("     alles auf einmal hinstellen: %d ms, %d Dinge" % [Time.get_ticks_msec() - t, Bau.items.size()])
	ok(overlaps().is_empty() and levels(), "alles passt auf die Alm %s" % [overlaps()])
	var d: Dictionary = JSON.parse_string(JSON.stringify(Profile.data()))
	var was := plan()
	t = Time.get_ticks_msec()
	Profile.read(d)
	print("     laden: %d ms" % (Time.get_ticks_msec() - t))
	ok(plan() == was, "Speichern und Laden ändert nichts")
	d.farm.erase("bau")
	d.farm.lv.erase("hammer")
	Profile.read(d)
	ok(Farm.has("hammer") and levels() and overlaps().is_empty() and Bau.all("tor").size() == 1, "alter Spielstand: alles da, nichts ineinander %s" % [overlaps()])
	for junk in [null, 5, "x", {}, [1, null, {"k": 3}, {"k": "robo", "x": "a", "z": 1, "r": 0}, {"k": "rampe", "x": 1e300, "z": -1e300, "r": NAN}, {"k": "tor", "x": 900, "z": 900, "r": 7, "paid": -5}, {"k": "linien", "x": 0, "z": 50, "r": 0, "s": "Q", "n": 1e9}]]:
		d.farm.bau = junk
		Profile.read(d)
		ok(levels() and overlaps().is_empty(), "kaputter Bauplan: %s %s" % [str(junk).left(40), overlaps()])
	Farm.run = 1e6
	Farm.prestige()
	ok(Farm.has("hammer") and Empire.level("stall") == 10 and Bau.first("robo").is_empty() and not Bau.first("rampe").is_empty() and levels(), "Reifen: Hammer, Gebäude und Hof bleiben")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)
