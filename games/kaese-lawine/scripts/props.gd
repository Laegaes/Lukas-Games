class_name Props
extends RefCounted
## Modelle für die Streckenabschnitte. Farbe mit Alpha < 0.9 leuchtet (siehe toon.gdshader).

## Zerschlagbares: [Farbe der Splitter, Tonhöhe, fliegt weg statt zu verschwinden]
const INFO := {
	"fence": ["c98d52", 1.1, false], "hay": ["e8c04a", 0.8, false], "can": ["cfd6de", 1.6, false], "rock": ["8b8f98", 0.6, false],
	"stand": ["e0412f", 0.75, false], "kiste": ["ffb03a", 1.2, false], "fahne": ["ff5c8a", 1.5, false], "kegel": ["ffffff", 1.8, true],
	"schaf": ["ffffff", 1.0, true], "traktor": ["d8402e", 0.5, true], "zapfen": ["bfe8ff", 1.9, false], "pinguin": ["2b2c33", 1.7, true],
	"meteor": ["ff8a3a", 0.5, false], "alien": ["8aff7a", 1.9, true], "saeule": ["ff8a3a", 0.7, false], "ring": ["ffd83d", 1.0, false],
}
const ALL := ["tree", "rock", "fence", "hay", "can", "cow", "coin", "gate", "stand", "kiste", "fahne", "kegel", "boost", "matsch", "ring", "flagge",
	"haus", "wimpel", "pfeil_gut", "pfeil_boese", "schlund"]
const BERG := [["schaf", "traktor"], ["zapfen", "pinguin", "eis"], ["saeule", "lava", "geysir"], ["meteor", "alien", "trampolin"]]

## Alles, was der aktuelle Berg braucht, einmal vorab bauen
static func kit() -> Dictionary:
	var k := {"tree": Meshes.tree(), "rock": Meshes.rock(), "fence": Meshes.fence(), "hay": Meshes.hay(), "can": Meshes.can(), "cow": Meshes.cow(), "coin": Meshes.coin(), "gate": Meshes.gate()}
	for id: String in ALL + BERG[Maps.cur]:
		if not k.has(id): k[id] = Meshes.merge(parts(id))
	return k

static func parts(id: String) -> Array:
	match id:
		"stand": return _stand()
		"kiste": return _kiste()
		"fahne": return [[Meshes.cyl(0.09, 0.07, 3.6, 6), Meshes.at(0, 1.7, 0), Color("f4f4f4")], [Meshes.box(1.3, 0.8, 0.07), Meshes.xf(Vector3(0.7, 3.0, 0), Vector3(0, 0, -4)), Color("ff3f6e")],
			[Meshes.box(1.32, 0.26, 0.08), Meshes.xf(Vector3(0.7, 3.0, 0), Vector3(0, 0, -4)), Color("ffffff")], [Meshes.ball(0.15, 6), Meshes.at(0, 3.55, 0), Color("ffcc33")]]
		"kegel": return [[Meshes.cyl(0.34, 0.42, 0.9, 10), Meshes.at(0, 0.45, 0), Color("fdfdf8")], [Meshes.cyl(0.42, 0.17, 0.6, 10), Meshes.at(0, 1.2, 0), Color("fdfdf8")], [Meshes.cyl(0.24, 0.21, 0.16, 10), Meshes.at(0, 1.42, 0), Color("e0412f")],
			[Meshes.ball(0.25, 8), Meshes.at(0, 1.72, 0), Color("fdfdf8")], [Meshes.cyl(0.43, 0.43, 0.1, 10), Meshes.at(0, 0.85, 0), Color("e0412f")]]
		"boost": return _boost()
		"matsch": return _pfuetze(Color("5c4128"), Color("77563a"), 2.6)
		"lava": return _pfuetze(Color(1.0, 0.5, 0.08, 0.5), Color(1.0, 0.85, 0.3, 0.5), 2.6) + [[Meshes.torus(2.45, 3.0), Meshes.xf(Vector3(0, 0, 0), Vector3.ZERO, Vector3(1, 0.7, 1)), Color("3a2a30")]]
		"eis": return _eis()
		"ring": return _ring()
		"flagge": return _flagge()
		"haus": return _haus()
		"wimpel": return _wimpel()
		"pfeil_gut": return _pfeil(Color("3fae4a"), false)
		"pfeil_boese": return _pfeil(Color("e0412f"), true)
		"schlund": return [[Meshes.cyl(1.7, 0.95, 0.7, 10), Meshes.at(0, 0.2, 0), Maps.col("stone").darkened(0.15)], [Meshes.cyl(0.85, 0.85, 0.06, 10), Meshes.at(0, 0.55, 0), Color(1.0, 0.8, 0.25, 0.5)]]
		"geysir": return _geysir()
		"saeule": return [[Meshes.cyl(1.0, 0.8, 2.6, 6), Meshes.at(0, 1.1, 0), Color("4a3a42")], [Meshes.cyl(0.8, 0.45, 1.2, 6), Meshes.xf(Vector3(0.1, 2.9, 0), Vector3(0, 20, 6)), Color("5a4650")], [Meshes.cyl(0.84, 0.84, 0.16, 6), Meshes.at(0, 1.6, 0), Color(1.0, 0.5, 0.1, 0.5)], [Meshes.cyl(0.94, 0.94, 0.14, 6), Meshes.at(0, 0.7, 0), Color(1.0, 0.6, 0.15, 0.5)]]
		"schaf": return _schaf()
		"traktor": return _traktor()
		"zapfen": return _zapfen()
		"pinguin": return _pinguin()
		"meteor": return _meteor()
		"alien": return _alien()
		"trampolin": return _trampolin()
		"brocken": return _brocken()
	return []

static func _stand() -> Array:                   # Marktstand voller Käse
	var c := Color(["e0412f", "2f7fc4", "d8501e", "6a4bd8"][Maps.cur])
	var p := [[Meshes.box(3.2, 1.0, 1.3), Meshes.at(0, 0.5, 0), Color("b97a48")], [Meshes.box(3.4, 0.12, 1.5), Meshes.at(0, 1.05, 0), Color("dcb27a")]]
	for x in [-1.5, 1.5]: p.append([Meshes.cyl(0.08, 0.08, 3.0, 6), Meshes.at(x, 1.5, -0.55), Color("7a4426")])
	for i in 5: p.append([Meshes.box(0.74, 0.14, 2.0), Meshes.xf(Vector3((i - 2) * 0.74, 2.85, 0.1), Vector3(16, 0, 0)), c if i % 2 == 0 else Color("fff8ea")])
	for i in 4: p.append([Meshes.cyl(0.34, 0.34, 0.3, 12), Meshes.at(-1.1 + i * 0.74, 1.26, 0.1), Color(["ffd25a", "ffe9a0", "ff9a2e", "ffd25a"][i])])
	p.append([Meshes.cyl(0.3, 0.3, 0.28, 12), Meshes.at(-0.72, 1.55, 0.1), Color("e0412f")])
	return p

static func _kiste() -> Array:                   # Obstkiste
	var w := Color("a8743c")
	var p := [[Meshes.box(1.1, 0.7, 0.9), Meshes.at(0, 0.35, 0), w], [Meshes.box(1.16, 0.14, 0.96), Meshes.at(0, 0.18, 0), w.lightened(0.2)], [Meshes.box(1.16, 0.14, 0.96), Meshes.at(0, 0.55, 0), w.lightened(0.2)]]
	for i in 6: p.append([Meshes.ball(0.2, 7), Meshes.at(-0.34 + (i % 3) * 0.34, 0.8, -0.2 + (i / 3) * 0.38), Color(["ff5a3a", "ffb03a", "8fcf4a"][(i * 2 + i / 3) % 3])])
	return p

static func _boost() -> Array:                   # drei leuchtende Pfeile bergab
	var p := [[Meshes.box(4.6, 0.08, 5.0), Meshes.at(0, 0, 0), Color("23344f")]]
	for i in 3:
		for x in [-1.0, 1.0]:
			p.append([Meshes.box(2.2, 0.1, 0.62), Meshes.xf(Vector3(x * 0.86, 0.08, 1.5 - i * 1.5), Vector3(0, x * -36, 0)), Color([Color("2ee6ff"), Color("7dfff0"), Color("ffffff")][i], 0.5)])
	return p

static func _pfuetze(a: Color, b: Color, r: float) -> Array:
	return [[Meshes.cyl(r, r, 0.08, 16), Meshes.at(0, 0, 0), a], [Meshes.cyl(r * 0.5, r * 0.5, 0.08, 12), Meshes.at(r * 0.75, -0.01, r * 0.45), a], [Meshes.cyl(r * 0.45, r * 0.45, 0.08, 12), Meshes.at(-r * 0.8, -0.01, -r * 0.4), a],
		[Meshes.cyl(r * 0.3, r * 0.3, 0.1, 10), Meshes.at(-r * 0.3, 0.01, r * 0.25), b], [Meshes.cyl(r * 0.17, r * 0.17, 0.1, 8), Meshes.at(r * 0.4, 0.01, -r * 0.3), b], [Meshes.ball(r * 0.13, 6), Meshes.at(r * 0.1, 0.05, -r * 0.6), b]]

static func _eis() -> Array:
	var p := [[Meshes.cyl(3.6, 3.6, 0.07, 9), Meshes.xf(Vector3.ZERO, Vector3.ZERO, Vector3(1, 1, 1.4)), Color("7cc8f2")], [Meshes.cyl(3.0, 3.0, 0.08, 9), Meshes.xf(Vector3(0, 0.01, 0), Vector3(0, 12, 0), Vector3(1, 1, 1.4)), Color("a4e0fb")]]
	for i in 4: p.append([Meshes.box(0.14, 0.09, 2.2 - i * 0.3), Meshes.xf(Vector3(-1.5 + i, 0.02, (i % 2) * 1.6 - 0.8), Vector3(0, 24, 0)), Color("ffffff")])
	return p

static func _ring() -> Array:                    # Käsering zum Durchspringen
	var p := [[Meshes.torus(2.5, 3.1), Meshes.xf(Vector3.ZERO, Vector3(90, 0, 0)), Color(1.0, 0.8, 0.15, 0.6)]]
	for i in 8:
		var a := i * TAU / 8
		p.append([Meshes.ball(0.3, 7), Meshes.at(cos(a) * 2.8, sin(a) * 2.8, 0.12), Color(1.0, 0.45, 0.6, 0.5) if i % 2 else Color("fff6c8")])
	return p

static func _flagge() -> Array:                  # Tor beim Torlauf
	var p: Array = []
	for x in [-3.3, 3.3]:
		p.append_array([[Meshes.cyl(0.13, 0.13, 4.2, 6), Meshes.at(x, 2.0, 0), Color("f4f4f4")], [Meshes.box(1.5, 1.6, 0.08), Meshes.at(x + signf(x) * 0.8, 3.2, 0), Color(0.15, 0.55, 1.0, 0.7)], [Meshes.box(1.5, 0.4, 0.1), Meshes.at(x + signf(x) * 0.8, 3.2, 0), Color("ffffff")]])
	p.append([Meshes.box(6.4, 0.06, 0.5), Meshes.at(0, 0.08, 0), Color(0.3, 0.7, 1.0, 0.6)])
	return p

static func _haus() -> Array:
	if Maps.cur == 1:                             # Iglu
		var q := [[Meshes.ball(4.0, 14), Meshes.xf(Vector3.ZERO, Vector3.ZERO, Vector3(1, 1.05, 1)), Color("eaf4fd")], [Meshes.cyl(1.7, 1.7, 2.6, 12), Meshes.xf(Vector3(0, 0.6, 3.7), Vector3(90, 0, 0)), Color("d4e6f6")], [Meshes.cyl(1.2, 1.2, 0.1, 12), Meshes.xf(Vector3(0, 0.6, 5.02), Vector3(90, 0, 0)), Color(1.0, 0.75, 0.3, 0.5)]]
		for i in 5: q.append([Meshes.box(0.1, 0.1, 1.6), Meshes.xf(Vector3(cos(i * 0.63) * 3.4, 2.1, sin(i * 0.63) * 3.4), Vector3(0, -i * 36, 0)), Color("b8d4ec")])
		return q
	if Maps.cur == 3:                             # Mondkuppel
		return [[Meshes.ball(3.8, 16), Meshes.xf(Vector3(0, 0.6, 0), Vector3.ZERO, Vector3(1, 0.95, 1)), Color("dfe6f0")], [Meshes.cyl(4.1, 4.1, 1.2, 16), Meshes.at(0, 0.3, 0), Color("7a84a4")], [Meshes.box(1.7, 2.4, 0.4), Meshes.at(0, 1.2, 3.7), Color("4a3a8a")],
			[Meshes.cyl(0.6, 0.6, 0.2, 12), Meshes.xf(Vector3(2.2, 2.5, 2.7), Vector3(70, 38, 0)), Color(0.45, 0.95, 1.0, 0.5)], [Meshes.cyl(0.6, 0.6, 0.2, 12), Meshes.xf(Vector3(-2.2, 2.5, 2.7), Vector3(70, -38, 0)), Color(0.45, 0.95, 1.0, 0.5)],
			[Meshes.cyl(0.06, 0.06, 2.2, 5), Meshes.at(0, 5.1, 0), Color("8a94b0")], [Meshes.ball(0.25, 7), Meshes.at(0, 6.2, 0), Color(1.0, 0.3, 0.3, 0.5)]]
	var roof := PrismMesh.new()
	roof.size = Vector3(7.4, 3.2, 6.6)
	var hot := Maps.cur == 2
	var p := [[Meshes.box(6, 4.4, 5.4), Meshes.at(0, 2.0, 0), Color("6a4a4c") if hot else Color("f4e8d0")], [Meshes.box(6.1, 1.2, 5.5), Meshes.at(0, 0.3, 0), Color("4c3a40") if hot else Color("a8a298")], [roof, Meshes.at(0, 5.7, 0), Color("a8361e") if hot else Color("b8502f")],
		[Meshes.box(1.4, 2.4, 0.15), Meshes.at(0, 1.4, 2.75), Color("5d3a22")], [Meshes.box(0.9, 1.6, 0.9), Meshes.at(1.9, 6.6, -1.2), Color("8b8f98")]]
	for x in [-1.9, 1.9]:
		p.append([Meshes.box(1.2, 1.1, 0.12), Meshes.at(x, 2.5, 2.74), Color(1.0, 0.85, 0.45, 0.6)])
		p.append([Meshes.box(1.5, 0.35, 0.45), Meshes.at(x, 1.75, 2.9), Color("8a5a34")])
		for i in 3: p.append([Meshes.ball(0.18, 6), Meshes.at(x - 0.45 + i * 0.45, 2.0, 3.0), Color("ff4a6a") if i != 1 else Color("ffd23a")])
	return p

static func _wimpel() -> Array:                  # Wimpelkette quer über die Piste
	var p: Array = []
	for x in [-17.5, 17.5]: p.append_array([[Meshes.cyl(0.22, 0.16, 11.0, 6), Meshes.at(x, 4.5, 0), Color("8a5a34")], [Meshes.ball(0.35, 8), Meshes.at(x, 10.1, 0), Color("ffcc33")]])
	var cols := [Color("e0412f"), Color("ffd23a"), Color("3b82c4"), Color("4aa35a"), Color("ffffff")]
	for i in 25:
		var u := (i - 12) / 12.5
		var y := 7.9 + 2.0 * u * u
		p.append([Meshes.box(1.44, 0.07, 0.07), Meshes.xf(Vector3(u * 17.5, y, 0), Vector3(0, 0, rad_to_deg(atan(4.0 * u / 17.5)))), Color("fff6dc")])
		p.append([Meshes.cyl(0.0, 0.52, 1.1, 3), Meshes.xf(Vector3(u * 17.5, y - 0.6, 0), Vector3.ZERO, Vector3(1, 1, 0.14)), cols[i % 5]])
	return p

static func _pfeil(c: Color, skull: bool) -> Array:      # Schild an der Weggabelung
	var p := [[Meshes.cyl(0.14, 0.14, 3.4, 6), Meshes.at(0, 1.5, 0), Color("7a4426")], [Meshes.box(3.0, 1.5, 0.16), Meshes.at(0, 3.2, 0), c], [Meshes.box(2.8, 1.3, 0.18), Meshes.at(0, 3.2, 0.01), c.lightened(0.12)]]
	if skull:                                     # Totenkopf
		p.append_array([[Meshes.ball(0.44, 10), Meshes.xf(Vector3(0, 3.32, 0.12), Vector3.ZERO, Vector3(1.1, 1, 0.3)), Color("ffffff")], [Meshes.box(0.48, 0.36, 0.1), Meshes.at(0, 2.86, 0.16), Color("ffffff")]])
		for x in [-0.18, 0.18]: p.append([Meshes.ball(0.12, 7), Meshes.xf(Vector3(x, 3.32, 0.26), Vector3.ZERO, Vector3(1, 1, 0.3)), Color("2b2c33")])
	else:                                         # Haken
		p.append_array([[Meshes.box(0.22, 0.6, 0.1), Meshes.xf(Vector3(-0.3, 3.05, 0.14), Vector3(0, 0, 45)), Color("ffffff")], [Meshes.box(0.22, 1.15, 0.1), Meshes.xf(Vector3(0.2, 3.24, 0.14), Vector3(0, 0, -40)), Color("ffffff")]])
	return p

static func _geysir() -> Array:                  # Fondue-Fontäne, wird im Takt in der Höhe gestreckt
	var c := Color(1.0, 0.72, 0.15, 0.5)
	var p := [[Meshes.cyl(0.75, 0.45, 5.0, 10), Meshes.at(0, 2.5, 0), c], [Meshes.ball(1.1, 9), Meshes.at(0, 5.2, 0), Color(1.0, 0.88, 0.4, 0.5)]]
	for i in 6: p.append([Meshes.ball(0.5, 7), Meshes.at(cos(i * 1.05) * 1.2, 4.3 + (i % 2) * 0.7, sin(i * 1.05) * 1.2), c])
	return p

static func _schaf() -> Array:
	var w := Color("fffdf6")
	var d := Color("3a3338")
	var p := [[Meshes.ball(0.62, 9), Meshes.xf(Vector3(0, 0.95, 0), Vector3.ZERO, Vector3(1, 0.95, 1.35)), w], [Meshes.ball(0.34, 8), Meshes.xf(Vector3(0, 1.3, 0.92), Vector3.ZERO, Vector3(0.85, 1.1, 0.9)), d], [Meshes.ball(0.3, 7), Meshes.at(0, 1.62, 0.75), w],
		[Meshes.box(0.8, 0.12, 0.18), Meshes.at(0, 1.42, 0.8), d], [Meshes.ball(0.06, 5), Meshes.at(-0.14, 1.4, 1.2), Color("ffffff")], [Meshes.ball(0.06, 5), Meshes.at(0.14, 1.4, 1.2), Color("ffffff")]]
	for i in 6: p.append([Meshes.ball(0.34, 7), Meshes.at(cos(i * 1.05) * 0.42, 1.15 + (i % 2) * 0.2, sin(i * 1.05) * 0.6), w])
	for i in 4: p.append([Meshes.box(0.16, 0.5, 0.16), Meshes.at(-0.28 + (i % 2) * 0.56, 0.24, -0.4 + (i / 2) * 0.8), d])
	return p

static func _traktor() -> Array:                 # fährt Richtung +Z des Modells
	var c := Color("d8402e")
	var p := [[Meshes.box(1.2, 0.9, 1.9), Meshes.at(0, 1.35, 0.9), c], [Meshes.box(1.6, 0.5, 1.6), Meshes.at(0, 1.2, -0.7), c], [Meshes.box(1.5, 0.12, 1.5), Meshes.at(0, 3.0, -0.7), Color("fff2dc")], [Meshes.box(0.9, 0.9, 0.3), Meshes.at(0, 1.8, -1.2), Color("3a3338")],
		[Meshes.cyl(0.09, 0.09, 0.9, 6), Meshes.at(0.35, 2.1, 1.3), Color("3a3338")], [Meshes.box(0.8, 0.5, 0.06), Meshes.at(0, 1.4, 1.87), Color("ffd23a")], [Meshes.ball(0.3, 8), Meshes.at(0, 2.45, -0.8), Color("f2c39a")], [Meshes.cyl(0.42, 0.3, 0.2, 10), Meshes.at(0, 2.72, -0.8), Color("ffe27a")]]
	for x in [-1.0, 1.0]:
		p.append_array([[Meshes.cyl(1.0, 1.0, 0.45, 14), Meshes.xf(Vector3(x, 1.0, -0.8), Vector3(0, 0, 90)), Color("2b2c33")], [Meshes.cyl(0.5, 0.5, 0.5, 10), Meshes.xf(Vector3(x, 1.0, -0.8), Vector3(0, 0, 90)), Color("ffd23a")],
			[Meshes.cyl(0.6, 0.6, 0.36, 12), Meshes.xf(Vector3(x * 0.85, 0.6, 1.3), Vector3(0, 0, 90)), Color("2b2c33")], [Meshes.cyl(0.28, 0.28, 0.4, 8), Meshes.xf(Vector3(x * 0.85, 0.6, 1.3), Vector3(0, 0, 90)), Color("ffd23a")]])
		for z in [-1.35, -0.05]: p.append([Meshes.cyl(0.05, 0.05, 1.6, 5), Meshes.at(x * 0.68, 2.2, z), Color("3a3338")])
	return p

static func _zapfen() -> Array:                  # Eiszapfen, die aus dem Boden ragen
	var a := Color("8fd4f8")
	return [[Meshes.cyl(0.8, 0.0, 4.6, 6), Meshes.xf(Vector3(0, 2.0, 0), Vector3(4, 0, 3)), a], [Meshes.cyl(0.5, 0.0, 3.0, 6), Meshes.xf(Vector3(0.75, 1.3, 0.2), Vector3(0, 30, -14)), Color("c4ecff")], [Meshes.cyl(0.5, 0.0, 2.5, 6), Meshes.xf(Vector3(-0.7, 1.1, 0.25), Vector3(0, 10, 16)), Color("aee2fc")],
		[Meshes.cyl(0.36, 0.0, 1.7, 6), Meshes.xf(Vector3(0.1, 0.7, 0.8), Vector3(18, 0, 0)), Color("e8f8ff")], [Meshes.ball(1.1, 8), Meshes.xf(Vector3(0, 0, 0), Vector3.ZERO, Vector3(1.1, 0.35, 1.1)), Color("ffffff")]]

static func _pinguin() -> Array:
	var d := Color("2b3040")
	var o := Color("ff9a2e")
	return [[Meshes.cap(0.48, 1.5, 10), Meshes.at(0, 0.8, 0), d], [Meshes.cap(0.4, 1.15, 10), Meshes.at(0, 0.68, 0.15), Color("ffffff")], [Meshes.ball(0.36, 9), Meshes.at(0, 1.55, 0), d], [Meshes.ball(0.11, 6), Meshes.at(-0.15, 1.65, 0.28), Color("ffffff")], [Meshes.ball(0.11, 6), Meshes.at(0.15, 1.65, 0.28), Color("ffffff")],
		[Meshes.cyl(0.13, 0.0, 0.36, 6), Meshes.xf(Vector3(0, 1.5, 0.48), Vector3(90, 0, 0)), o], [Meshes.box(0.1, 0.8, 0.34), Meshes.xf(Vector3(-0.55, 0.9, 0), Vector3(0, 0, -22)), d], [Meshes.box(0.1, 0.8, 0.34), Meshes.xf(Vector3(0.55, 0.9, 0), Vector3(0, 0, 22)), d],
		[Meshes.box(0.3, 0.1, 0.45), Meshes.at(-0.22, 0.05, 0.2), o], [Meshes.box(0.3, 0.1, 0.45), Meshes.at(0.22, 0.05, 0.2), o], [Meshes.torus(0.36, 0.52), Meshes.at(0, 1.25, 0), Color("e0412f")]]

static func _meteor() -> Array:                  # glüht noch
	var p := [[Meshes.ball(1.35, 7), Meshes.xf(Vector3(0, 0.95, 0), Vector3(12, 30, 0), Vector3(1.1, 0.95, 1)), Color("6a5a78")], [Meshes.torus(1.7, 2.5), Meshes.xf(Vector3(0, 0.05, 0), Vector3.ZERO, Vector3(1, 0.7, 1)), Color("cdb060")]]
	for d in [Vector3(0.8, 1.6, 0.9), Vector3(-0.9, 1.3, 0.85), Vector3(0.1, 0.8, 1.35), Vector3(0.2, 2.1, 0.3), Vector3(-0.5, 0.6, 1.2)]: p.append([Meshes.ball(0.34, 7), Meshes.at(d.x, d.y, d.z), Color(1.0, 0.45, 0.1, 0.5)])
	for i in 3: p.append([Meshes.cyl(0.22, 0.0, 0.8, 5), Meshes.xf(Vector3((i - 1) * 0.5, 2.4 + (i % 2) * 0.3, 0), Vector3(0, 0, (1 - i) * 14)), Color(1.0, 0.7, 0.2, 0.5)])
	return p

static func _alien() -> Array:
	var c := Color("7ae86a")
	return [[Meshes.cyl(0.42, 0.25, 0.9, 9), Meshes.at(0, 0.6, 0), Color("c8d0e8")], [Meshes.ball(0.55, 10), Meshes.xf(Vector3(0, 1.45, 0), Vector3.ZERO, Vector3(1.15, 0.95, 1)), c], [Meshes.ball(0.2, 8), Meshes.at(-0.24, 1.5, 0.42), Color("1a1626")], [Meshes.ball(0.2, 8), Meshes.at(0.24, 1.5, 0.42), Color("1a1626")],
		[Meshes.cyl(0.04, 0.04, 0.6, 5), Meshes.xf(Vector3(-0.3, 2.1, 0), Vector3(0, 0, 18)), c], [Meshes.cyl(0.04, 0.04, 0.6, 5), Meshes.xf(Vector3(0.3, 2.1, 0), Vector3(0, 0, -18)), c], [Meshes.ball(0.14, 7), Meshes.at(-0.4, 2.4, 0), Color(1.0, 0.4, 0.9, 0.5)], [Meshes.ball(0.14, 7), Meshes.at(0.4, 2.4, 0), Color(1.0, 0.4, 0.9, 0.5)],
		[Meshes.box(0.14, 0.7, 0.14), Meshes.xf(Vector3(-0.55, 1.0, 0), Vector3(0, 0, 130)), c], [Meshes.box(0.14, 0.7, 0.14), Meshes.xf(Vector3(0.55, 1.0, 0), Vector3(0, 0, -130)), c]]

static func _trampolin() -> Array:
	var p := [[Meshes.torus(2.1, 2.6), Meshes.at(0, 0.25, 0), Color(1.0, 0.35, 0.75, 0.6)], [Meshes.cyl(2.2, 2.2, 0.08, 18), Meshes.at(0, 0.24, 0), Color("3a2a6a")], [Meshes.torus(0.9, 1.15), Meshes.xf(Vector3(0, 0.3, 0), Vector3.ZERO, Vector3(1, 0.3, 1)), Color(0.5, 1.0, 1.0, 0.5)]]
	for i in 6: p.append([Meshes.cyl(0.1, 0.1, 0.6, 5), Meshes.at(cos(i * 1.05) * 2.3, 0, sin(i * 1.05) * 2.3), Color("cfd6de")])
	return p

static func _brocken() -> Array:                 # Klumpen der Käselawine
	var c := Color(["ffe07a", "f6fbff", "ffb03a", "ffe9a0"][Maps.cur])
	var p := [[Meshes.ball(3.2, 9), Meshes.at(0, 0, 0), c]]
	for d in [Vector3(1, 0.4, 0.3), Vector3(-0.8, 0.7, 0.2), Vector3(0.1, -0.6, 0.9), Vector3(-0.3, 0.2, -1), Vector3(0.4, 0.9, -0.5), Vector3(-0.6, -0.7, -0.3)]:
		p.append([Meshes.ball(0.95, 7), Transform3D(Basis.IDENTITY, d.normalized() * 2.75), c.darkened(0.14)])
	return p
