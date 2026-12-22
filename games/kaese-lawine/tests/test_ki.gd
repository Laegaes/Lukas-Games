# godot --headless --fixed-fps 60 --path . --script res://tests/test_ki.gd
# Prüft die KI-Fahrer: starten, ankommen, heimfliegen, kein Extrageld, stören nicht, Fahrschule wirkt, räumen auf, ziehen mit der Rampe um.
extends SceneTree

var failed := 0
var g: Node
var r: Riders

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

## Lässt die Truppe eine Weile fahren. Gibt Treffer pro beendeter Fahrt zurück.
func measure(school: int, motor := 0) -> Array:
	Farm.lv.helper = 0
	await wait(3)
	seed(11)
	Farm.lv.helper = 12
	Farm.lv.kihirn = school
	Farm.lv.kitempo = motor
	r.hits = 0
	r.arrived = 0
	r.crashed = 0
	var most := 0
	var tops := {}                     # Spitze jedes Laibs, der weit genug kommt. Ein einzelner Ausreißer sagt nichts
	for i in 60 * 75:
		await physics_frame
		most = maxi(most, r.rolling())
		for c: Cheese in g.cheeses:
			if c.role == "helper" and c.s > 400.0: tops[c.get_instance_id()] = maxf(tops.get(c.get_instance_id(), 0.0), c.linear_velocity.length())
	var fast: float = tops.values().reduce(func(a, b): return a + b, 0.0) / maxi(tops.size(), 1)
	var n := maxi(r.arrived + r.crashed, 1)
	print("      Schule %d, Motor %d: %d Ankünfte, %d Brüche, %.2f Treffer je Fahrt, Spitze %.1f m/s" % [school, motor, r.arrived, r.crashed, float(r.hits) / n, fast])
	return [float(r.hits) / n, r.arrived, most, fast, r.crashed]

func run() -> bool:
	Farm.reset()
	Farm.sold = 0.0
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	r = g.riders
	await wait(60)
	ok(r.crew.is_empty() and r.rolling() == 0, "ohne Kauf keine KI-Fahrer")
	Farm.lv.helper = 1
	await wait(60 * 12)
	ok(r.crew.size() == 1 and r.launched == 1, "ein KI-Fahrer gekauft, einer fährt")
	Farm.lv.helper = 40
	await wait(60)
	ok(r.crew.size() == Riders.CREW, "Stammtruppe bleibt bei %d Figuren" % r.crew.size())

	var bank := Farm.bank
	var milk := Farm.milk
	var weak: Array = await measure(0)
	ok(weak[1] >= 4, "Ohne Fahrschule kommen auch welche an (%d)" % weak[1])
	ok(weak[2] <= Riders.MAX_ROLLING, "nie mehr als %d Laibe unterwegs" % weak[2])
	ok(Farm.bank == bank and Farm.sold == 0.0 and Farm.stock == 0.0 and Farm.milk == milk, "Fahrten bringen und kosten kein Geld")
	ok(r.launched > Riders.CREW, "fliegen heim und fahren wieder (%d Starts)" % r.launched)
	var good: Array = await measure(10)
	ok(good[0] < weak[0] * 0.5, "Fahrschule 10: %.2f statt %.2f Treffer je Fahrt" % [good[0], weak[0]])
	var quick: Array = await measure(10, 10)
	ok(quick[3] > good[3] * 1.2 and quick[0] < weak[0], "Rennmotor: %.0f statt %.0f m/s Spitze" % [quick[3], good[3]])

	Farm.lv.kihirn = 0                         # eigene Fahrt: nichts verschwindet, niemand stößt
	Farm.lv.kitempo = 0
	Farm.stock = 1.0
	Farm.lv.helper = 0
	await wait(3)
	Farm.lv.helper = 12
	await wait(60 * 12)
	Farm.stock = 1.0
	g.start_round()
	await wait(3)
	g.lead.freeze = true                       # du stehst noch, die anderen fahren an dir vorbei
	var before: int = r.hits
	g.state = g.St.ROLL
	var gone := 0
	var lead_pos: Vector3 = g.lead.position
	for i in 60 * 20:
		g.state = g.St.ROLL
		await physics_frame
		gone = maxi(gone, g.track.objs.filter(func(o): return not o.alive).size())
	ok(r.hits > before and gone == 0, "%d Rempler während deiner Fahrt, kein Hindernis fehlt" % (r.hits - before))
	ok(g.lead.position.distance_to(lead_pos) < 0.01, "dein Laib wird nicht angestoßen")
	var c: Cheese = g.cheeses.filter(func(x): return x.role == "helper")[0]
	ok(c.collision_layer == 0 and g.lead.collision_mask & c.collision_layer == 0 and c.collision_mask & g.lead.collision_layer == 0, "KI-Laibe und dein Laib berühren sich nie")
	g._to_alm()
	await wait(30)
	ok(r.crew.size() == 12, "zurück auf der Alm sind alle noch da")

	Farm.lv.helper = 0                         # wie nach dem Reifekeller
	await wait(5)
	ok(r.crew.is_empty() and r.queue.is_empty() and r.rolling() == 0 and not r.get_children().any(func(n): return n is Riders.Bot), "alles aufgeräumt")
	await wait(60 * 8)
	ok(g.track.objs.all(func(o): return o.alive) and r.broken.is_empty(), "alle Hindernisse stehen wieder")
	await moved()
	return true

## Die Rampe steht, wo der Spieler sie hinstellt: Schlange, Anlauf und Start ziehen mit, auch mitten im Anschieben
func moved() -> void:
	Farm.lv.hammer = 1
	Farm.lv.helper = 6
	Bau.sync()
	await wait(60 * 9)
	var h := Bau.first("helper")
	var i := 0
	while r.crew.all(func(b): return b.mode != Riders.M.PREP) and i < 900:
		await physics_frame
		i += 1
	ok(Bau.move(h.uid, -12.0, 7.0, 0.0) and Riders.start() == Vector2(0.0, -12.0), "Rampe umgestellt, während einer anschiebt")
	await wait(1)
	await process_frame
	await process_frame
	for b in r.crew:
		if b.mode == Riders.M.PREP: ok(absf(b.cheese.position.x + 12.0) < 0.5, "sein Laib ist mit umgezogen")
	var was: int = r.launched
	var from: Array = []
	var seen := {}
	for n in 60 * 40:
		await physics_frame
		for b in r.crew:
			if b.mode == Riders.M.RIDE and is_instance_valid(b.cheese) and not seen.has(b.cheese):
				seen[b.cheese] = true
				if b.cheese.s < 6.0: from.append(b.cheese.lat)
	ok(r.launched >= was + 3 and from.size() >= 3 and from.all(func(x): return absf(x + 12.0) < 1.5), "%d Starts von der neuen Rampe (quer %s)" % [r.launched - was, from.map(func(x): return snappedf(x, 0.1))])
	var bad: Array = r.queue.filter(func(b): return Vector2(b.s, b.lat).distance_to(Riders._slot(r.queue.find(b))) > 0.3 and b.t > 12.0)
	ok(bad.is_empty() and r.queue.all(func(b): return b.t < 12.0 or absf(b.lat + 12.0) < 2.4 and b.s < 0.0 and b.s > -10.0), "%d warten hinter der neuen Rampe" % r.queue.size())
	# steht etwas in der Ausfahrt, fahren sie daran vorbei
	Bau.move(Bau.first("huette").uid, -40.0, 30.0, 0.0)
	Bau._add("laterne", -12.0, -4.0, 0.0, 0.0)
	Riders.start()
	ok(absf(Riders._out + 12.0) > 1.3 and absf(Riders._out + 12.0) < 4.5, "Ausfahrt weicht einem Ding am Hang aus (quer %.1f)" % Riders._out)
	Bau.sell(h.uid)
	await wait(30)
	ok(r.crew.is_empty() and r.rolling() == 0 and Farm.level("helper") == 0, "Rampe verkauft: keine Fahrer mehr")
