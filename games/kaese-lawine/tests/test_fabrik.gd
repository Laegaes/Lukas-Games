# godot --headless --fixed-fps 60 --path . --script res://tests/test_fabrik.gd
# Prüft die Darstellung der Fabrik: jede Stufe baut sich auf, alles steht dort, wo Bau es sagt, auch verschoben und gedreht,
# Laibe liegen auf den Bändern, Stützen stehen frei, Tempo, Knotenzahl.
extends SceneTree

const EINZELN := ["robo", "leitung", "senn", "presse", "band"]
var failed := 0
var g: Node
var w: Works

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

func count(n: Node) -> int:
	var c := 1
	for k in n.get_children(): c += 0 if k.is_queued_for_deletion() else count(k)
	return c

## Alles kreuz und quer: jedes Ding landet zufällig irgendwo, zufällig gedreht
func chaos(sd: int) -> void:
	seed(sd)
	for runde in 3:
		for i: Dictionary in Bau.items.duplicate():
			var hof: bool = Bau.src(i.k) in ["hof", "deko"] or i.k == "kuh"
			for t in 20:
				if Bau.move(i.uid, snappedf(randf_range(-75.0, 75.0), 0.5), snappedf(randf_range(-12.0 if hof else -3.0, 60.0 if runde == 0 else 150.0), 0.5), (randi() % 24) * 15.0): break

var _drei := {}
## Alles, was an einem Aufbau falsch sein kann. Leer = gut
func fehler() -> Array:
	var bad := {}
	var da := {}
	for i in Bau.items:
		if not i.k in Works.ARTEN: continue
		var id := Works._name(i)
		da[id] = 1
		if not w._mods.has(id):
			bad["fehlt: " + id] = 1
			continue
		var n: Node3D = w._mods[id].node
		if Vector2(n.position.x - i.x, n.position.z - i.z).length() > 0.01 or n.transform.basis.orthonormalized().z.dot(Works._wende(i).basis.z) < 0.999: bad["steht falsch: " + id] = 1
	for id: String in w._mods:
		if not da.has(id) and not id in ["rohre", "hofband", "netz1", "netz2"]: bad["zu viel: " + id] = 1
		var m: Dictionary = w._mods[id]
		var mesh: ArrayMesh = m.node.mesh
		if not _drei.has(mesh): _drei[mesh] = mesh.generate_triangle_mesh()
		var ab: Transform3D = (m.lage as Transform3D).affine_inverse()
		var laibe: Array = m.buf
		if (laibe[0].size() + laibe[1].size()) / 16 != m.loafs.size(): bad["Laibe fehlen: " + id] = 1
		for b: PackedFloat32Array in laibe:
			for q in range(0, b.size(), 16):
				var p := Vector3(b[q + 3], b[q + 7], b[q + 11])
				if not p.is_finite() or p.y < w.boden(Vector2(p.x, p.z)) + 0.4: bad["%s Laib in der Erde %s" % [id, p.round()]] = 1
				if absf(p.x) > 100.0 or p.z < -16.0 or p.z > 175.0: bad["%s Laib weit weg %s" % [id, p.round()]] = 1
				var h: Dictionary = _drei[mesh].intersect_ray(ab * (p + Vector3.UP * 0.02), Vector3.DOWN)
				var luke: bool = _drei[mesh].intersect_ray(ab * p, Vector3.UP).get("position", Vector3.INF).distance_to(ab * p) < 1.2 and id.begins_with("netz")      # noch in der Dachluke
				if h.is_empty() or (h.position as Vector3).distance_to(ab * p) > (1.2 if luke else 0.6): bad["%s Laib schwebt %s" % [id, p.round()]] = 1
	# Stützen und Füße der Verbindungen stehen auf freiem Boden
	for id: String in ["hofband", "netz1", "netz2"]:
		if not w._mods.has(id): continue
		for body in w._mods[id].node.get_children():
			if not body is StaticBody3D: continue
			for c: CollisionShape3D in body.get_children():
				var p := c.position
				if (c.shape as BoxShape3D).size.y != 3.0 or absf((c.shape as BoxShape3D).size.x - 1.1) < 0.01: continue        # Aufzüge gehören zur Maschine
				if not Bau.free_at(p.x, p.z, 0.35): bad["%s Stütze steht in etwas %s" % [id, p.round()]] = 1
				if Vector2(p.x, p.z - 4.5).length() < 2.0: bad["Stütze auf dem Startplatz"] = 1
	return bad.keys()

func run() -> bool:
	Farm.reset()
	Empire.reset()
	Farm.sold = 5e5
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(10)
	w = g.works
	var laibe := func() -> int: return [w._loaves, w._loaves2, w._crates, w._crates2].reduce(func(a: int, m: MultiMeshInstance3D) -> int: return a + m.multimesh.instance_count, 0)
	ok(w._mods.is_empty() and laibe.call() == 0, "am Anfang steht keine Maschine")
	var leer := count(w)
	var heard := []
	w.sound.connect(func(id: String) -> void: heard.append(id))
	for id: String in EINZELN:
		Farm.lv[id] = 1
		w.refresh()
		ok(w._mods.has(Works._name(Bau.first(id))) and fehler().is_empty(), "%s steht im Hof %s" % [id, fehler()])
	ok(heard.count("thud") == 5, "jede Maschine ploppt hörbar auf (%d)" % heard.count("thud"))
	heard.clear()
	w.parade()
	w.parade()
	ok(heard.count("thud") == 5, "nach dem Shop ploppt alles Neue genau noch einmal")
	ok(w._mods.has("rohre") and w._mods.has("hofband"), "Milchrohre und Hofbänder verbinden die Maschinen")

	# Jede Maschine einzeln weg und wieder da: die Verbindungen kommen damit zurecht
	for mask in 32:
		for j in 5: Farm.lv[EINZELN[j]] = mask >> j & 1
		w.refresh()
		var f := fehler()
		if f.size() or w._mods.has("rohre") != Farm.has("leitung") or w._mods.has("hofband") != (Farm.has("presse") or Farm.has("band")): ok(false, "Auswahl %d: %s %s" % [mask, w._mods.keys(), f])
	ok(true, "alle 32 Zusammenstellungen der fünf Maschinen")

	# Stufe für Stufe
	for id: String in EINZELN: Farm.lv[id] = 1
	for id: String in Empire.LIST: Empire.lv[id] = 10
	Farm.lv.kuh = 13
	Farm.lv.robo = 10
	Farm.lv.senn = 8
	var last := 0
	var grows := true
	var worst := 0.0
	var bad := []
	for n: int in range(0, Farm.LIST.linien.max + 1):
		Farm.lv.linien = n
		Bau.sync()
		var t0 := Time.get_ticks_usec()
		w.refresh()
		if n > 0: worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
		var tri := 0
		for id: String in w._mods: tri += (w._mods[id].node.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		if tri <= last: grows = false
		last = tri
		if n % 4 == 0: bad.append_array(fehler())
	ok(grows, "jede der 20 Stufen baut sichtbar dazu (am Ende %d Dreiecke, %d Laibe und Kisten)" % [last, laibe.call()])
	ok(bad.is_empty(), "jede Stufe steht richtig %s" % [bad.slice(0, 6)])
	ok(worst < 400.0, "längster Umbau %d ms" % worst)
	ok(last < 900000 and laibe.call() < 2600, "Dreiecke und Laibe im Rahmen")
	var fern := 0
	for id: String in w._mods:
		var m: ArrayMesh = w._mods[id].node.mesh
		var l: Array = RenderingServer.mesh_get_surface(m.get_rid(), 0).get("lods", [])
		fern += l[-1].index_data.size() / (4 if m.surface_get_array_len(0) > 65535 else 2) / 3
	ok(fern < 140000, "von weitem bleiben %d Dreiecke" % fern)
	await wait(2)
	var netze := w.find_children("*", "MeshInstance3D", true, false).size() + 4
	ok(netze <= 50, "%d Netze" % netze)

	# Gleiche Hallen teilen sich ein Netz, Hochbänder meiden die Gebäude
	var arten := {}
	for i: Dictionary in Bau.all("linien"): arten[w._mods[Works._name(i)].node.mesh] = 1
	ok(arten.size() == 7, "20 Hallen, 7 Netze")
	ok(durch() == 0, "kein Hochband führt durch ein Gebäude (%d)" % durch())

	# Verschieben: schnell, und nur das Nötige wird neu gebaut
	var zeit := 0.0
	var lang := 0.0
	var zahl := 0
	for i: Dictionary in Bau.items.duplicate():
		if not i.k in Works.ARTEN or i.k in ["robo", "senn", "linien"] and zahl > 24: continue
		var node: Node = w._mods[Works._name(i)].node
		var p := Bau.spot(i.k, i.x + 2.0, i.z + 1.0, i.r, i.get("s", ""), i.uid)
		if not Bau.move(i.uid, p[0], p[1], p[2]): continue
		var t0 := Time.get_ticks_usec()
		w.refresh()
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		zeit += ms
		lang = maxf(lang, ms)
		zahl += 1
		if w._mods[Works._name(i)].node != node: ok(false, i.k + " wurde beim Verschieben neu gebaut")
	ok(zahl > 10 and zeit / zahl < 120.0, "Verschieben: %d mal, im Schnitt %d ms, höchstens %d ms" % [zahl, zeit / zahl, lang])
	ok(fehler().is_empty(), "danach stimmt alles %s" % [fehler().slice(0, 6)])

	# Kreuz und quer
	var umweg := 0
	for sd: int in [1, 2, 3, 4, 5, 6]:
		chaos(sd)
		w.refresh()
		await wait(1)
		var f := fehler()
		ok(f.is_empty(), "Durcheinander %d: alles an seinem Platz %s" % [sd, f.slice(0, 6)])
		umweg += durch()
	ok(umweg <= 12, "Hochbänder finden fast immer außen herum (%d von 6 x 33 nicht)" % umweg)
	# mit wenigen Dingen und Drehungen um 45 Grad
	for sd: int in [11, 12, 13]:
		Farm.lv.linien = 4
		Farm.lv.senn = 2
		Farm.lv.robo = 2
		Empire.lv = {"stall": 1, "molkerei": 3, "wellness": 2, "tempel": 1}
		Bau.sync()
		chaos(sd)
		w.refresh()
		ok(fehler().is_empty(), "kleiner Hof durcheinander %d %s" % [sd, fehler().slice(0, 6)])

	# Wer auf einem gedrehten Band steht, fährt in dessen Richtung
	var halle: Dictionary = Bau.all("linien")[0]
	halle.r = 90.0
	Bau.rev += 1
	Farm.milk = 1e9
	Farm.stock = 0.0
	w.refresh()
	w._measure()
	var m: Dictionary = w._mods[Works._name(halle)]
	var fahrt := 0
	for x: Array in w._walks:
		if x[3] != Works._name(halle): continue
		var v: Vector3 = (x[0] as StaticBody3D).constant_linear_velocity
		var mitte: Vector3 = (x[0].get_child(0) as Node3D).global_position
		var nah: Array = m.loafs.reduce(func(a: Array, b: Array) -> Array: return a if ((m.lage * a[0]).origin as Vector3).distance_to(mitte) < ((m.lage * b[0]).origin as Vector3).distance_to(mitte) else b)
		if v.length() < 0.5 or v.normalized().dot(-(m.lage * nah[0]).basis.z) < 0.99: ok(false, "Band schiebt falsch %s" % v)
		fahrt += 1
	ok(fahrt > 0, "%d Bänder in der gedrehten Halle schieben mit den Laiben" % fahrt)

	# Kollision: Startplatz und Shop bleiben frei
	await wait(3)
	var pq := PhysicsPointQueryParameters3D.new()
	pq.collision_mask = EmpireView.LAYER
	var sd3: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var blocked := []
	for p: Vector3 in [Vector3(0, 1, 4.5), Vector3(1, 1, 4), Vector3(Bau.SHOP[0], 1, Bau.SHOP[1])]:
		if not Bau.free_at(p.x, p.z) and p.x < 5.0: continue       # das Durcheinander hat dort etwas hingestellt
		pq.position = p
		for r: Dictionary in sd3.intersect_point(pq):
			if w.is_ancestor_of(r.collider): blocked.append(p.round())
	ok(blocked.is_empty(), "Startplatz und Shop sind frei %s" % [blocked])

	# Knoten und Tempo
	for i in 20: w.refresh()
	await wait(3)
	Farm.lv.linien = 20
	w.refresh()
	await wait(3)
	var before := count(w)
	for i in 10:
		var i0: Dictionary = Bau.all("linien")[i]
		i0.x += 1.0 if i % 2 else -1.0
		Bau.rev += 1
		w.refresh()
	for i in 10:
		Farm.lv.senn = 1 + i % 2
		w.refresh()
	Farm.lv.senn = 2
	w.refresh()
	await wait(3)
	ok(absi(count(w) - before) < 60, "nach 20 Umbauten kein Knotenleck (%d, %d)" % [before, count(w)])
	var t1 := Time.get_ticks_usec()
	for i in 600: w._process(1.0 / 60.0)
	var ms := (Time.get_ticks_usec() - t1) / 600000.0
	ok(ms < 1.0, "Rechenzeit pro Bild: %.3f ms" % ms)
	Bau.move(Bau.first("rampe").uid, 0.6, -2.6, 0.0)
	w._process(0.01)
	ok(w._rev == Bau.rev, "Umbauten erscheinen im nächsten Bild")

	# Stau und leere Kessel
	Farm.milk = 1e9
	Farm.stock = 0.0
	w._measure()
	ok(w._alarm[Works.BAND] == 0.0 and w._vel[Works.NET] > 0.5 and w._want[Works.NET] > 0.5, "volle Fahrt: Bänder laufen und sind voll")
	Farm.lv.helper = 0
	Farm.stock = 1e12
	w._measure()
	var turm := Bau.first("band")
	ok(w._alarm[Works.BAND] == 1.0 and w._signs.stau.visible and Vector2(w._signs.stau.position.x - turm.x, w._signs.stau.position.z - turm.z).length() < 3.0, "Lager voll: rote Lampe und Stau am Förderturm")
	Farm.stock = 0.0
	Farm.milk = 0.0
	Farm.lv.robo = 0
	w._measure()
	var senn := Bau.first("senn")
	ok(w._alarm[Works.STIR] == 1.0 and w._vel[Works.STIR] == 0.0 and w._signs.milch.visible and Vector2(w._signs.milch.position.x - senn.x, w._signs.milch.position.z - senn.z).length() < 1.0, "Milch leer: Rührmäuse warten")

	# Vorschau für den Bauhammer
	var vor := []
	for k: String in EINZELN: vor.append([k, ""])
	for f: String in Bau.FORMS: vor.append(["linien", f])
	for v: Array in vor:
		var b := Works.bild(v[0], v[1])
		root.add_child(b)
		var sz := Bau.size(v[0], v[1])
		var box: AABB = (b as MeshInstance3D).mesh.get_aabb()
		var bv: PackedVector3Array = (b as MeshInstance3D).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var raus := 0.0
		for p in bv:
			if p.y < 2.5: raus = maxf(raus, maxf(absf(p.x) - sz.x * 0.5, absf(p.z) - sz.y * 0.5))
		if raus > 0.15 or box.position.y < -0.6 or b.find_children("*", "CollisionObject3D", true, false).size(): ok(false, "Vorschau %s passt nicht (%.2f m zu groß, unten %.2f)" % [v, raus, box.position.y])
		b.free()
	ok(true, "%d Vorschaubilder bleiben auf ihrer Grundfläche" % vor.size())

	g._to_alm()
	Farm.stock = 50.0
	g.start_round()
	await wait(3)
	ok(not w.visible and not w.is_processing(), "auf der Fahrt ausgeblendet")
	g._to_alm()
	ok(w.visible and w.is_processing(), "zurück auf der Alm wieder da")

	# Verkaufen, alter Spielstand, Reifen
	for i: Dictionary in Bau.items.duplicate():
		if i.k in ["linien", "presse", "robo"]: Bau.sell(i.uid)
	await wait(2)
	ok(fehler().is_empty() and not w._mods.has("presse") and w._mods.has("hofband"), "Verkauftes verschwindet, der Rest läuft weiter %s" % [fehler()])
	Bau.reset()
	w.refresh()
	ok(fehler().is_empty() and w._mods.has("band"), "Spielstand ohne Bauplan: alles bekommt einen Platz")
	Farm.reset()
	Empire.reset()
	await wait(75)
	ok(w._mods.is_empty() and count(w) == leer and laibe.call() == 0, "nach dem Reifen ist der Hof wieder leer")
	return true

## Wie viele Hochbänder mitten durch etwas Hohes führen
func durch() -> int:
	var n := 0
	var wege := Wege.new()
	var turm := Works._an(Bau.first("band"), Vector2.ZERO)
	var ziele := {}
	for i: Dictionary in Bau.all("linien"):
		if Works.AB.has(i.s): ziele[i.uid] = [Works._an(i, Works.AB[i.s]), i.uid]
	var netz := wege.netz(turm, Bau.first("band").uid, ziele)
	if netz.size() != ziele.size(): return 999
	for uid: int in netz:
		var p: PackedVector2Array = netz[uid]
		var hit := 0
		for j in p.size() - 1: hit += Wege.im_weg(wege.hoch, p[j], p[j + 1], 8.0, [uid, Bau.first("band").uid], 0.0)
		if hit: n += 1
	return n
