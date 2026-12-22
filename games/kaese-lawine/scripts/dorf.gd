class_name Dorf
extends Node3D
## Unterkäsingen: das Dorf hinter dem Ziel. Es wächst mit den Kapiteln: alle Häuser stehen von Anfang an, aber grau und mit geschlossenen Läden.
## Alles Feste liegt in drei Netzen: vorn (wirft Schatten), hinten und Kleinkram (nur aus der Nähe). Farben, Uhren, Riesenrad und Hüpfen macht shaders/dorf.gdshader.
## Modelle: tools/blender/dorf.py. Orte sind (s, quer) wie auf der Strecke, Drehung in Grad, 0 = schaut zur Piste hinauf.

signal funken(pos: Vector3, col: Color)            # Feuerwerk, main.gd lässt es knallen

const PLATZ := Vector2(684, 0)                     # Mitte des Marktplatzes mit dem Käsebrunnen (s, quer)
const SICHTWEITE := 460.0
const NAH := 235.0                                 # Kleinkram erst ab hier
const GRAU := 0.84
enum Art {FEST, WEHT, MENSCH, K_MIN, K_STD, R_MIN, R_STD, RAD, GONDEL, GLATT, MUSIK, ARM_AB, ARM_AUF, BLINKT}      # Nummern wie im Shader

const PFLASTER := ["b9a88e", "b4bfd0", "77666c", "cbb078"]
## Wege: (quer, s, quer, s), halbe Breite. Genau acht, siehe boden.gdshader
const GASSEN := [[Vector4(0, 690, 0, 752), 3.6], [Vector4(-38, 634, -38, 694), 2.3], [Vector4(38, 634, 38, 694), 2.3], [Vector4(-46, 657, 46, 657), 2.0],
	[Vector4(0, 716, -36, 734), 2.2], [Vector4(0, 716, 34, 734), 2.2], [Vector4(34, 734, 50, 757), 2.4], [Vector4(-38, 694, 0, 692), 2.2]]

## Farben je Berg: Wände, Dächer, Fensterläden, Laub
const WAND := [["fbeed2", "f7c98a", "f2a48e", "bfe0d8", "f6df7e", "e8d5f0"], ["e4eefb", "ffd9d0", "bcd8f4", "f4ecd6", "c9e8e4", "e0d2f2"],
	["b98078", "d8a070", "94707c", "c86a4c", "a88a80", "8a6a90"], ["fff2c0", "c8b8f4", "ffd98a", "b8e8e4", "f6c8dc", "e4dcb8"]]
const DACH := [["c4412f", "a8492e", "8f3a34", "b85a34"], ["b04848", "5a78a8", "8a4a5c", "4f6a94"], ["7a2f2a", "5a3040", "94402a", "4a2c38"], ["6a4bd8", "c8862a", "4a5ab0", "a85a9a"]]
const LADEN := [["3f8a4a", "c8372c", "2f7fc4", "e08a2a"], ["2f7fc4", "c8485c", "3f8a7a", "7a5ac8"], ["e8722a", "c8322a", "ffb03a", "7a4a8a"], ["8a6af0", "e8589a", "3fb0b8", "f0a030"]]

## [Typ, s, quer, Drehung, ab diesem Kapitel wach, Zusatz]
const HAEUSER := [
	["traufe", 637, -29, 66, 1, "baecker"], ["fach", 650, -30.5, 78, 4, ""], ["chalet", 664, -31.5, 84, 3, "wirt"], ["eck", 679, -31, 70, 2, ""],
	["schmal", 636, 28.5, -64, 2, "laden"], ["chalet", 648, 30.5, -76, 4, ""], ["fach", 662, 31, -84, 1, ""], ["traufe", 676.5, 31, -76, 3, ""],
	["stadl", 645, -47, 62, 5, ""], ["schmal", 659.5, -48, 74, 3, ""], ["chalet", 674, -48.5, 70, 4, ""], ["fach", 690, -46, 48, 1, ""],
	["eck", 646, 47, -60, 3, ""], ["traufe", 661, 48, -74, 5, ""], ["fach", 675, 48, -66, 2, ""], ["chalet", 691, 45, -48, 4, ""],
	["schmal", 709, 9.5, -4, 3, ""], ["fach", 711, 18.5, -10, 1, ""], ["eck", 707, 28.5, -22, 5, ""], ["traufe", 709, -29, 22, 4, ""],
	["fach", 730, -10, 6, 2, ""], ["chalet", 731, 11, -8, 5, ""], ["schmal", 744, -23, 14, 5, ""], ["traufe", 746, 20, -14, 4, ""], ["stadl", 747, -38, 28, 2, ""], ["fach", 731, 44, -30, 3, ""]]
const TIEFE := {"traufe": 7.2, "chalet": 8.4, "fach": 8.4, "eck": 8.0, "schmal": 8.6, "stadl": 8.0, "kirche": 20.4, "rathaus": 9.0, "fab": 13.0}
const BREITE := {"traufe": 10.4, "chalet": 9.6, "fach": 7.6, "eck": 8.2, "schmal": 6.4, "stadl": 10.2, "rathaus": 14.0, "kirche": 9.0, "fab": 30.0}
const KIRCHE := Vector2(763, 0)
const RATHAUS := Vector2(708.5, -14.5)
const FABRIK := Vector3(774, 53, -24)              # s, quer, Drehung
const RIESENRAD := Vector2(706, -46)
const BAEUME := [[0, 628, -27], [1, 627, 27.5], [1, 643, -37], [0, 655, -39.5], [1, 669, -40.5], [0, 683, -39], [1, 655, 39.5], [0, 669, 39.5], [1, 684, 39], [0, 634, -43], [1, 635, 43], [1, 700, -36], [0, 700, 37], [1, 720, 20], [0, 720, -20],
	[0, 738, 9], [0, 738, -9], [1, 737, 30], [0, 740, -31], [0, 757, -13], [0, 758, 13], [1, 756, -28], [0, 757, 31], [0, 770, -20], [1, 772, 19], [0, 779, -8], [0, 780, 10], [0, 716, 40], [1, 720, -42], [0, 735, -50], [0, 762, -45]]
## Zuschauer und Leute am Rand: [Figur, s, quer, Drehung, ab Kapitel]
const LEUTE := [["oma", 641.5, -19.5, 70, 0], ["mann", 656, 20.5, -80, 0], ["maus", 627.5, 18.5, -60, 0], ["mann", 673, -21, 60, 0], ["frau", 700, 8, -10, 0],
	["baeck", 634.5, -21.5, 60, 1], ["frau", 637, 16.7, -90, 1], ["mann", 629.5, -19.5, 70, 1], ["maus", 630.6, -18.6, 60, 1], ["frau", 645.5, 19, -80, 1],
	["mann", 628.6, 20.3, -60, 2], ["oma", 654, -20.5, 80, 2], ["maus", 642.8, 17.6, -80, 2], ["frau", 656, -19.3, 75, 2], ["mann", 700, -9, 5, 2],
	["frau", 661, -20.4, 80, 3], ["mann", 659.4, 19.4, -80, 3], ["maus", 662.3, 18.7, -80, 3], ["mann", 670, 22, -70, 3],
	["mann", 626.4, -18.9, 60, 4], ["frau", 625.8, 19.6, -55, 4], ["oma", 631.4, 19.4, -70, 4], ["maus", 643.4, -18.4, 80, 4], ["mann", 644.6, -20.2, 80, 4], ["frau", 664.8, 20.2, -80, 4], ["mann", 658.4, -18.8, 80, 4], ["frau", 675.5, 19, -50, 4], ["maus", 676, -18, 50, 4],
	["mann", 632.8, -18.9, 70, 5], ["frau", 634, 18.6, -75, 5], ["mann", 667, 18.8, -80, 5], ["frau", 668, -19.2, 70, 5], ["maus", 699, 5, 0, 5], ["oma", 697.6, -7, 10, 5], ["mann", 696, 7.5, -20, 6], ["frau", 694, -6, 20, 6], ["baeck", 691, 9, -40, 6]]
const JACKEN := ["c8372c", "3f7f4a", "3b6fb4", "e0a02a", "8a5ac0", "d8628a", "6b4226", "2f8f94"]
const RUNDEN := [[Vector2(657, -41), Vector2(657, -22), Vector2(690, -21), Vector2(694, -38), Vector2(672, -38.5)], [Vector2(655, 38), Vector2(676, 21), Vector2(700, 6), Vector2(714, 1), Vector2(690, 25), Vector2(690, 38)], [Vector2(702, 1.5), Vector2(746, 2), Vector2(746, -2), Vector2(702, -2)], [Vector2(716, 1), Vector2(733, 33), Vector2(735, 31), Vector2(718, -1), Vector2(733, -34), Vector2(731, -34)]]

static var _roh := {}

var stufe := -1
var dreiecke := 0                                  # aller festen Netze, für die Tests
var jubel := 0.0
var _t: Track
var _alt := -1
var _mat := ShaderMaterial.new()
var _netze: Array[MeshInstance3D] = []             # vorn, hinten, klein
var _st: Array[SurfaceTool] = []
var _geher: Array[MultiMeshInstance3D] = []
var _rauch: Array[CPUParticles3D] = []             # Bäckerei, Fabrik
var _welle := 900.0
var _uhr := -5.0
var _zeit := 0.0
var _feier := 0.0
var _naechster := 0.0

func setup(t: Track) -> void:
	_t = t
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_mat.shader = load("res://shaders/dorf.gdshader")
	_mat.set_shader_parameter("schnee", 1.0 if Maps.cur == 1 else 0.0)
	for i in 3:
		var mi := MeshInstance3D.new()
		mi.material_override = _mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if i == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end = NAH if i == 2 else SICHTWEITE
		_netze.append(mi)
		add_child(mi)
	for k: String in ["mann", "frau"]: _geher.append(_fussgaenger(k))
	_rauch = [_qualm(Color("f4efe8"), 1.0), _qualm([Color("7d8a62"), Color("8a9a78"), Color("6a5a50"), Color("8a8a6a")][Maps.cur], 2.6)]
	_waende()
	for h: Array in _bauten():                     # weicher Schatten auf dem Boden, so weit die Fleckenkarte reicht
		if h[1] < 716.0:
			var p := ort(h[1], h[2], h[3])
			t.boden.fleck(p.origin.x, p.origin.z, BREITE[h[0]] * 0.85, 1)
	zeige(Kapitel.stand())
	visible = false

## Alle Gebäude in einer Form: [Typ, s, quer, Drehung]
static func _bauten() -> Array:
	return HAEUSER + [["kirche", KIRCHE.x, KIRCHE.y, 0.0], ["rathaus", RATHAUS.x, RATHAUS.y, 0.0], ["fab", FABRIK.x, FABRIK.y, FABRIK.z]]

func ort(s: float, quer: float, grad := 0.0) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(grad)), _t.world(s, quer))

## Gebäude stehen mit der Vorderkante auf dem Boden, hinten stecken sie im Hang
func haus_ort(typ: String, s: float, quer: float, grad: float) -> Transform3D:
	var x := ort(s, quer, grad)
	var v := x * Vector3(0, 0, TIEFE[typ] * 0.5)
	x.origin.y = _t.height(-v.z, v.x - Track.cx(-v.z)) + 0.05
	return x

## Nur Laufende und die Kamera prüfen diese Ebene, Käselaibe rollen überall frei
func _waende() -> void:
	var b := StaticBody3D.new()
	b.collision_layer = EmpireView.LAYER
	b.collision_mask = 0
	var kiste := func(g: Vector3, x: Transform3D) -> void:
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		cs.shape.size = g
		cs.transform = x.translated_local(Vector3(0, g.y * 0.5 - 2.0, 0))
		b.add_child(cs)
	for h: Array in _bauten(): kiste.call(Vector3(BREITE[h[0]], 12.0, TIEFE[h[0]]), haus_ort(h[0], h[1], h[2], h[3]))
	kiste.call(Vector3(6.6, 7.0, 6.6), ort(PLATZ.x, PLATZ.y))
	for i in 4: kiste.call(Vector3(4.0, 4.0, 1.7), _bude(i))
	add_child(b)

func _bude(i: int) -> Transform3D: return Transform3D(Basis(Vector3.UP, PI / 2 if i % 2 else -PI / 2), _t.world(636.0 + (i / 2) * 13.0, -14.0 if i % 2 else 14.0))

func _process(dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null: return
	var s := -cam.global_position.z
	visible = s > _t.FINISH - SICHTWEITE - 40.0 and s < 900.0 and absf(cam.global_position.y - _t.height(s, 0.0)) < 200.0      # nicht vom Hof und nicht vom Käsino aus
	if not visible: return
	_zeit += dt
	_feier -= dt
	var ziel := [0.35, 0.6, 0.75, 0.9, 1.0, 1.0, 1.0][stufe] as float if _feier > 0.0 or _t.held < INF and _t.held > 520.0 else [0.0, 0.0, 0.0, 0.1, 0.2, 0.25, 0.45][stufe] as float
	jubel = move_toward(jubel, ziel, dt * 1.6)
	if _welle < 900.0: _welle += dt * 90.0
	if stufe >= 2: _uhr += dt * 2.0
	var luft := get_world_3d().environment
	if luft:
		_mat.set_shader_parameter("nebel", luft.fog_light_color)
		_mat.set_shader_parameter("dicht", luft.fog_density * 0.4)
	_mat.set_shader_parameter("jubel", jubel)
	_mat.set_shader_parameter("welle", _welle)
	_mat.set_shader_parameter("uhr", fposmod(_uhr, 720.0))
	_mat.set_shader_parameter("rad", _zeit * 0.22)
	if s > _t.FINISH - 300.0: _gehen()
	if stufe == 6:
		_naechster -= dt
		if _naechster < 0.0 and s > 420.0:
			_naechster = 0.45 if _feier > 0.0 else 1.6
			var x := randf_range(-42.0, 42.0)
			funken.emit(_t.world(740.0, x, randf_range(24.0, 38.0)), Color(Effekte.BUNT.pick_random()))

## Der Laib ist im Ziel: Das Dorf jubelt, und ein neues Kapitel läuft als Farbwelle durch die Gassen
func ankunft() -> void:
	_feier = 7.0
	_naechster = 0.3
	if Kapitel.stand() == stufe: return
	zeige(Kapitel.stand())
	_welle = 610.0

func _gehen() -> void:
	for k in _geher.size():
		var mm := _geher[k].multimesh
		for i in mm.visible_instance_count:
			var r: Array = RUNDEN[(i * 2 + k) % RUNDEN.size()]
			var weg := 0.0
			for j in r.size(): weg += r[j].distance_to(r[(j + 1) % r.size()])
			var d := fposmod(_zeit * (1.3 + 0.15 * i) + i * 23.0 + k * 11.0, weg)
			for j in r.size():
				var a: Vector2 = r[j]
				var b: Vector2 = r[(j + 1) % r.size()]
				var l := a.distance_to(b)
				if d <= l:
					var p := a.lerp(b, d / l) + (b - a).orthogonal().normalized() * (0.7 * (i % 2) - 0.35)
					var w := atan2(b.y - a.y, -(b.x - a.x))      # (quer, z)-Richtung, vorn ist +z
					mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, w) * Basis(Vector3.BACK, sin(_zeit * 9.0 + i) * 0.07), _t.world(p.x, p.y, absf(sin(_zeit * 9.0 + i)) * 0.07)))
					break
				d -= l

func _fussgaenger(id: String) -> MultiMeshInstance3D:
	_st = [SurfaceTool.new()]
	for teil: String in [id, id + "_ab"]: _teil(0, teil, Transform3D.IDENTITY, Color.WHITE, Color("5a4030"), Color("4a5a78"), -9.0, Art.GLATT)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.use_colors = true                           # sonst ist die Vertexfarbe hier schwarz
	mm.mesh = _st[0].commit()
	mm.instance_count = 6
	for i in 6:
		var c := Color(JACKEN[(i * 3 + (4 if id == "frau" else 0)) % JACKEN.size()])
		mm.set_instance_color(i, Color.WHITE)
		mm.set_instance_custom_data(i, Color(c.r, c.g, c.b, 1.0))
		mm.set_instance_transform(i, Transform3D.IDENTITY)
	mm.custom_aabb = AABB(Vector3(-60, _t.height(680.0, 0.0) - 5.0, -760), Vector3(120, 40, 140))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat
	mi.visibility_range_end = NAH
	add_child(mi)
	return mi

func _qualm(col: Color, gross: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = Meshes.tinted("puff", col)
	p.amount = 9 if gross < 2.0 else 14
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.direction = Vector3(0.25, 1, 0)
	p.spread = 7.0
	p.gravity = Vector3(0.12, 0.05, 0) * gross
	p.initial_velocity_min = 0.7 * gross
	p.initial_velocity_max = 1.0 * gross
	p.scale_amount_min = 0.7 * gross
	p.scale_amount_max = 1.1 * gross
	p.scale_amount_curve = Curve.new()
	for c: Vector2 in [Vector2(0, 0.25), Vector2(0.45, 0.9), Vector2(0.75, 0.8), Vector2(1, 0)]: p.scale_amount_curve.add_point(c)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	return p

# --- Aufbau ----------------------------------------------------------------

static func _kurz(c: Color) -> float: return float(int(c.r * 31.0 + 0.5) * 1024 + int(c.g * 31.0 + 0.5) * 32 + int(c.b * 31.0 + 0.5))

## Ein Bauteil ins Netz wohin legen. wach = Kapitel, ab dem es bunt ist
func _teil(wohin: int, id: String, x: Transform3D, wand := Color.WHITE, dach := Color.WHITE, laden := Color.WHITE, wach := 0.0, art := Art.FEST, phase := 0.0) -> void:
	if not _roh.has(id):
		var roh := Teile.raw("dorf", id).surface_get_arrays(0)
		roh[Mesh.ARRAY_TANGENT] = null
		_roh[id] = roh
	var arr: Array = _roh[id].duplicate()
	var n: int = arr[Mesh.ARRAY_VERTEX].size()
	var a := PackedVector2Array()
	var b := PackedVector2Array()
	a.resize(n)
	b.resize(n)
	a.fill(Vector2(wand.r8 * 65536 + wand.g8 * 256 + wand.b8, _kurz(dach) + 32768.0 * roundf(100.0 * (GRAU if _alt < wach else 0.0))))
	b.fill(Vector2(_kurz(laden) + 32768.0 * roundf(100.0 * (GRAU if stufe < wach else 0.0)), art + fposmod(phase, 1.0) * 0.95))
	arr[Mesh.ARRAY_TEX_UV] = a
	arr[Mesh.ARRAY_TEX_UV2] = b
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_st[wohin].append_from(m, 0, x)

func _mensch(id: String, x: Transform3D, i: int, art := Art.MENSCH) -> void:
	var ph := fposmod(i * 0.618, 1.0)
	var jacke := Color(JACKEN[i % JACKEN.size()]) if id != "maus" else Color(["a8a4b0", "c89a6a", "e8e0d8"][i % 3])
	if id == "baeck": jacke = Color("fbf6ea")
	var c := [jacke, Color(["3f6a3a", "5a4030", "a83a34", "2f4a7a"][i % 4]), Color(["5a3a24", "4a5a78", "fbf6ea", "6a4a34"][(i / 2) % 4])]
	_teil(2, id, x, c[0], c[1], c[2], 0.0, art, ph)
	if art == Art.MUSIK: _teil(2, id + "_ab", x, c[0], c[1], c[2], 0.0, art, ph)
	else:
		_teil(2, id + "_ab", x, c[0], c[1], c[2], 0.0, Art.ARM_AB, ph)
		_teil(2, id + "_auf", x, c[0], c[1], c[2], 0.0, Art.ARM_AUF, ph)

## Kette von a nach b, hoch über dem Boden
func _kette(was: String, a: Vector2, b: Vector2, hoch: float, tief := 1.6) -> void:
	var p := _t.world(a.x, a.y, hoch)
	var q := _t.world(b.x, b.y, hoch)
	var x := Transform3D(Basis(q - p, Vector3.UP, (q - p).cross(Vector3.UP).normalized()), (p + q) * 0.5)
	if was == "lichter":
		_teil(2, "lichter", x.scaled_local(Vector3(1, tief, 1)))
		for i in 12:
			var u := (i + 0.5) / 12.0
			_teil(2, "birne", Transform3D(Basis.IDENTITY, x * Vector3(u - 0.5, -4.0 * u * (1.0 - u) * tief, 0)), Color.WHITE, Color.WHITE, Color.WHITE, 0.0, Art.BLINKT, i * 0.37)
	else: _teil(2, "wimpel", x.scaled_local(Vector3(1, tief, 1)), Color.WHITE, Color.WHITE, Color.WHITE, 0.0, Art.WEHT)

## Das Dorf im Zustand von Kapitel n zeigen (0 grau und still .. 6 großes Käsefest)
func zeige(n: int) -> void:
	n = clampi(n, 0, 6)
	if n == stufe: return
	_alt = stufe if stufe >= 0 else n
	stufe = n
	_welle = 900.0
	_st = [SurfaceTool.new(), SurfaceTool.new(), SurfaceTool.new()]
	_haeuser()
	_platz()
	_strasse()
	_fabrik()
	dreiecke = 0
	for i in 3:
		_netze[i].mesh = _st[i].commit()
		dreiecke += _netze[i].mesh.surface_get_array_index_len(0) / 3
	_st.clear()
	for g in _geher:
		g.multimesh.visible_instance_count = [1, 2, 3, 4, 5, 6, 6][n]
	_uhr = 40.0 if n >= 2 else -5.0

func _haeuser() -> void:
	var m := Maps.cur
	for i in HAEUSER.size():
		var h: Array = HAEUSER[i]
		var typ: String = h[0]
		var x := haus_ort(typ, h[1], h[2], h[3])
		var wohin := 0 if h[1] < 700.0 else 1
		var c := [Color(WAND[m][(i * 5 + i / 6) % 6]), Color(DACH[m][(i * 3 + i / 4) % 4]), Color(LADEN[m][(i + i / 3) % 4])]
		var wach: int = h[4]
		var offen := stufe >= wach
		_teil(wohin, typ, x, c[0], c[1], c[2], wach)
		_teil(wohin, typ + ("_auf" if offen else "_zu"), x, c[0], c[1], c[2], wach)
		if offen and (stufe > wach or h[5] != "" or stufe == 6): _teil(2, typ + "_blum", x)
		if h[5] == "baecker": _rauch[0].position = x * Vector3(3.4, 11.4, -1.0)
		if h[5] != "" and offen: _teil(2, h[5], x, c[0], c[1], Color(["c8372c", "2f7fc4", "3f8a4a"][i % 3]))
	_rauch[0].emitting = stufe >= 1
	_rauch[0].visible = stufe >= 1
	var k := haus_ort("kirche", KIRCHE.x, KIRCHE.y, 0.0)
	_teil(1, "kirche", k, Color(["fff6e2", "eef4ff", "c89a8c", "fff0c4"][m]), Color(["4f8a78", "4f7aa8", "6a3a34", "7a5ad0"][m]), Color.WHITE, 3)
	var r := haus_ort("rathaus", RATHAUS.x, RATHAUS.y, 0.0)
	var rc := [Color(["f2b84a", "f6c890", "c8744c", "f0a8c0"][m]), Color(DACH[m][0]), Color(LADEN[m][1])]
	for teil: String in ["rathaus", "rathaus_auf" if stufe >= 2 else "rathaus_zu"]: _teil(1, teil, r, rc[0], rc[1], rc[2], 2)
	if stufe >= 2:
		_teil(2, "rathaus_blum", r)
		_teil(2, "rathaus_fahne", r, rc[0], rc[1], rc[2], 2, Art.WEHT)
	var mitte := [k * Vector3(0, 10.1, 10.52), r * Vector3(0, 11.4, 5.42)]
	for i in 2:
		var gr := 1.05 if i == 0 else 0.95
		_teil(1, "zeiger_gross", Transform3D(Basis.from_scale(Vector3(gr, gr, 1)), mitte[i]), Color.WHITE, Color.WHITE, Color.WHITE, 0.0, Art.K_MIN + i * 2)
		_teil(1, "zeiger_klein", Transform3D(Basis.from_scale(Vector3(gr, gr, 1)), mitte[i] - Vector3(0, 0, 0.02)), Color.WHITE, Color.WHITE, Color.WHITE, 0.0, Art.K_STD + i * 2)
	var rad := ort(RIESENRAD.x, RIESENRAD.y)
	var nabe := rad * Vector3(0, 11.5, 0)
	_mat.set_shader_parameter("dreh", PackedVector3Array([mitte[0], mitte[1], nabe]))
	if stufe >= 6:
		_teil(1, "rad_fuss", rad)
		_teil(1, "rad", Transform3D(Basis.IDENTITY, nabe), Color.WHITE, Color.WHITE, Color.WHITE, 0.0, Art.RAD)
		for i in 10: _teil(1, "gondel", Transform3D(Basis.IDENTITY, nabe), Color.WHITE, Color.WHITE, Color.WHITE, 0.0, Art.GONDEL, i / 9.5)

func _platz() -> void:
	var b := ort(PLATZ.x, PLATZ.y)
	_teil(0, "brunnen", b)
	if stufe >= 6: _teil(0, "gross", b.translated_local(Vector3(0, 0.6, 0)))
	else: _teil(0, "brunnen_kaese", b, Color.WHITE, Color.WHITE, Color.WHITE, 1)
	if stufe >= 1 and stufe < 6: _teil(2, "brunnen_nass", b, Color.WHITE, Color.WHITE, Color.WHITE, 0, Art.GLATT)
	var tuch := [Color("e0412f"), Color("3b82c4"), Color("e8a72e"), Color("4aa35a")]
	for i in 4: _teil(2, "bude", _bude(i), Color.WHITE, Color.WHITE, tuch[i], 1)
	_teil(0, "pavillon", ort(693, -17, 40), Color.WHITE, Color(LADEN[Maps.cur][1]), Color.WHITE, 3)
	if stufe >= 3:
		var p := ort(693, -17, 40).translated_local(Vector3(0, 0.95, 0))
		for i in 4: _musik(["mann", "frau", "mann", "maus"][i], ["tuba", "quetsche", "trommel", ""][i], p.translated_local(Vector3(-2.0 + i * 1.3, 0, 0.8 - 0.7 * absf(i - 1.5))), i + 3)
		_musik("mann", "alphorn", ort(688, -11.5, 20), 9)
		_teil(0, "maibaum", ort(677, 14.5))
	if stufe >= 5: _teil(0, "zelt", ort(696.5, 19, -34))

func _musik(wer: String, was: String, x: Transform3D, i: int) -> void:
	_mensch(wer, x, i, Art.MUSIK)
	if was != "": _teil(2, was, x, Color.WHITE, Color.WHITE, Color.WHITE, 0, Art.MUSIK, fposmod(i * 0.618, 1.0))

func _strasse() -> void:
	var laub: Array = Maps.m().leaf
	for i in BAEUME.size():
		var a: Array = BAEUME[i]
		var k := 0.95 + 0.4 * fposmod(i * 0.37, 1.0)
		_teil(0 if a[1] < 700 else 1, "tanne" if a[0] == 0 else "laubbaum", ort(a[1], a[2], i * 77.0).scaled_local(Vector3.ONE * k * (1.15 if a[0] == 0 else 0.9)), Color(laub[i % laub.size()]))
	for i in 26:                                   # Tannen am Dorfrand und auf dem Kirchberg
		var side := -1.0 if i % 2 else 1.0
		var j := i / 2
		var p := Vector2(790 + 7 * sin(j * 2.3), side * (4 + j * 7.5)) if j < 7 else Vector2(640 + (j - 7) * 22, side * (61 + 4 * sin(j * 1.9)))
		if side > 0.0 and p.x > 740.0 and p.x < 790.0: p.y += 14.0
		_teil(1, "tanne", ort(p.x, p.y, i * 50.0).scaled_local(Vector3.ONE * (1.3 + 0.5 * fposmod(i * 0.37, 1.0))), Color(laub[i % 2]))
	for i in 14:
		var side := -1.0 if i % 2 else 1.0
		var p: Vector2 = [Vector2(629, 17.6), Vector2(643, 18.4), Vector2(656.5, 18), Vector2(670, 19.5), Vector2(684, 20), Vector2(715, 4.6), Vector2(736, 4.6)][i / 2]
		var x := ort(p.x, p.y * side)
		_teil(2, "laterne", x)
		_teil(2, "laterne_an" if stufe >= 1 + i % 3 else "laterne_aus", x)
	for i in 10:                                   # Zaun hinter den Zuschauern, vorn am Ortseingang
		var side := -1.0 if i % 2 else 1.0
		var j := i / 2
		_teil(2, "zaun", ort(615.5 + j * 2.9, side * (18.2 + j * 0.75), side * 75.0))
	for p: Array in [["bank", 662, -21.3, 84], ["bank", 667, 21.6, -84], ["bank", 700.5, -2 - 22, 20], ["holz", 640, -36.5, 0], ["holz", 654.5, 37, 10], ["holz", 716, -16, 4], ["fass", 670.6, -24.6, 40], ["fass", 642, 24, 0], ["fass", 700, 13.5, 0]]: _teil(2, p[0], ort(p[1], p[2], p[3]))
	if stufe >= 1:
		for i in stufe * 3: _teil(2, "kuebel", ort([632, 632, 647, 646, 661, 661, 675, 675, 689, 688, 702, 702, 720, 720, 733, 733, 745, 745][i], [-22, 22.6, -23.6, 23.4, -24, 24.6, -24, 24.4, -23, 24, -6, 5.2, -4.8, 4.8, -4.8, 4.8, -5.5, 5.5][i], 90 if i < 10 else 0))
	var schild := ort(625, -22.5, 26)
	_teil(0, "schild", schild)
	_teil(2, "schild_0" if stufe < 3 else "schild_1", schild)
	for i in LEUTE.size():
		var l: Array = LEUTE[i]
		if stufe >= l[4]: _mensch(l[0], ort(l[1], l[2], l[3]), i)
	# Wimpel ab Kapitel 2, dazu Lichter ab 5
	var quer := [[2, 681, 8.6], [3, 671, 9.2], [4, 700, 8.0], [5, 664, 9.8]]
	for q: Array in quer:
		if stufe >= q[0]:
			_kette("wimpel", Vector2(q[1], -25.0), Vector2(q[1] + 1.0, 0.0), q[2])
			_kette("wimpel", Vector2(q[1] + 1.0, 0.0), Vector2(q[1], 25.0), q[2])
			for x: float in [-25.0, 0.0, 25.0]:
				if x != 0.0: _teil(2, "laterne", ort(q[1], x).scaled_local(Vector3(0.9, q[2] / 4.4, 0.9)))
	if stufe >= 5:
		for q: Array in [[662, 9.8], [670, 9.6], [678, 9.2]]: _kette("lichter", Vector2(q[0], -25.0), Vector2(q[0] + 6.0, 25.0), q[1], 2.0)
		for side: float in [-1.0, 1.0]: _kette("lichter", Vector2(704, 5.0 * side), Vector2(746, 5.0 * side), 6.0, 1.2)
	if stufe >= 4: _teil(2, "banner_fest" if stufe == 6 else "banner_hopp", ort(701, 0).translated_local(Vector3(0, 7.4, 0)), Color.WHITE, Color.WHITE, Color.WHITE, 0, Art.WEHT)

## Graf Goudas Gummikäse-Werk: jedes Kapitel bröckelt mehr ab
func _fabrik() -> void:
	var x := haus_ort("fab", FABRIK.x, FABRIK.y, FABRIK.z).scaled_local(Vector3.ONE * 1.2)
	var teile := ["fab", "fab_an" if stufe < 3 else "fab_aus", "fab_dach" if stufe < 4 else "fab_dach_loch", "fab_schlot" if stufe < 5 else "fab_schlot_ab"]
	if stufe < 5: teile.append("fab_laib")
	if stufe >= 3: teile.append("fab_bretter")
	if stufe >= 5: teile.append("fab_gruen")
	for t: String in teile: _teil(1, t, x)
	var schief: float = [0.0, 0.0, -7.0, -14.0, -24.0, -58.0, -90.0][stufe]
	if stufe < 6: _teil(1, "fab_schild", x * Transform3D(Basis(Vector3.BACK, deg_to_rad(schief)), Vector3(-2.0 + absf(schief) * 0.02, 9.6 - absf(schief) * 0.075, 7.1)))
	else: _teil(1, "fab_banner", x * Transform3D(Basis.IDENTITY, Vector3(-1, 5.2, 7.3)))
	_rauch[1].position = x * Vector3(13.5, 22.6, -1.0)
	_rauch[1].visible = stufe < 5
	_rauch[1].amount = [16, 14, 11, 7, 3, 1, 1][stufe]
