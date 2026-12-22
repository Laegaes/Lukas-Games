class_name Works
extends Node3D
## Alle Maschinen und Fabrikhallen, jede dort, wo sie laut Bau.items steht, und alles, was sie verbindet. Zeigt nur, was Farm und Empire rechnen.
## Jede Maschine ist ein Netz um den Ursprung (vorn = -z), gleiche teilen es sich. Drehen, Stampfen und Laufen macht shaders/fabrik.gdshader,
## die Laibe liegen in vier MultiMeshes (shaders/laib.gdshader). Pro Bild ändern sich nur Takt, Dichte und Ampel je Gruppe.
## Verbindungen (Schläuche, Hofbänder, Hochbänder) plant wege.gd bei jeder Änderung neu, gebaut wird nur, was sich dabei ändert.

signal sound(id: String)

const NET := 0                 # Gruppen: Fertigungsstraßen, Quark zur Presse, Band zur Rampe, Milch, Rührwerk, Melker, Schauglas, Lager
const RAW := 1
const BAND := 2
const MILK := 3
const STIR := 4
const ROBO := 5
const TANK := 6
const SHELF := 7
const GAP := 1.5               # Meter je Laib
const LOW := 0.9               # Bandhöhe am Boden
const RUTSCHE := 3.2           # vom Förderturm zur Rampe, gerade über den Köpfen
const QUARK := 6.1             # vom Rührwerk zur Presse. Dazwischen (4,2 bis 5,3) kommt das Käseband der Presse
const MILCH := 7.2             # Milchleitung
const HIGH := 8.8              # Hochbänder, über allen Hallendächern
const WRAP := 1024.0
const RAIL := Color("ffd84e")
const FRAME := Color("565266")

const W := Buildings.WOOD
const RED := Buildings.RED
const STEEL := Buildings.STEEL
const CREAM := Buildings.CREAM
const BLUE := Buildings.BLUE
const DARK := Buildings.DARK

const ARTEN := ["robo", "leitung", "senn", "presse", "band", "linien"]
const KUH := Transform3D(Basis.IDENTITY, Vector3(-0.65, 0.08, 0.1))      # hier steht die Kuh im Melkroboter (Blick nach hinten, +z)
const STAPEL := Vector3(1.6, 1.0, -0.3)     # hier landen die Laibe auf der Käserampe (im Maß der Rampe)
## Anschlüsse im Maß der Maschine (x, z)
const SCHLAUCH := Vector2(1.35, -0.75)
const KESSEL_REIN := Vector2(0.45, -0.5)
const QUARK_AB := {"senn": Vector2(1.95, 1.95), "kessel_hand": Vector2(1.2, 1.2)}
const PRESSE := Vector2(0.33, 0.0)
const KAESE_AB := {"presse": Vector2(-1.55, 0.0), "presse_hand": Vector2(-2.6, 0.7)}
## Aufzug oder Auslass je Halle, dort beginnt das Hochband
const AB := {"A": Vector2(11.7, -3.4), "B": Vector2(-10.7, -3.4), "W": Vector2(10.3, -6.9), "O": Vector2(10.3, -11.8), "L": Vector2(0.0, -3.9), "T": Vector2(0.0, -3.4)}
## Was bei Hallen über die Hochbänder ragt: [Mitte, Größe]
const SPITZEN := {"L": [[Vector2(0.0, 1.3), Vector2(25.4, 7.4)]], "W": [[Vector2(-10.0, 6.8), Vector2(2.0, 2.0)], [Vector2(-7.3, 6.8), Vector2(2.0, 2.0)]], "O": [[Vector2(-10.2, 0.0), Vector2(2.0, 2.0)], [Vector2(-10.2, 5.6), Vector2(2.0, 2.0)], [Vector2(-10.2, 11.4), Vector2(2.0, 2.0)]],
	"K": [[Vector2(-6.6, 0.0), Vector2(1.6, 3.0)], [Vector2(6.6, 0.0), Vector2(1.6, 3.0)]]}
## Hier kommt das Band aus dem Dach eines Gebäudes: [x, z] im Maß des Bauplatzes, Dachhöhe auf Stufe 1 bis 10 (an den echten Netzen gemessen)
const DOCKS := {
	"stall": [0.0, 0.0, [9.1, 10.0, 10.9, 11.9, 12.8, 13.7, 14.7, 15.6, 16.5, 17.4]], "molkerei": [1.0, -1.0, [5.1, 5.4, 5.8, 6.1, 6.4, 6.8, 7.2, 7.5, 7.9, 8.2]],
	"windrad": [0.0, 0.0, [16.0]], "fahrschule": [0.0, 2.0, [5.5, 5.8, 6.2, 6.5, 6.9, 7.3, 7.6, 7.9, 8.3, 8.7]], "keller": [2.0, 2.0, [5.5, 5.6, 4.9, 5.0, 5.0, 5.1, 4.3, 4.3, 4.3, 4.3]],
	"seilbahn": [0.0, -3.0, [9.3, 9.6, 10.0]], "fabrik": [-1.0, 0.0, [9.0, 9.5, 10.0]], "boerse": [0.0, 0.0, [11.2]], "wellness": [15.0, 5.0, [5.1, 5.1, 8.7, 8.7, 12.4]],
	"bahnhof": [0.0, 3.0, [9.7, 10.1]], "labor": [0.0, 2.0, [12.8]], "roboter": [0.0, 4.0, [8.3, 8.6, 8.9, 9.3, 12.9]], "tempel": [0.0, 1.0, [4.9, 6.5, 6.7, 8.3, 8.4, 10.0]], "rakete": [-10.0, -11.0, [4.1]]}

static var _mat: ShaderMaterial
static var _loaf_mat: ShaderMaterial
static var _netze := {}                # Name -> fertiges Netz einer Maschine samt Laiben, Kästen und Schildern
static var _laibe := {}
static var _stufen_von := {}           # Modell -> [fein, mittel, grob]

var track: Track
var _mods := {}                # Name -> {key, node, lage, teile: {loafs, ...}, buf, neu}
var _loaves: MultiMeshInstance3D
var _crates: MultiMeshInstance3D
var _loaves2: MultiMeshInstance3D      # dasselbe für den hinteren Teil des Geländes
var _crates2: MultiMeshInstance3D
const MIDDLE := 44.0                   # z, ab dem hinten anfängt
var _dust: CPUParticles3D
var _signs := {}               # Wartende Mäuse: Name -> Label3D
var _ph := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _dens := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _alarm := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])
var _want := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])      # Zieldichte
var _vel := PackedFloat32Array([0, 0, 0, 0, 0, 0, 0, 0])       # Plätze pro Sekunde
var _check := 0.0
var _t := 0.0
var _milk0 := 0.0
var _stock0 := 0.0
var _hand := 0.0               # von Hand Gemachtes hält die Bänder kurz in Gang
var _squeeze := 0.0
var _first := true
var _rev := -1
var _stufen := 0
var _news := {}                # seit dem letzten parade() gebaut
var _walks: Array = []         # [Körper, Richtung, Gruppe, Modul]: wer aufs Band hüpft, fährt mit

# --- Baukasten ---------------------------------------------------------------

## Buildings.Kit mit Bewegung und besonderen Flächen
class K:
	extends Buildings.Kit
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cu := PackedColorArray()
	var loafs: Array = []          # [Lage, Platz, Lücke, Gruppe, Aussehen]
	var boxes: Array = []          # [x, y, z, w, h, d, (Richtung, Gruppe)]
	var signs: Array = []
	var weit := PackedVector3Array()          # noch gröber als far: ab etwa 80 Metern nur noch die großen Teile

	func _tris(base: int, m: Array, b_: Basis) -> void:
		super(base, m, b_)
		if (b_ * (m[6] as Vector3)).length() > 1.8: weit.append_array(Transform3D(Basis.IDENTITY, Vector3(base, base, base)) * (m[5] as PackedVector3Array))

	func _pad() -> void:
		var d := v.size() - uv.size()
		if d <= 0: return
		var z := PackedVector2Array()
		z.resize(d)
		z.fill(Vector2.ZERO)
		uv.append_array(z)
		uv2.append_array(z)
		var f := PackedColorArray()
		f.resize(d)
		f.fill(Color(0, 0, 0, 0))
		cu.append_array(f)

	## Alles ab from bekommt denselben Wert (viel schneller als Ecke für Ecke)
	func _same2(a: PackedVector2Array, from: int, x: Vector2) -> void:
		var n_ := a.size() - from
		a.resize(from)
		var z := PackedVector2Array()
		z.resize(n_)
		z.fill(x)
		a.append_array(z)

	func _same4(from: int, x: Color) -> void:
		var z := PackedColorArray()
		z.resize(cu.size() - from)
		z.fill(x)
		cu.resize(from)
		cu.append_array(z)

	func now() -> int:
		_pad()
		return v.size()

	## Alles seit from bewegt sich: 1 stampfen, 2-4 drehen x/y/z, 5 schwenken, 6 Aufzug, 7 hüpfen, 8 Dampf, 9 pumpen
	func move(from: int, kind: int, a: float, pv: Vector3, g: int) -> void:
		_pad()
		_same2(uv2, from, Vector2(kind, a))
		_same4(from, Color(pv.x, pv.y, pv.z, g))

	## Fläche seit from: 3 Ampel, 5 Lauflicht (x = Versatz), 6 wird auf Stufe 20 golden
	func skin(from: int, m: int, g := 0, x := 0.0) -> void:
		_pad()
		_same2(uv, from, Vector2(m, x))
		_same4(from, Color(0, 0, 0, g))

	func quad(a: Vector3, b_: Vector3, c_: Vector3, d: Vector3, nrm: Vector3, m: int, y0: float, y1: float, g: int) -> void:
		_pad()
		var k := v.size()
		v.append_array([a, b_, c_, d])
		for j in 4:
			n.append(nrm)
			c.append(Color.WHITE)
			uv.append(Vector2(m, y0 if j < 2 else y1))
			uv2.append(Vector2.ZERO)
			cu.append(Color(0, 0, 0, g))
		i.append_array([k, k + 1, k + 2, k + 2, k + 1, k + 3])

	func lamp(x: float, y: float, z: float, g: int, r := 0.22) -> void:
		at("ampel", x, y, z, Vector3.ONE * r * 4.2)
		var f := now()
		s(x, y, z, r, Color.WHITE, Vector3.ONE, 8)
		skin(f, 3, g)

	func mouse(x: float, y: float, z: float, yaw: float, hat: Color, k_ := 1.0) -> void:
		tier("maus_klein", ["maus", "vorn", "latz", "helm"], Transform3D(Basis(Vector3.UP, yaw + PI).scaled(Vector3.ONE * k_ * 0.9), Vector3(x, y, z)), hat)

	func tier(datei: String, teile: Array, t: Transform3D, hut := Color.WHITE) -> void:
		for id: String in teile: modell(Tiere.roh(datei).netze[id], t, hut if id == "helm" else Color.WHITE)

	## Fertiges Modell (Blender) samt seinen gröberen Stufen übernehmen
	func modell(m: Mesh, t: Transform3D, hut := Color.WHITE) -> void:
		var a := m.surface_get_arrays(0)
		var base := v.size()
		v.append_array(t * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		n.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		c.append_array(a[Mesh.ARRAY_COLOR] if hut == Color.WHITE else Tiere.getoent(a[Mesh.ARRAY_COLOR], hut))
		if not Works._stufen_von.has(m): Works._stufen_von[m] = Works._grob(m, a[Mesh.ARRAY_INDEX])
		var o := Transform3D(Basis.IDENTITY, Vector3(base, base, base))
		var st: Array = Works._stufen_von[m]
		tri.append_array(o * (st[0] as PackedVector3Array))
		mid.append_array(o * (st[1] as PackedVector3Array))
		far.append_array(o * (st[2] as PackedVector3Array))

	func mesh(m: Material) -> ArrayMesh:
		_pad()
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = index()
		a[Mesh.ARRAY_TEX_UV] = uv
		a[Mesh.ARRAY_TEX_UV2] = uv2
		a[Mesh.ARRAY_CUSTOM0] = cu.to_byte_array().to_float32_array()
		var out := ArrayMesh.new()
		var l := {}                        # im Gewimmel der Fabrik darf es früher gröber werden als bei den Gebäuden
		var s_ := lods()
		for e: float in s_: l[e * 0.5] = s_[e]
		if weit.size() > 0 and weit.size() < far.size() * 0.9: l[0.15] = index(weit)
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], l, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		out.surface_set_material(0, m)
		return out

# --- Anlegen und Abgleichen ----------------------------------------------------

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF

static func _stoffe() -> void:
	if _mat: return
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/fabrik.gdshader")
	_loaf_mat = ShaderMaterial.new()
	_loaf_mat.shader = load("res://shaders/laib.gdshader")

func setup(t: Track) -> void:
	track = t
	_stoffe()
	_loaves = _multi("bandlaib", self)
	_loaves2 = _multi("bandlaib", self)
	_crates = _multi("bandkiste", self)
	_crates2 = _multi("bandkiste", self)
	_dust = CPUParticles3D.new()
	_dust.mesh = Buildings.puff()
	_dust.emitting = false
	_dust.one_shot = true
	_dust.explosiveness = 0.9
	_dust.amount = 26
	_dust.lifetime = 1.1
	_dust.direction = Vector3.UP
	_dust.spread = 80.0
	_dust.initial_velocity_min = 2.0
	_dust.initial_velocity_max = 6.0
	_dust.gravity = Vector3(0, -3, 0)
	_dust.scale_amount_min = 0.3
	_dust.scale_amount_max = 0.8
	_dust.color = Color("ecd9b4")
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dust)
	for id: String in ["milch", "stau"]:
		var b := _label({"text": "", "pos": Vector3.ZERO, "h": 0.36, "col": Color("ffffff")}, self)
		b.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		b.outline_size = 18
		b.no_depth_test = true
		b.render_priority = 2
		b.outline_render_priority = 1
		b.outline_modulate = Color("5a1a20")
		b.visible = false
		b.visibility_range_begin = 8.0          # aus der Nähe läge die Schrift quer über dem Bild
		_signs[id] = b
	_milk0 = Farm.milk
	_stock0 = Farm.stock
	refresh()
	_first = false

static func _multi(id: String, p: Node3D) -> MultiMeshInstance3D:
	if not _laibe.has(id):
		var k := Buildings.Kit.new()
		k.at(id, 0, 0, 0)
		var near := k.tri.size()
		k.at(id + "_fern", 0, 0, 0)              # im selben Netz: von weitem gilt nur dieses Stück
		k.mid = k.tri.slice(near)
		k.far = k.mid
		k.tri.resize(near)
		var m := k.done()
		m.surface_set_material(0, _loaf_mat)
		_laibe[id] = m
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _laibe[id]
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.add_child(mi)
	return mi

## Welche Bauart einer Maschine zu einem Eintrag gehört
static func _bauart(k: String, form := "", n := 1) -> String:
	return "senn%d" % clampi(n, 1, 6) if k == "senn" else form if k == "linien" else k

static func _name(i: Dictionary) -> String: return i.k if Bau.slots(i.k) == 1 else "%s%d" % [i.k, i.uid]

func _stand() -> int: return [ARTEN.map(Farm.level), Empire.lv].hash()

func boden(p: Vector2) -> float: return track.height(-p.y, p.x - Track.cx(-p.y))

## Lage samt Bodenhöhe: am Hang gilt die tiefste Ecke, dann schwebt nichts
func lage(i: Dictionary) -> Transform3D:
	var t := _wende(i)
	for p in Bau.corners(Bau.size(i.k, i.get("s", "")), i.x, i.z, i.r): t.origin.y = minf(t.origin.y, boden(p))
	return t

## Gleicht alles mit Bau.items ab: Verschobenes rückt nur, neu gebaut wird, was sich verändert hat
func refresh() -> void:
	Bau.sync()
	_rev = Bau.rev
	_stufen = _stand()
	var want := {}                             # Name -> [Bauart oder Prüfsumme, Lage, Plan der Verbindung]
	for i in Bau.items:
		if i.k in ARTEN: want[_name(i)] = [_bauart(i.k, i.get("s", ""), i.n), lage(i), null]
	_plan(want)
	var hit := false
	for id: String in _mods.keys():
		if want.has(id) and _mods[id].key == want[id][0]: continue
		(_mods[id].node as Node).queue_free()
		_walks = _walks.filter(func(x: Array) -> bool: return x[3] != id)
		if not want.has(id): _mods.erase(id)
		hit = true
	for id: String in want:
		var w: Array = want[id]
		if _mods.has(id) and _mods[id].key == w[0]:
			if _mods[id].lage == w[1]: continue
			_mods[id].lage = w[1]
			_mods[id].node.position = w[1].origin
			_mods[id].node.basis = w[1].basis * Basis.from_scale(_mods[id].node.scale)
			_mods[id].buf = _puffer(_mods[id])
			hit = true
			continue
		_make(id, w)
		hit = true
		if not _first and w[2] == null:
			_news[id] = 1
			_pop(id)
	for i in Bau.items:                       # was der Bauhammer hochhebt, ist samt seinen Laiben so lange weg
		var m: Dictionary = _mods.get(_name(i), {})
		if not i.k in ARTEN or m.is_empty() or m.node.visible == (i.uid != Bau.lifted): continue
		m.node.visible = i.uid != Bau.lifted
		m.buf = _puffer(m) if m.node.visible else [PackedFloat32Array(), PackedFloat32Array()]
		hit = true
	_mat.set_shader_parameter("gold", 1.0 if Farm.level("linien") >= 20 else 0.0)
	_schild("milch", "senn", Vector3(0, 4.9, 0))
	_schild("stau", "band", Vector3(0, 3.0, -2.4))
	if hit: _fill()

func _schild(id: String, k: String, p: Vector3) -> void:
	var i := Bau.first(k)
	if i.is_empty(): _signs[id].remove_meta("da")
	else:
		_signs[id].set_meta("da", 1)
		_signs[id].position = Bau.xf(i) * p

## Nach dem Shop aufrufen: Was drinnen gekauft wurde, ploppt noch einmal vor aller Augen hoch
func parade() -> void:
	for id: String in _news:
		if _mods.has(id): _pop(id)
	_news.clear()

## Gröbere Dreiecke, die der Import schon berechnet hat: bis 10 cm und bis 35 cm Abweichung
static func _grob(m: Mesh, alle: PackedInt32Array) -> Array:
	var out := [Buildings._tri(alle)]
	out.append_array([out[0], out[0]])
	var f := RenderingServer.mesh_get_surface(m.get_rid(), 0)
	for l: Dictionary in f.get("lods", []):
		var ix := PackedInt32Array()
		var raw: PackedByteArray = l.index_data
		if f.vertex_count <= 65535:
			for q in raw.size() / 2: ix.append(raw.decode_u16(q * 2))
		else: ix = raw.to_int32_array()
		if l.edge_length < 0.1: out[1] = Buildings._tri(ix)
		if l.edge_length < 0.35: out[2] = Buildings._tri(ix)
	return out

## Eine Maschine, einmal gebaut und dann immer wieder verwendet
static func _teil(art: String) -> Dictionary:
	if not _netze.has(art):
		var k := K.new()
		match art:
			"robo": _robo(k)
			"leitung": _leitung(k)
			"presse": _presse(k)
			"band": _band(k)
			"A": _werk(k, art, 25.6, -2.6, 4.3, [-0.5, 2.6], 5.6, RED)
			"B": _werk(k, art, 23.6, -2.6, 4.3, [-0.5, 2.6], 5.6, BLUE)
			"W": _werk(k, art, 22.6, -6.0, 7.8, [-4.2, 0.0, 4.2], 6.2, Color("3f7a8c"))
			"O": _werk(k, art, 22.6, -10.9, 12.8, [-8.4, -2.8, 2.8, 8.4], 6.2, Color("8e5ad0"))
			"T": _turm(k)
			"L": _lager(k)
			"K": _krone(k)
			_: _senn(k, int(art.right(1)))
		_netze[art] = _fertig(k)
	return _netze[art]

static func _fertig(k: K) -> Dictionary:
	var box := AABB(k.v[0], Vector3.ZERO)
	for j in range(0, k.v.size(), 24): box = box.expand(k.v[j])
	return {"mesh": k.mesh(_mat), "loafs": k.loafs, "boxes": k.boxes, "signs": k.signs, "box": box.grow(1.0)}

## Vorschau für den Bauhammer: das Ding für sich, Mitte im Ursprung, vorn = -z, ohne Kollision
static func bild(k: String, form := "") -> Node3D:
	_stoffe()
	var t := _teil(_bauart(k, form if form != "" else "A"))
	var mi := MeshInstance3D.new()
	mi.mesh = t.mesh
	for s: Dictionary in t.signs: _label(s, mi)
	var b := _puffer({"loafs": t.loafs, "lage": Transform3D.IDENTITY})
	for j in 2:
		if b[j].is_empty(): continue
		var mm := _multi(["bandlaib", "bandkiste"][j], mi)
		mm.multimesh.instance_count = b[j].size() / 16
		mm.multimesh.buffer = b[j]
		mm.multimesh.custom_aabb = t.box
	return mi

func _make(id: String, w: Array) -> void:
	var t: Dictionary
	if w[2] == null: t = _teil(w[0])
	else:
		var k := K.new()
		if id == "rohre": _rohre(k, w[2])
		elif id == "hofband": _hofband(k, w[2])
		else: _netz(k, w[2])
		t = _fertig(k)
	var node := MeshInstance3D.new()
	node.mesh = t.mesh
	node.transform = w[1]
	add_child(node)
	for s: Dictionary in t.signs: _label(s, node)
	if t.boxes.size(): _bodies(node, t.boxes, id)
	_mods[id] = {"key": w[0], "node": node, "lage": w[1], "loafs": t.loafs, "box": t.box}
	_mods[id].buf = _puffer(_mods[id])

static func _label(s: Dictionary, p: Node3D) -> Label3D:
	var l := Label3D.new()
	l.text = s.text
	l.font_size = 64
	l.pixel_size = s.h / 58.0
	l.modulate = s.col
	l.outline_size = 0
	l.double_sided = false
	l.position = s.pos
	l.rotation.y = s.get("yaw", PI)
	l.visibility_range_end = 80.0
	p.add_child(l)
	return l

func _bodies(p: Node3D, boxes: Array, id: String) -> void:
	var still: StaticBody3D
	for x: Array in boxes:
		var b := still
		if b == null or x.size() > 6:
			b = StaticBody3D.new()
			b.collision_layer = EmpireView.LAYER
			b.collision_mask = 0
			p.add_child(b)
			if x.size() > 6: _walks.append([b, x[6], x[7], id])
			else: still = b
		var cs := CollisionShape3D.new()
		var sh := BoxShape3D.new()
		sh.size = Vector3(x[3], x[4], x[5])
		cs.shape = sh
		cs.position = Vector3(x[0], x[1] + x[4] * 0.5, x[2])
		b.add_child(cs)

## Laibe und Kisten eines Moduls in Weltkoordinaten, fertig für die MultiMeshes: [Laibe, Kisten]
static func _puffer(m: Dictionary) -> Array:
	var out := [PackedFloat32Array(), PackedFloat32Array()]
	var lg: Transform3D = m.lage
	var off := absi(int(lg.origin.x * 7.0 + lg.origin.z * 13.0)) % 900      # gleiche Hallen, andere Laibe
	for l: Array in m.loafs:
		var t: Transform3D = lg * (l[0] as Transform3D)
		var b := t.basis
		(out[1] if l[4] == 2 else out[0]).append_array([b.x.x, b.y.x, b.z.x, t.origin.x, b.x.y, b.y.y, b.z.y, t.origin.y, b.x.z, b.y.z, b.z.z, t.origin.z, l[1] + off, l[2], l[3], l[4]])
	return out

## Alle Laibe aller Module in die vier MultiMeshes schreiben
func _fill() -> void:
	for part: Array in [[_loaves, 0, false], [_loaves2, 0, true], [_crates, 1, false], [_crates2, 1, true]]:
		var buf := PackedFloat32Array()
		var box := AABB()
		for id: String in _mods:
			var m: Dictionary = _mods[id]
			var b: AABB = m.lage * (m.box as AABB)
			if m.buf[part[1]].is_empty() or (b.get_center().z >= MIDDLE) != part[2]: continue
			box = b if buf.is_empty() else box.merge(b)
			buf.append_array(m.buf[part[1]])
		var mm: MultiMesh = part[0].multimesh
		mm.instance_count = buf.size() / 16
		part[0].visible = buf.size() > 0
		if buf.size(): mm.buffer = buf
		mm.custom_aabb = box

func _pop(id: String) -> void:
	var n: Node3D = _mods[id].node
	var box: AABB = _mods[id].box
	var at: Transform3D = _mods[id].lage
	n.scale = Vector3(1, 0.05, 1)
	n.create_tween().tween_property(n, "scale:y", 1.0, 1.0).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_dust.transform = at * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0))
	_dust.emission_box_extents = Vector3(minf(box.size.x * 0.5, 14.0), 0.3, minf(box.size.z * 0.5, 14.0))
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var near := smoothstep(2.0, 12.0, cam.global_position.distance_to(at.origin)) if cam else 1.0
	_dust.scale_amount_min = lerpf(0.08, 0.3, near)      # dicht vor der Kamera nur feiner Staub
	_dust.scale_amount_max = lerpf(0.2, 0.8, near)
	_dust.restart()
	sound.emit("klopf")
	sound.emit("thud")

# --- Verbindungen planen ----------------------------------------------------------

## Der Wendelturm ist vorn und hinten gleich: steht vor seinem Ausgang etwas, schaut er nach hinten
static func _wende(i: Dictionary) -> Transform3D:
	var t := Bau.xf(i)
	if i.get("s", "") != "T": return t
	var v := t * Vector3(0, 0, AB.T.y - 1.0)
	var h := t * Vector3(0, 0, 1.0 - AB.T.y)
	return t * Transform3D(Basis.FLIP_X * Basis.FLIP_Z, Vector3.ZERO) if not Bau.free_at(v.x, v.z) and Bau.free_at(h.x, h.z) else t

static func _an(i: Dictionary, p: Vector2) -> Vector2:
	var w := _wende(i) * Vector3(p.x, 0, p.y)
	return Vector2(snappedf(w.x, 0.01), snappedf(w.z, 0.01))

## Wer hängt an wem, damit die Leitungen zusammen kurz sind: [[Kind, Vater], ...], Nummer 0 ist die Wurzel
static func _baum(p: Array) -> Array:
	var out := []
	var drin := [0]
	while drin.size() < p.size():
		var best := [INF, 0, 0]
		for a in p.size():
			if a in drin: continue
			for b: int in drin:
				var d: Vector2 = (p[a] - p[b]).abs()
				if d.x + d.y < best[0]: best = [d.x + d.y, a, b]
		out.append([best[1], best[2]])
		drin.append(best[1])
	return out

static func _in3d(weg: PackedVector2Array, y: float) -> Array:
	var o := []
	for p in weg: o.append(Vector3(p.x, y, p.y))
	return o

## Vorn und hinten kürzen. Leer, wenn nichts übrig bleibt
static func _stutzen(weg: PackedVector2Array, vorn: float, hinten: float) -> PackedVector2Array:
	var w := weg.duplicate()
	for seite in 2:
		var ab := [vorn, hinten][seite] as float
		while w.size() > 1:
			var l := w[0].distance_to(w[1])
			if l > ab + 0.3:
				w[0] = w[0].move_toward(w[1], ab)
				break
			ab = maxf(ab - l, 0.0)
			w.remove_at(0)
		w.reverse()
	return w if w.size() > 1 else PackedVector2Array()

func _fuesse_am_boden(b: Array) -> Array: return b.map(func(x: Array) -> Array: return [Vector3(x[0].x, boden(x[0]), x[0].y), Vector3(x[1].x, 0, x[1].y)])

func _plan(want: Dictionary) -> void:
	var wege := Wege.new()
	var tank := Bau.first("leitung")
	var senn := Bau.all("senn")
	var kessel := senn + [Bau.first("kessel_hand")]
	if tank.size():
		var d := {"schlauch": [], "luft": [], "beine": []}
		var wer := [tank] + Bau.all("robo")
		var p := wer.map(func(i: Dictionary) -> Vector2: return _an(i, SCHLAUCH if i.k == "robo" else Vector2.ZERO))
		for e: Array in _baum(p):
			var weg := wege.hof(p[e[0]], p[e[1]], 0.2, [wer[e[0]].uid, wer[e[1]].uid], 0.3)
			var pts := [Vector3(weg[0].x, boden(weg[0]) + 0.5, weg[0].y)]
			var u := 0.0
			for j in weg.size() - 1:
				var len_ := weg[j].distance_to(weg[j + 1])
				var n := maxi(ceili(len_ / 3.0), 1)
				for q in n:
					var m := weg[j].lerp(weg[j + 1], float(q) / n) + (weg[j + 1] - weg[j]).orthogonal().normalized() * sin(u + q * 1.7) * 0.12 * signf(q)
					pts.append(Vector3(m.x, boden(m) + 0.17, m.y))
				u += len_
			pts.append(Vector3(weg[-1].x, boden(weg[-1]) + 0.17, weg[-1].y))
			d.schlauch.append(pts)
		wer = [tank] + kessel
		p = wer.map(func(i: Dictionary) -> Vector2: return _an(i, KESSEL_REIN if i.k != "leitung" else Vector2.ZERO))
		var hoehe := {0: MILCH}
		for e: Array in _baum(p):
			var y: float = MILCH + 0.05 * hoehe.size()
			var weg := wege.hof(p[e[1]], p[e[0]], y, [wer[e[0]].uid, wer[e[1]].uid], 0.5)
			var vor := weg[0].move_toward(weg[1], minf(0.8, weg[0].distance_to(weg[1]) * 0.4))
			var pts := [Vector3(p[e[1]].x, 4.7, p[e[1]].y)] if e[1] == 0 else []
			pts.append_array([Vector3(weg[0].x, hoehe[e[1]] - 0.8, weg[0].y), Vector3(vor.x, y, vor.y)])
			for j in range(1, weg.size() - 1): pts.append(Vector3(weg[j].x, y, weg[j].y))
			var ab := weg[-1].move_toward(weg[-2], minf(0.8, weg[-1].distance_to(weg[-2]) * 0.4))
			pts.append_array([Vector3(ab.x, y, ab.y), Vector3(weg[-1].x, y - 0.8, weg[-1].y), Vector3(weg[-1].x, 2.0 + lage(wer[e[0]]).origin.y, weg[-1].y)])
			d.luft.append(pts)
			for b: Array in _fuesse_am_boden(wege.beine(weg, 7.0, 0.2, 2.0, 2.0)): d.beine.append([b[0], y])
			hoehe[e[0]] = y
		want.rohre = [d.hash(), Transform3D.IDENTITY, d]
	var presse := Bau.first("presse")
	var turm := Bau.first("band")
	var h := {"band": [], "lift": [], "beine": [], "rutsche": []}      # band: [Punkte, Gruppe, Breite, Farbe, Aussehen]
	if presse.size():
		var wer := [presse] + (senn if senn.size() else kessel)
		var p := wer.map(func(i: Dictionary) -> Vector2: return _an(i, QUARK_AB[i.k] if i.k != "presse" else PRESSE))
		for e: Array in _baum(p):
			var y: float = QUARK + 0.05 * h.lift.size()
			var weg := wege.hof(p[e[0]], p[e[1]], y, [wer[e[0]].uid, wer[e[1]].uid])
			h.lift.append([p[e[0]], boden(p[e[0]]), y, RAW, Color("d8803a"), true])
			var kurz := _stutzen(weg, 0.55, 0.45)
			if kurz.is_empty(): continue
			h.band.append([_in3d(kurz, y), RAW, 1.05, CREAM, 0])
			for b: Array in _fuesse_am_boden(wege.beine(weg, 7.0, 0.5, 1.6, 2.4)): h.beine.append(b + [y, 1.05, CREAM])
		h.rutsche.append(p[0])
	if turm.size():
		var mitte := _an(turm, Vector2.ZERO)
		var quelle := presse if presse.size() else Bau.first("presse_hand")
		var a := _an(quelle, KAESE_AB[quelle.k])
		var weg := wege.hof(a, mitte, 4.8, [quelle.uid, turm.uid])
		var kurz := _stutzen(weg, 0.55, 1.35)
		var y := 4.2
		if kurz.size():                                       # genau so hoch, dass die Laibe auf die Wendelrutsche gleiten
			var rein := Bau.xf(turm).affine_inverse() * Vector3(kurz[-1].x, 0, kurz[-1].y)
			y = RUTSCHE + _wendel_hoch(atan2(rein.z, rein.x), 0.85) + 0.12
			h.band.append([_in3d(kurz, y), BAND, 1.05, RAIL, 1])
			for b: Array in _fuesse_am_boden(wege.beine(weg, 6.0, 0.5, 1.6, 2.6)): h.beine.append(b + [y, 1.05, RAIL])
		h.lift.append([a, boden(a), y, BAND, RAIL, false])
		var rampe := Bau.first("rampe")
		var ende := Vector2(STAPEL.x, STAPEL.z)
		var wahl := []
		var raus := _an(turm, Vector2(0, -3.1))
		for r: Vector2 in [Vector2.DOWN, Vector2.RIGHT]:       # von hinten oder von rechts, nie quer über die Bahn der Käse
			var oben := _an(rampe, ende + r * 4.6)
			var w := wege.hof(raus, oben, RUTSCHE, [rampe.uid])
			var c := Wege.laenge(w) + 60.0 * Wege.im_weg(wege.alle, oben, _an(rampe, ende + r * 1.5), 2.2, [rampe.uid], 0.7)
			for j in w.size() - 1: c += 60.0 * (Wege.im_weg(wege.alle, w[j], w[j + 1], RUTSCHE, [rampe.uid], 0.7) + 2 * int(Wege.im_hang(w[j], w[j + 1])))
			wahl.append([c, w])
		var nimm: PackedVector2Array = wahl[0][1] if wahl[0][0] <= wahl[1][0] else wahl[1][1]
		var los := _an(turm, Vector2(0, -1.4))
		var voll := Wege.sauber(PackedVector2Array([los]) + nimm)
		var pts := _in3d(voll, RUTSCHE)
		var s := lage(rampe) * STAPEL
		pts.append(s)
		h.band.append([pts, BAND, 1.05, RAIL, 1])
		for b: Array in _fuesse_am_boden(wege.beine(voll, 6.0, 0.5, 2.2, 0.3)): h.beine.append(b + [RUTSCHE, 1.05, RAIL])
		h.ende = s
	if h.band.size() or h.lift.size(): want.hofband = [h.hash(), Transform3D.IDENTITY, h]
	if turm.is_empty(): return
	var ziele := {}
	for i in Bau.all("linien"):
		if AB.has(i.s): ziele[i.uid] = [_an(i, AB[i.s]), i.uid]
	var mitte := _an(turm, Vector2.ZERO)
	var netz := wege.netz(mitte, turm.uid, ziele)
	var teile := {}
	var dazu := func(weg: PackedVector2Array, e: Dictionary) -> void:
		var id := "netz2" if (weg[0].y + weg[-1].y) * 0.5 > MIDDLE else "netz1"
		if not teile.has(id): teile[id] = []
		teile[id].append(e)
	for uid: int in netz:
		var i := Bau.by(uid)
		var weg: PackedVector2Array = netz[uid]
		var innen := weg[-1].distance_to(mitte) < 0.1
		var kurz := _stutzen(weg, 0.0 if i.s == "T" else 0.85, 1.15 if innen else 0.5)
		if kurz.is_empty(): continue
		dazu.call(kurz, {"pts": _in3d(kurz, HIGH), "col": [RAIL, Color("ff8a4a"), Color("5ac8d8"), Color("c890ff"), Color("ff5c8a"), Color("58d878")][uid % 6], "look": 1 if i.s in ["T", "L"] else 2, "w": 1.3,
			"weiche": null if innen else weg[-1], "beine": _fuesse_am_boden(wege.beine(kurz, 8.0, 0.6, 1.2, 1.0))})
	if Farm.level("linien") >= 3 and netz.size():
		for i in Bau.items:
			if not DOCKS.has(i.k): continue
			var k: Array = DOCKS[i.k]
			var dach: float = k[2][mini(i.n, k[2].size()) - 1]
			var weg := wege.andocken(_an(i, Vector2(k[0], k[1])), i.uid)
			if weg.is_empty(): continue
			var col: Color = [RED, BLUE, Color("58b868")][i.n % 3]
			var hinten := 1.15 if weg[-1].distance_to(mitte) < 0.1 else 0.5
			var steigt := HIGH - dach if dach < HIGH + 0.7 else 0.0      # niedriges Haus: das Band steigt aus einer Luke im Dach
			var steil := steigt > 0.0 and weg[0].distance_to(weg[1]) < steigt * 1.3 + hinten      # zu nah am Netz: dann ein Aufzug auf dem Dach
			var kurz := _stutzen(weg, 0.55 if steil else 0.0, hinten)
			if kurz.is_empty() and not steil: continue
			var pts := _in3d(kurz, HIGH)
			if steigt > 0.0 and not steil:
				var l := kurz[0].distance_to(kurz[1])
				var d := minf((steigt + 0.3) * 1.7, l)
				pts[0].y = dach + 0.1
				if d < l - 1.0: pts.insert(1, pts[1].move_toward(Vector3(kurz[0].x, HIGH, kurz[0].y), l - d))
			dazu.call(weg, {"pts": pts, "col": col, "look": 1, "w": 1.1, "luke": steigt > 0.0 and not steil, "lift": [weg[0], dach - 0.3] if steil else [],
				"beine": _fuesse_am_boden(wege.beine(kurz, 8.0, 0.6, 1.2, 1.0))})
	for id: String in teile: want[id] = [teile[id].hash(), Transform3D.IDENTITY, teile[id]]

# --- Takt ------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED: set_process(is_visible_in_tree())

## Was die Fabrik gerade wirklich schafft, in Käse pro Sekunde
static func made() -> float:
	return minf(Farm.cook_rate(), Farm.milk_rate() / Farm.MILK) if starved() else Farm.cook_rate()

static func starved() -> bool:
	return Farm.has("senn") and Farm.milk < Farm.MILK * 0.5 and Farm.cook_rate() * Farm.MILK > (Farm.milk_rate() if Farm.has("leitung") else 0.0)

static func jammed() -> bool:              # der Käse kommt schneller an der Rampe an, als ihn jemand wegfährt
	return Farm.has("band") and Farm.stock > Farm.load_max() * 4.0 and Farm.cook_rate() > Farm.ship_rate() * 1.05

func _measure() -> void:
	var r := made() if Farm.has("leitung") or Farm.milk >= Farm.MILK else 0.0
	var dry := starved()
	var jam := jammed()
	var hand := _hand if not Farm.has("senn") else 0.0
	var v := clampf(0.9 + 0.55 * log(1.0 + r) / log(10.0), 0.9, 3.0)       # wenig Käse: jeder Laib einzeln, viel: volle, schnelle Bänder
	var on := r > 0.0001 or hand > 0.0
	_flow(NET, v if on else 0.0, maxf(r / v, 0.12 if r > 0.0 else 0.0) if r > 0.0 else (0.5 if hand > 0.0 else _want[NET]))
	_flow(RAW, _vel[NET], _want[NET])
	_flow(BAND, _vel[NET], _want[NET])
	_flow(STIR, (0.35 + 0.12 * v) if Farm.has("senn") and not dry else 0.06 if r > 0.0 else 0.0, 1.0)
	_alarm[RAW] = 1.0 if dry else 0.0
	_alarm[STIR] = _alarm[RAW]
	_alarm[NET] = _alarm[RAW]
	if dry:                                # Bänder schleichen, dazwischen bleiben die Laibe liegen
		_vel[NET] *= 0.45
		_vel[RAW] = _vel[NET]
	_alarm[BAND] = 1.0 if jam else 0.0
	if jam: _want[BAND] = 1.0
	var m := Farm.milk_rate()
	_flow(ROBO, clampf(0.45 + 0.1 * log(1.0 + m), 0.0, 1.6) if m > 0.0 else 0.0, 1.0)
	_flow(MILK, clampf(0.7 + 0.2 * log(1.0 + m), 0.0, 2.5) if m > 0.0 or _squeeze > 0.0 else 0.0, 1.0 if m > 0.0 or _squeeze > 0.0 else 0.0)
	var full := log(1.0 + Farm.milk) / log(1.0 + Farm.batch() * Farm.MILK * 40.0) if Farm.has("leitung") else Farm.can / maxf(Farm.pail_max() * 3.0, 0.1)
	_want[TANK] = clampf(full, 0.0, 1.0)
	_want[SHELF] = clampf(log(1.0 + Farm.stock) / log(1.0 + Farm.load_max() * 200.0), 0.15, 1.0)
	_say("milch", dry, "Wo bleibt die Milch?!")
	_say("stau", jam, "STAU! Fahr mal einer!")
	for w: Array in _walks: (w[0] as StaticBody3D).constant_linear_velocity = _mods[w[3]].lage.basis * (w[1] as Vector3) * _vel[w[2]] * GAP

func _flow(g: int, v: float, d: float) -> void:
	_vel[g] = v
	_want[g] = clampf(d, 0.0, 0.94)

func _say(id: String, on: bool, text: String) -> void:
	var l: Label3D = _signs[id]
	l.visible = on and l.has_meta("da")
	if on: l.text = text

func _process(dt: float) -> void:
	_t += dt
	_check -= dt
	if _rev != Bau.rev: refresh()                 # hingestellt, verschoben, verkauft
	_hand = maxf(_hand - dt, 0.0)
	_squeeze = maxf(_squeeze - dt, 0.0)
	if Farm.stock + Farm.done > _stock0 + 0.9: _hand = 5.0
	if Farm.milk > _milk0 + 0.01: _squeeze = 1.2
	_stock0 = Farm.stock + Farm.done
	_milk0 = Farm.milk
	if _check <= 0.0:
		_check = 0.5
		if _stand() != _stufen: refresh()         # Stufen direkt gesetzt oder neuer Spielstand
		_measure()
	for g in 7:
		var v := _vel[g]
		if g == BAND and _alarm[BAND] > 0.5: v *= 1.0 if fmod(_t, 2.6) < 0.7 else 0.0      # Stop and go
		_ph[g] = fmod(_ph[g] + v * dt, WRAP)
		_dens[g] = move_toward(_dens[g], _want[g], dt * 0.35)
	_dens[SHELF] = move_toward(_dens[SHELF], _want[SHELF], dt * 0.35)
	_mat.set_shader_parameter("ph", _ph)
	_mat.set_shader_parameter("dens", _dens)
	_mat.set_shader_parameter("alarm", _alarm)
	_loaf_mat.set_shader_parameter("ph", _ph)
	_loaf_mat.set_shader_parameter("dens", _dens)

# --- Bänder ------------------------------------------------------------------------

## Förderband durch alle Punkte (Oberkante). o: w Breite, col Holm, look, legs, end = Platznummer am Ende. Gibt die nächste Platznummer zurück.
static func _belt(k: K, pts: Array, g: int, o := {}) -> int:
	var w: float = o.get("w", 1.3)
	var col: Color = o.get("col", RAIL)
	var cnt := []
	var sum := 0
	for j in pts.size() - 1:
		cnt.append(maxi(roundi((pts[j] as Vector3).distance_to(pts[j + 1]) / GAP), 1))
		sum += cnt[-1]
	var slot: int = int(o.end) - sum if o.has("end") else o.get("slot", 0)
	for j in pts.size() - 1:
		var a: Vector3 = pts[j]
		var e: Vector3 = pts[j + 1]
		var len_ := a.distance_to(e)
		var bs := Basis.looking_at(e - a)
		var t := Transform3D(bs, (a + e) * 0.5)
		k.add(Buildings.prim("box"), t * Transform3D(Basis.from_scale(Vector3(w, 0.2, len_)), Vector3(0, -0.12, 0)), FRAME)
		var f := k.now()
		for sx: float in [-1.0, 1.0]:
			var holm := t * Transform3D(Basis.IDENTITY, Vector3(sx * (w * 0.5 + 0.06), -0.05, 0))
			if o.has("round"): k.add(Buildings.prim("box"), holm * Transform3D(Basis.from_scale(Vector3(0.18, 0.36, len_ + 0.1)), Vector3.ZERO), col)
			else: k.bt(holm, Vector3(0.18, 0.36, len_), col)
		if j == 0 and not o.has("round"): k.part("bandkopf", Transform3D(bs * Basis.from_scale(Vector3(w * 1.02, 1.0, 1.0)), a), col)
		if j == pts.size() - 2 and not o.has("round"): k.part("bandkopf", Transform3D(bs * Basis.from_scale(Vector3(w * 1.02, 1.0, 1.0)), e), col)
		k.skin(f, 6)
		var r := bs.x * w * 0.5
		var up := bs.y * 0.01
		k.quad(a - r + up, a + r + up, e - r + up, e + r + up, bs.y, 1, slot, slot + cnt[j], g)
		var step := len_ / float(cnt[j])
		for i: int in cnt[j]:
			k.loafs.append([Transform3D(bs, a - bs.z * step * i + bs.y * 0.23), slot + i, step, g, o.get("look", 1)])
		slot += cnt[j]
		if minf(a.y, e.y) > HIGH - 0.1 and not o.has("round"):    # Lichterkette unter den hohen Bändern
			for i in int(len_ / 2.0):
				f = k.now()
				var p := a.lerp(e, (i + 0.5) / int(len_ / 2.0))
				k.b(p.x, p.y - 0.38, p.z, 0.2, 0.2, 0.2, Color(1.0, 0.86, 0.45, 0.5))
				k.skin(f, 5, 0, i * 0.25)
		if j < pts.size() - 2 and not o.has("round"): k.cy(e.x, e.y - 0.24, e.z, w * 0.56, w * 0.56, 0.235, FRAME.lightened(0.1), Vector3.ZERO, 12)
		if minf(a.y, e.y) < 1.5 and not o.has("round") and o.get("legs", true):       # am Boden: Füße und Kollision, und wer draufsteht, fährt mit
			var side := bs.x * w * 0.42
			for i in maxi(int(len_ / 3.0), 1):
				var p := a.lerp(e, (i + 0.5) / maxi(int(len_ / 3.0), 1))
				for sg: float in [-1.0, 1.0]: k.b(p.x + side.x * sg, 0, p.z + side.z * sg, 0.14, p.y - 0.2, 0.14, STEEL.darkened(0.25))
			var m := (a + e) * 0.5
			var dv := (e - a).abs()
			if dv.x < 0.1 or dv.z < 0.1: k.boxes.append([m.x, 0.0, m.z, maxf(dv.x, w + 0.2), minf(a.y, e.y), maxf(dv.z, w + 0.2), Vector3(e.x - a.x, 0, e.z - a.z).normalized(), g])
	return slot

## Stütze unter einem Band: p = Fußpunkt, d = Laufrichtung, y = Bandhöhe
static func _bein(k: K, p: Vector3, d: Vector3, y: float, w: float, col: Color) -> void:
	var side := Vector3(-d.z, 0, d.x) * w * 0.42
	var h := y - 0.2 - p.y
	var th := 0.28 if y > 7.0 else 0.2
	var bs := Basis.looking_at(d)
	for sg: float in [-1.0, 1.0]: k.bt(Transform3D(bs, p + side * sg + Vector3(0, h * 0.5, 0)), Vector3(th, h, th), CREAM)
	var tr := Transform3D(Basis.looking_at(side), p)
	for q in int((h - 1.4) / 2.4): k.add(Buildings.prim("box"), tr * Transform3D(Basis(Vector3.RIGHT, -0.75 if q % 2 else 0.75) * Basis.from_scale(Vector3(0.14, 0.2, w * 1.15)), Vector3(0, 1.9 + q * 2.4, 0)), col)
	k.part("stuetze", Transform3D(bs * Basis.from_scale(Vector3(w + 0.4, 1.0, 0.9)), p))
	k.boxes.append([p.x, p.y, p.z, w * absf(d.z) + 0.5, 3.0, w * absf(d.x) + 0.5])

## Aufzug: offene Säule, Körbe mit Laiben fahren hoch. s = Größe, y0 = Boden
static func _lift(k: K, x: float, z: float, y1: float, g: int, col := BLUE, raw := false, s := 1.0, y0 := 0.0) -> void:
	var o := 0.75 * s
	var top := y1 + (1.7 if s > 0.9 else 1.0)
	for sx: float in [-o, o]:
		for sz: float in [-o, o]: k.b(x + sx, y0, z + sz, 0.2 * s, top - y0, 0.2 * s, col)
	for i in int((y1 + 1.0) / 2.4) + 1:
		for sg: float in [-o, o]:
			if 0.3 + i * 2.4 > y1 - 0.4 and 0.3 + i * 2.4 < y1 + 0.8: continue      # hier rollen die Laibe hinaus
			k.b(x, 0.3 + i * 2.4, z + sg, 2.0 * o, 0.12, 0.1, col.lightened(0.15))
			k.b(x + sg, 0.3 + i * 2.4, z, 0.1, 0.12, 2.0 * o, col.lightened(0.15))
	k.at("aufzugdach", x, top - 0.1, z, Vector3(s, s, s), 0.0, col)
	if s > 0.9:
		k.at("spitzdach", x, y1 + 2.4, z, Vector3(1.25, 1.2, 1.25), 0.0, RED)
		k.at("stuetze", x, y0, z, Vector3(1.95, 1.1, 1.95))
		var r := k.now()
		for sz: float in [-0.87, 0.87]: k.at("zahnrad_klein", x, y1 + 1.2, z + sz, Vector3(0.42, 0.42, 0.45), 0.0, RAIL)      # Umlenkräder, drehen sich mit den Körben
		k.move(r, 4, 0.5, Vector3(x, y1 + 1.2, z), g)
		k.lamp(x + 0.8, y1 + 2.1, z - 0.8, g)
	else: k.b(x, y0, z, 1.3, 0.16, 1.3, DARK)
	var n := maxi(int((y1 - y0) / 1.5), 1)
	for i in n:
		var f := k.now()
		k.at("korb", x, y0 + 0.35, z, Vector3.ONE * s)
		k.cy(x, y0 + 0.35 + 0.12 * s, z, 0.5 * s, 0.5 * s, 0.4 * s, Buildings.WHITE if raw else Buildings.RIND, Vector3.ZERO, 10)
		k.cy(x, y0 + 0.35 + 0.51 * s, z, 0.43 * s, 0.43 * s, 0.04, CREAM if raw else Buildings.CHEESE, Vector3.ZERO, 10)
		if raw and i == 0: k.mouse(x, y0 + 0.35 + 0.55 * s, z, 0.0, Color("7cc4ec"), 0.42)      # blinder Passagier
		k.move(f, 6, GAP * 0.8, Vector3(y1 - y0, 0, i * (y1 - y0) / n), g)
	if s > 0.9: k.boxes.append([x, y0, z, 1.8, y1 - y0, 1.8])
	else: k.boxes.append([x, y0, z, 1.1, 3.0, 1.1])

## Wendelrutsche um eine Säule, von oben nach unten. Endet bei Winkel a1 (0 = Richtung +x), drop = Meter je Runde
static func _spiral(k: K, r: float, y1: float, y0: float, g: int, col: Color, a1: float, drop: float) -> int:
	var seg := _ecken(r)
	var n := maxi(roundi((y1 - y0) / drop * seg), 2)
	var pts := []
	for i in n + 1: pts.append(Vector3(cos(a1 + (n - i) * TAU / seg) * r, y0 + (n - i) * drop / seg, sin(a1 + (n - i) * TAU / seg) * r))
	for i in range(0, n + 1, 3):
		var p: Vector3 = pts[i]
		k.pipe([Vector3(0, p.y - 0.5, 0), p - Vector3(0, 0.2, 0)], 0.07, [STEEL], 5)
	return _belt(k, pts, g, {"w": 1.05, "col": col, "round": true})

static func _ecken(r: float) -> int: return maxi(roundi(TAU * r / GAP), 7)

static func _sign(k: K, text: String, x: float, y: float, z: float, h: float, back := Color("2b2140"), both := false) -> void:
	var w := text.length() * h * 0.66 + h * 0.8
	k.b(x, y - h * 0.68, z, w, h * 1.36, 0.24, back)
	for j in 2:                                      # Lauflichter ringsum
		var c := int(w / 0.6)
		for i in c:
			var f := k.now()
			k.s(x - w * 0.5 + (i + 0.5) * w / c, y + (h * 0.78 if j else -h * 0.78), z, 0.13, Color(1.0, 0.75, 0.25, 0.5), Vector3.ONE, 6)
			k.skin(f, 5, 0, i * 0.25)
	k.signs.append({"text": text, "pos": Vector3(x, y, z - 0.14), "h": h, "col": Color("fff0a0")})
	if both: k.signs.append({"text": text, "pos": Vector3(x, y, z + 0.14), "h": h, "col": Color("fff0a0"), "yaw": 0.0})

# --- Hof: Melker, Tank, Rührwerk, Presse, Förderturm ---------------------------------

static func _robo(k: K) -> void:             # Melkstand: links steht die Kuh (KUH), rechts der Roboter
	k.b(0.1, 0, 0, 4.4, 0.07, 3.9, Color("cdb98c"))
	for i in 5: k.b(KUH.origin.x, 0.085, -1.6 + i * 0.8, 1.9, 0.035, 0.62, Color("e8c766") if i % 2 else Color("ddb850"), Vector3(0, 0.001, 0))
	for z: float in [-1.75, 1.75]:
		k.b(-2.05, 0, z, 0.16, 1.15, 0.16, W)
		k.b(2.25, 0, z, 0.16, 1.15, 0.16, W)
	for y: float in [0.45, 0.9]:
		k.b(2.25, y, 0, 0.08, 0.12, 3.5, CREAM)
	k.b(KUH.origin.x, 0, 1.78, 1.5, 0.42, 0.34, RED)                              # Futtertrog vor der Nase
	k.b(KUH.origin.x, 0.4, 1.78, 1.36, 0.06, 0.22, Color("8fce4a"))
	k.at("fass", 1.65, 0.05, 1.2, Vector3(0.75, 0.75, 0.75))
	k.at("kiste", 0.85, 0.05, 1.45, Vector3.ONE * 0.6, 12.0, BLUE)
	k.tier("melkrobo", ["koerper"], KUH)
	var p := KUH.origin
	k.lamp(p.x + 1.55, 2.4, p.z - 0.6, STIR, 0.1)
	var f := k.now()
	k.tier("melkrobo", ["arm"], KUH)                                    # vier Becher
	k.move(f, 9, 0.06, Vector3.ZERO, ROBO)
	f = k.now()
	k.tier("melkrobo", ["rad"], KUH)                                    # Schwungrad
	k.move(f, 4, 1.0, p + Vector3(1.55, 1.0, -1.07), ROBO)
	k.boxes.append([p.x + 1.5, 0.0, p.z - 0.6, 1.0, 2.2, 1.0])

static func _leitung(k: K) -> void:            # Schauglas mit schnaufender Pumpe obendrauf
	k.b(0, 0, 0, 2.3, 0.08, 2.3, Color("b7aca0"))
	k.at("glasfuss", 0, 0.05, 0)
	var f := k.now()
	for q in 14:                               # viele Ringe, damit der Pegel glatt steigt
		var a := q * TAU / 14
		var e := (q + 1) * TAU / 14
		var p := Vector3(cos(a) * 0.62, 0.3, sin(a) * 0.62)
		var u := Vector3(cos(e) * 0.62, 0.3, sin(e) * 0.62)
		k.quad(p, u, p + Vector3(0, 2, 0), u + Vector3(0, 2, 0), Vector3(cos((a + e) * 0.5), 0, sin((a + e) * 0.5)), 4, 0.0, 1.0, TANK)
	k.at("glashaube", 0, 0, 0, Vector3.ONE, 180.0)
	for i in 3:                                # Blasen steigen im Glas
		f = k.now()
		k.s(sin(i * 2.4) * 0.5, 0.45, -cos(i * 2.4) * 0.5, 0.13, Color("ffffff"), Vector3.ONE, 6)
		k.move(f, 6, 0.35, Vector3(1.6, 0, i * 0.55), MILK)
	k.cy(0, 2.8, 0, 0.27, 0.27, 2.0, STEEL, Vector3.ZERO, 10)
	f = k.now()
	k.at("pumpe", 0, 3.75, 0)                  # schnauft im Takt der Milch
	k.move(f, 12, 0.13, Vector3(0, 3.75, 0), MILK)
	f = k.now()
	k.at("handrad", 0, 4.62, 0)                # dreht sich wichtig
	k.move(f, 3, 0.25, Vector3(0, 4.62, 0), MILK)
	k.b(0.95, 0, -0.95, 0.12, 1.5, 0.12, DARK)
	k.lamp(0.95, 1.65, -0.95, STIR, 0.16)
	k.boxes.append([0.0, 0.0, 0.0, 1.5, 2.8, 1.5])

static func _senn(k: K, n: int) -> void:       # Mäuse schieben ein Drehkreuz rund um den Kessel
	k.modell(Meshes.kettle(), Transform3D(Basis.IDENTITY, Vector3.ZERO))
	var f := k.now()
	k.modell(Models.mesh("flammen"), Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0)))
	k.move(f, 12, 0.12, Vector3(0, 0.12, 0), STIR)
	f = k.now()
	k.cy(0, 1.42, 0, 1.0, 1.0, 0.06, Color("fffbee"), Vector3.ZERO, 14)          # die Milch dreht sich mit, samt Schaum
	for i in 3: k.s(cos(i * 2.1) * 0.6, 1.5, sin(i * 2.1) * 0.6, 0.16, Color("f4e6c0"), Vector3(1, 0.4, 1), 6)
	k.move(f, 3, 0.25, Vector3.ZERO, STIR)
	k.at("senn_steg", 0, 0, 0)
	k.lamp(-1.6, 3.95, 0, STIR, 0.2)
	f = k.now()
	k.at("senn_kreuz", 0, 0, 0)
	k.join(Buildings._gear(0.55, 9, RAIL), Meshes.xf(Vector3(0, 3.1, 0), Vector3(90, 0, 0), Vector3(1, 1, 0.5)))
	for i in n:
		var a := i * TAU / n
		var d := Vector3(cos(a), 0, sin(a))
		k.pipe([Vector3(0, 1.62, 0), d * 1.95 + Vector3(0, 1.45, 0)], 0.05, [RED], 5)
		var q := d * 1.6 + Vector3(-d.z, 0, d.x) * 0.36
		k.mouse(q.x, 0.8, q.z, atan2(d.z, -d.x) + PI, [RAIL, Color("ff7a9a"), Color("7ad0ff"), Color("9ae06a")][i % 4], 0.72)
	k.move(f, 3, 0.25, Vector3.ZERO, STIR)
	k.boxes.append([0.0, 0.0, 0.0, 2.2, 1.6, 2.2])

static func _presse(k: K) -> void:
	var p := Vector3(PRESSE.x, 0, PRESSE.y)
	k.at("presse_fuss", p.x, 0, p.z)
	k.b(-1.55, 0, 0, 1.1, 0.12, 2.2, Color("b7aca0"))
	var f := k.now()
	k.at("presse_kopf", p.x, 3.32, p.z)                                      # holt Luft, bevor sie stampft
	k.move(f, 10, 0.12, Vector3(p.x, 2.75, p.z), RAW)
	for i in 4:                                                              # Dampfstoss genau beim Schlag
		f = k.now()
		k.at("wolke", p.x - 0.98, 5.9, p.z + 0.25, Vector3.ONE * (0.62 + 0.1 * (i % 2)), i * 70.0)
		k.move(f, 11, i * 0.07, Vector3(p.x - 0.98, 5.7, p.z + 0.25), RAW)
	for sx: float in [-1.0, 1.0]:
		f = k.now()
		k.at("wolke", p.x + sx * 1.3, 1.3, p.z - 0.6, Vector3.ONE * 0.4, 40.0)
		k.move(f, 13, sx, Vector3(p.x + sx * 1.2, 1.25, p.z - 0.6), RAW)
	f = k.now()
	k.at("presse_stempel", p.x, 0, p.z)
	k.move(f, 1, 0.62, p, RAW)
	k.wheel(p.x, 0.72, p.z, 0.7, 0.4)
	f = k.now()                                                               # Schwungrad außen
	k.at("schwungrad", p.x + 1.52, 2.1, p.z)
	k.move(f, 2, 1.0, Vector3(p.x + 1.52, 2.1, p.z), RAW)
	k.lamp(p.x + 0.9, 4.1, p.z - 0.7, RAW)
	k.boxes.append([p.x, 0.0, p.z, 2.6, 4.5, 2.1])

const PITCH := 1.1                     # so viel sinkt die Wendelrutsche des Förderturms je Runde
## Höhe der Wendelrutsche über ihrem Ende bei Winkel a, mindestens lo
static func _wendel_hoch(a: float, lo: float) -> float:
	var h := fposmod(a + PI * 0.5, TAU) / TAU * PITCH
	while h < lo: h += PITCH
	return h

static func _band(k: K) -> void:               # Förderturm: alles kommt oben oder von der Presse an, rutscht im Kreis und fährt zur Rampe
	k.cy(0, 0, 0, 0.95, 0.8, 0.3, Color("b7aca0"), Vector3.ZERO, 16)
	k.cy(0, 0, 0, 0.35, 0.35, HIGH + 2.3, CREAM, Vector3.ZERO, 12)
	for i in 5: k.cy(0, 0.7 + i * 2.1, 0, 0.37, 0.37, 0.6, RED, Vector3.ZERO, 12)
	k.cy(0, HIGH - 0.42, 0, 1.2, 1.35, 0.36, FRAME.lightened(0.1), Vector3.ZERO, 18)                      # Sammelteller
	for i in 10: k.wheel(cos(i * TAU / 10) * 0.85, HIGH + 0.13 + 0.3 * (i % 2), sin(i * TAU / 10) * 0.85, 0.36, 0.26)
	k.at("kegeldach", 0, HIGH + 2.2, 0, Vector3(2.0, 1.5, 2.0), 0.0, RED)
	k.flag(0, HIGH + 3.6, 0, 1.8, RAIL)
	_spiral(k, 1.4, HIGH - 0.5, RUTSCHE, BAND, BLUE, -PI * 0.5, PITCH)
	k.b(1.55, 0, -1.55, 0.12, 1.6, 0.12, DARK)
	k.lamp(1.55, 1.9, -1.55, BAND, 0.24)                                      # Ampel: rot = Stau
	var f := k.now()
	k.mouse(-1.4, 0.0, -1.4, 0.0, Color("ff9a3a"), 0.9)                        # Rampenmaus zählt mit
	k.move(f, 7, 0.18, Vector3.ZERO, BAND)
	k.at("fass", -1.55, 0.0, 1.4, Vector3(0.7, 0.9, 0.7))
	k.at("kiste", 1.4, 0.0, 1.4, Vector3.ONE * 0.85, 20.0, RED)
	k.boxes.append_array([[0.0, 0.0, 0.0, 1.5, 6.0, 1.5], [-1.4, 0.0, -1.4, 0.7, 1.2, 0.7]])

# --- Verbindungen zeichnen ---------------------------------------------------------

static func _rohre(k: K, d: Dictionary) -> void:
	for p: Array in d.schlauch: _tube(k, p, 0.13)
	for p: Array in d.luft: _tube(k, p, 0.24)
	for b: Array in d.beine:
		k.pipe([b[0], Vector3(b[0].x, b[1] - 0.2, b[0].z)], 0.09, [RED], 6)
		k.b(b[0].x, b[0].y, b[0].z, 0.6, 0.14, 0.6, DARK)

static func _hofband(k: K, d: Dictionary) -> void:
	for l: Array in d.lift: _lift(k, l[0].x, l[0].y, l[2], l[3], l[4], l[5], 0.62, l[1])
	for b: Array in d.band: _belt(k, b[0], b[1], {"w": b[2], "col": b[3], "look": b[4], "end": 0, "legs": false})
	for b: Array in d.beine: _bein(k, b[0], b[1], b[2], b[3], b[4])
	for p: Vector2 in d.rutsche:                                              # Quark fällt durch einen Trichter in die Presse
		k.cy(p.x, QUARK - 0.95, p.y, 0.4, 0.78, 0.75, STEEL, Vector3.ZERO, 14)
		k.cy(p.x, QUARK - 1.7, p.y, 0.4, 0.4, 0.8, STEEL.lightened(0.1), Vector3.ZERO, 14)
	if d.has("ende"): k.boxes.append([d.ende.x, d.ende.y - 1.0, d.ende.z, 1.1, 0.9, 1.1])

static func _netz(k: K, teile: Array) -> void:
	for d: Dictionary in teile:
		if d.pts.size(): _belt(k, d.pts, NET, {"w": d.w, "col": d.col, "look": d.look, "end": 0})
		if d.get("lift", []).size(): _lift(k, d.lift[0].x, d.lift[0].y, HIGH, NET, d.col, false, 0.62, d.lift[1])
		for b: Array in d.beine: _bein(k, b[0], b[1], HIGH, d.w, d.col)
		if d.get("weiche") != null: _weiche(k, d.weiche.x, d.weiche.y)
		if d.get("luke", false):
			var a: Vector3 = d.pts[0]
			var dir: Vector3 = (d.pts[1] - a) * Vector3(1, 0, 1)
			var t := Transform3D(Basis.looking_at(dir), a)
			k.bt(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0.1)), Vector3(1.9, 2.0, 1.5), CREAM)
			k.bt(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.35, -0.63)), Vector3(1.4, 1.1, 0.1), DARK)
			k.lamp(a.x, a.y + 1.3, a.z, NET, 0.18)

## Glasrohr, in dem Milch läuft
static func _tube(k: K, pts: Array, r: float) -> void:
	var d := 0.0
	for j in pts.size() - 1:
		var a: Vector3 = pts[j]
		var e: Vector3 = pts[j + 1]
		var dir := (e - a).normalized()
		var len_ := a.distance_to(e)
		var side := dir.cross(Vector3.UP if absf(dir.y) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(dir)
		for q in 8:
			var n0 := side * cos(q * TAU / 8) + up * sin(q * TAU / 8)
			var n1 := side * cos((q + 1) * TAU / 8) + up * sin((q + 1) * TAU / 8)
			k.quad(a + n0 * r, a + n1 * r, e + n0 * r, e + n1 * r, (n0 + n1).normalized(), 2, d, d + len_ / 1.2, MILK)
		d += len_ / 1.2
		k.s(e.x, e.y, e.z, r * 1.35, RAIL, Vector3.ONE, 8)
		for u: float in [0.33, 0.66]:
			if len_ > 1.6: k.add(Buildings.prim("ring", 0.2), Transform3D(Basis(Quaternion(Vector3.UP, dir)) * Basis.from_scale(Vector3.ONE * r * 1.05), a.lerp(e, u)), RAIL)

# --- Maschinen einer Fertigungsstraße (Band läuft in x, Höhe LOW) ------------------

static func _stempel(k: K, x: float, z: float, col: Color, g := NET) -> void:
	k.at("stempel_geruest", x, 0, z, Vector3.ONE, 0.0, col)
	k.lamp(x, 4.35, z, g)
	var f := k.now()
	k.at("stempel_kolben", x, 0, z)
	k.move(f, 1, 0.55, Vector3.ZERO, g)
	for sz: float in [-1.0, 1.0]:                                    # Dampf pfeift seitlich heraus
		f = k.now()
		k.s(x, 1.5, z + sz * 0.7, 0.34, Color("ffffff"), Vector3.ONE, 6)
		k.move(f, 14, sz, Vector3(x, 1.5, z + sz * 0.7), g)

static func _wachs(k: K, x: float, z: float, g := NET) -> void:             # Bürstenstraße: drei Walzen mit rotem Wachs
	k.at("wachsbad", x, 0, z)
	for i in 3:
		var cx := x + (i - 1) * 1.1
		var f := k.now()
		k.at("walze", cx, 1.95, z)
		k.move(f, 4, 0.5, Vector3(cx, 1.95, z), g)
	var e := k.now()
	k.coarse = true
	k.at("ente", x + 1.45, 3.05, z, Vector3.ONE * 0.15, 200.0)                  # wartet, dass jemand Wasser einlässt
	k.move(e, 7, 0.22, Vector3(x + 1.45, 3.05, z), g)
	k.coarse = false

static func _packer(k: K, x: float, z: float, col: Color, g := NET) -> void:       # vorne Laib rein, hinten Geschenk raus
	var f := k.now()
	k.at("packer", x, 0, z, Vector3.ONE, 0.0, col)
	k.move(f, 12, 0.05, Vector3(x, 0, z), g)                                    # kaut
	for i in 2:
		var gx := x - 1.15 + i * 2.3
		f = k.now()
		k.at("zahnrad_klein", gx, 1.35, z - 1.32, Vector3(0.42, 0.42, 0.6), 0.0, RAIL if i else STEEL)
		k.move(f, 4, 0.5 if i else -0.5, Vector3(gx, 1.35, z - 1.32), g)
	for i in 5:                                                                 # nach jedem Bissen ein Konfetti-Rülpser
		f = k.now()
		k.s(x - 0.3, 4.1, z + (i - 2) * 0.1, 0.13, [RED, BLUE, RAIL, Color("58b868"), Buildings.PINK][i], Vector3(1, 0.5, 1), 6)
		k.move(f, 11, i * 0.05, Vector3(x - 0.3, 3.9, z + (i - 2) * 0.1), g)
	k.lamp(x + 1.3, 3.75, z, g)

static func _trichter(k: K, x: float, z: float, g := NET) -> void:           # hier kommt der Bruch an
	k.at("trichter", x, 0, z)
	var f := k.now()
	k.at("ruehrer", x, 0, z)
	k.move(f, 3, 0.25, Vector3(x, 3.5, z), g)
	k.boxes.append([x, 0.0, z, 1.8, 3.4, 1.8])

static func _arm(k: K, x: float, z: float, side: float, col: Color, g := NET) -> void:   # Greifarm schwenkt zwischen Band und Stapel
	k.at("arm_sockel", x, 0, z)
	var f := k.now()
	k.at("arm", x, 0, z, Vector3.ONE, 0.0 if side > 0.0 else 180.0, col)
	k.wheel(x, 1.72, z + side * 2.2, 0.42, 0.34)
	k.move(f, 5, 1.35, Vector3(x, 0, z), g)
	k.boxes.append([x, 0.0, z, 1.0, 2.5, 1.0])

static func _hamster(k: K, x: float, z: float, g := NET) -> void:             # Antrieb: eine Maus im Rad
	var c := Vector3(x, 1.75, z)
	for sz: float in [-0.55, 0.55]:
		k.b(x, 0, z + sz, 0.2, 1.8, 0.14, W)
		k.b(x, 0, z + sz, 1.6, 0.16, 0.3, W)
	var f := k.now()
	k.at("hamsterrad", x, c.y, z)
	k.move(f, 4, 0.5, c, g)
	f = k.now()
	k.mouse(x, 0.45, z, PI * 0.5, Color("ff7a9a"), 1.05)
	k.move(f, 7, 0.22, Vector3.ZERO, g)
	k.boxes.append([x, 0.0, z, 2.6, 3.0, 1.3])

## Fliesen im Schachbrett statt grauer Platte, an der Rückwand weich dunkler
static func _boden(k: K, x0: float, x1: float, z0: float, z1: float) -> void:
	var nx := maxi(roundi((x1 - x0) / 2.6), 1)
	var nz := maxi(roundi((z1 - z0) / 2.6), 1)
	var dx := (x1 - x0) / nx
	var dz := (z1 - z0) / nz
	for a in nx:
		for e in nz:
			var col := Color("d9cfbd") if (a + e) % 2 else Color("b7aca0")
			var from := k.now()
			for q in 4:
				k.v.append(Vector3(x0 + (a + q % 2) * dx, 0.07, z0 + (e + q / 2) * dz))
				k.n.append(Vector3.UP)
				k.c.append(col.darkened(0.42 if e == nz - 1 and q > 1 else 0.0))
			k.i.append_array([from, from + 1, from + 2, from + 1, from + 3, from + 2])

## Offene Halle mit Sägezahndach. Vorne (kleines z) bleibt sie offen, damit man hineinschauen kann.
static func _halle(k: K, x0: float, x1: float, z0: float, z1: float, h: float, cover: float, col: Color) -> void:
	var w := x1 - x0
	_boden(k, x0, x1, z0, z1)
	k.b((x0 + x1) * 0.5, 0, z0 + 0.15, w, 0.09, 0.3, RAIL)
	var n := maxi(roundi(w / 6.0), 1)
	var zc := lerpf(z1, z0, cover)
	for i in n + 1:
		var x := x0 + 0.2 + (w - 0.4) * i / n
		for z: float in [z1 - 0.2, z0 + 0.2]: k.b(x, 0, z, 0.36, h, 0.36, col)
		k.b(x, h, (z0 + z1) * 0.5, 0.3, 0.4, z1 - z0, col)
	for z: float in [z1 - 0.2, zc, z0 + 0.2]: k.b((x0 + x1) * 0.5, h, z, w, 0.4, 0.3, col)
	var teeth := maxi(roundi(w / 3.0), 1)
	var tw := w / teeth
	for i in teeth:                              # Sägezahn: Blech schräg, Glas senkrecht
		var x := x0 + (i + 0.5) * tw
		k.b(x, h + 1.0, (z1 + zc) * 0.5, sqrt(tw * tw + 1.96), 0.14, z1 - zc + 0.4, [CREAM, RAIL][i % 2], Vector3(0, 0, rad_to_deg(atan2(1.4, tw))))
		k.b(x + tw * 0.5 - 0.1, h + 0.3, (z1 + zc) * 0.5, 0.1, 1.35, z1 - zc, Buildings.LIT)
	k.b((x0 + x1) * 0.5, 0, z1 - 0.1, w, 1.4, 0.15, col.lightened(0.3))      # niedrige Rückwand
	k.boxes.append([(x0 + x1) * 0.5, 0.0, z1 - 0.1, w, 2.4, 0.4])

## Eine komplette Straße: Trichter, Stempel, Wachs, Packer. dir = Laufrichtung in x. Ergebnis: Platznummer am Ende
static func _strasse(k: K, x0: float, x1: float, z: float, pack: bool, seed_: int) -> int:
	var dir := signf(x1 - x0)
	_trichter(k, x0 - dir * 1.5, z)
	var cols := [BLUE, Color("58b868"), Color("a868d8"), Color("f09030")]
	var a := Vector3(x0, LOW, z)
	var mid := x0 + dir * GAP * roundf(absf(x1 - x0) * 0.72 / GAP)
	var out := 0
	if pack:
		out = _belt(k, [a, Vector3(mid, LOW, z)], NET, {"col": cols[seed_ % 4]})
		out = _belt(k, [Vector3(mid, LOW, z), Vector3(x1, LOW, z)], NET, {"look": 2, "slot": out, "col": cols[seed_ % 4]})
		_packer(k, mid, z, cols[(seed_ + 1) % 4])
	else: out = _belt(k, [a, Vector3(x1, LOW, z)], NET, {"col": cols[seed_ % 4]})
	_stempel(k, x0 + dir * GAP * 3.0, z, cols[(seed_ + 2) % 4])
	_wachs(k, x0 + dir * GAP * 6.0, z)
	return out

# --- Hallen: jede steht für sich, der Aufzug hebt die Kisten auf Bandhöhe -------------------

## Werkhalle mit Straßen an den Stellen rows (z). Am Ende sammelt ein Querband alles und bringt es zum Aufzug bei AB
static func _werk(k: K, art: String, w: float, z0: float, z1: float, rows: Array, h: float, col: Color) -> void:
	_halle(k, -w * 0.5, w * 0.5, z0, z1, h, 0.45, col)
	var ab: Vector2 = AB[art]
	var dir := signf(ab.x)
	var x0 := -dir * (w * 0.5 - 2.9)
	for i in rows.size(): _strasse(k, x0, ab.x - dir * 1.3, rows[i], true, i * 2 if art == "A" else i * 2 + 1 if art == "B" else i)
	_belt(k, [Vector3(ab.x, LOW, rows[-1]), Vector3(ab.x, LOW, ab.y + 0.9)], NET, {"look": 2})
	_lift(k, ab.x, ab.y, HIGH, NET, RED if col != RED else BLUE)
	var arm := Color("f09030") if art in ["A", "W"] else Color("58b868")
	if rows.size() == 2:
		_arm(k, dir * 6.6, 1.05, -1.0, arm)
		_arm(k, -dir * 4.4, 1.05, 1.0, arm)
		for x: float in [-3.6, 2.7]: _hamster(k, x, -2.35)
		_stapel(k, dir * 7.6, -3.7, 4)
	else:
		for i in rows.size() - 1:
			if i != 1: _arm(k, dir * 6.6, (rows[i] + rows[i + 1]) * 0.5, 1.0, arm)
			else: _hamster(k, -dir * 2.0, (rows[1] + rows[2]) * 0.5)
	for s: Array in SPITZEN.get(art, []): _schlot(k, s[0].x, s[0].y, 13.0 + fposmod(s[0].y * 1.7 + s[0].x, 5.0))
	_sign(k, {"A": "STEMPELWERK", "B": "PACKEREI", "W": "WACHSHALLE", "O": "RIESENHALLE"}[art], 0.0, h + 1.0, z0 - 0.2, 1.1 if rows.size() == 2 else 1.35)

static func _stapel(k: K, x: float, z: float, n: int) -> void:               # fertige Kisten warten auf Abholung
	for i in n:
		for j in 1 + (i * 7 + int(x)) % 3:
			var c := Vector3(x + (i - n * 0.5) * 1.25, j * 0.85, z)
			k.at("kiste", c.x, c.y, c.z, Vector3(0.95, 0.82, 0.95), (i * 7 + j * 5) % 13 - 6.0, [RED, BLUE, Color("58b868")][(i + j) % 3])
	k.boxes.append([x - 0.6, 0.0, z, n * 1.25, 1.6, 1.0])

static func _schlot(k: K, x: float, z: float, h: float) -> void:              # Schornstein mit Dampf aus dem Shader
	k.cy(x, 0, z, 0.95, 0.65, h, Color("c86a4a"), Vector3.ZERO, 14)
	for i in 3: k.cy(x, h * 0.62 + i * h * 0.13, z, 0.76 - i * 0.03, 0.74 - i * 0.03, h * 0.05, CREAM, Vector3.ZERO, 14)
	k.cy(x, h, z, 0.8, 0.8, 0.4, DARK, Vector3.ZERO, 14)
	for i in 3:
		var f := k.now()
		k.at("wolke", x, h + 1.0, z, Vector3.ONE * (1.35 + 0.25 * i), i * 80.0)
		k.move(f, 8, i / 3.0, Vector3(x, h + 1.0, z), NET)

## Wendelturm: Aufzug bis unters Dach, außen rutschen die Laibe im Kreis bis auf Bandhöhe
static func _turm(k: K) -> void:
	var h := 21.0
	var col := Color("ff5c8a")
	k.cy(0, 0, 0, 2.7, 2.5, 0.35, Color("b7aca0"), Vector3.ZERO, 20)
	for i in 6:
		var a := i * TAU / 6
		k.cy(cos(a) * 0.95, 0.3, sin(a) * 0.95, 0.11, 0.11, h + 0.8, STEEL, Vector3.ZERO, 6)
	for y: float in [1.2, 3.6, 6.0]: k.ring(0, y, 0, 1.0, 0.1, col)
	for i in 14:
		var f := k.now()
		k.wheel(0, 0.7, 0, 0.6, 0.4)
		k.move(f, 6, GAP, Vector3(h - 0.4, 0, i * (h - 0.4) / 14.0), NET)
	_belt(k, [Vector3(-2.7, LOW, 0), Vector3(-0.9, LOW, 0)], NET, {"col": col, "w": 1.1})
	_belt(k, [Vector3(2.7, LOW, 0), Vector3(0.9, LOW, 0)], NET, {"col": col, "w": 1.1})
	_spiral(k, 1.95, h, HIGH, NET, col, -PI * 0.5, 2.3)
	_belt(k, [Vector3(0, HIGH, -1.95), Vector3(0, HIGH, AB.T.y)], NET, {"col": col})
	k.cy(0, h + 1.0, 0, 2.6, 2.4, 0.4, col, Vector3.ZERO, 18)
	k.wheel(0, h + 2.2, 0, 2.3, 1.4)
	k.at("kegeldach", 0, h + 2.85, 0, Vector3(2.7, 2.1, 2.7), 0.0, RED)
	k.flag(0, h + 4.8, 0, 2.4, RAIL)
	for i in 14:
		var f := k.now()
		k.s(cos(i * TAU / 14) * 2.55, h + 1.2, sin(i * TAU / 14) * 2.55, 0.17, Color(1.0, 0.75, 0.25, 0.5), Vector3.ONE, 6)
		k.skin(f, 5, 0, i / 14.0)
	k.boxes.append([0.0, 0.0, 0.0, 2.3, 12.0, 2.3])

static func _lager(k: K) -> void:                                          # Hochregallager: füllt sich mit dem echten Lagerbestand
	var w := 23.4
	k.b(0, 0, 0, w + 2, 0.1, 9.6, Color("b9b4ad"))
	var slot := 0
	for row in 2:
		var rz := -1.0 + row * 4.3
		for i in 7: k.b(-w * 0.5 + i * w / 6.0, 0, rz, 0.22, 11.2, 1.7, BLUE if row == 0 else RED)
		for y in 6:
			k.b(0, 0.6 + y * 2.0, rz, w, 0.16, 1.8, Color("f09030"))
			if y == 5: continue
			for i in 15:
				var px := -w * 0.5 + 1.0 + (i + 0.5 * (i / 3 % 2)) * (w - 2.4) / 15.0
				k.loafs.append([Transform3D(Basis.IDENTITY, Vector3(px, 0.98 + y * 2.0, rz)), slot, 0.0, SHELF, 1 if (i / 3 + y) % 3 else 2])
				slot += 7
		k.boxes.append([0.0, 0.0, rz, w, 11.0, 2.0])
	k.b(0, 0, 1.15, 0.4, 12.0, 0.4, RAIL)                                     # Regalbediener
	k.b(0, 0, 1.15, 2.2, 0.4, 1.4, DARK)
	var f := k.now()
	k.b(0, 0.6, 1.15, 1.8, 0.25, 1.5, STEEL)
	k.wheel(0, 1.1, 1.15, 0.6, 0.5)
	k.move(f, 6, 0.8, Vector3(9.0, 0, 0), NET)
	k.roof(0, 11.6, 1.15, w + 2, 2.4, 7.0, Color("3f7a8c"), 0.0)
	for sx: float in [-1.0, 1.0]: _belt(k, [Vector3(sx * 9.8, LOW, AB.L.y), Vector3(sx * 0.9, LOW, AB.L.y)], NET, {"col": BLUE})
	_lift(k, 0, AB.L.y, HIGH, NET, RED)
	_sign(k, "HOCHREGAL", 0.0, 12.9, -2.6, 1.6)

static func _krone(k: K) -> void:                                          # der goldene Riesenlaib dreht sich über allem
	var g := Buildings.GOLD
	for sx: float in [-6.6, 6.6]:
		k.cy(sx, 0, 0, 1.1, 0.9, 0.6, g, Vector3.ZERO, 14)
		k.pipe([Vector3(sx, 0, 0), Vector3(sx, 7.6, 0)], 0.42, [g], 10)
		k.pipe([Vector3(sx, 7.4, 0), Vector3(signf(sx) * 1.0, 11.2, 0)], 0.38, [g], 10)
		k.crown(sx, 7.5, 0, 0.9)
		k.boxes.append([sx, 0.0, 0.0, 1.8, 6.0, 1.8])
	k.cy(0, 10.9, 0, 1.4, 1.0, 0.9, g, Vector3.ZERO, 16)
	var c := Vector3(0, 16.6, 0)
	var f := k.now()
	k.wheel(c.x, c.y, c.z, 5.0, 2.2, Vector3(90, 0, 0), g, Buildings.CHEESE)
	k.crown(c.x, c.y + 4.9, c.z, 2.0)
	k.move(f, 3, 0.0625, c, NET)
	for i in 20:
		f = k.now()
		k.s(cos(i * TAU / 20) * 5.8, c.y + sin(i * TAU / 20) * 5.8, 0, 0.28, Color(1.0, 0.8, 0.25, 0.5), Vector3.ONE, 6)
		k.skin(f, 5, 0, i / 5.0)
	_sign(k, "KÄSE-WERK", 0.0, 6.4, 0.0, 1.2, Color("5a2a6a"), true)

static func _weiche(k: K, x: float, z: float) -> void:
	k.at("teller", x, HIGH - 0.16, z)
	var f := k.now()
	k.b(x, HIGH + 0.1, z, 0.12, 0.25, 1.5, RAIL, Vector3(0, 0.01, 0))
	k.move(f, 5, 0.6, Vector3(x, 0, z), NET)
	k.b(x + signf(x) * 0.95, HIGH - 0.2, z + 0.75, 0.12, 1.7, 0.12, DARK)
	k.lamp(x + signf(x) * 0.95, HIGH + 1.8, z + 0.75, NET)
