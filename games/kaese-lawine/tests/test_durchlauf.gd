# godot --headless --fixed-fps 60 --path . --script res://tests/test_durchlauf.gd [-- <Zufallszahl>]      (dauert einige Minuten)
# Ein ganzes Spiel in der echten Szene: vom ersten Melken von Hand über jede einzelne Maschine bis zur vollen Fabrik mit allen Gebäuden.
# Nach jeder neuen Maschine, mitten in der Arbeit und mitten in der Fahrt: speichern, Spiel neu starten, laden, vergleichen.
extends SceneTree

const CHAIN := ["leitung", "presse", "robo", "band", "senn", "helper"]
var failed := 0
var loads := 0
var bad := 0
var lost := ""
var hand := true              # solange arbeitet und fährt der Bot, danach schaut er nur noch zu
var g: Node

func ok(cond: bool, label: String) -> void:
	print("%s  %s" % ["ok  " if cond else "FAIL", label])
	if not cond: failed += 1

func _initialize() -> void:
	await process_frame
	Profile.write = false
	Profile.read({})
	Farm.reset()
	Empire.reset()
	Maps.cur = 0
	var a := OS.get_cmdline_user_args()
	seed(int(a[0]) if a.size() > 0 else 7)
	if await play() != true: ok(false, "Abgebrochen (Skriptfehler?)")
	print("Ergebnis: %d Fehler" % failed)
	quit(1 if failed else 0)

func boot() -> void:
	if is_instance_valid(g): g.free()
	g = load("res://main.tscn").instantiate()
	g.bot = hand
	root.add_child(g)

## Speichern, Spiel zu, Spiel auf, laden
func restart() -> void:
	var before := JSON.stringify(Profile.data(), "", true, true)
	var d: Dictionary = JSON.parse_string(before)
	g.free()
	Farm.reset()
	Empire.reset()
	Profile.read(d)
	var after: Dictionary = JSON.parse_string(JSON.stringify(Profile.data(), "", true, true))
	for k: String in d:
		if k == "farm":
			for f: String in d.farm:
				if f != "stamp" and not same(d.farm[f], after.farm.get(f)): lost += "farm.%s %s>%s  " % [f, d.farm[f], after.farm.get(f)]
		elif k == "quests" and not d.quests.all(func(q): return Quests.fits(q.k)): pass      # unmöglich gewordene Aufträge ersetzt das Laden mit Absicht
		elif not same(d[k], after.get(k)): lost += "%s %s>%s  " % [k, d[k], after.get(k)]
	loads += 1
	boot()

func same(a, b) -> bool:
	if a is float and b is float: return absf(a - b) <= maxf(absf(a) * 1e-9, 1e-6)
	return JSON.stringify(a, "", true) == JSON.stringify(b, "", true)

func check() -> void:
	for v in [Farm.milk, Farm.pail, Farm.can, Farm.raw, Farm.done, Farm.hands, Farm.stock, Farm.bank]:
		if not is_finite(v) or v < 0.0: bad += 1

func play() -> bool:
	boot()
	ok(Farm.level("kuh") == 0 and Farm.cows() == 1 and Farm.bank == 0.0, "Start: eine Kuh, kein Geld")
	var got := {}
	var min_ := 0.0
	for tick in 3600 * 60:
		await physics_frame
		check()
		min_ = tick / 3600.0
		for id: String in CHAIN:
			if Farm.has(id) and not got.has(id):
				got[id] = min_
				print("  %5.1f min  %s   (verkauft %s)" % [min_, Farm.LIST[id].name, Economy.fmt(Farm.sold)])
				await physics_frame
				restart()
		if tick % 2777 == 2776: restart()                      # krumm: mal beim Melken, mal beim Rühren, mal in der Fahrt
		if got.size() == CHAIN.size(): break
	ok(got.size() == CHAIN.size(), "alle sechs Maschinen von Hand verdient (%.0f min)" % min_)
	var hours := 0.0
	var next := {}
	hand = false
	restart()
	for tick in 3600 * 5:                                       # jetzt läuft alles allein: Zeitraffer, bis alles steht
		await physics_frame
		check()
		if g.state == g.St.WALK:
			Farm.tick(12.0)
			if tick % 5 == 0:                                        # jede Spielminute eine Fahrt
				var n := Farm.take_load()
				Farm.sell(n, n * Farm.price() * 8.0)      # so viel bringt eine echte Fahrt, gemessen
			hours += 12.0 / 3600.0
			for id: String in Farm.LIST:
				if Farm.level(id) < 25 and Farm.can_buy(id) and Farm.cost(id) < Farm.bank * 0.3 and Farm.buy(id): g.panels.bought.emit()
			for id: String in Empire.LIST:
				if Empire.level(id) == 0 and Empire.can_buy(id) and Empire.buy(id):
					next[id] = hours
					g.empire.built(id)
		if tick % 1777 == 1776: restart()
		if Empire.LIST.keys().all(func(x: String) -> bool: return Empire.level(x) > 0) and Farm.LIST.keys().all(func(x: String) -> bool: return Farm.has(x)): break
	print("  Zeitraffer %.1f h, %s Käse, Gebäude %d/%d, Käufe %s" % [hours, Economy.fmt(Farm.sold), next.size(), Empire.LIST.size(), Farm.lv])
	ok(Farm.LIST.keys().all(func(x: String) -> bool: return Farm.has(x)), "jedes Upgrade mindestens einmal gekauft")
	ok(Empire.LIST.keys().all(func(x: String) -> bool: return Empire.level(x) > 0), "jedes Gebäude steht, es fehlt %s" % [Empire.LIST.keys().filter(func(x: String) -> bool: return Empire.level(x) == 0)])
	for i in 240: await physics_frame
	restart()
	for i in 240: await physics_frame
	ok(g.works._mods.size() > 6 and g.empire._nodes.size() == Empire.LIST.size(), "nach dem Laden steht die volle Fabrik (%d Maschinen, %d Gebäude)" % [g.works._mods.size(), g.empire._nodes.size()])
	ok(bad == 0, "nie ein negativer oder unendlicher Vorrat (%d)" % bad)
	ok(lost == "", "%d Mal gespeichert und neu geladen, nichts verloren %s" % [loads, lost.left(600)])
	g.queue_free()
	await process_frame
	return true
