class_name Skins
extends RefCounted
## Käse-Skins mit Seltenheit und das faire Ziehen im Käsomaten.

const RARITY := [["Gewöhnlich", "b8bec9", 50.0, 15], ["Ungewöhnlich", "5fd068", 27.0, 30], ["Selten", "4a9cff", 14.0, 75], ["Episch", "b565ff", 7.0, 180], ["Legendär", "ffb32e", 2.0, 600]]  # Name, Farbe, Chance %, Marken bei doppelt
const EPIC_PITY := 12         # spätestens der 12. Zug ist episch oder besser
const LEGEND_PITY := 45       # spätestens der 45. Zug ist legendär
## id: [Name, Seltenheit, Muster, Farbe 1 (Seite), Farbe 2 (Lauffläche), Farbe 3]
const LIST := {
	"minze": ["Pfefferminz", 0, 1, "f4fbf6", "57c79a", "ffffff"],
	"kirsch": ["Kirschkäse", 0, 2, "ffe3e6", "d8304a", "d8304a"],
	"schach": ["Schachbrett", 0, 3, "f2ecd8", "3a3436", "ffffff"],
	"blau": ["Blaubeere", 0, 2, "e4e6ff", "4a56c8", "4a56c8"],
	"sonne": ["Sonnenrad", 0, 1, "ffd84a", "ff8a2a", "ffffff"],
	"wald": ["Kräuterkäse", 0, 2, "fbf3d0", "6f9a4a", "4c7a34"],
	"rosa": ["Rosa Karo", 0, 3, "ffc4dc", "e8609a", "ffffff"],
	"kuh": ["Kuhfleck", 1, 2, "fbfaf5", "fbfaf5", "2f2826"],
	"melone": ["Wassermelone", 1, 4, "f0485a", "3f9a48", "2a1a18"],
	"zirkus": ["Zirkus", 1, 1, "e8323a", "fff6e0", "ffffff"],
	"smiley": ["Grinsekäse", 1, 15, "ffd82e", "ffb81e", "2a1a10"],
	"reifen": ["Traktorreifen", 1, 13, "d8c23a", "2c2c30", "ffffff"],
	"biene": ["Biene", 1, 1, "ffcc1e", "2a2420", "ffffff"],
	"fussball": ["Fußball", 2, 5, "fafafa", "1e1e24", "ffffff"],
	"pizza": ["Pizza Salami", 2, 6, "ffcf5a", "c98238", "c0302a"],
	"donut": ["Donut", 2, 12, "ff86bc", "d89a54", "ffffff"],
	"dart": ["Dartscheibe", 2, 14, "f0e6c8", "23201e", "c8262a"],
	"kiwi": ["Kiwi", 2, 4, "a4d64a", "8a6238", "1c1a14"],
	"lava": ["Lavakäse", 3, 7, "ff5a14", "2a1412", "ffd84a"],
	"galaxie": ["Galaxie", 3, 8, "7a3ad8", "120a34", "3ad8ff"],
	"disco": ["Discokugel", 3, 9, "d8e2f4", "5a6272", "ffffff"],
	"gift": ["Atomkäse", 3, 7, "58f03a", "10240e", "f0ff7a"],
	"regenbogen": ["Regenbogen", 4, 10, "ffffff", "ffffff", "ffffff"],
	"gold": ["24 Karat", 4, 11, "ffd23a", "d88a10", "ffffff"],
	"loch": ["Schwarzes Loch", 4, 16, "ff7a1e", "1a0830", "ffe49a"],
	"platin": ["Mondplatin", 4, 11, "dff2ff", "7ab0e8", "ffffff"],
}
static var _mats := {}
static var _ink: ShaderMaterial
static var _shader: Shader

static func color(rar: int) -> Color:
	return Color(RARITY[rar][1])

static func _fill(m: ShaderMaterial, id: String) -> ShaderMaterial:
	var d: Array = LIST[id]
	m.set_shader_parameter("pat", d[2])
	for i in 3:
		m.set_shader_parameter("c%d" % (i + 1), Color(d[3 + i]))
	return m

static func material(id: String, shiny := false) -> ShaderMaterial:
	var key := id + ("*" if shiny else "")
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/cheese.gdshader")
		if id in LIST: _fill(m, id)
		m.set_shader_parameter("shiny", 1.0 if shiny else 0.0)
		if _ink == null:
			_ink = ShaderMaterial.new()
			_ink.shader = load("res://shaders/cheese_outline.gdshader")
		m.next_pass = _ink
		_mats[key] = m
	return _mats[key]

static func icon(id: String, size: float) -> ColorRect:
	var c := ColorRect.new()
	c.custom_minimum_size = Vector2(size, size)
	c.size = Vector2(size, size)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/cheese_icon.gdshader")
	c.material = _fill(m, id)
	return c

## roll: 0..100. Garantien greifen, bevor der Zufall zählt.
static func pick_rarity(roll: float, since_epic: int, since_legend: int) -> int:
	if since_legend + 1 >= LEGEND_PITY: return 4
	var acc := 0.0
	var rar := 0
	for i in RARITY.size():
		acc += RARITY[i][2]
		if roll < acc:
			rar = i
			break
		rar = i
	if since_epic + 1 >= EPIC_PITY: rar = maxi(rar, 3)
	return rar

## Zieht einen Skin gegen einen Shiny-Käse. {} = kein Shiny da
static func pull() -> Dictionary:
	if Profile.shinies < 1:
		return {}
	Profile.shinies -= 1
	var rar := pick_rarity(randf() * 100.0, Profile.since_epic, Profile.since_legend)
	Profile.since_epic = 0 if rar >= 3 else Profile.since_epic + 1
	Profile.since_legend = 0 if rar == 4 else Profile.since_legend + 1
	var pool: Array = LIST.keys().filter(func(k): return LIST[k][1] == rar)
	var id: String = pool.pick_random()
	var dup: bool = Profile.skins.has(id)
	var marks: int = RARITY[rar][3] if dup else 0
	Profile.skins[id] = true
	Profile.marks += marks
	Profile.save()
	return {"id": id, "rarity": rar, "dup": dup, "marks": marks}
