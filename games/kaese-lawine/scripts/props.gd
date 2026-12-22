class_name Props
extends RefCounted
## Modelle für die Streckenabschnitte, gebaut in tools/blender/strecke.py. Farbe mit Alpha < 0.9 leuchtet (siehe toon.gdshader).

## Zerschlagbares: [Farbe der Splitter, Tonhöhe, fliegt weg statt zu verschwinden, Teilchen]
const INFO := {
	"fence": ["c98d52", 1.1, false, "holz"], "hay": ["e8c04a", 0.8, false, "gras"], "can": ["cfd6de", 1.6, false, "tropfen"], "rock": ["8b8f98", 0.6, false, "stein"],
	"stand": ["e0412f", 0.75, false, "holz"], "kiste": ["ffb03a", 1.2, false, "holz"], "fahne": ["ff5c8a", 1.5, false, "konfetti"], "kegel": ["ffffff", 1.8, true, "stern"],
	"schaf": ["ffffff", 1.0, true, "wolke"], "traktor": ["d8402e", 0.5, true, "stein"], "zapfen": ["bfe8ff", 1.9, false, "kristall"], "pinguin": ["2b2c33", 1.7, true, "feder"],
	"meteor": ["ff8a3a", 0.5, false, "stein"], "alien": ["8aff7a", 1.9, true, "tropfen"], "saeule": ["ff8a3a", 0.7, false, "stein"], "ring": ["ffd83d", 1.0, false, "stern"],
}
const ALL := ["tree", "rock", "fence", "hay", "can", "cow", "coin", "gate", "stand", "kiste", "fahne", "kegel", "boost", "matsch", "ring", "flagge",
	"haus", "wimpel", "pfeil_gut", "pfeil_boese", "schlund"]
const BERG := [["schaf", "traktor"], ["zapfen", "pinguin", "eis"], ["saeule", "lava", "geysir"], ["meteor", "alien", "trampolin"]]

const PULS := ["boost", "ring", "lava", "geysir", "trampolin", "schlund", "flagge"]     # Leuchtfarben laufen in Wellen durch

## Alles, was der aktuelle Berg braucht, einmal vorab bauen
static func kit() -> Dictionary:
	var k := {"tree": Meshes.tree(), "rock": Meshes.rock(), "fence": Meshes.fence(), "hay": Meshes.hay(), "can": Meshes.can(), "cow": Meshes.cow(), "coin": Meshes.coin(), "gate": Meshes.gate()}
	for id: String in ALL + BERG[Maps.cur]:
		if not k.has(id): k[id] = Meshes.merge(parts(id))
		if id in PULS: k[id].surface_set_material(0, Teile.puls())
	return k

static func parts(id: String) -> Array:
	match id:
		"schaf": return _schaf()
		"pinguin": return _pinguin()
		"alien": return _alien()
		"stand": return [Teile.part("stand"), Teile.part("stand_tuch", Color(["e0412f", "2f7fc4", "d8501e", "6a4bd8"][Maps.cur]))]
		"haus": return [Teile.part("haus_%d" % Maps.cur)]
		"schlund": return [Teile.part("schlund"), Teile.part("schlund_tint", Maps.col("stone").darkened(0.1))]
		"brocken": return [Teile.part("brocken_tint", Color(["ffe07a", "f6fbff", "ffb03a", "ffe9a0"][Maps.cur]))]     # Klumpen der Käselawine
	return [Teile.part(id)]

static func _schaf() -> Array:
	var w := Color("fffdf6")
	var d := Color("3a3338")
	var p := [[Meshes.ball(0.62, 9), Meshes.xf(Vector3(0, 0.95, 0), Vector3.ZERO, Vector3(1, 0.95, 1.35)), w], [Meshes.ball(0.34, 8), Meshes.xf(Vector3(0, 1.3, 0.92), Vector3.ZERO, Vector3(0.85, 1.1, 0.9)), d], [Meshes.ball(0.3, 7), Meshes.at(0, 1.62, 0.75), w],
		[Meshes.box(0.8, 0.12, 0.18), Meshes.at(0, 1.42, 0.8), d], [Meshes.ball(0.06, 5), Meshes.at(-0.14, 1.4, 1.2), Color("ffffff")], [Meshes.ball(0.06, 5), Meshes.at(0.14, 1.4, 1.2), Color("ffffff")]]
	for i in 6: p.append([Meshes.ball(0.34, 7), Meshes.at(cos(i * 1.05) * 0.42, 1.15 + (i % 2) * 0.2, sin(i * 1.05) * 0.6), w])
	for i in 4: p.append([Meshes.box(0.16, 0.5, 0.16), Meshes.at(-0.28 + (i % 2) * 0.56, 0.24, -0.4 + (i / 2) * 0.8), d])
	return p

static func _pinguin() -> Array:
	var d := Color("2b3040")
	var o := Color("ff9a2e")
	return [[Meshes.cap(0.48, 1.5, 10), Meshes.at(0, 0.8, 0), d], [Meshes.cap(0.4, 1.15, 10), Meshes.at(0, 0.68, 0.15), Color("ffffff")], [Meshes.ball(0.36, 9), Meshes.at(0, 1.55, 0), d], [Meshes.ball(0.11, 6), Meshes.at(-0.15, 1.65, 0.28), Color("ffffff")], [Meshes.ball(0.11, 6), Meshes.at(0.15, 1.65, 0.28), Color("ffffff")],
		[Meshes.cyl(0.13, 0.0, 0.36, 6), Meshes.xf(Vector3(0, 1.5, 0.48), Vector3(90, 0, 0)), o], [Meshes.box(0.1, 0.8, 0.34), Meshes.xf(Vector3(-0.55, 0.9, 0), Vector3(0, 0, -22)), d], [Meshes.box(0.1, 0.8, 0.34), Meshes.xf(Vector3(0.55, 0.9, 0), Vector3(0, 0, 22)), d],
		[Meshes.box(0.3, 0.1, 0.45), Meshes.at(-0.22, 0.05, 0.2), o], [Meshes.box(0.3, 0.1, 0.45), Meshes.at(0.22, 0.05, 0.2), o], [Meshes.torus(0.36, 0.52), Meshes.at(0, 1.25, 0), Color("e0412f")]]

static func _alien() -> Array:
	var c := Color("7ae86a")
	return [[Meshes.cyl(0.42, 0.25, 0.9, 9), Meshes.at(0, 0.6, 0), Color("c8d0e8")], [Meshes.ball(0.55, 10), Meshes.xf(Vector3(0, 1.45, 0), Vector3.ZERO, Vector3(1.15, 0.95, 1)), c], [Meshes.ball(0.2, 8), Meshes.at(-0.24, 1.5, 0.42), Color("1a1626")], [Meshes.ball(0.2, 8), Meshes.at(0.24, 1.5, 0.42), Color("1a1626")],
		[Meshes.cyl(0.04, 0.04, 0.6, 5), Meshes.xf(Vector3(-0.3, 2.1, 0), Vector3(0, 0, 18)), c], [Meshes.cyl(0.04, 0.04, 0.6, 5), Meshes.xf(Vector3(0.3, 2.1, 0), Vector3(0, 0, -18)), c], [Meshes.ball(0.14, 7), Meshes.at(-0.4, 2.4, 0), Color(1.0, 0.4, 0.9, 0.5)], [Meshes.ball(0.14, 7), Meshes.at(0.4, 2.4, 0), Color(1.0, 0.4, 0.9, 0.5)],
		[Meshes.box(0.14, 0.7, 0.14), Meshes.xf(Vector3(-0.55, 1.0, 0), Vector3(0, 0, 130)), c], [Meshes.box(0.14, 0.7, 0.14), Meshes.xf(Vector3(0.55, 1.0, 0), Vector3(0, 0, -130)), c]]

