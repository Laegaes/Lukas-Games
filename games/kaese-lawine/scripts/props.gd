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
		if not k.has(id): k[id] = {"schaf": Tiere.schaf, "pinguin": Tiere.pinguin, "alien": Tiere.alien}[id].call() if id in ["schaf", "pinguin", "alien"] else Meshes.merge(parts(id))
		if id in PULS: k[id].surface_set_material(0, Teile.puls())
	return k

static func parts(id: String) -> Array:
	match id:
		"stand": return [Teile.part("stand"), Teile.part("stand_tuch", Color(["e0412f", "2f7fc4", "d8501e", "6a4bd8"][Maps.cur]))]
		"haus": return [Teile.part("haus_%d" % Maps.cur)]
		"schlund": return [Teile.part("schlund"), Teile.part("schlund_tint", Maps.col("stone").darkened(0.1))]
		"brocken": return [Teile.part("brocken_tint", Color(["ffe07a", "f6fbff", "ffb03a", "ffe9a0"][Maps.cur]))]     # Klumpen der Käselawine
	return [Teile.part(id)]
