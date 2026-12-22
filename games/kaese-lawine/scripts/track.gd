class_name Track
extends Node3D
## Der Berg: Höhenprofil, Mesh, Hindernisse. s = Strecke bergab (z = -s), lat = seitlich zur Bahnmitte.
## Gleicher Seed (Kalenderwoche) = gleicher Berg.

const FINISH := 610.0
const HALF := 16.0
const BACK := 175.0            # so weit reicht das Plateau hinter dem Start (s = -BACK)
const SICHT := 16               # diese Ebene prüft nur die Kamera
const WIDE := 88.0             # halbe Breite des Plateaus
const SMASH := {"fence": 1.0, "hay": 2.0, "can": 3.0, "cow": 6.0, "tree": 4.0, "rock": 9.0, "coin": 2.0,
	"stand": 7.0, "kiste": 2.0, "fahne": 1.5, "kegel": 3.0, "schaf": 4.0, "traktor": 15.0, "zapfen": 5.0, "pinguin": 4.0, "meteor": 9.0, "alien": 4.0, "saeule": 9.0, "ring": 12.0}
const RAD := {"fence": 1.6, "hay": 1.0, "can": 0.6, "cow": 1.1, "tree": 0.5, "rock": 1.3, "coin": 1.3,
	"stand": 1.6, "kiste": 0.7, "fahne": 0.4, "kegel": 0.5, "schaf": 0.9, "traktor": 1.7, "zapfen": 0.8, "pinguin": 0.7, "meteor": 1.5, "alien": 0.7, "saeule": 0.9, "ring": 3.0,
	"boost": 2.4, "eis": 3.6, "matsch": 2.6, "lava": 2.6, "geysir": 1.2, "trampolin": 2.3, "flagge": 3.2, "pfeil_gut": 0.0, "pfeil_boese": 0.0}
const HARD := {"tree": 1, "rock": 2, "zapfen": 1, "traktor": 2, "meteor": 2, "saeule": 2}      # 1 fällt ab Baum-Größe, 2 ab Fels-Größe
const ZONE := ["boost", "eis", "matsch", "lava", "geysir", "trampolin", "ring", "flagge", "pfeil_gut", "pfeil_boese"]     # wirkt beim Drüberrollen, siehe zone()
const FLACH := ["boost", "eis", "matsch", "lava", "trampolin"]     # liegt am Hang an
const TALL := ["tree", "stand", "traktor", "zapfen", "saeule", "pfeil_gut", "pfeil_boese", "flagge", "geysir"]
const GEYSIR := 2.4            # Sekunden von Ausbruch zu Ausbruch

const BLUMEN := [          # [Modell, Blütenfarbe], Alpha < 0.9 leuchtet
	[["blume_stern", Color("fffdf0")], ["blume_busch", Color("f0508c")], ["blume_glocke", Color("5a7cf0")]],
	[["blume_stern", Color("a8d8ff")], ["blume_busch", Color("ffffff")], ["blume_glocke", Color("8ab4f4")]],
	[["blume_stern", Color("ffb03a")], ["blume_busch", Color(1.0, 0.45, 0.12, 0.5)], ["blume_glocke", Color("e84a3a")]],
	[["blume_stern", Color("c8a8ff")], ["blume_busch", Color(0.55, 1.0, 0.92, 0.5)], ["blume_glocke", Color("ff8ae8")]]]

signal zoned(c: Cheese, o: Obj)       # ein Laib berührt gerade neu eine Zone

const CLEAR := [Vector2(395, 22), Vector2(385, 26), Vector2(212, -22), Vector2(20, 21), Vector2(-3, -21), Vector2(10, 17), Vector2(-23, 2)]
const p_clear := 13.0
const TAL := Vector3(612.0, 652.0, 44.0)      # hinter dem Ziel öffnet sich das Tal fürs Dorf: von, bis, so viel breiter je Seite (auch in boden.gdshader)
const FREI := [Vector2(95, 20), Vector2(262, -20.5), Vector2(505, 21), Vector2(395, 22), Vector2(212, -22), Vector2(20, 21)]     # hier wohnen Geheimnisse: keine Häuser

class Obj:
	var kind: String
	var s: float
	var lat: float
	var pos: Vector3
	var yaw: float
	var node: MeshInstance3D
	var gold := false
	var alive := true
	var vel := Vector3.ZERO
	var up := 0.0
	var amp := 0.0         # pendelt so weit zur Seite
	var speed := 1.0
	var phase := 0.0
	var grp := 0           # Kegel einer Gruppe
	var extra := false     # gehört zur Fahrt-Art, nicht zur Strecke
	var seen := -9.0       # letzte Berührung (nur Zonen)
	var hit := false       # Torlauf: getroffen
	var tween: Tween

static var a1 := 14.0
static var a2 := 5.0

var buckets: Array = []       # je 10 m Strecke eine Liste
var objs: Array[Obj] = []
var line: Array[Vector2] = [] # sichere Linie (s, lat), an ihr liegen die Münzen
var flying: Array[Obj] = []
var parts: Array[String] = []  # Abschnitte dieser Fahrt, von oben nach unten
var marks: Array = []          # [Abschnitt, Beginn], für Tests und Bilder
var clock := 0.0               # läuft ab dem Start, bewegt Pendler und Fontänen
var held := INF                # so weit ist dein Laib: Kegel zittern, wenn er kommt
var _kit := {}
var _sicht := 1.0             # Grafikstufe, siehe sicht()
var _pool: Array[MeshInstance3D] = []      # Knoten werden wiederverwendet
var _deco: Array[MeshInstance3D] = []
var _seed := 0
var _rasen: Array = []         # Gras und Trittsteine am Hof: [MultiMesh, Nummer, Lage, Weltpunkt, gemäht], siehe maehen()
var _h := PackedFloat32Array()
var _noise := FastNoiseLite.new()
var dorf := Dorf.new()                       # Unterkäsingen
var boden: Boden                             # Aussehen des Geländes, siehe boden.gd

func setup(seed_value: int) -> void:
	a1 = Maps.m().a1
	a2 = Maps.m().a2
	_noise.seed = seed_value
	_noise.frequency = 0.03
	var y := 0.0
	for i in 760:
		_h.append(y)
		y -= (0.30 + 0.12 * cos(i / 40.0)) * smoothstep(-5.0, 15.0, i) * (1.0 - smoothstep(600.0, 635.0, i))
	for i in 80:
		buckets.append([])
	boden = Boden.new()
	_terrain()
	_layout(seed_value)
	_decor(seed_value)
	boden.hof()
	boden.schatten(self)
	_teilen()
	boden.fertig()

static func cx(s: float) -> float:
	return (a1 * sin(s / 70.0) + a2 * sin(s / 37.0)) * smoothstep(0.0, 90.0, s) * (1.0 - smoothstep(560.0, 640.0, s))

static func dcx(s: float) -> float:
	return (cx(s + 1.0) - cx(s - 1.0)) * 0.5

## Halbe Breite der ebenen Fläche: oben das weite Plateau, am Start läuft es trichterförmig zur Piste zu
static func half(s: float) -> float:
	return HALF + (WIDE - HALF) * (1.0 - smoothstep(-14.0, 6.0, s)) + TAL.z * smoothstep(TAL.x, TAL.y, s)

func height(s: float, lat: float) -> float:
	var c := clampf(s, 0.0, 758.0)
	var i := int(c)
	var y := lerpf(_h[i], _h[i + 1], c - i)
	for r: float in Maps.m().ramps:
		var u := s - r
		if u > -16.0 and u <= 0.0:
			y += 2.6 * smoothstep(-16.0, 0.0, u)
		elif u > 0.0 and u < 3.0:
			y += 2.6 * (1.0 - u / 3.0)
	var d := absf(lat) - half(s)
	if d > 0.0:
		y += 0.055 * d * d if d < 9.0 else 4.455 + 0.99 * (d - 9.0)
		y += _noise.get_noise_2d(lat, s) * minf(d, 14.0) * 0.5
		if s > 572.0 and d > 28.0: y -= 0.86 * (d - 28.0) * smoothstep(572.0, 603.0, s)      # ums Dorf runde Hügel statt Wände
	if s > 625.0:                                           # Dorf: die Seiten steigen sanft an, hinter dem Platz geht es den Kirchberg hinauf
		y += 0.19 * maxf(absf(lat) - 26.0, 0.0) * smoothstep(628.0, 660.0, s)
		var u := s - 700.0
		if u > 0.0: y += 0.31 * u * u / (u + 9.0) - 0.22 * maxf(u - 78.0, 0.0)
	if s < -BACK:
		y += (-BACK - s) * 1.1
	return y

func world(s: float, lat: float, up := 0.0) -> Vector3:
	return Vector3(cx(s) + lat, height(s, lat) + up, -s)

func _terrain() -> void:
	_ground(0.0, 244, 44)                                   # Piste bis zum Ziel
	_ground(FINISH - 5.0, 45, 46, 2.0)                      # Tal mit dem Dorf, grobes Netz
	_ground(-(BACK + 25.0), int((BACK + 25.0) / 2.5), 100)  # Plateau

func _ground(from: float, rows: int, cols: int, grob := 1.0) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rows + 1:
		var s := from + r * 2.5 * grob
		for c in cols + 1:
			var lat := (c - cols / 2.0) * 2.3 * grob
			var d := absf(lat) - half(s) + HALF
			var g := Maps.col("g1") if posmod(floori(s / 7.5), 2) == 0 else Maps.col("g2")
			if s < 0.0: g = Maps.col("g1").lerp(Maps.col("g2"), 0.5 + _noise.get_noise_2d(lat, s))
			if s < -BACK: d += -BACK - s
			if d > HALF - 1.0:
				g = Maps.col("side").lerp(Maps.col("rock"), smoothstep(24.0, 38.0, d))
				g = g.lerp(Maps.col("peak"), smoothstep(40.0, 47.0, d + _noise.get_noise_2d(s * 2.0, lat) * 6.0))
			if s > FINISH - 3.0 and d < 24.0:
				g = Maps.col("goal")
			for ra: float in Maps.m().ramps:
				if s > ra - 15.0 and s < ra + 0.5 and d < HALF:
					g = Maps.col("ramp1") if int((s - ra + 20.0) / 5.0) % 2 == 0 else Maps.col("ramp2")
			st.set_color(g.lightened(absf(_noise.get_noise_2d(lat * 3.0, s * 3.0)) * 0.12))
			st.set_uv(Vector2(s, lat))
			st.add_vertex(world(s, lat, -0.5 if grob > 1.0 and r == 0 else 0.0))      # taucht unter die Piste, damit keine Fuge bleibt
	for r in rows:
		for c in cols:
			var a := r * (cols + 1) + c
			var b := a + cols + 1
			for i: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(i)
	st.generate_normals()
	st.set_material(boden.mat)
	var mesh := st.commit()
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := mesh.create_trimesh_shape()
	shape.backface_collision = true
	cs.shape = shape
	body.add_child(cs)
	var pm := PhysicsMaterial.new()
	pm.friction = 0.4
	pm.bounce = 0.1
	body.physics_material_override = pm
	add_child(body)

func _take(kind: String) -> MeshInstance3D:
	var n: MeshInstance3D
	if _pool.is_empty():
		n = MeshInstance3D.new()
		n.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		add_child(n)
	else:
		n = _pool.pop_back()
	n.mesh = _kit[kind]
	n.material_override = null
	n.visible = true
	_weite(n, kind)
	return n

## So weit ist etwas zu sehen (m). Dahinter wäre es kleiner als ein paar Bildpunkte. Flaches und Kleines wirft keinen Schatten
const WEIT := {"coin": 150.0, "can": 150.0, "kiste": 150.0, "fahne": 170.0, "kegel": 170.0, "fence": 200.0, "matsch": 200.0, "eis": 200.0, "lava": 240.0, "tree": 330.0, "haus": 340.0, "wimpel": 340.0, "ring": 300.0, "gate": 300.0}
func _weite(n: MeshInstance3D, kind: String) -> void:
	n.set_meta("art", kind)
	n.visibility_range_end = WEIT.get(kind, 230.0) * _sicht
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if kind in FLACH or kind in ["coin", "geysir"] else GeometryInstance3D.SHADOW_CASTING_SETTING_ON

## Grosse MultiMeshes (Bäume, Gras, Blumen) in Abschnitte zu 80 m zerlegen: was hinter der Kamera oder weit weg ist, wird nicht gezeichnet
func _teilen() -> void:
	for m: MultiMeshInstance3D in find_children("*", "MultiMeshInstance3D", false, false):
		var alt := m.multimesh
		if alt.instance_count < 100:
			if m.has_meta("rasen"): _merken(alt, Vector3.ZERO)
			continue
		var teile := {}
		for i in alt.instance_count: teile.get_or_add(int(floorf(-alt.get_instance_transform(i).origin.z / 80.0)), []).append(i)
		var hoch := alt.mesh.get_aabb().size.y
		for k in teile:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = alt.mesh
			mm.instance_count = teile[k].size()
			var mitte := Vector3(0, 0, -(k + 0.5) * 80.0)
			for j in teile[k].size():
				var x := alt.get_instance_transform(teile[k][j])
				if j == 0: mitte.y = x.origin.y
				x.origin -= mitte
				mm.set_instance_transform(j, x)
			var n := MultiMeshInstance3D.new()
			n.multimesh = mm
			n.position = mitte
			n.cast_shadow = m.cast_shadow
			n.material_override = m.material_override
			if m.has_meta("rasen") and k <= 0: _merken(mm, mitte)
			n.set_meta("teil", 900.0 if hoch > 3.0 else 190.0)
			n.visibility_range_end = n.get_meta("teil") * _sicht
			add_child(n)
		m.queue_free()

func _merken(mm: MultiMesh, mitte: Vector3) -> void:
	for i in mm.instance_count:
		var t := mm.get_instance_transform(i)
		if t.origin.z + mitte.z > -18.0: _rasen.append([mm, i, t, t.origin + mitte, false])

func sicht(f: float) -> void:
	_sicht = f
	for n in get_children():
		if n.has_meta("art"): _weite(n, n.get_meta("art"))
		elif n.has_meta("teil"): n.visibility_range_end = n.get_meta("teil") * maxf(f, 0.6 if n.get_meta("teil") > 500.0 else 0.0)

## Etwas aufstellen. Harte Hindernisse zu nah an der sicheren Linie werden weggelassen (dann null).
func put(kind: String, s: float, lat: float, yaw := 0.0, up := 0.0) -> Obj:
	if s < 38.0 or s > FINISH - 4.0 or not is_free(kind, s, lat):
		return null
	var o := Obj.new()
	o.kind = kind
	o.s = s
	o.lat = clampf(lat, -15.0, 15.0)
	o.yaw = yaw
	o.up = up + (1.5 if kind == "coin" else 0.0)
	o.pos = world(s, o.lat, o.up)
	o.node = _take(kind)
	if kind == "tree": o.node.mesh = Meshes.tree(int(s * 7.0 + lat * 3.0 + 99.0))
	if kind == "cow": o.node.material_override = Tiere.herde(int(s))      # vier Fleckenmuster
	_reset(o)
	objs.append(o)
	buckets[int(s / 10.0)].append(o)
	return o

func sway(o: Obj, amp: float, speed: float, phase: float) -> void:
	if o == null: return
	o.amp = amp if HARD.has(o.kind) else minf(amp, 15.0 - absf(o.lat))
	o.speed = speed
	o.phase = phase

static func need(kind: String) -> float:       # Mindestabstand zur sicheren Linie
	if HARD.has(kind): return RAD[kind] + (3.0 if HARD[kind] == 1 else 3.3)
	return {"lava": 4.4, "matsch": 4.2}.get(kind, 0.0)

func is_free(kind: String, s: float, lat: float) -> bool:
	var n := need(kind)
	if n > 0.0:
		for d in [-2.5, 0.0, 2.5]:
			if absf(line_at(minf(s + d, line[-1].x)) - lat) < n: return false
	return true

## Kulisse ohne Berührung
func deco(kind: String, s: float, lat: float, yaw := 0.0, beside := false) -> void:
	if beside:
		for p: Vector2 in FREI:
			if Vector2(s, lat).distance_to(p) < 9.0: return
	var n := _take(kind)
	n.transform = Transform3D(Basis(Vector3.UP, yaw), world(s, lat, -0.6 if beside else 0.0))
	_deco.append(n)

func _reset(o: Obj) -> void:
	o.alive = true
	o.hit = false
	o.seen = -9.0
	if o.tween: o.tween.kill()
	o.tween = null
	o.node.visible = true
	o.pos = world(o.s, o.lat, o.up)
	var b := Basis(Vector3.UP, o.yaw)
	if o.kind in FLACH:
		b = Basis(Vector3.RIGHT, -atan((height(o.s - 1.5, o.lat) - height(o.s + 1.5, o.lat)) / 3.0)) * b
	o.node.transform = Transform3D(b, o.pos + (Vector3.UP * 0.14 if o.kind in FLACH else Vector3.ZERO))
	if o.gold:
		o.gold = false
		o.node.material_override = null

func _layout(seed_value: int) -> void:
	if _kit.is_empty(): _kit = Props.kit()
	_seed = seed_value
	Strecke.new().build(self, seed_value)

## Zusätze der Fahrt-Art auf die fertige Strecke stellen (ersetzt frühere)
func dress(ride: String) -> void:
	for o: Obj in objs.filter(func(x: Obj) -> bool: return x.extra):
		_free_node(o.node)
		objs.erase(o)
		buckets[int(o.s / 10.0)].erase(o)
	if ride == "torlauf":
		var rng := RandomNumberGenerator.new()
		rng.seed = _seed + 7
		for i in Rides.TORE:
			var s := 58.0 + i * 54.0
			var o := put("flagge", s, clampf(line_at(s) + rng.randf_range(-1.5, 1.5), -11.5, 11.5))
			o.extra = true

func _free_node(n: MeshInstance3D) -> void:
	n.visible = false
	_pool.append(n)

func _decor(seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 1
	var spots: Array = [[], [], []]                        # drei Sorten im Wechsel
	for i in 420:
		var s := rng.randf_range(8.0, 700.0) if i > 90 else rng.randf_range(-BACK, -16.0)
		var lat := (rng.randf_range(26.0, 46.0) if s > 0.0 else rng.randf_range(WIDE + 2.0, WIDE + 20.0)) * (1.0 if i % 2 else -1.0)
		var k := rng.randf_range(0.8, 1.7)
		for p: Vector2 in CLEAR:       # Platz für Geheimnisse lassen
			if Vector2(s, lat).distance_to(p) < p_clear: lat = signf(lat) * rng.randf_range(38.0, 46.0)
		if s > 606.0: lat += signf(lat) * (half(s) - HALF)           # im Tal rückt der Wald hinter das Dorf
		spots[[0, 1, 0, 1, 2][i / 2 % 5]].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(k * rng.randf_range(0.9, 1.1), k, k * rng.randf_range(0.9, 1.1))), world(s, lat, -0.4)))
	for i in 3: _many(Meshes.tree(i, "wind"), spots[i])
	_grass(rng)
	_yard(rng)
	_prop(Teile.raw("strecke", "ziel"), FINISH, 0.0, 0.0)
	dorf.setup(self)
	add_child(dorf)

## Viele gleiche Dinge in einem Zug zeichnen
func _many(mesh: Mesh, at: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Was auf dem Hof fest steht: Trittsteine vom Startplatz zum Shop und ein Zaun am Rand. Alles andere stellt Hofdinge auf.
func _yard(rng: RandomNumberGenerator) -> void:
	var at: Array = []
	var a := Vector2(-4.4, 1.6)
	var t := Hofdinge.shop_xf() * Vector3(0, 0, -Bau.SHOP[3].y * 0.5 - 0.7)
	var b := Vector2(-t.z, t.x)
	var n := int(a.distance_to(b) / 0.95)
	for j in n:
		var p := a.lerp(b, (j + 0.5) / n) + Vector2(0.22 if j % 2 else -0.22, rng.randf_range(-0.12, 0.12))
		at.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.15)), world(p.x, p.y)))
	_many(Models.mesh("trittstein"), at).set_meta("rasen", true)
	at = []
	for i in 5: at.append(Transform3D(Basis(Vector3.UP, PI / 2 + rng.randf_range(-0.08, 0.08)), world(5.0 + i * 2.95, 25.2 - maxf(i - 1.0, 0.0) * 0.6)))
	_many(Meshes.fence(), at)

## Blendet Gras und Trittsteine unter Gebautem aus. platz: [[Lage umgekehrt, halbe Größe], ...]
func maehen(platz: Array) -> void:
	for r: Array in _rasen:
		var weg := false
		for q: Array in platz:
			var p: Vector3 = q[0] * r[3]
			if absf(p.x) < q[1].x + 0.15 and absf(p.z) < q[1].y + 0.15:
				weg = true
				break
		if weg != r[4]:
			r[4] = weg
			r[0].set_instance_transform(r[1], r[2] if not weg else Transform3D(Basis.from_scale(Vector3.ONE * 0.001), r[2].origin + Vector3.DOWN * 3.0))

func _grass(rng: RandomNumberGenerator) -> void:   # Büschel und Blumen: man spürt das Tempo
	var tuft := Maps.col("tuft")
	var kinds: Array = [[Meshes.tinted("gras", tuft, tuft, "gras"), 1500]]
	for f: Array in BLUMEN[Maps.cur]: kinds.append([Meshes.tinted(f[0], tuft, f[1], "gras"), 220])
	for k in kinds:
		var at: Array = []
		for i: int in k[1]:
			var s := rng.randf_range(-40.0, 605.0) if i % 5 else rng.randf_range(-10.0, 22.0)      # auf dem Hof dichter
			var lat := rng.randf_range(-26.0, 26.0)
			if Bau.FEST.any(func(f: Array) -> bool: return Vector2(lat, -s).distance_to(Vector2(f[0], f[1])) < f[2]): continue
			at.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4)), world(s, lat)))
		_many(k[0], at).set_meta("rasen", true)

func _at(s: float, lat: float, yaw: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, yaw), world(s, lat))

func _prop(mesh: Mesh, s: float, lat: float, yaw: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.transform = _at(s, lat, yaw)
	add_child(mi)
	return mi

func line_at(s: float) -> float:
	for i in range(1, line.size()):
		if line[i].x >= s:
			var a := line[i - 1]
			var b := line[i]
			return lerpf(a.y, b.y, smoothstep(0.0, 1.0, (s - a.x) / maxf(b.x - a.x, 0.01)))
	return line[-1].y

func near(s: float) -> Array:
	var out: Array = []
	var b := int(s / 10.0)
	for i in range(maxi(b - 1, 0), mini(b + 2, buckets.size())):
		out.append_array(buckets[i])
	return out

## Neue Hindernisse für die nächste Fahrt (gleiche Nummer = gleicher Aufbau)
func relay(seed_value: int) -> void:
	for o in objs:
		if o.tween: o.tween.kill()
		_free_node(o.node)
	for n in _deco: _free_node(n)
	_deco.clear()
	objs.clear()
	flying.clear()
	line.clear()
	parts.clear()
	marks.clear()
	for b in buckets: b.clear()
	_layout(seed_value)

func revive() -> void:
	flying.clear()
	clock = 0.0
	for o in objs: _reset(o)

static func breaks(kind: String, size: int) -> bool:      # bricht unter einem Laib dieser Größe
	return size >= [0, Economy.TREE_LEVEL, Economy.ROCK_LEVEL][HARD.get(kind, 0)]

static func up_now(o: Obj, t: float) -> float:            # Fontäne: 0 = still, 1 = volle Höhe
	var u := fposmod(t + o.phase, GEYSIR)
	return smoothstep(0.0, 0.2, u) * (1.0 - smoothstep(0.9, 1.2, u))

## Ein Laib ist über einer Zone
func zone(c: Cheese, o: Obj, dt: float) -> void:
	var p := c.global_position
	if o.kind == "flagge":
		if c.role == "lead" and c.s >= o.s:
			o.alive = false
			o.hit = c.s - o.s < 4.0 and absf(c.lat - o.lat) < RAD.flagge + 0.3
			zoned.emit(c, o)
		return
	if o.kind == "ring":
		if c.role == "lead" and absf(p.z - o.pos.z) < 1.0 and Vector2(p.x - o.pos.x, p.y - o.pos.y).length() < RAD.ring + c.r * 0.3:
			c.smashed.emit(c, o)
		return
	if o.kind.begins_with("pfeil") or not c.grounded:
		return
	if Vector2(p.x - o.pos.x, p.z - o.pos.z).length() > RAD[o.kind] + c.r * 0.35:
		return
	match o.kind:
		"boost":
			if -c.linear_velocity.z < c.top * 1.5: c.linear_velocity.z -= 42.0 * dt
		"eis": c.slip = 0.25
		"matsch": c.linear_velocity.z *= 1.0 - 1.6 * dt
		"lava":
			c.linear_velocity.z *= 1.0 - 0.8 * dt
			c.hp = maxf(c.hp - 0.3 * minf(c.dmg, 1.0) * dt, minf(c.hp, 0.1))
		"geysir":
			if up_now(o, clock) < 0.5: return
			c.linear_velocity.y = 15.0
		"trampolin": c.linear_velocity.y = 9.5
	if clock - o.seen > 0.6 and c.role == "lead":
		zoned.emit(c, o)
	if c.role == "lead": o.seen = clock

func gild(from: float) -> void:                 # eine Kuh wird golden
	var c := objs.filter(func(o: Obj) -> bool: return o.kind == "cow" and o.s > from)
	if c.is_empty():
		return
	var o: Obj = c.pick_random()
	o.gold = true
	var m: ShaderMaterial = Tiere.herde(int(o.s)).duplicate()
	m.set_shader_parameter("tint", Color(1.6, 1.0, 0.15))
	m.set_shader_parameter("glow", 0.7)
	o.node.material_override = m

func fell(o: Obj, dir: Vector3) -> void:      # Baum kippt in Rollrichtung um
	o.alive = false
	var axis := Vector3.UP.cross(dir).normalized()
	var from := o.node.transform.basis
	var tilt := func(a: float) -> void:
		if not o.alive:
			o.node.transform.basis = Basis(axis, a) * from
	o.tween = o.node.create_tween()
	o.tween.tween_method(tilt, 0.0, 1.5, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)

func plopp(o: Obj) -> void:                   # Ring oder Tor getroffen: springt auf und verschwindet
	o.tween = o.node.create_tween()
	o.tween.tween_property(o.node, "scale", Vector3.ONE * 1.35, 0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	o.tween.tween_property(o.node, "scale", Vector3(0.02, 0.02, 0.02), 0.16).set_ease(Tween.EASE_IN)
	o.tween.tween_callback(o.node.hide)

func feder(o: Obj) -> void:                   # Trampolin schwingt nach
	if o.node == null: return
	if o.tween: o.tween.kill()
	o.tween = o.node.create_tween()
	for h in [0.3, 1.9, 0.6, 1.3, 1.0]: o.tween.tween_property(o.node, "scale:y", h, 0.09).set_trans(Tween.TRANS_SINE)

func launch(o: Obj, v: Vector3) -> void:      # Kuh fliegt
	o.alive = false
	o.vel = v
	flying.append(o)

## Bäume direkt vor der Kamera ausblenden, damit sie nie die Sicht verdecken
func clear_view(cam: Vector3) -> void:
	for o: Obj in near(-cam.z):
		if o.alive and o.kind in TALL or o.kind == "tree":
			o.node.visible = Vector2(o.pos.x - cam.x, o.pos.z - cam.z).length() > 4.5
	for o in flying:
		o.node.visible = o.node.position.distance_squared_to(cam) > 110.0

func _swing(o: Obj) -> void:                  # Traktor, Schafe, Pinguine, Aliens pendeln quer zur Piste
	var a := clock * o.speed + o.phase
	o.pos = world(o.s, o.lat + sin(a) * o.amp, o.up)
	var face := PI / 2 if cos(a) > 0.0 else -PI / 2
	var yaw := lerp_angle(o.node.rotation.y, face, 0.15)
	var b := Basis(Vector3.UP, yaw)
	var y := 0.0
	if o.kind == "pinguin":                    # watschelt, und wenn er schnell ist, geht es auf dem Bauch weiter
		var bauch := smoothstep(0.55, 0.8, absf(cos(a))) if int(o.phase * 2.5 + o.s) % 2 == 0 else 0.0
		b = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, bauch * 1.42)
		y = bauch * 0.42 + sin(bauch * PI) * 0.45
	elif o.kind == "traktor": y = absf(sin(clock * 19.0)) * 0.06
	else:                                      # ducken, abspringen, strecken, landen. Beine und Ohren folgen im Shader
		var u := fposmod(clock * (2.2 if o.kind == "schaf" else 1.5) + o.phase * 1.7, 1.0)
		var sy := 1.0
		if u < 0.22: sy = 1.0 - 0.2 * sin(u / 0.22 * PI)
		else:
			var f := (u - 0.22) / 0.78
			y = 4.0 * f * (1.0 - f) * (0.55 if o.kind == "schaf" else 0.8)
			sy = 1.0 + 0.16 * cos(f * PI * 0.5) * smoothstep(0.0, 0.15, f)
		b = b.scaled_local(Vector3(1.0 / sqrt(sy), sy, 1.0 / sqrt(sy)))
	o.node.transform = Transform3D(b, o.pos + Vector3.UP * y)

func _process(dt: float) -> void:
	clock += dt
	var t := Time.get_ticks_msec() * 0.003
	for o in objs:
		if not o.alive:
			continue
		if o.kind == "coin":
			o.node.rotation.y = t + o.s
		elif o.kind == "kegel":
			var nah := clampf(1.0 - (o.s - held) / 30.0, 0.0, 1.0) if o.s > held else 0.0
			if nah > 0.0: o.node.rotation.z = sin(clock * 46.0 + o.lat * 7.0) * 0.09 * nah
		elif o.kind == "geysir":
			o.node.scale = Vector3(1.0, maxf(up_now(o, clock), 0.02), 1.0)
		elif o.amp > 0.0:
			_swing(o)
	for o in flying:
		o.vel.y -= Maps.m().grav * dt
		o.node.position += o.vel * dt
		o.node.rotate(Vector3(0.6, 0.3, 0.7).normalized(), 7.0 * dt)
