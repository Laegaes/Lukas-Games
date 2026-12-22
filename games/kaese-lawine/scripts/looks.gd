class_name Looks
extends RefCounted
## Katalog aller Figuren und Kleidungsstücke und ihr Aussehen (Teile aus models/figur.glb, Quelle tools/blender/figur*.py).

const SLOTS := [
	["body", "Körper"], ["hair", "Haare"], ["hat", "Hut"], ["face", "Gesicht"],
	["top", "Oberteil"], ["legs", "Hose"], ["shoes", "Schuhe"], ["back", "Extras"],
]
## id: [Name, Preis]. Preis 0 = von Anfang an, -1 = nur durch ein Geheimnis
const ITEMS := {
	"body": {"hell": ["Hell", 0], "mittel": ["Mittel", 0], "braun": ["Braun", 0], "dunkel": ["Dunkel", 0],
		"sonnenbrand": ["Sonnenbrand", 40], "robo": ["Blech", 350], "zombie": ["Schimmelig", 200], "gold": ["Pures Gold", 900],
		"yeti": ["Yeti-Fell", -1], "alien": ["Marsmensch", -1], "kuh": ["Halb Kuh", -1]},
	"hair": {"glatze": ["Glatze", 0], "kurz": ["Kurz", 0], "zopf": ["Zöpfe", 0], "dutt": ["Dutt", 0], "lang": ["Lang", 0],
		"afro": ["Afro", 80], "iro": ["Irokese", 120], "vokuhila": ["Vokuhila", 150]},
	"hat": {"ohne": ["Ohne", 0], "tirol": ["Sennenhut", 0], "stroh": ["Strohhut", 0], "eimer": ["Eimer", 40], "koch": ["Kochmütze", 60],
		"party": ["Partyhut", 60], "kaese": ["Käse-Ecke", 100], "helm": ["Bauhelm", 80], "propeller": ["Propellerkappe", 150],
		"wikinger": ["Wikinger", 180], "zylinder": ["Zylinder", 200], "kaktus": ["Kaktus", 220], "krone": ["Krone", 600],
		"fedora": ["Mafia-Hut", -1], "antenne": ["Antennen", -1], "klorolle": ["Klorolle", -1], "ente": ["Badeente", -1], "zwerg": ["Zipfelmütze", -1]},
	"face": {"ohne": ["Ohne", 0], "schnauz": ["Schnauzer", 0], "bart": ["Vollbart", 0], "brille": ["Brille", 0], "sonne": ["Sonnenbrille", 60],
		"clown": ["Clownsnase", 50], "monokel": ["Monokel", 120], "klappe": ["Augenklappe", 90], "skibrille": ["Skibrille", 110],
		"disco": ["Disco-Brille", -1], "schlaf": ["Schlafmaske", -1]},
	"top": {"shirt": ["T-Shirt", 0], "hemd": ["Karohemd", 0], "traeger": ["Hosenträger", 0], "ringel": ["Ringelshirt", 40], "schuerze": ["Käseschürze", 60],
		"weste": ["Warnweste", 80], "pulli": ["Oma-Pulli", 90], "anzug": ["Anzug", 200], "held": ["Superheld", 250], "skelett": ["Skelett", 220],
		"muskel": ["Muskelpaket", 300], "zeit": ["Zeitreise-Weste", -1]},
	"legs": {"leder": ["Lederhose", 0], "jeans": ["Lange Hose", 0], "rock": ["Rock", 0], "bade": ["Badehose", 40], "schlaf": ["Pyjama", 60],
		"tutu": ["Tutu", 150], "schlag": ["Schlaghose", 130], "gold": ["Goldhose", 500]},
	"shoes": {"stiefel": ["Wanderschuhe", 0], "sneaker": ["Turnschuhe", 0], "gummi": ["Gummistiefel", 40], "latschen": ["Socken in Latschen", 60],
		"clown": ["Clownschuhe", 140], "hase": ["Hasenpantoffeln", 180], "flossen": ["Taucherflossen", 160], "ski": ["Mini-Ski", 200]},
	"back": {"ohne": ["Ohne", 0], "glocke": ["Kuhglocke", 0], "rucksack": ["Rucksack", 50], "umhang": ["Umhang", 120], "brot": ["Baguette", 90],
		"alphorn": ["Alphorn", 200], "fluegel": ["Engelsflügel", 350], "jetpack": ["Raketenrucksack", 400], "ring": ["Schwimmring", 100],
		"schluessel": ["Aufziehschlüssel", 160]},
}
const PALETTE := ["d8402f", "ef8a2e", "f4c93a", "58a846", "2f8f8a", "3d78c9", "6a4bb0", "e277ac", "7a4f2c", "f4f1e8", "8a8f99", "2b2c33"]
const COLORED := ["hair", "hat", "top", "legs", "shoes", "back"]
## Fertige Figuren: [Name, Preis, Beschreibung, Aussehen]
const CHARS := [
	["Alois", 0, "Senner. Redet mehr mit Kühen als mit Menschen.", {"body": "hell", "hair": "kurz", "hat": "tirol", "face": "schnauz", "top": "traeger", "legs": "leder", "shoes": "stiefel", "back": "ohne", "c_hair": 8, "c_hat": 3, "c_top": 9, "c_legs": 8, "c_shoes": 8, "c_back": 0}],
	["Vreni", 0, "Schnellste Käserin im Tal. Bremst nie.", {"body": "mittel", "hair": "zopf", "hat": "ohne", "face": "ohne", "top": "hemd", "legs": "rock", "shoes": "stiefel", "back": "glocke", "c_hair": 2, "c_hat": 0, "c_top": 0, "c_legs": 5, "c_shoes": 8, "c_back": 2}],
	["Oma Resi", 0, "82 Jahre. Kennt jedes Geheimnis am Berg.", {"body": "hell", "hair": "dutt", "hat": "ohne", "face": "brille", "top": "shirt", "legs": "rock", "shoes": "sneaker", "back": "ohne", "c_hair": 9, "c_hat": 0, "c_top": 6, "c_legs": 7, "c_shoes": 0, "c_back": 0}],
	["Mo", 0, "Praktikant. Weiß bis heute nicht, wofür.", {"body": "dunkel", "hair": "kurz", "hat": "ohne", "face": "ohne", "top": "shirt", "legs": "jeans", "shoes": "sneaker", "back": "ohne", "c_hair": 11, "c_hat": 1, "c_top": 1, "c_legs": 5, "c_shoes": 9, "c_back": 0}],
	["Baustellen-Beat", 200, "Hat den Berg angeblich selbst gebaut.", {"body": "sonnenbrand", "hair": "vokuhila", "hat": "helm", "face": "bart", "top": "weste", "legs": "jeans", "shoes": "gummi", "back": "brot", "c_hair": 8, "c_hat": 2, "c_top": 1, "c_legs": 10, "c_shoes": 3, "c_back": 2}],
	["Graf Gouda", 450, "Adelig, reif und leicht nussig im Abgang.", {"body": "hell", "hair": "lang", "hat": "zylinder", "face": "monokel", "top": "anzug", "legs": "jeans", "shoes": "stiefel", "back": "umhang", "c_hair": 11, "c_hat": 11, "c_top": 6, "c_legs": 11, "c_shoes": 11, "c_back": 0}],
	["Captain Cheddar", 600, "Superkraft: riecht auf 3 km Entfernung.", {"body": "braun", "hair": "iro", "hat": "ohne", "face": "klappe", "top": "held", "legs": "bade", "shoes": "gummi", "back": "umhang", "c_hair": 2, "c_hat": 0, "c_top": 5, "c_legs": 0, "c_shoes": 0, "c_back": 0}],
	["Senn-o-Mat", 800, "Melkt, käst und versteht keine Witze.", {"body": "robo", "hair": "glatze", "hat": "propeller", "face": "skibrille", "top": "muskel", "legs": "gold", "shoes": "ski", "back": "schluessel", "c_hair": 10, "c_hat": 0, "c_top": 10, "c_legs": 2, "c_shoes": 0, "c_back": 2}],
]
const SKIN := {"hell": "f3c7a2", "mittel": "dca276", "braun": "bb7d50", "dunkel": "935c40", "sonnenbrand": "f0705a", "robo": "b4bdc8",
	"zombie": "9db97a", "gold": "ffcf33", "yeti": "eef4fb", "alien": "7be07a", "kuh": "fbfaf5"}

static func default_look() -> Dictionary:
	return (CHARS[0][3] as Dictionary).duplicate()

## Große Hüte: darunter sind die Haare an der Hutlinie abgeschnitten. Kleine Hüte rutschen über die Frisur.
const BIG_HATS := ["tirol", "stroh", "eimer", "koch", "helm", "propeller", "wikinger", "zylinder", "fedora", "zwerg"]
const HAIR_UP := {"glatze": 0.0, "kurz": 0.04, "zopf": 0.035, "dutt": 0.03, "lang": 0.05, "afro": 0.2, "iro": 0.01, "vokuhila": 0.05}
## Ausdruck der fertigen Figuren: [Lid 0..1, Braue rechts, Braue links (m), Brauenwinkel (+ = böse), Mundbreite, Mundwinkel (+ = Lächeln)]
const MOOD := [[0.08, 0.0, 0.0, -0.12, 1.05, 0.9], [0.0, 0.012, 0.012, -0.05, 1.12, 1.0], [0.16, 0.012, 0.012, -0.28, 0.95, 0.9], [0.1, 0.026, 0.0, -0.14, 1.08, 1.0],
	[0.12, -0.014, -0.014, 0.26, 0.95, 0.1], [0.28, 0.034, -0.008, 0.04, 0.85, 0.5], [0.12, -0.012, 0.004, 0.24, 1.1, 0.8], [0.0, 0.01, 0.01, 0.0, 0.8, 0.0]]
## Knochen: [Eltern, Drehpunkt in Ruhehaltung (Spielkoordinaten, rechte Seite)]. L/R entsteht durch Spiegeln.
const BONES := {
	"hips": ["", Vector3(0, 0.74, 0)], "torso": ["hips", Vector3(0, 0.86, 0)], "head": ["torso", Vector3(0, 1.34, 0)],
	"armR": ["torso", Vector3(0.262, 1.19, 0)], "foreR": ["armR", Vector3(0.265, 0.95, 0)], "handR": ["foreR", Vector3(0.265, 0.725, 0)],
	"armL": ["torso", Vector3(-0.262, 1.19, 0)], "foreL": ["armL", Vector3(-0.265, 0.95, 0)], "handL": ["foreL", Vector3(-0.265, 0.725, 0)],
	"legR": ["hips", Vector3(0.125, 0.72, 0)], "shinR": ["legR", Vector3(0.125, 0.41, 0)], "footR": ["shinR", Vector3(0.125, 0.12, 0)],
	"legL": ["hips", Vector3(-0.125, 0.72, 0)], "shinL": ["legL", Vector3(-0.125, 0.41, 0)], "footL": ["shinL", Vector3(-0.125, 0.12, 0)],
	"eyeR": ["head", Vector3(0.137, 1.755, -0.2)], "eyeL": ["head", Vector3(-0.137, 1.755, -0.2)], "lidR": ["head", Vector3(0.137, 1.888, -0.31)], "lidL": ["head", Vector3(-0.137, 1.888, -0.31)],
	"browR": ["head", Vector3(0.137, 1.9, -0.33)], "browL": ["head", Vector3(-0.137, 1.9, -0.33)], "mouth": ["head", Vector3(0, 1.55, -0.37)], "jaw": ["head", Vector3(0, 1.55, -0.37)], "grin": ["head", Vector3(0, 1.55, -0.37)],
	"braidR": ["head", Vector3(0.37, 1.58, 0.02)], "braidL": ["head", Vector3(-0.37, 1.58, 0.02)], "tip": ["head", Vector3(0, 2.4, 0.1)], "prop": ["head", Vector3(0, 2.37, 0.08)],
	"cape1": ["torso", Vector3(0, 1.26, 0.15)], "cape2": ["cape1", Vector3(0, 0.8, 0.28)], "wingR": ["torso", Vector3(0.07, 1.1, 0.25)], "wingL": ["torso", Vector3(-0.07, 1.1, 0.25)],
	"bell": ["torso", Vector3(0, 1.15, -0.28)], "key": ["torso", Vector3(0, 1.05, 0.33)], "flame": ["torso", Vector3(0, 0.72, 0.36)],
}
## Stauchung der gebauten Teile: Körper breiter und kürzer, Kopf größer
const BODY := Vector3(1.07, 0.93, 1.07)
const HEAD := 1.12
const NECK := Vector3(0, 1.34, 0)
const ON_HEAD := ["head", "eye", "lid", "brow", "mouth", "jaw", "grin", "braid", "tip", "prop"]
const TIP := {"zwerg": Vector3(0, 2.4, 0.13), "antenne": Vector3(0, 2.09, 0.0), "klorolle": Vector3(0, 2.2, 0.28)}
const PAIRED := ["arm", "hand", "leg", "foot", "eye", "lid", "brow", "wing", "braid"]

static var _shelf := {}        # Teil -> [[Gruppe, Netz], ...]
static var _tops := {}
static var _baked := {}        # Netz -> fertige Felder mit Knochen und Gewichten

static func _open() -> void:
	if not _shelf.is_empty(): return
	var n: Node = (load("res://models/figur.glb") as PackedScene).instantiate()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var id := str(m.name).split("__")
		if not _shelf.has(id[0]): _shelf[id[0]] = []
		_shelf[id[0]].append([id[1], m.mesh])
	n.free()

static func part(id: String) -> ArrayMesh:       # einzelnes Teil, z. B. "schemel"
	_open()
	return _shelf[id][0][1]

## Wie hoch man über dem Scheitel etwas abstellen kann (Federn und Hörner am Rand zählen nicht)
static func summit(m: ArrayMesh) -> float:
	if not _tops.has(m):
		var y := 0.0
		for v: Vector3 in m.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			if absf(v.x) < 0.2 and absf(v.z) < 0.22: y = maxf(y, v.y)
		_tops[m] = y
	return _tops[m]

static func perch(l: Dictionary) -> float: return HAIR_UP[l.hair] if not l.hat in BIG_HATS else 0.0

## Welche Teile gehören zu diesem Aussehen
static func _wear(l: Dictionary) -> Array[String]:
	var r: Array[String] = ["kopf_f" if l.hat in BIG_HATS else "kopf", "hals", "mund", "handschuh" if l.top == "held" else "hand"]
	var mask: bool = l.face in ["skibrille", "schlaf"]
	if not mask:
		if l.body != "alien": r.append_array(["auge", "iris", "lid"])
		r.append("braue")
	if not l.body in ["kuh", "robo", "alien"] and l.face != "clown": r.append("nase")
	if l.top in ["shirt", "traeger", "schuerze", "weste", "hemd"]: r.append("arm")
	if l.legs in ["leder", "rock", "bade", "tutu"]: r.append("bein")
	if l.legs == "leder" and l.shoes in ["stiefel", "sneaker"]: r.append("socke")
	if l.body == "kuh" and not l.hat in BIG_HATS and l.hair != "afro": r.append("body_kuh_horn")
	var under: bool = l.hat in BIG_HATS or (l.hair in ["iro", "dutt"] and not l.hat in ["ohne", "antenne"])
	r.append("hair_%s%s" % [l.hair, ("_f" if l.hat in BIG_HATS else "_g") if under else ""])
	if l.hair == "zopf": r.append("hair_zopf_z")
	if l.hair == "dutt" and under: r.append("hair_dutt_f2")
	for s in ["body", "hat", "face", "top", "legs", "shoes", "back"]: r.append("%s_%s" % [s, l[s]])
	return r

## Ergibt {gruppe: [[Mesh, Transform3D, Color], ...]}. Blickrichtung ist -Z, paarige Gruppen enthalten nur die rechte Seite.
static func build(l: Dictionary) -> Dictionary:
	_open()
	var r := {}
	for id in _wear(l):
		for e: Array in _shelf.get(id, []):
			var up := Vector3(0, perch(l), 0) if id == "hat_" + l.hat else Vector3.ZERO
			if id == "face_clown" and l.body == "kuh": up.z = -0.07
			if not r.has(e[0]): r[e[0]] = []
			r[e[0]].append([e[1], Transform3D(Basis.IDENTITY, up), Color(PALETTE[l["c_" + id.get_slice("_", 0)]]) if id.get_slice("_", 0) in COLORED else Color.WHITE])
	return r

static func bone(id: String) -> int: return BONES.keys().find(id)

static func fit(v: Vector3, id: String) -> Vector3:
	return (v - NECK) * HEAD + NECK * BODY - Vector3(0, 0.015, 0) if id.trim_suffix("R").trim_suffix("L") in ON_HEAD else v * BODY

static func pivot(id: String) -> Vector3: return fit(BONES[id][1], id)

static func _step(a: float, b: float, x: float) -> float: return smoothstep(a, b, x) if a < b else 1.0 - smoothstep(b, a, x)

## Gewichte für einen Punkt in Ruhehaltung: [[Knochen, Anteil], ...]
static func _weigh(group: String, v: Vector3) -> Array:
	match group:
		"torso":
			var k := _step(0.78, 0.94, v.y)
			return [["hips", 1.0 - k], ["torso", k]]
		"arm":
			var f := _step(1.03, 0.87, v.y)
			var h := _step(0.76, 0.70, v.y)
			return [["armR", 1.0 - f], ["foreR", f * (1.0 - h)], ["handR", f * h]]
		"leg":
			var s := _step(0.49, 0.33, v.y)
			var h := _step(0.17, 0.09, v.y)
			return [["legR", 1.0 - s], ["shinR", s * (1.0 - h)], ["footR", s * h]]
		"foot":
			var s := _step(0.13, 0.22, v.y) if v.z > -0.05 else 0.0
			return [["footR", 1.0 - s], ["shinR", s]]
		"rock":
			var k := _step(0.8, 0.46, v.y) * 0.8
			var r := _step(-0.2, 0.2, v.x)
			return [["hips", 1.0 - k], ["legR", k * r], ["legL", k * (1.0 - r)]]
		"cape":
			var a := _step(1.27, 1.12, v.y)
			var b := _step(0.98, 0.6, v.y)
			return [["torso", 1.0 - a], ["cape1", a * (1.0 - b)], ["cape2", a * b]]
		"mouth":                       # oben fest, unten zieht der Kiefer
			var w := clampf((1.545 + 3.0 * v.x * v.x - v.y) / 0.1, 0.0, 1.0)
			var g := minf(v.x * v.x / 0.0132, 1.0 - w)      # Mundwinkel
			return [["mouth", 1.0 - w - g], ["jaw", w], ["grin", g]]
	return [[group + "R" if group in PAIRED else group, 1.0]]

static func _bake(m: ArrayMesh, group: String, tuck := "") -> Dictionary:
	var key := [m, tuck]
	if _baked.has(key): return _baked[key]
	var arr := m.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	if tuck != "":                         # Hosenbein im Stiefel, Schaft in der Hose, Zotteln unterm Haar
		var keep := PackedInt32Array()
		var old: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		for i in range(0, old.size(), 3):
			var hi := maxf(v[old[i]].y, maxf(v[old[i + 1]].y, v[old[i + 2]].y))
			if (hi > 0.31 if tuck == "leg" else hi < (0.215 if tuck == "foot" else 1.86)): keep.append_array([old[i], old[i + 1], old[i + 2]])
		arr[Mesh.ARRAY_INDEX] = keep
	var bones := PackedInt32Array()
	var w := PackedFloat32Array()
	var bl := PackedInt32Array()           # gespiegelte Seite
	bones.resize(v.size() * 4)
	bl.resize(v.size() * 4)
	w.resize(v.size() * 4)
	for i in v.size():
		var ws := _weigh(group, v[i])
		for k in ws.size():
			bones[i * 4 + k] = bone(ws[k][0])
			bl[i * 4 + k] = bone((ws[k][0] as String).trim_suffix("R") + "L") if (ws[k][0] as String).ends_with("R") else bone(ws[k][0])
			w[i * 4 + k] = ws[k][1]
	for i in v.size(): v[i] = fit(v[i], group)
	var d := {"v": v, "n": arr[Mesh.ARRAY_NORMAL], "c": arr[Mesh.ARRAY_COLOR], "i": arr[Mesh.ARRAY_INDEX], "b": bones, "w": w, "pair": group in PAIRED}
	if d.pair:
		var mv := v.duplicate()
		var mn: PackedVector3Array = d.n.duplicate()
		var mi: PackedInt32Array = d.i.duplicate()
		for i in mv.size():
			mv[i].x = -mv[i].x
			mn[i].x = -mn[i].x
		for i in range(0, mi.size(), 3):
			var t := mi[i]
			mi[i] = mi[i + 1]
			mi[i + 1] = t
		d.merge({"mv": mv, "mn": mn, "mi": mi, "mb": bl})
	_baked[key] = d
	return d

static func _mix(c: Color, m: Color) -> Color:          # m = 0.5: Farbe wie sie ist, darunter dunkler, darüber heller
	return Color(c.r * minf(m.r * 2.0, 1.0) + (1.0 - c.r) * maxf(m.r * 2.0 - 1.0, 0.0), c.g * minf(m.g * 2.0, 1.0) + (1.0 - c.g) * maxf(m.g * 2.0 - 1.0, 0.0), c.b * minf(m.b * 2.0, 1.0) + (1.0 - c.b) * maxf(m.b * 2.0 - 1.0, 0.0))

## Alles angezogen als EIN Netz fürs Skelett (ein Material, ein Zeichenaufruf plus Kontur)
static func dressed(l: Dictionary) -> ArrayMesh:
	var skin := Color(SKIN[l.body])
	var hair := Color(PALETTE[l.c_hair])
	var deep: float = {"braun": 0.6, "dunkel": 1.0}.get(l.body, 0.0)      # dunkle Haut: Licht statt Schatten zeichnet das Gesicht
	var lips := Color({"braun": "5e1f1e", "dunkel": "d9786a"}.get(l.body, "6a2a26"))
	if deep > 0.0:
		if hair.get_luminance() < 0.25: hair = hair.lerp(Color("4b4660"), 0.35)
		elif absf(hair.get_luminance() - skin.get_luminance()) < 0.14: hair = hair.darkened(0.45)
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var I := PackedInt32Array()
	var B := PackedInt32Array()
	var W := PackedFloat32Array()
	var parts := build(l)
	for g: String in parts:
		for e: Array in parts[g]:
			var tuck := ""
			if g == "leg" and l.shoes in ["gummi", "ski"] and l.legs != "schlag": tuck = g
			elif g == "foot" and l.shoes == "stiefel" and l.legs in ["jeans", "schlaf", "gold", "schlag"]: tuck = g
			elif g == "head" and l.body == "yeti" and l.hair != "glatze" and _shelf["body_yeti"].any(func(x: Array) -> bool: return x[1] == e[0]): tuck = "crown"
			var d := _bake(e[0], g, tuck)
			var col: PackedColorArray = d.c.duplicate()
			for i in col.size():
				var a := col[i].a
				if a > 0.85 and a < 0.95:
					col[i] = lips
					continue
				var warm := (col[i].r - col[i].g) * deep if g == "head" and a > 0.65 and a < 0.75 else 0.0
				if warm > 0.0:                 # Nase und Wangen
					col[i] = _mix(skin, Color(col[i].r, col[i].r, col[i].r)).lerp(Color("e79a6c"), minf(warm * 8.0, 0.6))
					continue
				if a < 0.85 and a > 0.55: col[i] = _mix(e[2] if a > 0.75 else (skin if a > 0.65 else hair), col[i])
			var off: Vector3 = e[1].origin * HEAD
			for side in (2 if d.pair else 1):
				var at := V.size()
				V.append_array(Transform3D(Basis.IDENTITY, off) * (d.mv if side else d.v) if off != Vector3.ZERO else (d.mv if side else d.v))
				N.append_array(d.mn if side else d.n)
				C.append_array(col)
				B.append_array(d.mb if side else d.b)
				W.append_array(d.w)
				var ix: PackedInt32Array = (d.mi if side else d.i).duplicate()
				for i in ix.size(): ix[i] += at
				I.append_array(ix)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = V
	arr[Mesh.ARRAY_NORMAL] = N
	arr[Mesh.ARRAY_COLOR] = C
	arr[Mesh.ARRAY_INDEX] = I
	arr[Mesh.ARRAY_BONES] = B
	arr[Mesh.ARRAY_WEIGHTS] = W
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func mood(l: Dictionary) -> Array:
	for i in CHARS.size():
		if l == CHARS[i][3]: return MOOD[i]
	return [0.02, 0.0, 0.0, -0.08, 1.08, 0.95]

static func mouse(mafia := false) -> ArrayMesh:
	var g := Color("8d8894")
	var parts := [
		[Meshes.ball(0.3, 10), Meshes.xf(Vector3(0, 0.3, 0.05), Vector3.ZERO, Vector3(1, 1.05, 1.15)), g],
		[Meshes.ball(0.2, 10), Meshes.xf(Vector3(0, 0.62, -0.16)), g],
		[Meshes.cyl(0.13, 0.03, 0.2, 8), Meshes.xf(Vector3(0, 0.59, -0.36), Vector3(-90, 0, 0)), g.lightened(0.1)],
		[Meshes.ball(0.04, 6), Meshes.xf(Vector3(0, 0.59, -0.47)), Color("ff8fa0")],
		[Meshes.cap(0.025, 0.7), Meshes.xf(Vector3(0, 0.22, 0.6), Vector3(75, 0, 0)), Color("e8a0a8")],
	]
	for x in [-1.0, 1.0]:
		parts.append([Meshes.cyl(0.16, 0.16, 0.05, 10), Meshes.xf(Vector3(x * 0.2, 0.82, -0.08), Vector3(80, 0, x * 15)), g])
		parts.append([Meshes.cyl(0.1, 0.1, 0.055, 10), Meshes.xf(Vector3(x * 0.2, 0.82, -0.09), Vector3(80, 0, x * 15)), Color("f2a7b4")])
		parts.append([Meshes.ball(0.09 if mafia else 0.045, 8), Meshes.xf(Vector3(x * 0.1, 0.68, -0.3), Vector3.ZERO, Vector3(1, 0.8, 0.5)), Color("15151a")])
	if mafia:
		parts.append([Meshes.cyl(0.32, 0.32, 0.03, 12), Meshes.xf(Vector3(0, 0.82, -0.12)), Color("2b2c33")])
		parts.append([Meshes.cyl(0.2, 0.17, 0.2, 12), Meshes.xf(Vector3(0, 0.92, -0.12)), Color("2b2c33")])
		parts.append([Meshes.box(0.07, 0.3, 0.03), Meshes.xf(Vector3(0, 0.33, -0.3)), Color("d8402f")])
	return Meshes.merge(parts)
