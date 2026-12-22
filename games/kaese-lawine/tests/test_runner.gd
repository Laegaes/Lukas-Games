# godot --headless --fixed-fps 60 --path . --script res://tests/test_runner.gd
# Spielt eine ganze 5-Minuten-Runde mit einem Bot und prüft Regeln und Physik.
extends SceneTree

var failed := 0

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond:
		failed += 1

func _initialize() -> void:
	await process_frame
	Profile.write = false
	var e := Economy.new()
	ok(not e.buy("size"), "ohne Geld kein Kauf")
	e.earn(1000)
	ok(e.buy("size") and is_equal_approx(e.money, 970.0) and is_equal_approx(e.earned, 1000.0), "Kauf kostet Geld, aber keine Punkte")
	ok(e.sale(1, 0) > e.sale(0.5, 0) and e.sale(1, 1) > e.sale(1, 0), "heil und durch Tore = mehr Wert")
	ok(Economy.fmt(1234567) == "1,23 Mio." and Economy.fmt(12345) == "12.345", "Zahlenformat " + Economy.fmt(1234567))
	var args := OS.get_cmdline_user_args()      # optional: -- <Zufallszahl>
	if args.size() > 1: Profile.map = int(args[1])       # zweite Zahl: Berg 0 bis 3
	if await play(int(args[0]) if args.size() else 0) != true:
		ok(false, "Runde abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func play(sd: int) -> bool:
	seed(sd)
	var g: Node = load("res://main.tscn").instantiate()
	g.bot = true
	root.add_child(g)
	var ticks := 0
	var fell := 0
	var top := 0.0
	var max_n := 0
	var stage := 0
	while g.state != 3 and ticks < 60 * 330:
		await physics_frame
		ticks += 1
		max_n = maxi(max_n, g.cheeses.size())
		for c in g.cheeses:
			if c.global_position.y < g.track.height(-c.global_position.z, c.global_position.x - Track.cx(-c.global_position.z)) - 1.0: fell += 1
			if not c.global_position.is_finite(): fell += 1000
		if is_instance_valid(g.lead): top = maxf(top, g.lead.linear_velocity.length())
		if ticks % 1800 == 0:
			stage += 1
			print("  %3d s  Punkte %-12s Fahrten %-3d Upgrades %s" % [ticks / 60, Economy.fmt(g.eco.earned), g.rolls, g.eco.lv])
	print("  Top %.1f m/s, max. Laibe %d, Kombo %d, plattgewalzt %d" % [top, max_n, g.best_combo, g.smashed_total])
	ok(g.state == 3, "Runde endet nach 5 Minuten")
	ok(fell == 0, "kein Laib fällt durch den Berg (%d)" % fell)
	ok(g.rolls >= 8, "mindestens 8 Fahrten (%d)" % g.rolls)
	g.queue_free()
	await process_frame
	return true
