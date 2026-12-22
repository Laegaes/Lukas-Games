# godot --headless --fixed-fps 60 --path . --script res://tests/test_strecke.gd
# Strecken-Baukasten und Fahrt-Arten: gleicher Aufbau bei gleicher Zahl, freier Weg, Tempo, Knotenzahl, Regeln.
extends SceneTree

const SEEDS := 60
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

func sign_of(t: Track) -> String:
	var out := str(t.parts, t.line)
	for o in t.objs: out += "%s %.3f %.3f %.3f %.3f %.2f|" % [o.kind, o.s, o.lat, o.yaw, o.up, o.amp]
	return out.md5_text()

## Fährt die Linie mit begrenzter Lenkung nach und zählt harte Treffer (größter Laib, der noch daran scheitert)
func crashes(t: Track, v: float) -> int:
	var dt := 1.0 / 60.0
	var s := 0.0
	var x := 0.0
	var vx := 0.0
	var n := 0
	var seen := {}
	while s < Track.FINISH:
		var st := clampf((t.line_at(s + 7.0 + v * 0.3) - x) * 0.25, -1.0, 1.0)
		vx = move_toward(vx, st * 14.0, 46.0 * Maps.m().grip / 1.15 * dt)
		x += vx * dt
		s += v * dt
		for o: Track.Obj in t.near(s):
			if not Track.HARD.has(o.kind) or absf(o.s - s) > 4.0 or seen.has(o): continue
			var r := 1.2 if Track.HARD[o.kind] == 1 else 1.9
			var lo := absf(x - o.lat) - o.amp
			if Vector2(maxf(lo, 0.0), o.s - s).length() < Track.RAD[o.kind] + r:
				seen[o] = true
				n += 1
	return n

func layouts() -> void:
	for m in 4:
		Maps.cur = m
		var a := Track.new()
		var b := Track.new()
		for t in [a, b]:
			t.setup(9)
			root.add_child(t)
		for i in 9: b.relay(500 + i)                 # andere Vorgeschichte darf nichts ändern
		a.relay(77); b.relay(77)
		ok(sign_of(a) == sign_of(b) and a.objs.size() > 120, "%s: gleiche Zahl = gleicher Aufbau (%d Dinge)" % [Maps.m().name, a.objs.size()])
		var used := {}
		var same := 0
		var hits := 0
		var worst := 0.0
		var sum := 0.0
		var early := 0
		var tight := 0
		var most := 0
		var own := 0
		var few := 999
		var value := 0.0
		var last := []
		var hist := {}
		for i in SEEDS:
			var t0 := Time.get_ticks_usec()
			a.relay(3000 + i)
			var ms := (Time.get_ticks_usec() - t0) / 1000.0
			worst = maxf(worst, ms)
			sum += ms
			if a.parts == last: same += 1
			last = a.parts.duplicate()
			for p in a.parts:
				used[p] = true
				hist[p] = hist.get(p, 0) + 1
			if a.parts.any(func(p): return p in Strecke.BERG[m]): own += 1
			hits += crashes(a, 28.0)
			few = mini(few, a.parts.size())
			most = maxi(most, a.get_child_count())
			for o in a.objs:
				value += Track.SMASH.get(o.kind, 0.0)
				if o.s < 38.0 or absf(o.lat) > 15.01 or a._deco.any(func(n): return n.position.z > -38.0): early += 1
				if Track.HARD.has(o.kind) and absf(a.line_at(o.s) - o.lat) - o.amp < Track.RAD[o.kind] + 1.0: tight += 1
		ok(early == 0, "Start bleibt frei, alles liegt auf der Piste")
		ok(tight == 0 and hits == 0, "freier Weg auf %d Strecken (%d zu eng, %d Treffer beim Nachfahren)" % [SEEDS, tight, hits])
		ok(same == 0 and few >= 6 and used.size() == 14 and own == SEEDS, "immer anders: mindestens %d Abschnitte, %d Sorten, eigenes Hindernis in %d/%d" % [few, used.size(), own, SEEDS])
		print("      ", hist, "  Beute je Strecke %.0f" % (value / SEEDS))
		ok(sum / SEEDS < 30.0, "relay im Mittel %.1f ms, längstens %.1f ms" % [sum / SEEDS, worst])
		for i in SEEDS: a.relay(3000 + i)
		ok(a.get_child_count() == most, "Knoten wachsen nicht (%d)" % most)
		a.free()
		b.free()
	Maps.cur = 0

func ride_on(id: String) -> void:
	if g.state != 4: g._to_alm()
	Farm.stock = 100.0
	g.start_round()
	g._set_ride(id)
	g._remove(g.lead)
	g._ready_roll()
	g.launch(0.9)
	await wait(2)

func steer_bot(ticks: int) -> int:                  # fährt bis zum Ende der Fahrt, gibt die Dauer zurück
	for i in ticks:
		await physics_frame
		if g.state != 1: return i
	return ticks

func rides() -> void:
	Farm.reset()
	Farm.sold = 0.0
	Profile.rounds = 3
	g = load("res://main.tscn").instantiate()
	g.bot = true
	seed(7)                                         # sonst hängt das Ergebnis am Zufall und an der Kalenderwoche
	root.add_child(g)
	g.week = 2973
	await wait(5)
	var last := ""
	var recent: Array = []
	var rep := 0
	for i in 200:
		last = Rides.pick(last)
		if last in recent: rep += 1
		recent.append(last)
		if recent.size() > 6: recent.pop_front()
	ok(rep == 0 and Rides.LIST.size() >= 14, "%d Fahrt-Arten, keine doppelt innerhalb von 6 Fahrten" % Rides.LIST.size())
	var nodes := 0
	for id: String in Rides.LIST:
		var t := 0
		var arrived := false
		var tries := 0
		while not arrived and tries < 3:         # der Bot hüpft zufällig: gefragt ist, ob die Fahrt schaffbar ist
			tries += 1
			seed(hash(id) + tries)
			await ride_on(id)
			t = await steer_bot(60 * 60)
			arrived = g.lead.done and not g._thrown
		if tries > 1: print("      %s: %d Versuche" % [id, tries])
		ok(g.state == 2 and (arrived or id in ["glas", "bombe", "lawine", "schmelz"]), "%-13s %s nach %.1f s, hp %.2f, Wert x%.2f, %s Taler" % [Rides.LIST[id][0], "im Tal" if arrived else "zerbröselt", t / 60.0, g.lead.hp, g._ride_value(), Economy.fmt(g.roll_money)])
		if id == "torlauf": ok(g._count > 0 and is_equal_approx(g._ride_value(), 1.0 + 0.3 * g._count), "Torlauf: %d Tore" % g._count)
		if id == "wachs": ok(g._count > 8 and g.lead.r > g.eco.radius() * 1.0, "Vielfraß: %d Bissen, Radius %.2f" % [g._count, g.lead.r])
		await wait(5)

	# Turbokäse ist die schwerste Fahrt: Der Bot pendelt 2 m um den freien Weg und hüpft blind. Trotzdem muss er fast immer ankommen
	var home := 0
	for i in 12:
		if g.state != 4: g._to_alm()
		Profile.rounds = 100 + i
		g._to_alm()                                 # eigene Strecke für jede Nummer
		seed(500 + i)
		await ride_on("turbo")
		await steer_bot(60 * 60)
		if g.lead.done and not g._thrown: home += 1
	ok(home >= 10, "Turbokäse auf 12 Strecken: %d Mal im Tal" % home)

	await ride_on("lawine")
	ok(g._ava < 0.0, "Lawine startet hinter dem Laib")
	g._ava = g.lead.s - 0.5
	await wait(3)
	ok(g.state == 2 and g._thrown, "Lawine verschluckt, wer trödelt")
	await ride_on("schmelz")
	ok(not g._ava_node.visible, "Lawine ist danach weg")
	g.lead.hp = 0.0001
	await wait(3)
	ok(g.state == 2 and g._thrown, "Fonduekäse zerläuft")
	await ride_on("dreh")
	g.set_physics_process(false)
	g.bot = false
	g.lead.steer = 0.7
	g._ride_tick(0.016)
	ok(is_equal_approx(g.lead.steer, -0.7), "Drehwurm: links ist rechts")
	g.bot = true
	g.set_physics_process(true)
	await ride_on("magnet")
	var coin: Track.Obj = g.track.objs.filter(func(o): return o.kind == "coin" and o.up < 2.0)[3]
	g.lead.global_position = g.track.world(coin.s - 6.0, coin.lat + (8.0 if coin.lat < 0.0 else -8.0), g.lead.r)
	await wait(25)
	ok(not coin.alive, "Magnet holt Münzen von der Seite")
	await ride_on("nacht")
	ok(g._sky.get_shader_parameter("night") == 1.0 and g._sun.light_energy < 0.2 and g._env.fog_light_color.v < 0.2, "Nacht: Himmel, Sonne und Nebel dunkel")
	g._to_alm()
	ok(g._sky.get_shader_parameter("night") == 0.0 and is_equal_approx(g._sun.light_energy, Maps.m().sunE), "danach ist wieder Tag")

	await wait(130)
	nodes = root.get_child(root.get_child_count() - 1).get_child_count() + g.track.get_child_count()
	for i in 12:
		await ride_on(Rides.LIST.keys()[i])
		await wait(5)
		Profile.rounds += 1
	g._to_alm()
	await wait(130)
	var after: int = root.get_child(root.get_child_count() - 1).get_child_count() + g.track.get_child_count()
	ok(after <= nodes + 25, "Knoten im Spiel: %d, zwölf Fahrten später %d" % [nodes, after])

func zones() -> void:                               # jede Zone tut, was sie soll
	await ride_on("")
	var t: Track = g.track
	for z in [["boost", 0], ["matsch", 0], ["eis", 1], ["lava", 2], ["geysir", 2], ["trampolin", 3]]:
		t._kit[z[0]] = Meshes.merge(Props.parts(z[0]))
		var c: Cheese = g.lead
		c.set_physics_process(false)
		c.global_position = t.world(300.0, 0.0, c.r)
		c.linear_velocity = Vector3(0, 0, -25)
		c.grounded = true
		c.hp = 1.0
		c.slip = 1.0
		var o := Track.Obj.new()
		o.kind = z[0]
		o.s = 300.0
		o.pos = t.world(300.0, 0.0)
		t.clock = 0.5
		for i in 6: t.zone(c, o, 0.016)
		var v := c.linear_velocity
		ok({"boost": v.z < -28.0, "matsch": v.z > -24.0, "eis": c.slip < 0.5, "lava": c.hp < 0.99 and c.hp > 0.9, "geysir": v.y > 14.0, "trampolin": v.y > 9.0}[z[0]], "Zone " + z[0])
	g.lead.set_physics_process(true)

func run() -> bool:
	layouts()
	await rides()
	await zones()
	return true
