# godot --headless --fixed-fps 60 --path . --script res://tests/test_dorf.gd
# Unterkäsingen: alle Stufen auf allen Bergen, freie Bahn und freier Blick am Ziel, keine Kollision mit Käselaiben, Aufwand, Ankunft auf jedem Berg
extends SceneTree

const ALT := 22500             # so viele Dreiecke hatten Hütte und Buden, die hier vorher standen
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

func run() -> bool:
	plan()
	for m in 4: berg(m)
	Maps.cur = 0
	for m in 4: await fahrt(m)
	await waechst()
	return true

## Der Ortsplan selbst
func plan() -> void:
	var typen := {}
	for h: Array in Dorf.HAEUSER: typen[h[0]] = true
	ok(Dorf.HAEUSER.size() >= 18 and typen.size() >= 5, "%d Häuser, %d Bauarten" % [Dorf.HAEUSER.size(), typen.size()])
	var eng := 0
	var alle := Dorf._bauten()
	for i in alle.size():
		for j in i:
			if ueberlappt(alle[i], alle[j]):
				eng += 1
				print("      ", alle[i], " steht in ", alle[j])
	ok(eng == 0, "kein Haus steht im anderen")
	var wach := {}
	for h: Array in Dorf.HAEUSER: wach[h[4]] = true
	ok(range(1, 6).all(func(i: int) -> bool: return wach.has(i)) and not wach.has(0), "in jedem Kapitel wachen neue Häuser auf")
	ok(Dorf.GASSEN.size() == 8, "acht Wege für den Bodenshader")

func ecken(h: Array) -> PackedVector2Array:
	var a := deg_to_rad(h[3])
	var out := PackedVector2Array()
	for e: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var v := Vector3(e.x * (24.0 * 1.2 if h[0] == "fab" else Dorf.BREITE[h[0]] as float) * 0.5, 0, e.y * Dorf.TIEFE[h[0]] * 0.5 * (1.2 if h[0] == "fab" else 1.0)).rotated(Vector3.UP, a)
		out.append(Vector2(h[2] + v.x, h[1] - v.z))
	return out

func ueberlappt(a: Array, b: Array) -> bool: return not Geometry2D.intersect_polygons(ecken(a), ecken(b)).is_empty()

func berg(m: int) -> void:
	Maps.cur = m
	Farm.sold = 0.0
	var t := Track.new()
	var t0 := Time.get_ticks_usec()
	t.setup(2973)
	var auf := (Time.get_ticks_usec() - t0) / 1000.0
	root.add_child(t)
	var d := t.dorf
	ok(d.stufe == 0, "%s: neues Spiel beginnt mit dem grauen Dorf (Berg in %.0f ms)" % [Maps.m().name, auf])
	# Alle Netze zusammen: Zeichenaufrufe und Dreiecke
	var zahl := 0
	for n in d.find_children("*", "GeometryInstance3D", true, false): zahl += 1
	ok(zahl <= 12, "%d Zeichenaufrufe" % zahl)
	var vorher := 0
	var last := 0.0
	var platz := 0
	var gleich := 0
	var hashes := {}
	for s in 7:
		t0 = Time.get_ticks_usec()
		d.zeige(s)
		last = maxf(last, (Time.get_ticks_usec() - t0) / 1000.0)
		vorher = maxi(vorher, d.dreiecke)
		var a: Array = d._netze.map(func(x): return hash(x.mesh.surface_get_arrays(0)))
		if hashes.has(a[0] ^ a[1] ^ a[2]): gleich += 1
		hashes[a[0] ^ a[1] ^ a[2]] = true
		platz += im_weg(t, d)
	ok(vorher - ALT <= 66000, "höchstens %d Dreiecke, %d mehr als früher" % [vorher, vorher - ALT])
	ok(gleich == 0, "jede Stufe sieht anders aus")
	ok(last < 400.0, "längster Umbau %.0f ms" % last)
	ok(platz == 0, "Auslauf bis s 660 frei (%d Ecken im Weg)" % platz)
	d.zeige(6)
	d.zeige(2)
	ok(d.stufe == 2 and d._geher.all(func(x): return x.multimesh.visible_instance_count == 3), "zurück auf eine kleinere Stufe geht")
	# Käselaibe (Ebene 1 und 2) treffen nichts vom Dorf, Fußgänger schon
	var koerper := d.find_children("*", "CollisionObject3D", true, false)
	ok(koerper.size() == 1 and koerper[0].collision_layer == EmpireView.LAYER and koerper[0].collision_mask == 0, "Hauswände halten nur Fußgänger auf")
	# Boden: am Ziel nahtlos, im Auslauf eben, nirgends ein Loch
	var naht := 0.0
	var eben := 0.0
	for q in range(-40, 41, 2):
		naht = maxf(naht, absf(t.height(609.9, q) - t.height(610.1, q)))
		if absi(q) < 20:
			for s in range(642, 698, 4): eben = maxf(eben, absf(t.height(s, q) - t.height(660.0, 0.0)))
	ok(naht < 0.6 and eben < 0.05, "Boden nahtlos (%.2f) und der Platz eben (%.2f)" % [naht, eben])
	for h: Array in Dorf.HAEUSER:
		var x := d.haus_ort(h[0], h[1], h[2], h[3])
		for e: Vector2 in ecken(h):
			if t.height(e.y, e.x - Track.cx(e.y)) < x.origin.y - 2.9: ok(false, "%s bei %d schwebt" % [h[0], h[1]])
	t.free()

## Ecken fester Netze im Auslauf, die ein Laib oder die Kamera treffen könnte: Mitte frei bis s 660, die vier Buden dürfen am Rand stehen
func im_weg(t: Track, d: Dorf) -> int:
	var n := 0
	var y := t.height(655.0, 0.0)
	for mi: MeshInstance3D in d._netze:
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		for i in v.size():
			var s := -v[i].z
			if s < 612.0 or s > 660.0: continue
			var q := absf(v[i].x - Track.cx(s))
			var hoch := v[i].y - t.height(s, 0.0)
			if q < 11.5 and hoch < 8.0 or q < 16.0 and hoch < 5.0 and not (absf(s - 636.0) < 2.7 or absf(s - 649.0) < 2.7): n += 1
	return n

## Echte Fahrt auf jedem Berg: ankommen, ausrollen, freie Sicht auf den Helden, und vom Hof aus kostet das Dorf nichts
func fahrt(m: int) -> void:
	Farm.reset()
	Farm.sold = Kapitel.AB[6]
	Farm.won = true
	Profile.rounds = 0                                # erste Fahrt: ohne Sonderregeln
	Maps.cur = m
	Profile.map = m
	g = load("res://main.tscn").instantiate()
	g.bot = true
	seed(11 + m)
	root.add_child(g)
	g.week = 2973
	await wait(5)
	var d: Dorf = g.track.dorf
	ok(not d.visible and d.stufe == 6, "%s: vom Hof aus unsichtbar" % Maps.m().name)
	var da := false
	var gesehen := false
	for versuch in 3:
		if g.state != 4: g._to_alm()
		Farm.stock = 100.0
		Profile.rounds = 0
		g.start_round()
		g.launch(0.9)
		for i in 60 * 70:
			await physics_frame
			if g.lead.s > 200.0 and d.visible: gesehen = true
			if g.state != 1: break
		if g.lead.done and not g._thrown:
			da = true
			break
	ok(da and gesehen, "kommt an, das Dorf ist schon unterwegs zu sehen")
	g.bot = false
	g.result_t = 99.0
	await wait(150)
	var s: float = g.lead.s
	ok(g.lead.linear_velocity.length() < 0.5 and s < 676.0, "Laib steht vor dem Brunnen (s %.0f, noch %.1f m/s)" % [s, g.lead.linear_velocity.length()])
	ok(d.jubel > 0.8, "das Dorf jubelt")
	frei_sicht()
	# Der schnellste Laib, den es gibt, bleibt auch vor dem Brunnen stehen
	g.lead.global_position = g.track.world(612.0, 0.0, g.lead.r)
	g.lead.linear_velocity = Vector3(0, 0, -85)
	await wait(240)
	ok(g.lead.s < 680.0, "auch mit 300 km/h bleibt er vor dem Brunnen (s %.0f)" % g.lead.s)
	g._to_alm()
	await wait(20)
	ok(not d.visible, "zurück auf der Alm ist es wieder weg")
	# Zu Fuß: gegen eine Hauswand laufen
	var h: Array = Dorf.HAEUSER[2]
	g.walker.place(h[1], -15.0)
	g.walker.active = true
	g.set_physics_process(false)
	for i in 200:
		g.walker.move = Vector2(-1, 0)
		await physics_frame
	ok(g.walker.position.x > h[2] + 2.0 and g.walker.position.x < -20.0, "Fußgänger bleiben vor dem Wirtshaus stehen (quer %.1f)" % g.walker.position.x)
	g.queue_free()
	await process_frame
	await process_frame

func frei_sicht() -> void:                          # zwischen Kamera und Held steht nichts
	var cam: Vector3 = g.cam.global_position
	var n := 0
	for mi: MeshInstance3D in g.track.dorf._netze:
		if mi.mesh.generate_triangle_mesh().intersect_segment(cam, g.hero.global_position + Vector3.UP): n += 1
	ok(n == 0 and absf(cam.x) < 17.0, "Ergebnis-Kamera hat freie Sicht")

func waechst() -> void:                             # Stufe wechselt erst beim Zieleinlauf und beim Laden
	Maps.cur = 0
	Profile.map = 0
	Farm.reset()
	Farm.sold = 24.0
	Profile.rounds = 3
	g = load("res://main.tscn").instantiate()
	g.bot = true
	root.add_child(g)
	await wait(5)
	var d: Dorf = g.track.dorf
	Farm.sold = 30.0
	await wait(30)
	ok(d.stufe == 0, "unterwegs ändert sich nichts")
	d.ankunft()
	ok(d.stufe == 1 and d._welle < 700.0, "Zieleinlauf: das neue Kapitel rollt als Farbwelle durchs Dorf")
	g.queue_free()
	await process_frame
	g = load("res://main.tscn").instantiate()
	g.bot = true
	Farm.sold = 2000.0
	root.add_child(g)
	await wait(5)
	ok(g.track.dorf.stufe == 3, "nach dem Laden steht das Dorf im richtigen Kapitel")
	g.queue_free()
	await process_frame
