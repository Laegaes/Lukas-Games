class_name Tiere
extends RefCounted
## Baut aus models/*.glb (Quelle tools/blender/tiere.py) die Tiere zusammen: ein Netz je Tier, bewegt von shaders/tier.gdshader.

const ART := {"kuh": 0, "maus": 1, "schaf": 2, "pinguin": 3, "alien": 4, "vogel": 5}
## Kuhsorten: [Fell, Flecken, Zubehör, Eigenlicht, Regenbogenflecken]. Reihenfolge wie Farm.BREEDS
const RASSEN := [["fbf6ea", "382e2c", "", 0.12, false], ["f6e2c0", "8e5230", "berg", 0.12, false], ["fff2ea", "dc3c2c", "turbo", 0.12, false], ["f2eaff", "6a4a9e", "edel", 0.14, false],
	["ffb0e4", "c83aa4", "disco", 0.2, false], ["ffc83a", "fff0a0", "gold", 0.35, false], ["cfe2f8", "3e56b0", "raum", 0.2, false], ["fffaf0", "ff8ad0", "legende", 0.3, true]]

static var _roh := {}
static var _netze := {}
static var _stoffe := {}

## Teile einer Datei: {"teile": {name: Arrays}, "pv": Drehpunkte}
static func roh(datei: String) -> Dictionary:
	if not _roh.has(datei):
		var n: Node = (load("res://models/%s.glb" % datei) as PackedScene).instantiate()
		var pv := PackedVector3Array()
		pv.resize(16)
		var teile := {}
		var netze := {}
		for c: Node in n.find_children("*", "Node3D", true, false):
			var t := String(c.name)
			if c is MeshInstance3D:
				netze[t] = (c as MeshInstance3D).mesh
				teile[t] = netze[t].surface_get_arrays(0)
			elif t.begins_with("p") and t.substr(1).is_valid_int(): pv[int(t.substr(1))] = (c as Node3D).position
		n.free()
		_roh[datei] = {"teile": teile, "pv": pv, "netze": netze}
	return _roh[datei]

## Mehrere Teile einer Datei zu einem Netz fügen
static func netz(datei: String, teile: Array, stoff: Material) -> ArrayMesh:
	var key := datei + "|" + "+".join(teile) + "|%d" % stoff.get_instance_id()
	if not _netze.has(key) and teile.size() == 1 and roh(datei).netze.has(teile[0]):      # unverändert: behält die Fernstufen vom Import
		_netze[key] = roh(datei).netze[teile[0]].duplicate()
		_netze[key].surface_set_material(0, stoff)
	if not _netze.has(key):
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector3Array()
		a[Mesh.ARRAY_NORMAL] = PackedVector3Array()
		a[Mesh.ARRAY_COLOR] = PackedColorArray()
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array()
		a[Mesh.ARRAY_TEX_UV2] = PackedVector2Array()
		a[Mesh.ARRAY_INDEX] = PackedInt32Array()
		for t: String in teile:
			var r: Array = roh(datei).teile[t]
			var base: int = a[Mesh.ARRAY_VERTEX].size()
			for k: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2]: a[k].append_array(r[k])
			a[Mesh.ARRAY_COLOR].append_array(r[Mesh.ARRAY_COLOR] if t != "helm" else getoent(r[Mesh.ARRAY_COLOR], Color("ffd62e")))
			if base == 0: a[Mesh.ARRAY_INDEX].append_array(r[Mesh.ARRAY_INDEX])
			else: for i: int in r[Mesh.ARRAY_INDEX]: a[Mesh.ARRAY_INDEX].append(base + i)
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], Meshes.fern(teile.map(func(t: String) -> Array: return [roh(datei).netze[t], 1.0])))
		m.surface_set_material(0, stoff)
		_netze[key] = m
	return _netze[key]

## Netz und Material der kleinen Tiere
static func schaf() -> ArrayMesh: return netz("schaf", ["schaf"], stoff("schaf", "schaf", {"auge": Vector4(0.1, 1.25, 0.62, 0.15)}))
static func pinguin() -> ArrayMesh: return netz("pinguin", ["pinguin"], stoff("pinguin", "pinguin", {"auge": Vector4(0.085, 1.25, 0.72, 0.1), "gang": 1.0, "iris": Color("241a30"), "fell": Color("fffaf0"), "fleck": Color("2e3650")}))
static func alien() -> ArrayMesh: return netz("alien", ["alien"], stoff("alien", "alien", {"auge": Vector4(0.19, 1.3, 0.0, 0.1)}))

## Maus. was: "" nackt, "mafia", "arbeiter" (Latzhose, Helm, Laib auf dem Kopf), "post" (Hände oben), "rampe" (Latzhose und Helm)
static func maus(was := "", gang := 0.0, schritt := 3.2) -> ArrayMesh:
	var t: Array = {"": ["maus", "vorn"], "mafia": ["maus", "vorn", "mafia"], "post": ["maus", "hoch"], "arbeiter": ["maus", "hoch", "latz", "helm", "laib"], "rampe": ["maus", "vorn", "latz", "helm"]}[was]
	return netz("maus_klein" if was == "arbeiter" else "maus", t, stoff("maus", "maus_klein" if was == "arbeiter" else "maus", {"gang": gang, "schritt": schritt, "dir": -1.0, "neugier": 0.1 if was == "arbeiter" else 6.0, "glow": 0.25 if was == "arbeiter" else 0.0}))

## Alle Tiere schauen dorthin: der Spieler oder sein rollender Laib
static func schau(p: Vector3) -> void:
	for k: String in _stoffe: _stoffe[k].set_shader_parameter("held", p)

## Material einer Tierart. extra: weitere Werte für den Shader, gleiche Werte teilen sich ein Material
static func stoff(art: String, datei: String, extra := {}) -> ShaderMaterial:
	var key := art + datei + str(extra)
	if not _stoffe.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/tier.gdshader")
		m.set_shader_parameter("art", ART[art])
		m.set_shader_parameter("pv", roh(datei).pv)
		for k: String in extra: m.set_shader_parameter(k, extra[k])
		_stoffe[key] = m
	return _stoffe[key]

static func _sorte(rasse: int) -> Dictionary:
	var r: Array = RASSEN[rasse % RASSEN.size()]
	return {"fell": Color(r[0]), "fleck": Color(r[1]), "glow": r[3], "regen": 1.0 if r[4] else 0.0}

## Sparsame Kuh für Piste, Kuhregen und Ufo. Bewegt sich von allein
static func herde(muster := 0, gang := 0.0) -> ShaderMaterial:
	return stoff("kuh", "kuh_herde", {"seed": float(muster % 4), "gang": gang}.merged(_sorte(0)))

static func kuh_herde() -> ArrayMesh: return kuh_netz("raum" if Maps.cur == 3 else "", true)

## Kuh mit Zubehör. klein = sparsame Fassung mit denselben Drehpunkten
static func kuh_netz(zubehoer: String, klein: bool) -> ArrayMesh:
	if not klein: return netz("kuh_tier", ["kuh"] if zubehoer == "" else ["kuh", zubehoer], herde())
	if zubehoer == "": return netz("kuh_herde", ["kuh"], herde())
	roh("kuh_herde").teile[zubehoer] = roh("kuh_tier").teile[zubehoer]
	roh("kuh_herde").netze[zubehoer] = roh("kuh_tier").netze[zubehoer]
	return netz("kuh_herde", ["kuh", zubehoer], herde())

static func getoent(c: PackedColorArray, f: Color) -> PackedColorArray:
	var out := c.duplicate()
	for i in out.size(): out[i] = Color(out[i].r * f.r, out[i].g * f.g, out[i].b * f.b, out[i].a)
	return out

## Unbewegt in ein Sammelnetz der Fabrik einbauen (Buildings.Kit). hut färbt den Helm
static func ins_kit(k: Buildings.Kit, datei: String, teile: Array, t: Transform3D, hut := Color.WHITE) -> void:
	for id: String in teile:
		var r: Array = roh(datei).teile[id]
		var base := k.v.size()
		k.v.append_array(t * (r[Mesh.ARRAY_VERTEX] as PackedVector3Array))
		k.n.append_array(Transform3D(t.basis.orthonormalized(), Vector3.ZERO) * (r[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		k.c.append_array(r[Mesh.ARRAY_COLOR] if id != "helm" else getoent(r[Mesh.ARRAY_COLOR], hut))
		for i: int in r[Mesh.ARRAY_INDEX]: k.i.append(base + i)

# --- KI-Fahrer: ein Netz je Figur an einem kleinen Skelett -----------------------

const KNOCHEN := ["rumpf", "kopf", "armL", "armR", "handL", "handR", "beinL", "beinR", "fussL", "fussR", "rotor", "motor", "feuer", "auge"]
const ELTERN := [-1, 0, 0, 0, 2, 3, 0, 0, 6, 7, 1, 0, 11, 1]
const AUGEN := {"vorsichtig": "a_normal", "wild": "a_wild", "verpeilt": "a_verpeilt", "angeber": "a_angeber", "müde": "a_muede", "tanzwütig": "a_tanz"}
static var _gewicht := {}

static func _haengt(id: String) -> Array:              # Knochen und Gewichte eines Teils
	if not _gewicht.has(id):
		var b := PackedInt32Array()
		var w := PackedFloat32Array()
		for u: Vector2 in roh("robo").teile[id][Mesh.ARRAY_TEX_UV]:
			var k := roundi(u.x * 16.0)
			b.append_array([k, maxi(ELTERN[k], 0), 0, 0])
			w.append_array([u.y, 1.0 - u.y, 0.0, 0.0])
		_gewicht[id] = [b, w]
	return _gewicht[id]

static func robo_netz(lack: Color, wesen: String, hut: String) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var b := PackedInt32Array()
	var w := PackedFloat32Array()
	var ix := PackedInt32Array()
	var teile := ["rumpf", "kopf", "armL", "armR", "beinL", "beinR", "rotor", "motor", "feuer", AUGEN[wesen], hut]
	for id: String in teile:
		var r: Array = roh("robo").teile[id]
		var base := v.size()
		v.append_array(r[Mesh.ARRAY_VERTEX])
		n.append_array(r[Mesh.ARRAY_NORMAL])
		for f: Color in r[Mesh.ARRAY_COLOR]:
			if f.r > 0.25 and absf(f.r - f.b) < 0.02 and f.g < f.r * 0.45:       # magenta = Lack, Grün hellt auf
				var l := lack.lerp(Color.WHITE, f.g / f.r)
				f = Color(l.r * f.r, l.g * f.r, l.b * f.r, f.a)
			c.append(f)
		b.append_array(_haengt(id)[0])
		w.append_array(_haengt(id)[1])
		for i: int in r[Mesh.ARRAY_INDEX]: ix.append(base + i)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_BONES] = b
	a[Mesh.ARRAY_WEIGHTS] = w
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], Meshes.fern(teile.map(func(id: String) -> Array: return [roh("robo").netze[id], 1.0])))
	m.surface_set_material(0, Meshes.mat())
	return m

static func robo_skelett() -> Skeleton3D:
	var s := Skeleton3D.new()
	var pv: PackedVector3Array = roh("robo").pv
	for i in KNOCHEN.size():
		s.add_bone(KNOCHEN[i])
		if ELTERN[i] >= 0: s.set_bone_parent(i, ELTERN[i])
		s.set_bone_rest(i, Transform3D(Basis.IDENTITY, pv[i] - (pv[ELTERN[i]] if ELTERN[i] >= 0 else Vector3.ZERO)))
	s.reset_bone_poses()
	return s
