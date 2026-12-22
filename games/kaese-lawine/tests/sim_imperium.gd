# godot --headless --path . --script res://tests/sim_imperium.gd
# Wie sim_balance.gd, aber mit den Gebäuden aus Empire und den vorgeschlagenen Farm-Kosten.
# Prüft Bauplätze, Spielstand und Tempo. Ende mit Fehlercode 1, wenn ein Ziel verfehlt wird.
extends SceneTree

## Vorgeschlagenes Wachstum für Farm.LIST. Steht es dort schon so, ändert sich hier nichts.
const GROW := {"kuh": 2.8, "rasse": 6.7, "eimer": 4.0, "robo": 4.2, "kessel": 6.5, "senn": 7.0, "sort": 12.0, "rezept": 4.5,
	"extra": 6.5, "helper": 7.3, "kitempo": 8.6, "kihirn": 8.0}
var bad := 0
var built_in := {}            # Arten, die Farm schon selbst mit Empire.mult verrechnet

func ok(cond: bool, what: String) -> void:
	if cond: return
	bad += 1
	print("FEHLER: ", what)

func _initialize() -> void:
	Profile.write = false
	_plots()
	_logic()
	_probe()
	for presses in [2.5, 5.0]: _play(presses)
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

## Verrechnet Farm den Faktor schon selbst? Dann hier nicht doppelt.
func _probe() -> void:
	Farm.reset()
	for id: String in Farm.LIST: Farm.lv[id] = 5
	var before := _values()
	for id: String in Empire.LIST: Empire.lv[id] = Empire.MAX
	var after := _values()
	for kind: String in before: built_in[kind] = after[kind] > before[kind] * 1.01
	Empire.reset()

func _values() -> Dictionary:
	return {"milk": Farm.squirt(), "cook": Farm.batch(), "price": Farm.price(), "load": Farm.load_max(), "ship": Farm.ship_rate() / Farm.load_max()}

func hand(kind: String) -> float: return 1.0 if built_in[kind] else Empire.mult(kind)
func batch() -> float: return floorf(Farm.batch() * hand("cook"))
func load_max() -> float: return floorf(Farm.load_max() * hand("load"))
func farm_cost(id: String) -> float: return roundf(Farm.LIST[id].cost * pow(GROW.get(id, Farm.LIST[id].grow), Farm.level(id)))

func tick(dt: float) -> void:            # wie Farm.tick, mit Gebäuden
	Farm.milk += Farm.milk_rate() * hand("milk") * dt
	var c := minf(Farm.cook_rate() * hand("cook") * dt, Farm.milk / Farm.MILK)
	Farm.milk -= c * Farm.MILK
	Farm.stock += c
	var n := minf(Farm.ship_rate() * hand("load") * hand("ship") * dt, Farm.stock)
	Farm.stock -= n
	Farm.sell(n, n * Farm.price() * hand("price") * Farm.ki_share())

func _play(presses: float) -> void:
	Farm.reset()
	Farm.sold = 0.0
	Farm.gold = 0
	Empire.reset()
	var t := 0.0
	var eco := Economy.new()
	var step := 0
	var out := ""
	var houses := ""
	var early := 0
	var buys := 0
	var last_buy := 0.0
	var gap := 0.0
	var gap_at := 0.0
	while Farm.sold < Farm.GOAL and t < 3600.0 * 30.0:
		var work := 0.0                       # erst melken und rühren, bis die Ladung voll ist, höchstens 45 s
		while work < 45.0 and Farm.stock < load_max():
			work += 1.0
			for i in int(presses * 2.0):
				if Farm.milk >= Farm.MILK * batch():
					Farm.milk -= Farm.MILK * batch()
					Farm.stock += batch()
				elif i % 2 == 0: Farm.milk += Farm.squirt() * hand("milk")
			tick(1.0)
		var n := minf(load_max(), floorf(Farm.stock))
		Farm.stock -= n
		var ride := 600.0 / eco.top_speed() + 9.0
		for i in int(ride): tick(1.0)
		Farm.sell(n, (eco.sale(n, 0.7, 1) * 1.6 + 60.0 * eco.smash(3.0, 10, n)) * hand("price"))
		t += work + ride
		if t - last_buy > gap:
			gap = t - last_buy
			gap_at = t
		while true:                           # immer das Billigste, egal ob Upgrade oder Gebäude
			var best := ""
			var low := Farm.bank
			for id: String in Farm.LIST:
				if not Farm.maxed(id) and farm_cost(id) <= low:
					best = id
					low = farm_cost(id)
			for id: String in Empire.LIST:
				if Empire.can_buy(id) and Empire.cost(id) <= low:
					best = id
					low = Empire.cost(id)
			if best == "": break
			if best in Empire.LIST:
				if Empire.level(best) == 0:
					houses += "  %s %d" % [best, roundi(t / 60.0)]
					if t <= 600.0: early += 1
				Empire.buy(best)
			else:
				Farm.bank -= low
				Farm.lv[best] += 1
			buys += 1
			last_buy = t
		while step < Farm.STEPS.size() and Farm.sold >= Farm.STEPS[step][1]:
			out += "  %s %d" % [Economy.fmt(Farm.STEPS[step][1]), roundi(t / 60.0)]
			step += 1
	var levels := 0
	for id: String in Empire.LIST: levels += Empire.level(id)
	print("%.1f Griffe/s: %.2f h bis zur Million, %d Käufe, davon %d von %d Gebäudestufen, längste Pause %d s (bei Minute %d)" % [presses, t / 3600.0, buys, levels, Empire.LIST.size() * Empire.MAX, int(gap), int(gap_at / 60.0)])
	print("  Etappen (min):%s\n  Erstes Mal gebaut (min):%s\n  Stufen: %s\n  Farm: %s" % [out, houses, Empire.lv, Farm.lv])
	ok(t >= 5.0 * 3600.0 and t <= 7.0 * 3600.0, "Spielzeit nicht zwischen 5 und 7 Stunden")
	ok(early >= 2, "weniger als zwei Gebäude in 10 Minuten")
	ok(gap <= 240.0, "länger als 4 Minuten ohne Kauf")
