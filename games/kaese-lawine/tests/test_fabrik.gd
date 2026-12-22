# godot --headless --fixed-fps 60 --path . --script res://tests/test_fabrik.gd
# Prüft die Darstellung der Fabrik: jede Stufe baut sich auf, nichts läuft durch Gebäude, Straßen bleiben frei, Tempo, Knotenzahl.
extends SceneTree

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

func count(n: Node) -> int:
	var c := 1
	for k in n.get_children(): c += count(k)
	return c

## Eigene Physikwelt mit den echten Netzen aller Gebäude auf Stufe l
func world(l: int, keep: Array) -> PhysicsDirectSpaceState3D:
	var sp := PhysicsServer3D.space_create()
	PhysicsServer3D.space_set_active(sp, true)
	var add := func(m: Mesh, t: Transform3D) -> void:
		var sh := m.create_trimesh_shape()
		sh.backface_collision = true
		var b := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(b, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(b, sh.get_rid())
		PhysicsServer3D.body_set_state(b, PhysicsServer3D.BODY_STATE_TRANSFORM, t)
		PhysicsServer3D.body_set_space(b, sp)
		keep.append([sh, b])
	for id: String in Empire.LIST:
		var e: Dictionary = Empire.LIST[id]
		add.call(Buildings.make(id, l).mesh, Transform3D(Basis(Vector3.UP, PI), Vector3(e.pos.x, 0, e.pos.y)))
	for sum: int in [l * 14]:
		add.call(Buildings.gate(sum).done(), Transform3D(Basis.IDENTITY, Vector3(0, 0, EmpireView.GATE_Z)))
		if sum >= 12: add.call(Buildings.statue(sum).done(), Transform3D(Basis.IDENTITY, Vector3(0, 0, EmpireView.STATUE_Z)))
	return PhysicsServer3D.space_get_direct_state(sp)

func run() -> bool:
	Farm.reset()
	Empire.reset()
	Farm.sold = 5e5
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	await wait(10)
	var w: Works = g.works
	ok(w._mods.is_empty() and w._loaves.multimesh.instance_count + w._loaves2.multimesh.instance_count == 0, "am Anfang steht keine Maschine")
	var heard := []
	w.sound.connect(func(id: String) -> void: heard.append(id))
	for id: String in ["robo", "leitung", "senn", "presse", "band"]:
		Farm.lv[id] = 1
		w.refresh()
		ok(w._mods.has(id), "%s steht im Hof" % id)
	ok(heard.count("thud") >= 5, "jede Maschine ploppt hörbar auf")
	heard.clear()
	w.parade()
	w.parade()
	ok(heard.count("thud") == w._mods.size(), "nach dem Shop ploppt alles Neue genau noch einmal")
	Farm.lv.kuh = 60
	Farm.lv.robo = 40
	Farm.lv.senn = 40
	for id: String in Empire.LIST: Empire.lv[id] = 10
	g.empire.refresh()
	var last := 0
	var grows := true
	var worst := 0.0
	for n: int in range(1, Farm.LIST.linien.max + 1):
		Farm.lv.linien = n
		var t0 := Time.get_ticks_usec()
		w.refresh()
		worst = maxf(worst, (Time.get_ticks_usec() - t0) / 1000.0)
		var tri := 0
		for id: String in w._mods:
			var mi: Node = w._mods[id].node
			if mi is MeshInstance3D: tri += (mi.mesh as ArrayMesh).surface_get_array_index_len(0) / 3
		if tri <= last: grows = false
		last = tri
	ok(grows, "jede der 20 Stufen baut sichtbar dazu (am Ende %d Dreiecke, %d Laibe und Kisten)" % [last, w._loaves.multimesh.instance_count + w._crates.multimesh.instance_count + w._loaves2.multimesh.instance_count + w._crates2.multimesh.instance_count])
	ok(worst < 400.0, "längster Umbau %d ms" % worst)
	await wait(5)

	# Nichts steckt in Gebäuden: Laibe als Kasten, alle übrigen Teile als Kanten gegen die echten Netze
	for l: int in [1, 3, 5, 7, 10]:
		for id: String in Empire.LIST: Empire.lv[id] = l
		w.refresh()
		var keep := []
		var ds := world(l, keep)
		await wait(2)
		var bad := {}
		var q := PhysicsShapeQueryParameters3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(1.3, 0.8, 1.3)
		q.shape = bx
		for id: String in w._mods:
			for lf: Array in w._mods[id].loafs:
				q.transform = lf[0]
				q.transform.origin.y += 0.25
				if ds.intersect_shape(q, 1).is_empty(): continue
				var near := 99.0                                  # Anschlüsse dürfen am Ende in die Wand
				if id == "docks":
					for d: String in Works.DOCKS:
						var dk: Dictionary = Works.DOCKS[d]
						if dk.has("len"): near = minf(near, q.transform.origin.distance_to(dk.at + dk.dir * dk.len[mini(l, dk.len.size()) - 1] + Vector3(0, dk.y - Works.HIGH, 0)))
				if near > 2.4: bad["%s Laib %s" % [id, (q.transform.origin as Vector3).round()]] = 1
			if id == "docks" or not w._mods[id].node is MeshInstance3D: continue
			var arr: Array = (w._mods[id].node.mesh as ArrayMesh).surface_get_arrays(0)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var ray := PhysicsRayQueryParameters3D.new()
			for t in range(0, ix.size(), 3):
				var a := v[ix[t]]
				var b := v[ix[t + 1]]
				if a.z < 11.0 and b.z < 11.0 or maxf(a.y, b.y) < 0.3 or a.distance_squared_to(b) < 0.3: continue
				ray.from = a
				ray.to = b
				if not ds.intersect_ray(ray).is_empty(): bad["%s Teil %s" % [id, a.round()]] = 1
		ok(bad.is_empty(), "Gebäudestufe %d: Bänder und Hallen schneiden nichts %s" % [l, bad.keys().slice(0, 8)])
		for k: Array in keep: PhysicsServer3D.free_rid(k[1])

	# Seilbahn, Zug und andere Fahrzeuge kommen vorbei
	var hits := {}
	for id: String in g.empire._nodes:
		var n: Dictionary = g.empire._nodes[id]
		for m: Dictionary in n.moves:
			if m.kind != "path": continue
			for j in range(1, m.pts.size()):
				var a: Vector3 = n.root.transform * m.pts[j - 1]
				var b: Vector3 = n.root.transform * m.pts[j]
				var lo := Vector3(1.5, 4.8, 1.5) if id == "seilbahn" else Vector3(1.5, 0.2, 1.5)
				var hi := Vector3(1.5, 1.0, 1.5) if id == "seilbahn" else Vector3(1.5, 4.0 if m.has("train") else 1.5, 1.5)
				for s in 5:
					var p := a.lerp(b, s / 4.0)
					var box := AABB(p - lo, lo + hi)
					for mod: String in w._mods:
						if mod == "docks": continue
						for lf: Array in w._mods[mod].loafs:
							if box.has_point((lf[0] as Transform3D).origin): hits["%s / %s" % [id, mod]] = 1
	ok(hits.is_empty(), "Gondeln, Züge und Roboter haben freie Fahrt %s" % [hits.keys()])

	# Kollision: Hauptstraße, Querstraßen, Schlange der KI, Stationen und Geheimnisse frei
	await wait(3)
	var pq := PhysicsPointQueryParameters3D.new()
	pq.collision_mask = EmpireView.LAYER
	var sd: PhysicsDirectSpaceState3D = g.get_world_3d().direct_space_state
	var spots: Array[Vector3] = []
	for z in range(15, 150):
		if absi(z - 53) < 4: continue
		for x: float in [-5.5, -3.0, 0.0, 3.0, 5.5]: spots.append(Vector3(x, 1, z))
	for id: String in Empire.LIST:
		var f := EmpireView.front(id)
		for i in 12: spots.append(Vector3(f.x * i / 11.0, 1, f.y))
	for z in range(1, 11): spots.append(Vector3(8, 1, z))
	for s: Dictionary in g.secrets.spots + g.empire.spots(): spots.append(s.pos + Vector3.UP)
	for p: Vector3 in [Vector3(0, 1, 0), Vector3(0, 1, 4.5), Vector3(8.3, 1, -2), Vector3(-5.6, 1, -3.4), Vector3(2.6, 1, -1.5)]: spots.append(p)
	var blocked := []
	for p: Vector3 in spots:
		pq.position = p
		for r: Dictionary in sd.intersect_point(pq):
			if w.is_ancestor_of(r.collider): blocked.append(p.round())
	ok(blocked.is_empty(), "Wege, Schlange, Schilder und Geheimnisse sind frei %s" % [blocked.slice(0, 8)])

	# Knoten und Tempo
	for i in 20: w.refresh()
	await wait(3)
	var before := count(w)
	for i in 20:
		Farm.lv.linien = 19 + i % 2
		w.refresh()
	await wait(3)
	ok(count(w) == before, "nach 20 Umbauten gleich viele Knoten (%d)" % before)
	print("      Module: %d" % w._mods.size())
	var t1 := Time.get_ticks_usec()
	for i in 600: w._process(1.0 / 60.0)
	var ms := (Time.get_ticks_usec() - t1) / 600000.0
	ok(ms < 1.0, "Rechenzeit pro Bild: %.3f ms" % ms)

	# Stau und leere Kessel
	Farm.milk = 1e9
	Farm.stock = 0.0
	w._measure()
	ok(w._alarm[Works.BAND] == 0.0 and w._vel[Works.NET] > 0.5 and w._want[Works.NET] > 0.5, "volle Fahrt: Bänder laufen und sind voll")
	Farm.lv.helper = 0
	Farm.stock = 1e12
	w._measure()
	ok(w._alarm[Works.BAND] == 1.0 and w._signs.stau.visible, "Lager voll: rote Lampe und Stau auf dem Band")
	Farm.stock = 0.0
	Farm.milk = 0.0
	Farm.lv.robo = 0
	w._measure()
	ok(w._alarm[Works.STIR] == 1.0 and w._vel[Works.STIR] == 0.0 and w._signs.milch.visible, "Milch leer: Rührmäuse warten")

	g._to_alm()
	Farm.stock = 50.0
	g.start_round()
	await wait(3)
	ok(not w.visible and not w.is_processing(), "auf der Fahrt ausgeblendet")
	g._to_alm()
	ok(w.visible and w.is_processing(), "zurück auf der Alm wieder da")
	Farm.reset()
	Empire.reset()
	await wait(75)
	ok(w._mods.is_empty(), "nach dem Reifen ist der Hof wieder leer")
	return true
