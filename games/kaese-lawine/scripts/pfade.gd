class_name Pfade
extends MeshInstance3D
## Trampelpfade: laufen von jeder Haustür zum Hof, um alles herum, was der Spieler hingestellt hat, und fließen unterwegs zusammen.
## Nur ein flaches Netz ohne Kollision. Die Arbeiter-Mäuse laufen genau auf diesen Wegen, siehe way().

const HOF := Vector2(0, 6)                 # hier enden alle Wege, so nah es eben geht
const LOW := Vector2i(-86, -15)            # Raster in Metern: Ecke unten links
const ALL := Vector2i(173, 187)
const ROOM := 1.1                          # so viel Abstand halten Wege zu allem

var _grid := AStarGrid2D.new()
var _ways := {}                            # id -> {pts, to: id oder "", at: Punkt im Zielweg, busy}
var _on := {}                              # Rasterfeld -> [id, Punkt]
var _rings: Array[Vector2] = []
var _full := {}                            # id -> ganzer Weg bis zum Hof

func _init() -> void:
	_grid.region = Rect2i(LOW, ALL)
	_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_grid.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_grid.update()
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.metallic_specular = 0.1
	material_override = m

## Weg von dieser Tür bis zum Hof als Weltpunkte (x, z), leer = kein Durchkommen
func way(id: String) -> PackedVector2Array: return _full.get(id, PackedVector2Array())

## Von Tür zu Tür (oder zum Hof, ""): auf dem einen Weg hin, beim ersten gemeinsamen Punkt auf den anderen
func trip(a: String, e: String) -> PackedVector2Array:
	var p := way(a)
	var q := way(e).duplicate()             # gleich umgedreht, das Original bleibt heil
	if e == "": return p
	if a == "":
		q.reverse()
		return q
	var i := p.size() - 1
	var j := q.size() - 1
	while i > 0 and j > 0 and p[i - 1] == q[j - 1]:
		i -= 1
		j -= 1
	var back := q.slice(0, j)
	back.reverse()
	return p.slice(0, i + 1) + back

func open_at(p: Vector2) -> bool:
	var c := Vector2i(p.round())
	return _grid.is_in_boundsv(c) and not _grid.is_point_solid(c)

func _clear(a: Vector2, e: Vector2) -> bool:
	var n := ceili(a.distance_to(e) / 0.4)
	for i in n + 1:
		if not open_at(a.lerp(e, float(i) / maxi(n, 1))): return false
	return true

## houses = Einträge aus Bau.items mit Tür
func build(track: Track, houses: Array) -> void:
	_block()
	_ways.clear()
	_on.clear()
	_full.clear()
	var out := {}                                    # uid -> [Türpunkt, freies Feld davor]
	for h: Dictionary in houses:
		var d := _door(h)
		if d.size(): out[h.uid] = d
	var home := _home(out)
	var l := houses.filter(func(h: Dictionary) -> bool: return out.has(h.uid))      # die nächsten zuerst, die weiteren münden ein
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return Vector2(a.x, a.z).distance_squared_to(HOF) < Vector2(b.x, b.z).distance_squared_to(HOF))
	for h: Dictionary in l: _lay(h, out[h.uid], home)
	_paint(track)

## Belegung ins Raster: jedes Ding als gedrehtes Rechteck mit Rand. Durch das Tor geht es hindurch, Pflaster zieht an.
func _block() -> void:
	_grid.fill_solid_region(_grid.region, false)
	_grid.fill_weight_scale_region(_grid.region, 1.5)
	for z in range(LOW.y, 1):                        # vorn wird der Hof zum Hang hin schmal
		var w := int(minf(Track.half(-z) - 2.0, 86.0))
		_grid.fill_solid_region(Rect2i(LOW.x, z, -w - LOW.x, 1))
		_grid.fill_solid_region(Rect2i(w, z, LOW.x + ALL.x - w, 1))
	var rim := Vector2.ONE * ROOM * 2.0
	_rect(Bau.corners(Bau.SHOP[3] + rim, Bau.SHOP[0], Bau.SHOP[1], Bau.SHOP[2]))
	for i in Bau.items:
		if not Bau.shown(i): continue
		var sz := Bau.size(i.k, i.get("s", ""))
		if i.k == "weg": _rect(Bau.corners(sz, i.x, i.z, i.r), true)
		elif i.k == "tor":
			for sx: float in [-7.6, 7.6]:
				var p := Bau.xf(i) * Vector3(sx, 0, 0)
				_rect(Bau.corners(Vector2(2.8, 2.8) + rim, p.x, p.z, i.r))
		else: _rect(Bau.corners(sz + rim, i.x, i.z, i.r))

## Gedrehtes Rechteck zeilenweise füllen
func _rect(q: PackedVector2Array, soft := false) -> void:
	var z0 := minf(minf(q[0].y, q[1].y), minf(q[2].y, q[3].y))
	var z1 := maxf(maxf(q[0].y, q[1].y), maxf(q[2].y, q[3].y))
	for z in range(maxi(ceili(z0), LOW.y), mini(floori(z1), LOW.y + ALL.y - 1) + 1):
		var lo := INF
		var hi := -INF
		for j in 4:
			var a := q[j]
			var e := q[(j + 1) % 4]
			if (a.y - z) * (e.y - z) > 0.0: continue
			for x: float in ([a.x, e.x] if absf(a.y - e.y) < 0.001 else [lerpf(a.x, e.x, (z - a.y) / (e.y - a.y))]):
				lo = minf(lo, x)
				hi = maxf(hi, x)
		var x0 := maxi(ceili(lo - 0.001), LOW.x)
		var n := mini(floori(hi + 0.001), LOW.x + ALL.x - 1) - x0 + 1
		if n <= 0: continue
		if soft: _grid.fill_weight_scale_region(Rect2i(x0, z, n, 1), 1.0)
		else: _grid.fill_solid_region(Rect2i(x0, z, n, 1))

## Wo alle Wege enden: von den meisten Türen aus erreichbar und dort so nah am Hof wie möglich
func _home(doors: Dictionary) -> Vector2:
	var seen := {}
	var best := HOF
	var most := 0
	for u in doors:
		var from := Vector2i(doors[u][1])
		if seen.has(from): continue
		var todo: Array[Vector2i] = [from]
		var here := {from: true}
		var near := from
		while todo.size():
			var c: Vector2i = todo.pop_back()
			if HOF.distance_squared_to(c) < HOF.distance_squared_to(near): near = c
			for d: Vector2i in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.UP, Vector2i.DOWN]:
				var q := c + d
				if here.has(q) or not _grid.is_in_boundsv(q) or _grid.is_point_solid(q): continue
				here[q] = true
				todo.append(q)
		seen.merge(here)
		var n := doors.values().filter(func(d: Array) -> bool: return here.has(Vector2i(d[1]))).size()
		if n > most:
			most = n
			best = near
	return best

## [Punkt an der Grundstückskante, freies Feld davor]. Ist die Vorderseite zugestellt, geht es seitlich oder hinten raus. Leer = eingebaut
func _door(h: Dictionary) -> Array:
	var sz := Bau.size(h.k)
	var by := []                                     # Fremdes in der Nähe
	for i in Bau.items:
		var o := Bau.size(i.k, i.get("s", ""))
		if i.uid != h.uid and Bau.shown(i) and i.k not in ["weg", "tor"] and Vector2(i.x - h.x, i.z - h.z).length() < (o.length() + sz.length()) * 0.5 + 6.0: by.append(Bau.corners(o, i.x, i.z, i.r))
	by.append(Bau.corners(Bau.SHOP[3], Bau.SHOP[0], Bau.SHOP[1], Bau.SHOP[2]))
	var own := Bau.corners(sz, h.x, h.z, h.r)
	if _rings.is_empty():
		for x in range(-4, 5):
			for z in range(-4, 5): _rings.append(Vector2(x, z))
		_rings.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.length_squared() < b.length_squared())
	for side: Vector3 in [Vector3.FORWARD, Vector3.LEFT, Vector3.RIGHT, Vector3.BACK]:
		var deep := absf(side.x) * sz.x * 0.5 + absf(side.z) * sz.y * 0.5
		var d3 := Bau.xf(h) * (side * (deep + 0.2))
		var o3 := Bau.xf(h) * (side * (deep + 1.8))
		var door := Vector2(d3.x, d3.z)
		for r in _rings:
			var q := (Vector2(o3.x, o3.z) + r).round()
			if not open_at(q): continue
			var ok := true
			for u in 9:
				var p := door.lerp(q, u / 8.0)
				var c := Bau.corners(Vector2.ONE, p.x, p.y, 0.0)
				if u > 5 and Bau.hit(c, own) or by.any(func(b: PackedVector2Array) -> bool: return Bau.hit(c, b)):
					ok = false
					break
			if ok: return [door, q]
	return []

func _lay(h: Dictionary, d: Array, home: Vector2) -> void:
	var door: Vector2 = d[0]
	var from: Vector2 = d[1]
	var ids := _grid.get_id_path(Vector2i(from), Vector2i(home))
	if ids.is_empty(): return
	var raw := PackedVector2Array()
	var to := ""
	var at := 0
	for c in ids:                                    # bis zum ersten Feld, auf dem schon ein Weg liegt
		if _on.has(c):
			to = _on[c][0]
			at = _on[c][1]
			raw.append(_ways[to].pts[at])
			break
		raw.append(Vector2(c))
	if raw.size() < 2: raw.append(raw[0])
	var pts := _soft(raw, float(h.uid))
	pts.insert(0, door)
	_ways[h.k] = {"pts": pts, "to": to, "at": at, "busy": 0}
	for i in range(1, pts.size()):
		for u: float in [0.0, 0.5]:
			var c := Vector2i(pts[i].lerp(pts[mini(i + 1, pts.size() - 1)], u).round())
			if _on.has(c) or not _grid.is_in_boundsv(c): continue
			_on[c] = [h.k, i]
			_grid.set_point_weight_scale(c, 1.0)
	var all := pts.duplicate()
	while to != "":
		_ways[to].busy += 1
		all.append_array((_ways[to].pts as PackedVector2Array).slice(at + 1))
		at = _ways[to].at
		to = _ways[to].to
	_full[h.k] = all

## Aus Rasterstufen wird ein Trampelpfad: Umwege kürzen, Ecken runden, ein bisschen schlendern. Kein Punkt landet auf einem belegten Feld.
func _soft(raw: PackedVector2Array, seed_: float) -> PackedVector2Array:
	var bend := PackedVector2Array([raw[0]])
	var i := 0
	while i < raw.size() - 1:
		var j := raw.size() - 1
		while j > i + 1 and not _clear(raw[i], raw[j]): j = i + maxi((j - i) / 2, 1) if j - i > 12 else j - 1
		bend.append(raw[j])
		i = j
	var p := PackedVector2Array()
	for b in bend.size() - 1:
		var n := maxi(roundi(bend[b].distance_to(bend[b + 1])), 1)
		for q in n: p.append(bend[b].lerp(bend[b + 1], float(q) / n))
	p.append(bend[-1])
	for turn in 8:
		for q in range(1, p.size() - 1):
			var c := (p[q - 1] + p[q] * 2.0 + p[q + 1]) * 0.25
			if open_at(c): p[q] = c
	var s := p.duplicate()
	for q in range(2, p.size() - 2):
		var side := (s[q + 1] - s[q - 1]).orthogonal().normalized()
		var c := s[q] + side * (0.55 * sin(q * 0.23 + seed_) + 0.25 * sin(q * 0.61 + seed_ * 2.0)) * minf(mini(q, p.size() - 1 - q) / 5.0, 1.0)
		if open_at(c) and _clear(p[q - 1], c) and _clear(c, s[q + 1]): p[q] = c
	return p

## Ein Band je Weg, zum Rand hin durchsichtig. Viel begangene Stücke sind breiter.
func _paint(track: Track) -> void:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for id: String in _ways:
		var w: Dictionary = _ways[id]
		var p: PackedVector2Array = w.pts
		var last := p.size() - 1
		for i in last + 1:
			var side := (p[mini(i + 1, last)] - p[maxi(i - 1, 0)]).orthogonal().normalized()
			var wide := 0.85 + 0.1 * mini(w.busy, 5)
			var dim := 1.0 if w.to != "" else clampf((last - i) / 4.0, 0.0, 1.0)                  # am Hof verläuft er sich
			var earth := Color("b98f58").lerp(Color("a67c48"), 0.5 + 0.5 * sin(i * 1.9 + p[0].x))
			for j in 4:
				var u: float = [-1.0, -0.55, 0.55, 1.0][j]
				var q := p[i] + side * u * wide * (1.0 + 0.16 * sin(i * 1.3 + j * 2.0 + p[0].y))
				v.append(Vector3(q.x, track.height(-q.y, q.x) + 0.04, q.y))
				c.append(Color(earth, 0.0 if j in [0, 3] else 0.85 * dim))
			if i == last: continue
			var b := v.size() - 4
			for j in 3: ix.append_array([b + j, b + j + 1, b + j + 4, b + j + 1, b + j + 5, b + j + 4])
	mesh = null
	if v.is_empty(): return
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh = m
