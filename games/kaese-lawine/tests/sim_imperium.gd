# godot --headless --path . --script res://tests/sim_imperium.gd
# Spielt vom ersten Melken bis zur Million durch, mit den echten Regeln aus Farm, Empire und Handwork: jeder Handgriff kostet
# seine Zeit, jeder Weg wird gelaufen (mit vollem Eimer langsamer), Maschinen nehmen Arbeit ab.
# Prüft Bauplätze, Spielstand und Tempo. Ende mit Fehlercode 1, wenn ein Ziel verfehlt wird.
extends SceneTree

var bad := 0
func ok(cond: bool, what: String) -> void:
	if cond: return
	bad += 1
	print("FEHLER: ", what)

func _initialize() -> void:
	Profile.write = false
	_plots()
	_logic()
	for p in PLAYERS: _play(p)
	print("FEHLER: %d" % bad if bad else "Alles in Ordnung")
	quit(1 if bad else 0)

func _plots() -> void:
	var ids := Empire.LIST.keys()
	for i in ids.size():
		var a := _rect(ids[i])
		ok(a.position.x >= -70 and a.end.x <= 70 and a.position.y >= 15 and a.end.y <= 150, ids[i] + " ausserhalb der Alm")
		ok(a.end.x <= -6 or a.position.x >= 6, ids[i] + " steht auf der Hauptstrasse")
		for j in range(i + 1, ids.size()):
			var b := _rect(ids[j])
			var way := maxf(maxf(a.position.x - b.end.x, b.position.x - a.end.x), maxf(a.position.y - b.end.y, b.position.y - a.end.y))
			ok(way >= 6.0, "%s und %s: nur %.1f m Weg" % [ids[i], ids[j], way])

func _rect(id: String) -> Rect2: return Rect2(Empire.LIST[id].pos - Empire.LIST[id].size / 2.0, Empire.LIST[id].size)

func _logic() -> void:
	Farm.reset()
	Farm.sold = 0.0
	Empire.reset()
	for kind: String in Empire.KINDS: ok(Empire.mult(kind) == 1.0, kind + " ohne Gebäude nicht 1")
	for id: String in Empire.LIST: ok(Empire.LIST[id].kind in Empire.KINDS, id + " hat keine gültige Art")
	Farm.bank = 1e30
	ok(not Empire.buy("stall"), "gesperrtes Gebäude gekauft")
	Farm.sold = 1e6
	Farm.bank = Empire.cost("stall")
	ok(Empire.buy("stall") and Farm.bank == 0.0 and Empire.level("stall") == 1, "Kauf falsch abgerechnet")
	ok(not Empire.buy("stall"), "ohne Geld gekauft")
	Farm.bank = 1e30
	for i in 20: Empire.buy("stall")
	ok(Empire.level("stall") == Empire.MAX, "Höchststufe überschritten")
	var keep := Empire.data()
	Empire.read(JSON.parse_string(JSON.stringify(keep)))
	ok(Empire.level("stall") == Empire.MAX, "Spielstand verloren")
	for junk in [null, 5, "x", [], {}, {"lv": null}, {"lv": [1]}, {"lv": {"stall": "x", "gibtsnicht": 3, "keller": NAN, "labor": INF, "tempel": -4}}]:
		Empire.read(junk)
		ok(Empire.lv.is_empty(), "kaputter Spielstand angenommen: " + str(junk))
	Empire.read({"lv": {"stall": 1e300}})
	ok(Empire.level("stall") == Empire.MAX, "zu hohe Stufe nicht begrenzt")

## name, Zeit pro Handgriff (1 = gedrückt halten, 0.7 = immer perfekt im Takt), Laufen m/s, Reaktion pro Station (s), Lesen beim ersten Mal (s), Käse vor der ersten Fahrt
const PLAYERS := [
	{"name": "Gemütlich", "pull": 1.0, "run": 6.5, "react": 1.0, "read": 6.0, "first": 5.0},
	{"name": "Folgt dem Pfeil", "pull": 0.95, "run": 6.5, "react": 1.0, "read": 5.0, "first": 1.0},
	{"name": "Wörtlich (kauft in der ersten Stunde nur, was die Anleitung nennt)", "pull": 0.95, "run": 6.5, "react": 1.0, "read": 5.0, "first": 1.0, "literal": true},
	{"name": "Flink", "pull": 0.8, "run": 9.0, "react": 0.6, "read": 3.0, "first": 5.0}]
const MACHINES := ["robo", "leitung", "senn", "presse", "band", "helper"]
const LOOT := 1.45            # gemessen: der Fahr-Bot holt 56 Käsepreise mit 5 Laiben, 247 mit 40

var t := 0.0
var at := "ramp"
var seen := {}
var pulls := 0
var visit_in := 0.0           # Zeit auf der Alm bis zum nächsten Besuch
var visits := 0

func spend(dt: float) -> void:
	t += dt
	while dt > 0.0:
		Farm.tick(minf(dt, 1.0))
		dt -= 1.0

## Besuch auf dem Hof: hingehen, E drücken, lesen. Kundschaft wartet, bis genug im Lager liegt.
func visit(dt: float) -> void:
	visit_in -= dt
	if visit_in > 0.0 or Hof.serve(Hof.ORDER[visits % Hof.ORDER.size()]) <= 0.0: return
	visits += 1
	spend(5.0)
	visit_in = Hof.PAUSE

## Wer nur der Anleitung folgt, kauft nur, was dort steht: die nächste Maschine oder den genannten kleinen Kauf
func named(p: Dictionary, id: String) -> bool:
	if not p.has("literal") or Calc.next() == "": return true
	var s := Guide.step()
	if s.at.begins_with("shop:"): return s.text.contains(Empire.LIST[id].name if id in Empire.LIST else Calc.thing(id)) or Farm.LIST.keys().all(func(k): return Farm.level(k) == 0)
	return Calc.snack().size() > 0 and Calc.snack()[0] == (Empire.LIST[id].name if id in Empire.LIST else Farm.LIST[id].name)

## Ein Handgriff an der Station, an der die Kette hängt, mit Weg dorthin
func act(p: Dictionary) -> void:
	var to := Handwork.todo()
	if to != at:
		var way := maxf(Handwork.SPOTS[at].distance_to(Handwork.SPOTS[to]) - 3.0, 0.0)      # man muss nur in Reichweite
		spend(way / (p.run * Handwork.slow()) + p.react + (0.0 if seen.has(to) else p.read))
		seen[to] = true
		at = to
	var st := Handwork.step(to)
	if st == "": return spend(1.0)
	spend(Handwork.TIME[st] * p.pull)
	match st:
		"milk":
			pulls += 1
			Farm.squeeze(pulls % 17 == 0)
		"pour": Farm.pour()
		"stir": Farm.cook()
		"push": Farm.press()
		"grab": Farm.grab()
		"drop": Farm.drop()

func _play(p: Dictionary) -> void:
	Farm.reset()
	Farm.sold = 0.0
	Farm.gold = 0
	Empire.reset()
	t = 0.0
	at = "ramp"
	seen = {}
	pulls = 0
	visit_in = Hof.FIRST
	visits = 0
	var eco := Economy.new()
	var step := 0
	var out := ""
	var houses := ""
	var early := 0
	var last_buy := 0.0
	var gaps: Array = []
	var gap_at := 0.0
	var worst := 0.0
	var first := {}
	var rides := 0
	var log_early := ""
	while Farm.sold < Farm.GOAL and t < 3600.0 * 30.0:
		if not first.has("5 Käse") and Farm.sold >= 5.0: first["5 Käse"] = t
		var from := t                         # arbeiten, bis die Ladung voll ist oder die Geduld zu Ende
		while Farm.stock < Farm.load_max() and (Farm.stock < 1.0 or Farm.stock < p.first and rides == 0 or rides > 0 and t - from < (90.0 if not Farm.has("band") else 45.0)):
			var had := t
			act(p)
			if rides > 0: visit(t - had)
			if Farm.stock >= 1.0 and not first.has("Käse"): first["Käse"] = t
		if at != "ramp": spend(Handwork.SPOTS[at].distance_to(Handwork.SPOTS.ramp) / p.run)
		at = "ramp"
		if rides == 0: first["Fahrt"] = t
		rides += 1
		var n := Farm.take_load()
		spend(600.0 / eco.top_speed() + 9.0)
		Farm.sell(n, eco.sale(n, 0.7, 1) * 1.6 + LOOT * 60.0 * eco.smash(3.0, 10, n))
		var some := false
		while true:                           # immer das Billigste, egal ob Upgrade oder Gebäude
			var best := ""
			var low := Farm.bank
			for id: String in Farm.LIST:
				if Farm.can_buy(id) and Farm.cost(id) <= low and named(p, id):
					best = id
					low = Farm.cost(id)
			for id: String in Empire.LIST:
				if Empire.can_buy(id) and Empire.cost(id) <= low and named(p, id):
					best = id
					low = Empire.cost(id)
			if best == "": break
			some = true
			if best in Empire.LIST:
				if Empire.level(best) == 0:
					houses += "  %s %d" % [best, roundi(t / 60.0)]
					if t <= 900.0: early += 1
				Empire.buy(best)
			else:
				Farm.buy(best)
				if best in MACHINES and Farm.level(best) == 1: first[best] = t
			gaps.append(t)
			if t < 1500.0: log_early += " %s@%.1f" % [best, t / 60.0]
		if some:
			if t - last_buy > worst and last_buy > 0.0:
				worst = t - last_buy
				gap_at = t
			last_buy = t
		while step < Farm.STEPS.size() and Farm.sold >= Farm.STEPS[step][1]:
			out += "  %s %d" % [Economy.fmt(Farm.STEPS[step][1]), roundi(t / 60.0)]
			step += 1
	var levels := 0
	for id: String in Empire.LIST: levels += Empire.level(id)
	var ms := first.keys().map(func(k): return "%s %.1f" % [k, first[k] / 60.0])
	print("%s: %.2f h bis zur Million, %d Fahrten, %d Käufe, davon %d von %d Gebäudestufen, längste Pause %d s (bei Minute %d)" % [p.name, t / 3600.0, rides, gaps.size(), levels, Empire.LIST.size() * Empire.MAX, int(worst), int(gap_at / 60.0)])
	print("  Zum ersten Mal (min): %s\n  Etappen (min):%s\n  Gebaut (min):%s\n  Stufen: %s\n  Farm: %s\n  Einkauf am Anfang:%s" % [", ".join(ms), out, houses, Empire.lv, Farm.lv, log_early])
	var per := []                             # Käufe pro 10 Minuten in der ersten Stunde, danach pro Stunde
	for i in 6: per.append(gaps.filter(func(x): return x >= i * 600.0 and x < i * 600.0 + 600.0).size())
	for i in range(1, 7): per.append("h%d:%d" % [i + 1, gaps.filter(func(x): return x >= i * 3600.0 and x < i * 3600.0 + 3600.0).size()])
	print("  Käufe je 10 min, dann je Stunde: %s" % [per])
	ok(t >= 4.5 * 3600.0 and t <= 7.5 * 3600.0, "Spielzeit weit weg von 5 bis 7 Stunden")
	ok(first["Käse"] >= 40.0 and first["Käse"] <= 100.0, "erster Käse nach %d s" % first["Käse"])
	if p.first > 1.0: ok(first["Fahrt"] >= 150.0 and first["Fahrt"] <= 270.0, "fünf Käse nach %d s" % first["Fahrt"])
	var made := MACHINES.map(func(id): return first.get(id, 1e9))
	ok(made.min() >= (3.0 if p.has("literal") else 6.5) * 60.0 and made.min() <= 11.0 * 60.0, "erste Maschine nach %.1f min" % (made.min() / 60.0))
	ok(made.max() >= 38.0 * 60.0 and made.max() <= 62.0 * 60.0, "alles automatisch nach %.1f min" % (made.max() / 60.0))
	ok(early >= 1, "kein Gebäude in 15 Minuten")
	ok(worst <= 250.0, "länger als 4 Minuten ohne Kauf")
