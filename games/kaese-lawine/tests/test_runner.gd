# godot --headless --fixed-fps 60 --path . --script res://tests/test_runner.gd [-- <Zufallszahl> <Berg 0-3> <Minuten>]
# Ein Bot startet mit einer Kuh: melken, Käse machen, Upgrades kaufen, ins Tal fahren.
extends SceneTree

var failed := 0

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func _initialize() -> void:
	await process_frame
	Profile.write = false
	ok(Economy.fmt(1234567) == "1,23 Mio." and Economy.fmt(12345) == "12.345" and Economy.fmt(2.5e9) == "2,50 Mrd.", "Zahlenformat")
	var a := Array(OS.get_cmdline_user_args()).map(func(x): return int(x))
	a.append_array([0, 0, 6].slice(a.size()))
	Maps.cur = a[1]
	Profile.map = a[1]
	if await play(a[0], a[2]) != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func play(sd: int, minutes: int) -> bool:
	seed(sd)
	Farm.reset()
	var g: Node = load("res://main.tscn").instantiate()
	g.bot = true
	root.add_child(g)
	var fell := 0
	var top := 0.0
	var seen := {}
	for tick in 3600 * minutes:
		await physics_frame
		for c in g.cheeses:
			if not c.global_position.is_finite() or c.global_position.y < g.track.height(-c.global_position.z, c.global_position.x - Track.cx(-c.global_position.z)) - 1.0: fell += 1
		if is_instance_valid(g.lead): top = maxf(top, g.lead.linear_velocity.length())
		if g.ride != "": seen[g.ride] = true
		if Farm.milk < 0.0 or Farm.stock < 0.0 or Farm.bank < 0.0: fell += 1000
		if tick % 3600 == 3599: print("  %2d min  verkauft %-8s Bank %-8s Preis %-7s Fahrten %-3d Käufe %d" % [(tick + 1) / 3600, Economy.fmt(Farm.sold), Economy.fmt(Farm.bank), Farm.num(Farm.price()), Profile.rounds, Farm.lv.values().reduce(func(x, y): return x + y, 0)])
	print("  Top %.1f m/s, Kombo %d, Fahrten-Arten %s" % [top, g.best_combo, seen.keys()])
	ok(fell == 0, "kein Laib fällt durch, kein Vorrat negativ (%d)" % fell)
	ok(Profile.rounds >= minutes and Farm.sold > 20.0, "es wird laufend geliefert (%d Fahrten)" % Profile.rounds)
	ok(seen.size() >= 3, "Fahrten sind abwechslungsreich")
	g.queue_free()
	await process_frame
	return true
