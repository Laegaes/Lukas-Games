class_name Hofdinge
extends Node3D
## Bilder aller Dinge auf dem Hof, die weder Maschine noch Gebäude sind: Hütte, Garten, Wäsche, Bienen, Stationen, KI-Rampe, Deko und der feste Shop.
## Stellt sich nach Bau.items auf: Verschieben bewegt nur den Knoten, neu gebaut wird nur, was wirklich anders ist.
## visible = false heißt Lieferfahrt: Hütte, Garten und Co. bleiben als Kulisse stehen, weg ist nur, was auf der Piste steht.

const STATION := ["schrank", "automat", "karte", "melkplatz", "kessel_hand"]
const KULISSE := ["huette", "garten", "leine", "bienen"]       # am Stammplatz auch während der Fahrt da
const EINZELN := STATION + KULISSE + ["helper", "tor", "denkmal"]
const VIELE := ["laterne", "kuebel", "zaun", "weg"]            # je ein MultiMesh
const TOEPFE := ["ff6f9a", "ffe04a", "fff6e8"]
const SCHIEF := ["weg", "zaun", "garten", "leine"]              # schmiegt sich an den Hang
const MITTIG := ["melkplatz", "kessel_hand", "helper"]         # hier arbeitet jemand: Höhe wie Handwork und Riders in der Mitte
## Wo man nicht durchlaufen kann: [x, z, Breite, Tiefe, Höhe] im Ding. Kleines hat nichts, damit sich niemand einsperren kann.
const FEST := {"huette": [[0, 0, 8.2, 7.2, 5.0]], "melkplatz": [[0, -2.0, 4.6, 0.3, 2.6]], "kessel_hand": [[0, 0, 1.7, 1.7, 1.6]], "schrank": [[0, 0, 2.4, 0.9, 3.0]],
	"automat": [[0, 0, 2.3, 1.3, 3.0]], "karte": [[0, 0, 3.0, 0.3, 3.0]], "tor": [[-7.6, 0, 2.4, 2.4, 6.0], [7.6, 0, 2.4, 2.4, 6.0]], "denkmal": [[0, 0, 4.0, 4.0, 4.0]], "shop": [[0, 0.15, 4.7, 3.7, 4.0]]}

var g: Node3D
var _rev := -1
var _da := Node3D.new()                # hängt an einem einfachen Node: so bleibt es sichtbar, wenn dieser Knoten für die Fahrt verschwindet
var _an := {}                          # uid -> {k, node, mit = Ausbau fürs Bild}
var _mm := {}                          # Art -> MultiMeshInstance3D
var _orte := {}                        # Art -> Lagen im MultiMesh
var _regt := {}                        # "waesche"/"biene" -> Knoten, die sich bewegen
var _met := {}
var _frei := 0                         # so viele Schritte lang nachsehen, ob jemand in einem Ding steckt
var _check := 0.0
var _kapsel := PhysicsShapeQueryParameters3D.new()

func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var halt := Node.new()
	halt.add_child(_da)
	add_child(halt)
	_kapsel.shape = CapsuleShape3D.new()
	_kapsel.shape.radius = 0.3
	_kapsel.shape.height = 1.5
	_kapsel.collision_mask = EmpireView.LAYER
	visibility_changed.connect(_fahrt)

func setup(main: Node3D) -> void:
	g = main
	_shop()
	Bau.sync()
	refresh()

# --- Lage --------------------------------------------------------------------

static func shop_xf() -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(Bau.SHOP[2])), Vector3(Bau.SHOP[0], 0, Bau.SHOP[1]))

## Auf der Startbahn der Lieferfahrt?
static func piste(x: float, z: float) -> bool: return z < 1.0 and absf(x) < Track.HALF

## Verschwindet das während der Fahrt?
static func weicht(i: Dictionary) -> bool:
	if i.k in STATION: return true
	if i.k in KULISSE:
		var h: Array = Bau.homes(i.k)[0]
		if Vector2(i.x - h[0], i.z - h[1]).length() < 0.5: return false
	return piste(i.x, i.z) or Array(Bau.corners(Bau.size(i.k), i.x, i.z, i.r)).any(func(p: Vector2) -> bool: return piste(p.x, p.y))

## Punkt auf dem Boden. Bau rechnet in Weltkoordinaten, track.height quer zur Piste, die sich ab der Kante leicht windet.
func boden(x: float, z: float) -> Vector3: return Vector3(x, g.track.height(-z, x - Track.cx(-z)), z)

## Lage am Boden. Am Hang steht Großes auf dem höheren Rand (den Rest füllt der Sockel), Flaches schmiegt sich an.
func _lage(i: Dictionary) -> Transform3D:
	var t := Bau.xf(i)
	var sz := Bau.size(i.k)
	var hoch := func(x: float, z: float) -> float:
		var p: Vector3 = t * Vector3(x, 0, z)
		return boden(p.x, p.z).y
	var o := boden(i.x, i.z)
	if i.z >= 6.0: return Transform3D(t.basis, o)                # dahinter ist alles eben
	if i.k in SCHIEF:
		var b := t.basis
		b.x.y = (hoch.call(sz.x * 0.5, 0.0) - hoch.call(-sz.x * 0.5, 0.0)) / sz.x
		if i.k in ["weg", "garten"]: b.z.y = (hoch.call(0.0, sz.y * 0.5) - hoch.call(0.0, -sz.y * 0.5)) / sz.y
		return Transform3D(b, o)
	if not i.k in MITTIG: o.y = maxf(o.y, _rand(i).y - 0.3)
	return Transform3D(t.basis, o)

## Tiefste und höchste Ecke
func _rand(i: Dictionary) -> Vector2:
	var h := Array(Bau.corners(Bau.size(i.k), i.x, i.z, i.r)).map(func(p: Vector2) -> float: return boden(p.x, p.y).y)
	return Vector2(h.min(), h.max())

# --- Bilder --------------------------------------------------------------------

## Ein Ding als Vorschau: Mitte im Ursprung, Vorderseite nach -z
static func bild(k: String) -> Node3D:
	var out := Node3D.new()
	var um := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)      # diese Modelle schauen nach +z
	match k:
		"huette": _mi(out, Meshes.hut(), um)
		"melkplatz": _mi(out, Meshes.stall_barn())                   # offen nach hinten, dort wird gemolken (siehe Handwork.lay)
		"kessel_hand": _mi(out, Meshes.kettle())
		"schrank": _mi(out, Meshes.closet(), um)
		"automat": _mi(out, Meshes.kaesomat(), um)
		"karte": _mi(out, Meshes.board(), um)
		"garten": _mi(out, Models.mesh("garten"), um)
		"bienen":
			_mi(out, Models.mesh("bienen"), um)
			var b := _mi(out, Models.mesh("biene"), Meshes.at(-0.2, 1.25, -0.5), "biene")
			b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		"leine":
			_mi(out, Models.mesh("leine"), um)
			_mi(out, Models.mesh("waesche"), um.translated(Vector3(0, 2.4, 0)), "waesche")
		"presse_hand":
			var p := Node3D.new()
			p.transform = Transform3D(um.basis, Vector3(0.3, 0, 0.35))
			out.add_child(p)
			_mi(p, Models.mesh("presse"))
			_mi(p, Models.mesh("kaesetisch"), Meshes.at(-0.3, 0, 0))
			_mi(p, Models.mesh("pressplatte"), Meshes.at(0, 1.7, 0))
			_mi(p, Models.mesh("hebel"), Meshes.xf(Vector3(0, 2.62, 0.2), Vector3(0, 0, 20)))
		"rampe":
			_mi(out, Models.mesh("rampe"), Meshes.at(-0.6, 0, 1.5))
			_mi(out, Models.mesh("palette"), Meshes.at(0, 0, -2.1))
		"kuh":
			var c := Kuh.new()
			c.baue(Bau.all("kuh").size() + 1, Farm.level("rasse"))
			c.transform = Transform3D(um.basis, Vector3(0, 0, 0.38))
			out.add_child(c)
		"helper":
			_mi(out, Models.mesh("kirampe"))
			for s: float in [-1.0, 1.0]: _schrift(out, "KI-START", Vector3(0, 3.63, -4.1 + s * 0.22), 0.6, Color("2b4a78"), s)
		"laterne": _mi(out, _lampe())
		"kuebel": _mi(out, _kuebel(Bau.all("kuebel").size()))
		"zaun": _mi(out, Meshes.fence())
		"weg": _mi(out, Models.mesh("pflaster"))
		"tor":
			var n := EmpireView.total()
			_mi(out, Buildings.gate(n).done())
			for s: float in [-1.0, 1.0]: _schrift(out, "KÄSE-IMPERIUM", Vector3(0, Buildings.gate_h(n) - 0.4, 0.4 * s), 1.3, Color("ffe27a"), s)
		"denkmal": _mi(out, Buildings.statue(EmpireView.total()).done(), um)
	return out

static func _mi(p: Node3D, m: Mesh, t := Transform3D.IDENTITY, wie := "") -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.transform = t
	if wie != "": mi.name = wie
	p.add_child(mi)
	return mi

## Schrift auf einem Schild, h = Höhe der Buchstaben, s = -1 schaut nach vorn, 1 nach hinten
static func _schrift(p: Node3D, text: String, at: Vector3, h: float, col: Color, s := -1.0) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = h / 58.0
	l.modulate = col
	l.outline_size = 0
	l.double_sided = false
	l.position = at
	l.rotation.y = PI if s < 0.0 else 0.0
	p.add_child(l)
	return l

static var _netze := {}
static func _lampe() -> ArrayMesh:
	if not _netze.has("lampe"): _netze.lampe = Buildings.lamp()
	return _netze.lampe

static func _kuebel(uid: int) -> ArrayMesh:
	var f := uid % TOEPFE.size()
	if not _netze.has(f):
		var k := Buildings.Kit.new()
		k.coarse = true
		k.at("kuebel", 0, 0, 0, Vector3.ONE, 0.0, Color(TOEPFE[f]))
		_netze[f] = k.done()
	return _netze[f]

## Rauch aus einem Kamin
static func rauch() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.mesh = Meshes.tinted("puff", Color("f4efe8"))
	p.amount = 9
	p.lifetime = 5.0
	p.preprocess = 5.0
	p.direction = Vector3(0.25, 1, 0)
	p.spread = 7.0
	p.gravity = Vector3(0.12, 0.05, 0)
	p.initial_velocity_min = 0.7
	p.initial_velocity_max = 1.0
	p.angular_velocity_min = -20.0
	p.angular_velocity_max = 20.0
	p.scale_amount_min = 0.7
	p.scale_amount_max = 1.1
	p.scale_amount_curve = Curve.new()
	for c: Vector2 in [Vector2(0, 0.25), Vector2(0.45, 0.9), Vector2(0.75, 0.8), Vector2(1, 0)]: p.scale_amount_curve.add_point(c)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p

# --- Aufstellen -------------------------------------------------------------------

func _shop() -> void:
	var t := shop_xf()
	var n := Node3D.new()
	n.transform = Transform3D(t.basis, boden(t.origin.x, t.origin.z))
	_da.add_child(n)
	_mi(n, Models.mesh("shop"))
	_schrift(n, "SHOP", Vector3(0.03, 4.02, -2.13), 1.0, Color("c8372c"))
	_schrift(n, "SHOP", Vector3(0.03, 4.02, -1.8), 0.8, Color("ffe9b0"), 1.0)
	_koerper(n, "shop")

func _koerper(n: Node3D, k: String) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = EmpireView.LAYER | (Track.SICHT if k in ["shop", "tor", "denkmal"] else 0)
	b.collision_mask = 0
	for x: Array in FEST[k]:
		var cs := CollisionShape3D.new()
		cs.shape = BoxShape3D.new()
		cs.shape.size = Vector3(x[2], x[4], x[3])
		cs.position = Vector3(x[0], x[4] * 0.5, x[1])
		b.add_child(cs)
	n.add_child(b)

func refresh() -> void:
	_rev = Bau.rev
	var da := {}
	for i in Bau.items:
		if not i.k in EINZELN: continue
		da[i.uid] = true
		var mit := EmpireView.total() if i.k in ["tor", "denkmal"] else 0
		if _an.has(i.uid) and _an[i.uid].mit != mit: _weg(i.uid)
		if not _an.has(i.uid): _an[i.uid] = {"k": i.k, "node": _neu(i.k), "mit": mit}
		_stelle(_an[i.uid].node, i)
	for uid: int in _an.keys(): if not da.has(uid): _weg(uid)
	_viele()
	_fahrt()
	_wiese()
	_frei = 12

func _weg(uid: int) -> void:
	_regt.erase(uid)
	_met.erase(uid)
	_an[uid].node.queue_free()
	_an.erase(uid)

func _neu(k: String) -> Node3D:
	var n := Node3D.new()
	var b := bild(k)
	b.name = "Bild"
	n.add_child(b)
	_da.add_child(n)
	if FEST.has(k): _koerper(n, k)
	if k == "huette":
		var q := rauch()
		q.position = Vector3(-2.72, 8.4, 1.2)
		n.add_child(q)
		var wand := StaticBody3D.new()             # hält nur die Kamera draußen
		wand.collision_layer = Track.SICHT
		wand.collision_mask = 0
		wand.rotation.y = PI
		var form := CollisionShape3D.new()
		form.shape = Meshes.hut().create_trimesh_shape()
		wand.add_child(form)
		n.add_child(wand)
	return n

func _stelle(n: Node3D, i: Dictionary) -> void:
	var t := _lage(i)
	for w: String in ["waesche", "biene"]:
		if n.get_node("Bild").has_node(w): _regt[i.uid] = n.get_node("Bild/" + w)
	if n.transform == t and n.has_meta("steht"): return
	n.transform = t
	n.set_meta("steht", true)
	if n.has_node("Sockel"): n.get_node("Sockel").free()
	if i.k in SCHIEF or i.k in ["helper", "kessel_hand"] or i.z >= 6.0: return
	var tief: float = t.origin.y - _rand(i).x
	if tief > 0.35 and i.k != "melkplatz" or tief > 0.6: _sockel(n, Vector2(17.6, 2.6) if i.k == "tor" else Bau.size(i.k) * (1.14 if i.k == "bienen" else 1.0), tief)

## Steinsockel unter Dingen, die sonst am Hang in der Luft stünden
func _sockel(n: Node3D, sz: Vector2, tief: float) -> void:
	var teile := []
	var m := ceili((tief + 0.25) / 0.38)
	for j in m:
		var w := 0.94 + 0.03 * (j % 2) + 0.012 * j
		teile.append([Meshes.box(sz.x * w, 0.36, sz.y * w), Meshes.at(0, 0.02 - 0.19 - j * 0.38, 0), Color("b8ac98").lerp(Color("8f8678"), 0.35 * (j % 2) + 0.1 * j)])
		teile.append([Meshes.box(sz.x * w - 0.12, 0.04, sz.y * w - 0.12), Meshes.at(0, -0.36 - j * 0.38, 0), Color("6a6258")])
	_mi(n, Meshes.merge(teile), Transform3D.IDENTITY, "Sockel")

func _viele() -> void:
	var lagen := {}
	for i in Bau.items:
		if not i.k in VIELE or i.uid == Bau.lifted or not visible and weicht(i): continue
		lagen.get_or_add(i.k if i.k != "kuebel" else "kuebel%d" % (i.uid % TOEPFE.size()), []).append(_lage(i))
	_orte = lagen
	for k: String in _mm: _mm[k].visible = lagen.has(k)
	for k: String in lagen:
		if not _mm.has(k):
			var netz: Mesh = _lampe() if k == "laterne" else Meshes.fence() if k == "zaun" else Models.mesh("pflaster") if k == "weg" else _kuebel(int(k.right(1)))
			_mm[k] = Meshes.many(netz, 0)
			if k == "weg": _mm[k].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			_da.add_child(_mm[k])
		var mm: MultiMesh = _mm[k].multimesh
		if mm.instance_count < lagen[k].size(): mm.instance_count = lagen[k].size() + 7
		mm.visible_instance_count = lagen[k].size()
		for j in lagen[k].size(): mm.set_instance_transform(j, lagen[k][j])

## Losfahren und heimkommen
func _fahrt() -> void:
	if g == null: return
	for i in Bau.items:
		if _an.has(i.uid): _an[i.uid].node.visible = i.uid != Bau.lifted and (visible or not weicht(i))
	if VIELE.any(func(k: String) -> bool: return not Bau.first(k).is_empty()): _viele()
	g.secrets.folge(visible)

## Gras und Trittsteine unter allem, was dasteht, ausblenden
func _wiese() -> void:
	var platz := []
	for i in Bau.items:
		if Bau.shown(i) and not i.k in ["laterne", "zaun", "garten"] and i.z < 45.0 and absf(i.x) < 45.0: platz.append([Bau.xf(i).affine_inverse(), Bau.size(i.k, i.get("s", "")) * 0.5])
	platz.append([shop_xf().affine_inverse(), Bau.SHOP[3] * 0.5])
	g.track.maehen(platz)

# --- Betrieb ------------------------------------------------------------------------

func _process(dt: float) -> void:
	if g == null: return
	_check -= dt
	if _check <= 0.0:
		_check = 0.5
		if Farm.has("helper") == Bau.first("helper").is_empty(): Bau.sync()      # Stufe direkt gesetzt (Test, Bot)
	if _rev != Bau.rev: refresh()
	var t := Time.get_ticks_msec() * 0.003
	for uid: int in _regt:
		var n: Node3D = _regt[uid]
		if n.name == &"biene":
			n.rotation.y = -t * 0.45
			n.position.y = 1.25 + 0.18 * sin(t * 1.1)
		else: n.basis = Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, 0.16 * sin(t * 0.55) + 0.09 * sin(t * 1.27 + 1.0) - 0.06)
	for uid: int in _an:                          # Schrank, Käsomat und Bergkarte hüpfen kurz, wenn man zu ihnen kommt
		if not _an[uid].k in ["schrank", "automat", "karte"]: continue
		var n: Node3D = _an[uid].node
		var nah: bool = g.walker.active and g.walker.position.distance_to(n.position) < 2.9
		if nah and not _met.get(uid, false):
			n.create_tween().tween_property(n.get_node("Bild"), "scale", Vector3.ONE, 0.7).from(Vector3(1.08, 0.88, 1.08)).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		_met[uid] = nah

## Wurde dem Spieler etwas auf den Kopf gestellt? Dann steht er gleich daneben.
func _physics_process(_dt: float) -> void:
	if _frei <= 0 or g == null or not g.walker.active: return
	_frei -= 1
	_kapsel.transform.origin = g.walker.position + Vector3.UP * 1.0
	if get_world_3d().direct_space_state.intersect_shape(_kapsel, 1).is_empty(): return
	var p := Bau.spot("laterne", g.walker.position.x, g.walker.position.z)
	g.walker.place(-p[1], p[0] - Track.cx(-p[1]))
	_frei = 0

## Wo man sich umzieht: möglichst dicht vor dem Schrank, mit freiem Blick für die Kamera. Eigenes +z zeigt zur Kamera.
func anprobe() -> Transform3D:
	var i := Bau.first("schrank")
	var t := Bau.xf(i)
	var dreh := deg_to_rad(i.r) - PI
	var p := Bau.front(i, 1.2)
	for wo: Vector2 in [Vector2(0, -2.1), Vector2(-2.0, -2.1), Vector2(2.0, -2.1), Vector2(-3.4, -0.4), Vector2(3.4, -0.4), Vector2(-5.5, -0.4), Vector2(5.5, -0.4), Vector2(-7.5, 0), Vector2(7.5, 0), Vector2(0, 3.5), Vector2(0, 6)]:
		var q := t * Vector3(wo.x, 0, wo.y)
		if not Bau.fits_round(q.x, q.z, 0.4): continue
		for w: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.5, -1.5, 2.3, -2.3, PI]:
			if _blickfrei(q, Basis(Vector3.UP, dreh + w)): return Transform3D(Basis(Vector3.UP, dreh + w), boden(q.x, q.z))
	return Transform3D(Basis(Vector3.UP, dreh), boden(p.x, p.z))

static func _blickfrei(p: Vector3, b: Basis) -> bool:
	return [1.0, 2.0, 3.0, 3.9].all(func(d: float) -> bool:
		var q := p + b * Vector3(-0.26 * d, 0, d)
		return Bau.fits_round(q.x, q.z, 0.6))

## Was man hier anfassen kann (Taste E), wie bei hand.spots()
func spots() -> Array:
	if not visible: return []
	var p := shop_xf() * Vector3(0.8, 0, -Bau.SHOP[3].y * 0.5 - 0.9)
	return [{"pos": boden(p.x, p.z), "r": 3.2, "text": "Shop: bei Oma Resi einkaufen", "go": g.open_panel.bind("shop")}]
